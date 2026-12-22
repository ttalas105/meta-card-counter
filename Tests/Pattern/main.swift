import CoreGraphics
import Foundation

for rank in 4...10 {
  let canvas = CGContext(
    data: nil, width: 360, height: 400, bitsPerComponent: 8, bytesPerRow: 1440,
    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  canvas.setFillColor(gray: 1, alpha: 1)
  canvas.fill(CGRect(x: 0, y: 0, width: 360, height: 400))
  canvas.setFillColor(gray: 0, alpha: 1)
  func spot(_ x: Int, _ y: Int) {
    canvas.fillEllipse(in: CGRect(x: x - 9, y: y - 9, width: 18, height: 18))
  }
  for x in [158, 202] {
    for y in (rank >= 9 ? [140, 180, 220, 260] : rank >= 6 ? [140, 200, 260] : [140, 260]) {
      spot(x, y)
    }
  }
  if rank == 5 || rank == 9 { spot(180, 200) }
  if rank == 7 || rank == 8 { spot(180, 170) }
  if rank == 8 { spot(180, 230) }
  if rank == 10 {
    spot(180, 160)
    spot(180, 240)
  }
  let result = TableReview.read(canvas.makeImage()!).map { $0.rank }
  print(rank, result)
  precondition(result == [rank])
}
