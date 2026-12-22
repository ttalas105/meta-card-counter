import Foundation
import ImageIO

let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL, nil)!
for size in [1440, 1280, 1080, 960, 800] {
  let img = CGImageSourceCreateThumbnailAtIndex(
    src, 0,
    [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: size,
    ] as CFDictionary)!
  for i in 0..<4 {
    let w = i % 2 == 0 ? img.width : img.height
    let h = i % 2 == 0 ? img.height : img.width
    let c = CGContext(
      data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.translateBy(x: CGFloat(w) / 2, y: CGFloat(h) / 2)
    c.rotate(by: Double(i) * .pi / 2)
    c.draw(
      img, in: CGRect(x: -img.width / 2, y: -img.height / 2, width: img.width, height: img.height))
    let photo = c.makeImage()!
    let start = Date()
    let ranks = TableReview.read(photo).map { $0.rank }.sorted()
    print(size, i, Int(-start.timeIntervalSinceNow * 1000), ranks)
  }
}
