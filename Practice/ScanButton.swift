import SwiftUI

struct ScanButton: View {
  let frame: UIImage?
  @State private var busy = false
  @State private var enabled = true
  @State private var lastStart = 0.0
  @State private var lastRead = 0.0
  @State private var consensus = RankConsensus()
  @State private var milliseconds = 0
  @State private var generation = 0

  var body: some View {
    VStack(spacing: 5) {
      if enabled {
        if let rank = consensus.displayed {
          Text("Rank  " + LiveReader.labels[rank]).font(.title.bold())
          Text("Live practice · \(milliseconds) ms").font(.caption.monospacedDigit())
        } else {
          Text("Center one whole card").font(.headline)
          Text("Use a plain, dark background").font(.caption)
        }
      }
      Button(enabled ? "Pause live review" : "Start live review") {
        enabled.toggle()
        clear()
      }.font(.subheadline.bold()).foregroundStyle(.mint)
    }
    .foregroundStyle(.white).padding(12)
    .background(.black.opacity(0.78), in: RoundedRectangle(cornerRadius: 16))
    .onChange(of: frame) { _, newFrame in
      let now = ProcessInfo.processInfo.systemUptime
      guard enabled, !busy, now - lastStart >= 0.075, let image = newFrame?.cgImage else { return }
      lastStart = now
      busy = true
      let token = generation
      Task {
        let result = await Task.detached(priority: .userInitiated) { LiveReader.predict(image) }
          .value
        busy = false
        guard token == generation else { return }
        lastRead = ProcessInfo.processInfo.systemUptime
        milliseconds = Int((lastRead - now) * 1000)
        consensus.push(result)
      }
    }
    .task {
      while !Task.isCancelled {
        do { try await Task.sleep(for: .milliseconds(180)) } catch { return }
        if consensus.displayed != nil && ProcessInfo.processInfo.systemUptime - lastRead > 0.5 {
          clear()
        }
      }
    }
    .onDisappear { clear() }
  }

  private func clear() {
    generation += 1
    consensus = RankConsensus()
  }
}
