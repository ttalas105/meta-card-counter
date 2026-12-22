import AVFoundation
import CoreImage

struct PracticeEntry: Identifiable, Sendable {
  let id = UUID()
  let seconds: Double?
  var rank: Int
  var points: Int {
    switch rank {
    case 2...6: return 1
    case 1, 10...13: return -1
    default: return 0
    }
  }
}

struct FinishedDrill: Sendable {
  var cards: [PracticeEntry] = []
  var count: Int { cards.reduce(0) { $0 + $1.points } }

  // Collapse repeated observations. Two copies of the same rank need a visible gap.
  static func summarize(_ samples: [Int?], rate: Double) -> FinishedDrill {
    var drill = FinishedDrill()
    var last: Int?
    var pending: Int?
    var hits = 0
    var gap = 0
    for (i, sample) in samples.enumerated() {
      guard let rank = sample else {
        gap += 1
        if gap >= 3 {
          last = nil
          pending = nil
          hits = 0
        }
        continue
      }
      gap = 0
      if rank == last {
        pending = nil
        hits = 0
        continue
      }
      if pending == rank {
        hits += 1
      } else {
        pending = rank
        hits = 1
      }
      if hits >= 2 {
        drill.cards.append(PracticeEntry(seconds: Double(i - 1) / rate, rank: rank))
        last = rank
        pending = nil
        hits = 0
      }
    }
    return drill
  }

  // Read small print from the source pixels. Fall back to the complete
  // recording frame if the card is outside the crop or the match is unclear.
  static func reviewFrame(_ image: CGImage) -> Int? {
    let side = 480
    if min(image.width, image.height) > side {
      let box = CGRect(
        x: (image.width - side) / 2, y: (image.height - side) / 2,
        width: side, height: side)
      if let detail = image.cropping(to: box),
        let rank = ReviewMatcher.recordedRank(detail)
      {
        return rank
      }
    }
    return ReviewMatcher.recordedRank(image)
  }

  static func analyze(_ url: URL, progress: @escaping @Sendable (Double) async -> Void) async throws
    -> FinishedDrill
  {
    let asset = AVURLAsset(url: url)
    let duration = try await asset.load(.duration).seconds
    guard duration.isFinite, duration > 0,
      let track = try await asset.loadTracks(withMediaType: .video).first
    else { throw CocoaError(.fileReadCorruptFile) }
    let reader = try AVAssetReader(asset: asset)
    let output = AVAssetReaderTrackOutput(
      track: track,
      outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
    output.alwaysCopiesSampleData = false
    guard reader.canAdd(output) else { throw CocoaError(.fileReadUnsupportedScheme) }
    reader.add(output)
    guard reader.startReading() else { throw reader.error ?? CocoaError(.fileReadUnknown) }
    defer { if reader.status == .reading { reader.cancelReading() } }
    let context = CIContext(options: [.cacheIntermediates: false])
    var samples = [Int?]()
    let rate = 6.0
    var first: Double?
    while let frame = output.copyNextSampleBuffer() {
      try Task.checkCancellation()
      let timestamp = CMSampleBufferGetPresentationTimeStamp(frame).seconds
      guard timestamp.isFinite else { continue }
      if first == nil { first = timestamp }
      let seconds = timestamp - (first ?? timestamp)
      guard seconds >= Double(samples.count) / rate else { continue }
      let prediction: Int? = autoreleasepool {
        guard let buffer = CMSampleBufferGetImageBuffer(frame) else { return nil }
        let ci = CIImage(cvPixelBuffer: buffer)
        guard let image = context.createCGImage(ci, from: ci.extent) else { return nil }
        return reviewFrame(image)
      }
      samples.append(prediction)
      if samples.count % 6 == 0 { await progress(min(0.99, seconds / duration)) }
    }
    guard reader.status == .completed, !samples.isEmpty else {
      throw reader.error ?? CocoaError(.fileReadUnknown)
    }
    return summarize(samples, rate: rate)
  }
}
