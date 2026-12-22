import CoreGraphics
import Foundation
import ImageIO

let ranks = ["ace", "2", "3", "4", "5", "6", "7", "8", "9", "10", "jack", "queen", "king"]
let suits = ["clubs", "diamonds", "hearts", "spades"]
precondition(
  CommandLine.arguments.count == 4, "Provide paths to Webisso and hanhaechi deck folders")
var bank = Data()
for (h, angle) in [(68.0, 15.0), (90, -29), (112, 8), (145, 37), (215, -11), (64, -7)] {
  for deck in 1...3 {
    for suit in suits {
      for name in ranks {
        let short = Int(name) == nil ? String(name.prefix(1)).uppercased() : name
        let file =
          deck == 3
          ? "static/img/\(short=="10" ? "0":short)\(suit.prefix(1).uppercased()).png"
          : deck == 1 ? "png/\(name)_of_\(suit).png" : "\(suit)_\(short).png"
        let url = URL(fileURLWithPath: CommandLine.arguments[deck]).appendingPathComponent(file)
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
          let img = CGImageSourceCreateImageAtIndex(src, 0, nil)
        else { fatalError(file) }
        let context = CGContext(
          data: nil, width: 480, height: 480, bitsPerComponent: 8, bytesPerRow: 1920,
          space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.interpolationQuality = .high
        context.translateBy(x: 240, y: 240)
        context.scaleBy(x: 1, y: 0.88)
        context.rotate(by: angle * .pi / 180)
        let w = Double(img.width) * h / Double(img.height)
        context.draw(img, in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
        let bytes = LiveReader.descriptor(context.makeImage()!) ?? [UInt8](repeating: 0, count: 468)
        bank.append(contentsOf: bytes)
      }
    }
  }
}
print(
  "import Foundation\nenum ReviewFeatures {\nstatic let encoded = \"" + bank.base64EncodedString()
    + "\"\n}")
