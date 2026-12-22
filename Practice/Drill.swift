struct Card: Identifiable {
  static let cardsPerDeck = 52
  let id: Int
  private var face: Int { id % Self.cardsPerDeck }
  var rank: String { ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"][id % 13] }
  var suit: String { ["♠", "♥", "♦", "♣"][face / 13] }
  var red: Bool { (13..<39).contains(face) }
  var value: Int {
    switch id % 13 {
    case 1...5: 1
    case 6...8: 0
    default: -1
    }
  }
}

struct Drill {
  static let decks = 3
  let deck = (0..<(Card.cardsPerDeck * Drill.decks)).map(Card.init).shuffled()
  private(set) var dealt = 0
  private(set) var count = 0
  var card: Card? { dealt == 0 ? nil : deck[dealt - 1] }
  var finished: Bool { dealt == deck.count }
  mutating func deal() {
    guard !finished else { return }
    count += deck[dealt].value
    dealt += 1
  }
}
