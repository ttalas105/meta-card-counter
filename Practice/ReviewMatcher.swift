import Accelerate
import CoreGraphics
import Foundation

enum ReviewMatcher {
  static let bank: [[Float]] = {
    let data = Array(Data(base64Encoded: ReviewFeatures.encoded)!)
    let n = LiveReader.cols * LiveReader.rows
    return CardReferences.features
      + stride(from: 0, to: data.count, by: n).map { i in
        LiveReader.normalize(Array(data[i..<i + n]))
      }
  }()
  static func classify(_ descriptor: [UInt8]) -> Int? {
    let vector = LiveReader.normalize(descriptor)
    let inverted = Array(vector.reversed())
    var scores = [Float](repeating: 0, count: 14)
    var original = [Float]()
    for (index, ref) in bank.enumerated() {
      if index == CardReferences.features.count { original = scores }
      let rank = index % 13 + 1
      scores[rank] = max(scores[rank], vDSP.dot(vector, ref), vDSP.dot(inverted, ref))
    }
    if let best = original.max(), let base = original.firstIndex(of: best) {
      original[base] = 0
      if best > 0.66 && best - original.max()! > 0.008 && base < 12 { return base }
    }
    guard let top = scores.max(), let index = scores.firstIndex(of: top) else { return nil }
    scores[index] = 0
    return top > 0.68 && top - scores.max()! > 0.006 ? index : LiveReader.sparsePattern(descriptor)
  }

  // Optional reference descriptors from a labeled practice recording.
  // Only used for a completed recording, never for the preview.
  private struct Example: Sendable {
    let rank: Int
    let vector: [Float]
  }
  private static let practiceSet: [Example] = {
    #if os(iOS)
      let data = Data(base64Encoded: localPracticeFeatures) ?? Data()
    #else
      let data =
        ProcessInfo.processInfo.environment["PRACTICE_FEATURES"].flatMap {
          try? Data(contentsOf: URL(fileURLWithPath: $0))
        } ?? Data()
    #endif
    let length = LiveReader.cols * LiveReader.rows + 1
    guard data.count % length == 0 else { return [] }
    return stride(from: 0, to: data.count, by: length).compactMap { i -> Example? in
      guard (1...13).contains(data[i]) else { return nil }
      return Example(
        rank: Int(data[i]), vector: LiveReader.normalize(Array(data[(i + 1)..<(i + length)])))
    }
  }()
  static func practiceMatch(_ bytes: [UInt8]) -> Int? {
    guard !practiceSet.isEmpty else { return nil }
    let v = LiveReader.normalize(bytes)
    let reverse = Array(v.reversed())
    var scores = [Float](repeating: 0, count: 14)
    for e in practiceSet {
      scores[e.rank] = max(scores[e.rank], vDSP.dot(v, e.vector), vDSP.dot(reverse, e.vector))
    }
    let top = scores.max()!
    let winner = scores.firstIndex(of: top)!
    scores[winner] = 0
    return top > 0.78 && top - scores.max()! > 0.045 ? winner : nil
  }

  // A narrow two-column layout can overlap the region used to detect
  // threes. Check two opposed columns before accepting that fallback.
  private static func verifySparse(_ rank: Int, _ cells: [UInt8]) -> Int? {
    guard rank == 3 || rank == 2 else { return rank }
    func ink(_ columns: Range<Int>, _ rows: Range<Int>) -> Int {
      var sum = 0
      for row in rows {
        for col in columns {
          sum += max(0, Int(cells[row * LiveReader.cols + col]) - 45)
        }
      }
      return sum
    }
    let bands = [5..<9, 9..<13, 13..<17, 17..<21]
    let pairs = bands.filter { band in
      ink(5..<8, band) > 95 && ink(10..<13, band) > 95
    }
    guard pairs.count >= 3, ink(8..<10, 6..<10) < 90, ink(8..<10, 16..<20) < 90 else { return rank }
    if pairs.count == 4 && ink(8..<10, 11..<15) > 110 { return 9 }
    return nil
  }

  static func recordedRank(_ image: CGImage) -> Int? {
    guard
      let bytes = LiveReader.descriptor(image) ?? LiveReader.descriptor(image, highContrast: true)
    else {
      return LiveReader.predict(image)
    }
    if let match = practiceMatch(bytes) { return match }
    guard let rank = classify(bytes) ?? LiveReader.predict(image) else { return nil }
    return verifySparse(rank, bytes)
  }
}

extension ReviewMatcher {
  static func photo(_ image: CGImage) -> [TableReview.Finding] {
    var found = [TableReview.Finding]()
    let side = min(image.width, image.height)
    guard side >= 56 else { return [] }
    // Square overlapping crops handle photos in both orientations.
    func positions(_ span: Int) -> [Int] {
      let extra = span - side
      let steps = max(1, Int(ceil(Double(extra) * 2 / Double(side))))
      return extra == 0 ? [0] : (0...steps).map { $0 * extra / steps }
    }
    for x in positions(image.width) {
      for y in positions(image.height) {
        guard let tile = image.cropping(to: CGRect(x: x, y: y, width: side, height: side)) else {
          continue
        }
        for high in [false, true] {
          _ = LiveReader.descriptor(tile, highContrast: high) { cx, cy, w, h, bytes in
            let px = cx + Double(x)
            let py = cy + Double(y)
            guard
              !found.contains(where: {
                hypot(px - $0.x, py - $0.y) < 0.38 * max($0.width, $0.height)
              }),
              let rank = classify(bytes)
            else { return }
            found.append(.init(x: px, y: py, width: w, height: h, rank: rank, score: 1))
          }
        }
      }
    }
    for candidate in TableReview.read(image) {
      if !found.contains(where: {
        hypot(candidate.x - $0.x, candidate.y - $0.y) < 0.52 * max($0.width, $0.height)
      }) {
        found.append(candidate)
      }
    }
    return found.sorted { $0.x < $1.x }
  }
}
