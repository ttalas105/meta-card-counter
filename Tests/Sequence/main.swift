import CoreGraphics
import Foundation
import ImageIO

let ranks = ["ace", "2", "3", "4", "5", "6", "7", "8", "9", "10", "jack", "queen", "king"]
let suits = ["clubs", "diamonds", "hearts", "spades"]
precondition(
  CommandLine.arguments.count == 4, "Provide paths to Webisso and hanhaechi and deckofcards folders"
)
var total = 0
var good = 0
var wrong = 0
var cleared = 0
for deck in 1...3 {
  for suit in suits {
    for (idx, name) in ranks.enumerated() {
      let rank = idx + 1
      let short = Int(name) == nil ? String(name.prefix(1)).uppercased() : name
      let file =
        deck == 3
        ? "static/img/\(short=="10" ? "0":short)\(suit.prefix(1).uppercased()).png"
        : deck == 1 ? "png/\(name)_of_\(suit).png" : "\(suit)_\(short).png"
      let url = URL(fileURLWithPath: CommandLine.arguments[deck]).appendingPathComponent(file)
      guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
        let img = CGImageSourceCreateImageAtIndex(src, 0, nil)
      else { fatalError(file) }
      var tracker = RankConsensus()
      for j in 0..<6 {
        let ctx = CGContext(
          data: nil, width: 480, height: 480, bitsPerComponent: 8, bytesPerRow: 1920,
          space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(red: 0.21, green: 0.20, blue: 0.27, alpha: 1)
        ctx.fill(CGRect(x: 0, y: 0, width: 480, height: 480))
        if j < 4 {
          ctx.translateBy(x: CGFloat(222 + j * 5), y: CGFloat(260 - j * 6))
          ctx.scaleBy(x: 1, y: 0.88)
          ctx.rotate(by: (Double(j) - 2.5) * 0.13)
          let h = CGFloat(131 + 5 * j)
          let w = h * CGFloat(img.width) / CGFloat(img.height)
          ctx.draw(img, in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
        }
        tracker.push(LiveReader.predict(ctx.makeImage()!))
        if j == 3 {
          total += 1
          if tracker.displayed == rank { good += 1 } else if tracker.displayed != nil { wrong += 1 }
        }
        if j == 5 && tracker.displayed == nil { cleared += 1 }
      }
    }
  }
}
print("Sequences", total, "correct", good, "wrong", wrong, "cleared", cleared)
