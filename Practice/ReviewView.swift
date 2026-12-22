import ImageIO
import PhotosUI
import SwiftUI

struct ReviewView: View {
  let capture: UIImage?
  @State private var selection: PhotosPickerItem?
  @State private var photo: UIImage?
  @State private var detections: [TableReview.Finding] = []
  @State private var elapsed = 0
  @State private var busy = false
  @State private var failed = false
  @State private var edits: [Int: String] = [:]
  private let ranks = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "Skip"]
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 18) {
          if let photo {
            Image(uiImage: photo).resizable().scaledToFit()
              .overlay {
                GeometryReader { g in
                  ForEach(detections.indices, id: \.self) { i in
                    let p = detections[i]
                    Text("\(i+1)").font(.caption.bold()).foregroundStyle(.black)
                      .frame(width: 22, height: 22).background(.mint, in: Circle())
                      .position(
                        x: p.x * g.size.width / photo.size.width,
                        y: p.y * g.size.height / photo.size.height)
                  }
                }
              }.clipShape(RoundedRectangle(cornerRadius: 16))
              .frame(maxHeight: 365).frame(maxWidth: .infinity)
            HStack {
              Text("\(detections.count) possible cards").font(.title3.bold())
              Spacer()
              Text("\(elapsed) ms").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
            if detections.isEmpty {
              Text("No clear patterns. Try a brighter photo with the cards separated.")
            } else {
              Text("Tap a rank to correct it or skip a false match.").font(.subheadline)
              LazyVGrid(columns: [GridItem(.adaptive(minimum: 92))], spacing: 10) {
                ForEach(detections.indices, id: \.self) { i in
                  Menu {
                    ForEach(ranks, id: \.self) { value in
                      Button(value) { edits[i] = value }
                    }
                  } label: {
                    HStack {
                      Text("\(i+1)").font(.caption.bold()).foregroundStyle(.black).frame(
                        width: 21, height: 21
                      ).background(.mint, in: Circle())
                      Text(edits[i] ?? LiveReader.labels[detections[i].rank]).font(.headline)
                      Image(systemName: "chevron.down").font(.caption2)
                    }.frame(maxWidth: .infinity).padding(.vertical, 10)
                      .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10))
                  }
                }
              }
              let values = detections.indices.map { edits[$0] ?? String(detections[$0].rank) }
                .filter { $0 != "Skip" }
              let count = values.reduce(0) {
                $0
                  + (["2", "3", "4", "5", "6"].contains($1)
                    ? 1 : ["7", "8", "9"].contains($1) ? 0 : -1)
              }
              Text("Hi-Lo for listed cards  \(count.formatted(.number.sign(strategy:.always())))")
                .font(.headline)
            }
          } else if busy {
            ProgressView("Checking photo…")
          } else if failed {
            Text("Couldn’t open that photo. Choose another image.")
          } else {
            ContentUnavailableView(
              "Review a practice photo", systemImage: "photo.on.rectangle",
              description: Text("Choose a saved photo of face-up cards on a contrasting surface."))
          }
          Text(
            "All 13 ranks · check the markers for missed or misread cards. Corrections last until the next photo."
          ).font(.footnote).foregroundStyle(.secondary)
          if capture == nil {
            PhotosPicker(selection: $selection, matching: .images) {
              Label("Choose photo", systemImage: "photo").frame(maxWidth: .infinity).padding(
                .vertical, 6)
            }.buttonStyle(.borderedProminent).tint(.mint).foregroundStyle(.black).disabled(busy)
          }
        }.padding()
      }.navigationTitle("Photo review").navigationBarTitleDisplayMode(.inline)
        .toolbar { if capture != nil { Button("Done") { dismiss() } } }
    }
    .task(id: selection) {
      guard capture != nil || selection != nil else { return }
      busy = true
      failed = false
      photo = nil
      edits = [:]
      defer { busy = false }
      let data: Data?
      if let capture {
        data = capture.jpegData(compressionQuality: 0.98)
      } else {
        data = try? await selection?.loadTransferable(type: Data.self)
      }
      guard let data else {
        failed = true
        return
      }
      let result = await Task.detached(priority: .userInitiated) {
        () -> (CGImage, [TableReview.Finding], Int)? in
        guard let src = CGImageSourceCreateWithData(data as CFData, nil),
          let image = CGImageSourceCreateThumbnailAtIndex(
            src, 0,
            [
              kCGImageSourceCreateThumbnailFromImageAlways: true,
              kCGImageSourceCreateThumbnailWithTransform: true,
              kCGImageSourceThumbnailMaxPixelSize: 1440,
            ] as CFDictionary)
        else { return nil }
        let start = Date()
        let found = ReviewMatcher.photo(image)
        return (image, found, Int(-start.timeIntervalSinceNow * 1000))
      }.value
      guard let result else {
        failed = true
        return
      }
      photo = UIImage(cgImage: result.0)
      detections = result.1
      elapsed = result.2
    }
  }
}
