import CoreGraphics
import Foundation

enum TableReview {
  struct Spot {
    let x, y, size: Double
    let red: Bool
  }
  struct Finding: Sendable {
    let x, y, width, height: Double
    let rank: Int
    let score: Double
  }
  // Work on the green channel, where both red and black ink contrast with paper.
  static func spots(_ image: CGImage) -> [Spot] {
    let w = image.width
    let h = image.height
    let n = w * h
    var pixels = [UInt8](repeating: 0, count: n * 4)
    let ok = pixels.withUnsafeMutableBytes { ptr -> Bool in
      guard
        let ctx = CGContext(
          data: ptr.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
          space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            | CGBitmapInfo.byteOrder32Big.rawValue)
      else { return false }
      ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
      return true
    }
    guard ok else { return [] }
    var mask = [Bool](repeating: false, count: n)
    for i in 0..<n { mask[i] = pixels[i * 4 + 1] < 181 }
    var result = [Spot]()
    var q = [Int]()
    let offsets = [-1, 1, -w, w]
    for i in 0..<n where mask[i] {
      q.removeAll(keepingCapacity: true)
      q.append(i)
      mask[i] = false
      var l = w
      var r = 0
      var t = h
      var b = 0
      var head = 0
      var ink = 0
      var color = 0
      while head < q.count {
        let j = q[head]
        let x = j % w
        let y = j / w
        head += 1
        l = min(l, x)
        r = max(r, x)
        t = min(t, y)
        b = max(b, y)
        ink += Int(pixels[j * 4 + 1])
        color += Int(pixels[j * 4])
        for d in offsets {
          let k = j + d
          if k >= 0 && k < n && mask[k] && !(d == -1 && x == 0) && !(d == 1 && x == w - 1) {
            mask[k] = false
            q.append(k)
          }
        }
      }
      let dx = r - l + 1
      let dy = b - t + 1
      guard q.count >= 9, min(dx, dy) >= 3, max(dx, dy) <= min(w, h) / 10,
        max(dx, dy) * 10 < min(dx, dy) * 23, q.count * 3 >= dx * dy
      else { continue }
      let pad = max(2, min(dx, dy) / 3)
      guard l >= pad, t >= pad, r + pad < w, b + pad < h else { continue }
      var ring = 0
      var samples = 0
      for x in l - pad...r + pad {
        ring += Int(pixels[((t - pad) * w + x) * 4 + 1]) + Int(pixels[((b + pad) * w + x) * 4 + 1])
        samples += 2
      }
      for y in t...b {
        ring += Int(pixels[(y * w + l - pad) * 4 + 1]) + Int(pixels[(y * w + r + pad) * 4 + 1])
        samples += 2
      }
      guard ring / samples > 199, ring / samples - ink / head > 38 else { continue }
      result.append(
        Spot(
          x: Double(l + r) / 2, y: Double(t + b) / 2, size: sqrt(Double(dx * dy)),
          red: (color - ink) / head > 55))
    }
    return result
  }
  static func read(_ image: CGImage) -> [Finding] {
    let all = spots(image)
    guard all.count <= 800 else { return [] }
    var candidates = [Finding]()
    for a in all {
      let nearby = all.filter {
        abs($0.x - a.x) < 10 * a.size && abs($0.y - a.y) < 10 * a.size && $0.red == a.red
          && $0.size / a.size > 0.47 && $0.size / a.size < 1.9
      }
      guard nearby.count <= 80 else { continue }
      for b in nearby where b.x > a.x || (b.x == a.x && b.y > a.y) {
        let u = b.x - a.x
        let v = b.y - a.y
        let d = hypot(u, v)
        guard d / a.size > 3.5, d / a.size < 8.8, d / b.size > 3.4, d / b.size < 9.5 else {
          continue
        }
        // Compare the observed spots to a normalized grid in both orientations.
        for sign in [-1.0, 1.0] {
          for c in nearby {
            let dx = c.x - a.x
            let dy = c.y - a.y
            let across = (dy * u - dx * v) / d * sign
            let skew = (dx * u + dy * v) / d
            guard across / d > 0.225, across / d < 0.7, abs(skew) < across * 0.48 else { continue }
            let cx = a.x + (u + dx) / 2
            let cy = a.y + (v + dy) / 2
            var dense = Set<Int>()
            var denseError = 0.0
            var occupied = Set<Int>()
            var error = 0.0
            var extras = 0
            for p in nearby {
              let x = p.x - a.x
              let y = p.y - a.y
              let row = (y * u - x * v) / (dy * u - dx * v)
              let col = ((x * u + y * v) / d - row * skew) / d
              guard col > -0.17 && col < 1.17 && row > -0.48 && row < 1.48 else { continue }
              let i = Int((4 * col).rounded())
              let j = Int((2 * row).rounded())
              let k = Int((6 * col).rounded())
              let deviation = hypot((col - Double(k) / 6) * d, (row - Double(j) / 2) * across)
              if (0...6).contains(k) && (0...2).contains(j) && deviation < d * 0.078 {
                if dense.insert(j * 7 + k).inserted { denseError += deviation / d }
              }
              let dist = hypot((col - Double(i) / 4) * d, (row - Double(j) / 2) * across)
              if i >= 0 && i <= 4 && j >= 0 && j <= 2 && dist < d * 0.084 {
                if occupied.insert(j * 5 + i).inserted { error += dist / d }
              } else {
                extras += 1
              }
            }
            let outer: Set<Int> = [0, 2, 4, 6, 14, 16, 18, 20]
            if dense == outer.union([10]) || dense == outer.union([8, 12]) {
              candidates.append(
                Finding(
                  x: cx, y: cy, width: d * 2.25, height: across * 4, rank: dense.count,
                  score: Double(dense.count) - denseError * 4))
              continue
            }
            guard extras <= 1 else { continue }
            let corners: Set<Int> = [0, 4, 10, 14]
            guard corners.isSubset(of: occupied) else { continue }
            let others = occupied.subtracting(corners)
            let rank: Int
            switch others {
            case []: rank = 4
            case [7] where across / d < 0.58: rank = 5
            case [2, 12]: rank = 6
            case [2, 12, 6], [2, 12, 8]: rank = 7
            case [2, 12, 6, 8]: rank = 8
            default: continue
            }
            let quality =
              Double(rank) - error * 4 - Double(extras) * 1.2 - abs(across / d - 0.38) - abs(skew)
              / d
            candidates.append(
              Finding(x: cx, y: cy, width: d * 2.25, height: across * 4, rank: rank, score: quality)
            )
          }
        }
        // A three has a central pip, with reflected small indices beyond the middle column.
        let mx = (a.x + b.x) / 2
        let my = (a.y + b.y) / 2
        let centered = nearby.contains { hypot($0.x - mx, $0.y - my) < d * 0.07 }
        if centered {
          for p in nearby {
            let x = p.x - mx
            let y = p.y - my
            let side = abs(x * v - y * u) / d / d
            let end = abs(x * u + y * v) / d / d
            guard side > 0.34, side < 0.72, end > 0.18, end < 0.78,
              nearby.contains(where: { hypot($0.x - mx + x, $0.y - my + y) < d * 0.13 })
            else { continue }
            let inner = nearby.filter {
              abs(($0.x - mx) * v - ($0.y - my) * u) < d * d * 0.33
                && abs(($0.x - mx) * u + ($0.y - my) * v) < d * d * 0.62
            }
            if inner.count == 3 {
              candidates.append(
                Finding(x: mx, y: my, width: d * 2.3, height: d * 1.55, rank: 3, score: 2.8))
            }
          }
        }
      }
    }
    var found = [Finding]()
    for candidate in candidates.sorted(by: { $0.score > $1.score }) {
      if !found.contains(where: {
        hypot($0.x - candidate.x, $0.y - candidate.y) < max($0.width, candidate.width) * 0.49
      }) {
        found.append(candidate)
      }
    }
    return found.sorted(by: { $0.x < $1.x })
  }
}
