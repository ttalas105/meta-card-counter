import SwiftUI

struct PracticeView: View {
  @State private var drill = Drill()
  @State private var revealed = false
  var body: some View {
    ZStack {
      Color(red: 0.025, green: 0.14, blue: 0.125).ignoresSafeArea()
      VStack(spacing: 18) {
        HStack {
          Text("Hi-Lo practice").font(.title2.bold())
          Spacer()
          Button("Shuffle") {
            drill = Drill()
            revealed = false
          }
        }
        ProgressView(value: Double(drill.dealt), total: Double(drill.deck.count)).tint(.mint)
        Text("\(Drill.decks) decks · \(drill.dealt) of \(drill.deck.count) cards").monospacedDigit()
        Spacer()
        if let card = drill.card {
          VStack(spacing: 0) {
            Text(card.rank).font(.system(size: 78, weight: .bold, design: .serif))
            Text(card.suit).font(.system(size: 68))
          }
          .foregroundStyle(card.red ? Color.red : .black)
          .frame(width: 166, height: 224)
          .background(.white, in: RoundedRectangle(cornerRadius: 16))
          .accessibilityElement(children: .combine)
        } else {
          Image(systemName: "rectangle.stack").font(.system(size: 64))
          Text("Keep a running count as you deal.")
        }
        Spacer()
        Text("2–6   +1      7–9   0      10–A   −1").font(.callout.monospacedDigit())
        Button(
          revealed
            ? "Running count  \(drill.count.formatted(.number.sign(strategy: .always())))"
            : "Check my count"
        ) { revealed.toggle() }
        .disabled(drill.dealt == 0)
        Button {
          if drill.finished { drill = Drill() }
          drill.deal()
          revealed = false
        } label: {
          Text(drill.finished ? "Start new shoe" : "Deal card").bold().frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }.buttonStyle(.borderedProminent).tint(.mint).foregroundStyle(.black)
      }.padding(24).foregroundStyle(.white)
    }
  }
}
