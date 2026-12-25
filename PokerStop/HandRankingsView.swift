import SwiftUI

struct HandRankingsView: View {
    @Environment(\.dismiss) private var dismiss

    // Strongest first.
    private let hands: [(name: String, example: String, meaning: String)] = [
        ("Royal flush", "A♠ K♠ Q♠ J♠ 10♠", "Ace-high straight, all one suit"),
        ("Straight flush", "9♥ 8♥ 7♥ 6♥ 5♥", "Five in a row, all one suit"),
        ("Four of a kind", "Q♠ Q♥ Q♦ Q♣ 4♠", "Four of the same rank"),
        ("Full house", "J♠ J♥ J♦ 8♣ 8♠", "Three of a kind plus a pair"),
        ("Flush", "K♦ J♦ 8♦ 6♦ 2♦", "Five of one suit"),
        ("Straight", "10♠ 9♥ 8♣ 7♦ 6♠", "Five in a row, any suits"),
        ("Three of a kind", "7♠ 7♥ 7♦ K♣ 2♠", "Three of the same rank"),
        ("Two pair", "A♠ A♥ 9♦ 9♣ 5♠", "Two different pairs"),
        ("Pair", "10♠ 10♥ K♦ 7♣ 3♠", "Two of the same rank"),
        ("High card", "A♠ J♥ 8♦ 5♣ 2♠", "None of the above"),
    ]

    /// Hearts and diamonds in red, like real cards.
    private func colored(_ example: String) -> AttributedString {
        var out = AttributedString()
        for card in example.split(separator: " ") {
            var part = AttributedString(card + " ")
            if card.hasSuffix("♥") || card.hasSuffix("♦") { part.foregroundColor = .red }
            out += part
        }
        return out
    }

    var body: some View {
        NavigationStack {
            List(Array(hands.enumerated()), id: \.element.name) { index, hand in
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(index + 1). \(hand.name)").font(.headline)
                    Text(colored(hand.example)).font(.body.monospaced())
                    Text(hand.meaning).font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Best hands, in order")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Done") { dismiss() }
            }
        }
    }
}
