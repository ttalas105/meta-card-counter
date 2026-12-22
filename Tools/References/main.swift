import CoreGraphics
import Foundation
import ImageIO

let ranks = ["ace", "2", "3", "4", "5", "6", "7", "8", "9", "10", "jack", "queen", "king"]
let suits = ["clubs", "diamonds", "hearts", "spades"]
precondition(
  CommandLine.arguments.count == 4, "Provide paths to Webisso and hanhaechi deck folders")
var templates = [String]()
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
      let w = CGFloat(img.width) * 320 / CGFloat(img.height)
      context.draw(img, in: CGRect(x: 240 - w / 2, y: 80, width: w, height: 320))
      guard let vector = LiveReader.descriptor(context.makeImage()!) else { fatalError(file) }
      templates.append(Data(vector).base64EncodedString())
    }
  }
}
print("import Foundation\nenum CardReferences {\n static let features:[[Float]] = [")
for t in templates { print("    \"\(t)\",") }
print(" ].map {LiveReader.normalize(Array(Data(base64Encoded:$0)!))}\n}")
