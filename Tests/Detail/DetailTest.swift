import AVFoundation
import CoreGraphics
import Foundation
import ImageIO

@main struct RecordingTest {
  static func main() async throws {
    for offset in [0, 183] {
      for tilt in [false, true] {
        for height in [180, 120, 88] {
          if offset != 0 && (!tilt || height == 88) { continue }
          let url = FileManager.default.temporaryDirectory.appendingPathComponent(
            UUID().uuidString + ".mov")
          defer { try? FileManager.default.removeItem(at: url) }
          let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
          let input = AVAssetWriterInput(
            mediaType: .video,
            outputSettings: [
              AVVideoCodecKey: AVVideoCodecType.hevc,
              AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 450000],
              AVVideoWidthKey: 960, AVVideoHeightKey: 960,
            ])
          let settings: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: 960, kCVPixelBufferHeightKey as String: 960,
          ]
          let adapter = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: input, sourcePixelBufferAttributes: settings)
          writer.add(input)
          precondition(writer.startWriting())
          writer.startSession(atSourceTime: .zero)
          var i = 0
          var labels = [Int]()
          for suit in ["clubs", "hearts", "diamonds", "spades"] {
            for name in [
              "ace", "2", "3", "4", "5", "6", "7", "8", "9", "10", "jack", "queen", "king",
            ] {
              labels.append(
                ["-", "ace", "2", "3", "4", "5", "6", "7", "8", "9", "10", "jack", "queen", "king"]
                  .firstIndex(of: name)!)
              let path = URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent(
                name + "_of_" + suit + ".png")
              let photo: CGImage? =
                name.isEmpty
                ? nil
                : CGImageSourceCreateImageAtIndex(
                  CGImageSourceCreateWithURL(path as CFURL, nil)!, 0, nil)
              for j in 0..<16 {
                while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(2)) }
                var pb: CVPixelBuffer?
                CVPixelBufferPoolCreatePixelBuffer(nil, adapter.pixelBufferPool!, &pb)
                let buffer = pb!
                CVPixelBufferLockBaseAddress(buffer, [])
                let c = CGContext(
                  data: CVPixelBufferGetBaseAddress(buffer), width: 960, height: 960,
                  bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
                  space: CGColorSpaceCreateDeviceRGB(),
                  bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
                    | CGBitmapInfo.byteOrder32Little.rawValue)!
                c.setFillColor(red: 0.1, green: 0.24, blue: 0.16, alpha: 1)
                c.fill(CGRect(x: 0, y: 0, width: 960, height: 960))
                if let photo {
                  c.translateBy(x: CGFloat(472 + j + offset), y: CGFloat(484 - j / 2))
                  if tilt {
                    c.scaleBy(x: 1, y: 0.8)
                    c.rotate(by: 0.4)
                  }
                  c.rotate(by: Double(j - 7) * 0.022)
                  let h = CGFloat(height)
                  c.draw(photo, in: CGRect(x: -h * 0.35, y: -h / 2, width: h * 0.7, height: h))
                }
                CVPixelBufferUnlockBaseAddress(buffer, [])
                precondition(
                  adapter.append(
                    buffer, withPresentationTime: CMTime(value: Int64(i), timescale: 24)))
                i += 1
              }
            }
          }
          input.markAsFinished()
          await writer.finishWriting()
          do {
            let result = try await FinishedDrill.analyze(url) { _ in }
            let ranks = result.cards.map { $0.rank }
            var d = Array(0...ranks.count)
            for (i, a) in labels.enumerated() {
              var row = [i + 1]
              for (j, b) in ranks.enumerated() {
                row.append(min(d[j] + (a == b ? 0 : 1), row[j] + 1, d[j + 1] + 1))
              }
              d = row
            }
            precondition(d.last! <= 1, "Unexpected sequence errors")
            print(
              offset, height, tilt ? "tilted" : "flat", "review", ranks.count, "sequence edits",
              d.last!, "net", result.count)
          }
        }
      }
    }
  }
}
