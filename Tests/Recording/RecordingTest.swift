import AVFoundation
import CoreGraphics
import Foundation
import ImageIO

@main struct RecordingTest {
  static func main() async throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(
      UUID().uuidString + ".mov")
    defer { try? FileManager.default.removeItem(at: url) }
    let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
    let input = AVAssetWriterInput(
      mediaType: .video,
      outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 480, AVVideoHeightKey: 480,
      ])
    let settings: [String: Any] = [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
      kCVPixelBufferWidthKey as String: 480, kCVPixelBufferHeightKey as String: 480,
    ]
    let adapter = AVAssetWriterInputPixelBufferAdaptor(
      assetWriterInput: input, sourcePixelBufferAttributes: settings)
    writer.add(input)
    precondition(writer.startWriting())
    writer.startSession(atSourceTime: .zero)
    var i = 0
    for name in [
      "clubs_5", "clubs_5", "", "diamonds_5", "spades_Q", "hearts_8", "clubs_6", "hearts_A",
      "diamonds_2", "clubs_9", "hearts_J", "diamonds_K",
    ] {
      let path = URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent(
        name + ".png")
      let photo: CGImage? =
        name.isEmpty
        ? nil
        : CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(path as CFURL, nil)!, 0, nil)
      for _ in 0..<24 {
        while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(2)) }
        var pb: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, adapter.pixelBufferPool!, &pb)
        let buffer = pb!
        CVPixelBufferLockBaseAddress(buffer, [])
        let c = CGContext(
          data: CVPixelBufferGetBaseAddress(buffer), width: 480, height: 480, bitsPerComponent: 8,
          bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
            | CGBitmapInfo.byteOrder32Little.rawValue)!
        c.setFillColor(red: 0.1, green: 0.24, blue: 0.16, alpha: 1)
        c.fill(CGRect(x: 0, y: 0, width: 480, height: 480))
        if let photo { c.draw(photo, in: CGRect(x: 176, y: 150, width: 128, height: 180)) }
        CVPixelBufferUnlockBaseAddress(buffer, [])
        precondition(
          adapter.append(buffer, withPresentationTime: CMTime(value: Int64(i), timescale: 24)))
        i += 1
      }
    }
    input.markAsFinished()
    await writer.finishWriting()
    let result = try await FinishedDrill.analyze(url) { _ in }
    let ranks = result.cards.map { $0.rank }
    print(ranks, result.count)
    if ranks != [5, 5, 12, 8, 6, 1, 2, 9, 11, 13] || result.count != 0 { exit(1) }
  }
}
