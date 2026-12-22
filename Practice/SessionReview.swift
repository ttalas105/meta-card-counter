import AVKit
import SwiftUI

struct SessionReview: View {
  let url: URL
  @State private var result = FinishedDrill()
  @State private var progress = 0.0
  @State private var finished = false
  @State private var failed = false
  @State private var player: AVPlayer?
  @State private var retried = 0
  @State private var showingShare = false
  let close: () -> Void

  var body: some View {
    NavigationStack {
      VStack(spacing: 12) {
        if let player {
          VideoPlayer(player: player).frame(height: 180).clipShape(
            RoundedRectangle(cornerRadius: 12))
        }
        if failed {
          Text("Couldn’t read this clip. Save it before closing to keep a copy.")
          Button("Retry") {
            failed = false
            progress = 0
            retried += 1
          }
        } else if !finished {
          ProgressView("Reviewing recording at full detail…", value: progress).tint(.mint)
        } else {
          HStack {
            VStack(alignment: .leading) {
              Text("Final Hi-Lo").font(.caption.bold())
              Text(
                result.cards.isEmpty
                  ? "—" : result.count.formatted(.number.sign(strategy: .always()))
              )
              .font(.largeTitle.bold().monospacedDigit())
            }
            Spacer()
            Text("\(result.cards.count) cards").font(.headline)
          }
          Text(
            result.cards.isEmpty
              ? "No stable ranks found. Add missed cards below."
              : "Tap a time to replay, a rank to correct, or swipe to remove."
          )
          .font(.footnote).foregroundStyle(.secondary).frame(
            maxWidth: .infinity, alignment: .leading)
          List {
            ForEach($result.cards) { $card in
              HStack {
                if let t = card.seconds {
                  Button(String(format: "%02d:%02d", Int(t) / 60, Int(t) % 60)) {
                    player?.seek(
                      to: CMTime(seconds: t, preferredTimescale: 600), toleranceBefore: .zero,
                      toleranceAfter: .zero)
                    player?.pause()
                  }.buttonStyle(.borderless).monospacedDigit()
                } else {
                  Text("Added").foregroundStyle(.secondary)
                }
                Spacer()
                Picker("Rank", selection: $card.rank) {
                  ForEach(1...13, id: \.self) { r in Text(LiveReader.labels[r]).tag(r) }
                }.labelsHidden().pickerStyle(.menu)
                Text(card.points.formatted(.number.sign(strategy: .always()))).monospacedDigit()
                  .frame(width: 36)
              }
            }.onDelete { result.cards.remove(atOffsets: $0) }
          }.listStyle(.plain)
          Menu("Add missed card") {
            ForEach(1...13, id: \.self) { r in
              Button(LiveReader.labels[r]) {
                result.cards.append(PracticeEntry(seconds: nil, rank: r))
              }
            }
          }.buttonStyle(.bordered)
        }
        Spacer(minLength: 0)
        Text("Closing discards the clip and edits. Share to save the video.").font(.caption)
          .foregroundStyle(.secondary)
      }
      .padding(.horizontal)
      .navigationTitle("Session review").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Close") {
            player?.pause()
            close()
          }
        }
        ToolbarItem(placement: .primaryAction) {
          Button("Share") {
            player?.pause()
            showingShare = true
          }
        }
      }
      .sheet(isPresented: $showingShare) { ShareSheet(activityItems: [url]) }
    }
    .task(id: retried) {
      player = AVPlayer(url: url)
      do {
        let drill = try await FinishedDrill.analyze(url) { value in
          await MainActor.run { progress = value }
        }
        try Task.checkCancellation()
        result = drill
        finished = true
      } catch { if !Task.isCancelled { failed = true } }
    }
    .onDisappear { player?.pause() }
  }
}
