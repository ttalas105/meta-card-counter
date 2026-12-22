import CoreGraphics
import Foundation

/// One centered practice card. No photo history or running total.
enum LiveReader {
  static let labels = ["–", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
  struct Point {
    let x: Double, y: Double
    func dist(_ p: Point) -> Double { hypot(x - p.x, y - p.y) }
    func mix(_ p: Point, _ f: Double) -> Point { Point(x: x + (p.x - x) * f, y: y + (p.y - y) * f) }
  }
  static let cols = 18, rows = 26
  static func descriptor(
    _ image: CGImage, highContrast: Bool = false,
    collect: ((Double, Double, Double, Double, [UInt8]) -> Void)? = nil
  ) -> [UInt8]? {
    let n = min(480, min(image.width, image.height))
    guard n >= 56 else { return nil }
    let side = min(image.width, image.height)
    guard
      let center = image.cropping(
        to: CGRect(
          x: (image.width - side) / 2, y: (image.height - side) / 2, width: side, height: side))
    else { return nil }
    var buf = [UInt8](repeating: 0, count: n * n * 4)
    let ok = buf.withUnsafeMutableBytes { raw -> Bool in
      guard
        let c = CGContext(
          data: raw.baseAddress, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
          space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            | CGBitmapInfo.byteOrder32Big.rawValue)
      else { return false }
      c.interpolationQuality = .medium
      c.draw(center, in: CGRect(x: 0, y: 0, width: n, height: n))
      return true
    }
    guard ok else { return nil }
    // Estimate paper brightness from a high percentile, ignoring isolated glare.
    // Limit gain and require contrast to avoid boosting a featureless surface.
    var histogram = [Int](repeating: 0, count: 256)
    let pixels = n * n
    for i in stride(from: 0, to: pixels, by: 4) { histogram[Int(buf[i * 4 + 1])] += 1 }
    func percentile(_ fraction: Double) -> Int {
      let target = max(1, Int(Double((pixels + 3) / 4) * fraction))
      var seen = 0
      for value in 0...255 {
        seen += histogram[value]
        if seen >= target { return value }
      }
      return 255
    }
    let white = percentile(0.995)
    if white >= 65 && white < 194 && white - percentile(0.5) >= 32 {
      let gain = min(3.2, 228 / Double(white))
      let lut = (0...255).map { UInt8(clamping: Int(Double($0) * gain)) }
      for i in 0..<pixels {
        let j = i * 4
        buf[j] = lut[Int(buf[j])]
        buf[j + 1] = lut[Int(buf[j + 1])]
        buf[j + 2] = lut[Int(buf[j + 2])]
      }
    }
    var mask = [Bool](repeating: false, count: n * n)
    for i in 0..<(n * n) {
      let j = i * 4
      mask[i] =
        highContrast
        ? (buf[j + 1] > 205 && buf[j + 2] > 165 && buf[j] > 175)
        : (buf[j + 1] > 165 && buf[j + 2] > 124 && buf[j] > 140)
    }
    var q = [Int]()
    var outline = [Point]()
    var best = Double.infinity
    let offsets = [1, -1, n, -n]
    for i in 0..<(n * n) where mask[i] {
      var left = n
      var right = 0
      var top = n
      var bottom = 0
      var head = 0
      q.removeAll(keepingCapacity: true)
      q.append(i)
      mask[i] = false
      while head < q.count {
        let a = q[head]
        let x = a % n
        let y = a / n
        left = min(left, x)
        right = max(right, x)
        top = min(top, y)
        bottom = max(bottom, y)
        head += 1
        for d in offsets {
          let k = a + d
          if k >= 0 && k < n * n && mask[k] && !(x == 0 && d == -1) && !(x == n - 1 && d == 1) {
            q.append(k)
            mask[k] = false
          }
        }
      }
      guard head > 600, left > 0, top > 0, right < n - 1, bottom < n - 1,
        min(right - left, bottom - top) > 22, head * 5 > (right - left) * (bottom - top)
      else { continue }
      let delta = hypot(Double(left + right - n), Double(top + bottom - n)) / 2
      guard collect != nil || delta < min(best, Double(n) * 0.23) else { continue }
      best = delta
      var lo = [Int](repeating: n, count: n)
      var hi = [Int](repeating: -1, count: n)
      for k in q {
        let y = k / n
        lo[y] = min(lo[y], k % n)
        hi[y] = max(hi[y], k % n)
      }
      outline = []
      for y in top...bottom {
        outline.append(Point(x: Double(lo[y]), y: Double(y)))
        outline.append(Point(x: Double(hi[y]), y: Double(y)))
      }
      if let collect, let bytes = describe(outline, buf, n) {
        let factor = Double(side) / Double(n)
        collect(
          Double(left + right) / 2 * factor + Double((image.width - side) / 2),
          Double(top + bottom) / 2 * factor + Double((image.height - side) / 2),
          Double(right - left) * factor, Double(bottom - top) * factor, bytes)
      }
    }
    return collect == nil ? describe(outline, buf, n) : nil
  }
  private static func describe(_ outline: [Point], _ buf: [UInt8], _ n: Int) -> [UInt8]? {
    guard let first = outline.first else { return nil }
    func opposite(_ p: Point) -> Point { outline.max { $0.dist(p) < $1.dist(p) }! }
    let a = opposite(first)
    let b = opposite(a)
    func cross(_ p: Point) -> Double { (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x) }
    let c = outline.min { cross($0) < cross($1) }!
    let d = outline.max { cross($0) < cross($1) }!
    var corners = [a, c, b, d]
    if a.dist(c) + b.dist(d) > c.dist(b) + d.dist(a) { corners = [c, b, d, a] }
    let width = corners[0].dist(corners[1])
    let height = corners[1].dist(corners[2])
    guard width / height > 0.36, width / height < 1.14, width > 20, height > 34,
      abs(width - corners[2].dist(corners[3])) < width * 0.33,
      abs(height - corners[3].dist(corners[0])) < height * 0.33
    else { return nil }
    var cells = [Int](repeating: 0, count: cols * rows)
    let k = 3
    for y in 0..<(rows * k) {
      let f = (Double(y) + 0.5) / Double(rows * k)
      let start = corners[0].mix(corners[3], f)
      let end = corners[1].mix(corners[2], f)
      for x in 0..<(cols * k) {
        let p = start.mix(end, (Double(x) + 0.5) / Double(cols * k))
        cells[y / k * cols + x / k] += Int(
          buf[(Int(p.y.rounded()) * n + Int(p.x.rounded())) * 4 + 1])
      }
    }
    let paper = cells.sorted()[cells.count * 4 / 5] / (k * k)
    guard paper > 160 else { return nil }
    return cells.map { UInt8(clamping: max(0, paper - $0 / (k * k) - 12) * 2) }
  }
  static func normalize(_ bytes: [UInt8]) -> [Float] {
    var values = bytes.map { Float($0) }
    for i in values.indices {
      let j = min(i, values.count - i - 1)
      if j / cols < 4 && j % cols < 3 { values[i] *= 2.6 }
    }
    let length = sqrt(values.reduce(Float(0)) { $0 + $1 * $1 })
    return values.map { $0 / max(1, length) }
  }
  // On sparse number cards, the centered pips remain useful even when a
  // different index font or decorative border causes a template rejection.
  static func sparsePattern(_ cells: [UInt8]) -> Int? {
    guard cells.count == cols * rows else { return nil }
    func mass(_ xs: Range<Int>, _ ys: Range<Int>) -> Int {
      var sum = 0
      for y in ys { for x in xs { sum += max(0, Int(cells[y * cols + x]) - 45) } }
      return sum
    }
    let top = mass(6..<12, 4..<10)
    let bottom = mass(6..<12, 16..<22)
    let middle = mass(6..<12, 10..<16)
    guard min(top, bottom) > 95, max(top, bottom) < min(top, bottom) * 4,
      mass(0..<5, 2..<10) > 90, mass(13..<18, 16..<24) > 90,
      mass(3..<6, 5..<21) + mass(12..<15, 5..<21) < (top + bottom) / 3,
      mass(6..<12, 0..<4) + mass(6..<12, 22..<26) < (top + bottom) / 3
    else { return nil }
    if middle > 90 && middle * 4 > min(top, bottom) && middle < max(top, bottom) * 3 { return 3 }
    return middle < 15 ? 2 : nil
  }

  static func predict(_ image: CGImage) -> Int? {
    if let rank = matchReference(image) { return rank }
    // On a light practice surface the paper may merge with the background.
    // Only accept a single pattern centered inside the guide.
    let side = min(480, min(image.width, image.height))
    guard
      let center = image.cropping(
        to: CGRect(
          x: (image.width - side) / 2, y: (image.height - side) / 2, width: side, height: side))
    else { return nil }
    let mid = Double(side) / 2
    let centered = TableReview.read(center).filter { hypot($0.x - mid, $0.y - mid) < mid * 0.36 }
    return centered.count == 1 ? centered[0].rank : nil
  }

  static func matchReference(_ image: CGImage) -> Int? {
    guard let bytes = descriptor(image) ?? descriptor(image, highContrast: true) else { return nil }
    let vector = normalize(bytes)
    var scores = [Float](repeating: 0, count: 14)
    for (idx, ref) in CardReferences.features.enumerated() {
      var direct: Float = 0
      var inverted: Float = 0
      for i in vector.indices {
        direct += vector[i] * ref[i]
        inverted += vector[i] * ref[vector.count - 1 - i]
      }
      let rank = idx % 13 + 1
      scores[rank] = max(scores[rank], direct, inverted)
    }
    guard let best = scores.max(), let rank = scores.firstIndex(of: best) else { return nil }
    scores[rank] = 0
    return best > 0.66 && best - scores.max()! > 0.008 ? rank : sparsePattern(bytes)
  }
}

struct RankConsensus {
  private var recent = [Int?]()
  private(set) var displayed: Int?
  mutating func push(_ rank: Int?) {
    recent.append(rank)
    if recent.count > 3 { recent.removeFirst() }
    if let rank, recent.filter({ $0 == rank }).count >= 2 {
      displayed = rank
    } else if recent.suffix(2).allSatisfy({ $0 != displayed }) {
      displayed = nil
    }
  }
}
