import CoreGraphics
import Foundation
import ImageIO

let ranks = ["ace", "2", "3", "4", "5", "6", "7", "8", "9", "10", "jack", "queen", "king"]
let suits = ["clubs", "diamonds", "hearts", "spades"]
precondition(
  CommandLine.arguments.count == 4, "Provide paths to Webisso and hanhaechi and deckofcards folders"
)
print("deck,suit,rank,height_px,view,predictions,outcome,analysis_ms")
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
      for height in [184, 125, 94, 72, 56] {
        for angle in [-17, 26] {
          let context = CGContext(
            data: nil, width: 480, height: 480, bitsPerComponent: 8, bytesPerRow: 1920,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
          context.setFillColor(red: 0.06, green: 0.29, blue: 0.19, alpha: 1)
          context.fill(CGRect(x: 0, y: 0, width: 480, height: 480))
          context.interpolationQuality = .high
          context.translateBy(x: 240, y: 240)
          if angle != 0 {
            context.scaleBy(x: 1, y: angle < 0 ? 0.94 : 0.81)
            context.rotate(by: Double(angle) * .pi / 180)
          }
          let h = CGFloat(height)
          let w = h * CGFloat(img.width) / CGFloat(img.height)
          context.draw(img, in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
          let photo = context.makeImage()!
          let start = ProcessInfo.processInfo.systemUptime
          let guesses = [ReviewMatcher.recordedRank(photo)].compactMap { $0 }
          let ms = (ProcessInfo.processInfo.systemUptime - start) * 1000
          let result =
            (1...13).contains(rank)
            ? (guesses == [rank] ? "correct" : guesses.isEmpty ? "miss" : "wrong")
            : (guesses.isEmpty ? "abstained" : "false_match")
          let prediction = guesses.map(String.init).joined(separator: "|")
          print(
            "\(deck),\(suit),\(rank),\(height),\(angle < 0 ? "left":"right"),\(prediction),\(result),\(String(format:"%.3f",ms))"
          )
        }
      }
    }
  }
}
