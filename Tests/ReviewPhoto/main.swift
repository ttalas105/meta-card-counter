import Foundation
import ImageIO

let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL, nil)!
let img = CGImageSourceCreateThumbnailAtIndex(
  src, 0,
  [
    kCGImageSourceCreateThumbnailFromImageAlways: true,
    kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 1440,
  ] as CFDictionary)!
print("Original", ReviewMatcher.photo(img).map { $0.rank })
let cards = [
  "clubs_A", "hearts_2", "diamonds_3", "clubs_4", "spades_5", "hearts_6", "clubs_7", "spades_8",
  "clubs_9", "clubs_10", "hearts_J", "spades_Q", "diamonds_K",
]
for group in [cards.prefix(7), cards.suffix(6)] {
  let ctx = CGContext(
    data: nil, width: 960, height: 780, bitsPerComponent: 8, bytesPerRow: 3840,
    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.setFillColor(red: 0.2, green: 0.3, blue: 0.25, alpha: 1)
  ctx.fill(CGRect(x: 0, y: 0, width: 960, height: 780))
  for (i, name) in group.enumerated() {
    let path = URL(fileURLWithPath: CommandLine.arguments[2]).appendingPathComponent(name + ".png")
    let photo = CGImageSourceCreateImageAtIndex(
      CGImageSourceCreateWithURL(path as CFURL, nil)!, 0, nil)!
    ctx.draw(
      photo, in: CGRect(x: 40 + 240 * (i % 4), y: 60 + 360 * (i / 4), width: 160, height: 224))
  }
  print("Sheet", ReviewMatcher.photo(ctx.makeImage()!).map { $0.rank }.sorted())
}
