import Foundation
import ImageIO

let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL, nil)!
for size in [1440, 1280, 1080, 960, 720, 640] {
  let img = CGImageSourceCreateThumbnailAtIndex(
    src, 0,
    [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: size,
    ] as CFDictionary)!
  let preview = LiveReader.predict(img)
  let recording = FinishedDrill.reviewFrame(img)
  let photo = ReviewMatcher.photo(img).map { $0.rank }
  print(size, preview ?? 0, recording ?? 0, photo)
  if size == 1440 { precondition(preview == 3 && recording == 3 && photo == [3]) }
}
