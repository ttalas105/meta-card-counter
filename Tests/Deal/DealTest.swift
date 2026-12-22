import Foundation

@main struct DealTest {
  static func main() async throws {
    guard CommandLine.arguments.count == 3 else {
      print("Usage: deal-test path/to/clip.mov A,2,3,4,5,6,7,8,9,10,J,Q,K")
      exit(2)
    }
    let url = URL(fileURLWithPath: CommandLine.arguments[1])
    let expected = CommandLine.arguments[2].uppercased().split(separator: ",").map(String.init)
    let result = try await FinishedDrill.analyze(url) { _ in }
    let actual = result.cards.map { LiveReader.labels[$0.rank] }
    print("Detected", actual.joined(separator: ","), "Hi-Lo", result.count)
    guard actual == expected else { exit(1) }
  }
}
