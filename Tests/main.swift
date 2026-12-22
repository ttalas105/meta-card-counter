for _ in 0..<100 {
  var drill = Drill()
  precondition(drill.card == nil && drill.count == 0 && drill.deck.count == 156)
  var ids = Set<Int>()
  var faces = [String: Int]()
  var total = 0
  for position in 1...156 {
    drill.deal()
    let c = drill.card!
    precondition(ids.insert(c.id).inserted)
    faces[c.rank + c.suit, default: 0] += 1
    precondition(c.red == ["♥", "♦"].contains(c.suit))
    total +=
      ["A", "10", "J", "Q", "K"].contains(c.rank) ? -1 : ["7", "8", "9"].contains(c.rank) ? 0 : 1
    precondition(total == drill.count && drill.finished == (position == 156))
  }
  precondition(faces.count == 52 && faces.values.allSatisfy { $0 == 3 })
  drill.deal()
  precondition(drill.finished && drill.dealt == 156 && drill.count == 0)
}
print("100 three-deck shoes passed")
