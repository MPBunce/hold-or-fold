import SwiftUI

enum GuidePage: Identifiable {
    case chart, rankings
    var id: Self { self }
}

struct HandRankingsView: View {
    let page: GuidePage

    @Environment(\.dismiss) private var dismiss
    @State private var seat: Seat
    @State private var raise: Double

    /// The chart opens on the spot you're in.
    init(page: GuidePage, seat: Seat, raise: Double) {
        self.page = page
        _seat = State(initialValue: seat)
        _raise = State(initialValue: raise)
    }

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
            Group {
                if page == .chart {
                    ScrollView { HandChartView(seat: $seat, raise: $raise).padding(.horizontal, 8) }
                } else {
                    rankings
                }
            }
            .navigationTitle(page == .chart ? "Hands to play" : "Best hands, in order")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Done") { dismiss() }
            }
        }
    }

    private var rankings: some View {
        List(Array(hands.enumerated()), id: \.element.name) { index, hand in
            VStack(alignment: .leading, spacing: 2) {
                Text("\(index + 1). \(hand.name)").font(.headline)
                Text(colored(hand.example)).font(.body.monospaced())
                Text(hand.meaning).font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}

/// All 169 starting hands, coloured by what to do with each.
/// Pairs run down the diagonal, suited hands sit above it, offsuit below.
struct HandChartView: View {
    @Binding var seat: Seat
    @Binding var raise: Double

    private let ranks = Array((2...14).reversed())

    var body: some View {
        VStack(spacing: 12) {
            Picker("Your seat", selection: $seat) {
                ForEach(Seat.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)

            Picker("Raise", selection: $raise) {
                ForEach([1.0, 2, 3, 4, 5, 10], id: \.self) { size in
                    Text(size == 1 ? "None" : "\(size.formatted())×").tag(size)
                }
            }
            .pickerStyle(.segmented)

            HStack(spacing: 16) {
                ForEach(legend, id: \.self) { move in
                    Label {
                        Text(move.rawValue)
                    } icon: {
                        RoundedRectangle(cornerRadius: 3).fill(color(move)).frame(width: 14, height: 14)
                    }
                }
            }
            .font(.subheadline)

            Grid(horizontalSpacing: 1, verticalSpacing: 1) {
                ForEach(ranks, id: \.self) { row in
                    GridRow {
                        ForEach(ranks, id: \.self) { column in cell(row, column) }
                    }
                }
            }

            HStack(spacing: 8) {
                keyCard("A♠", "K♠", "Suited", "s · same suit")
                keyCard("A♠", "K♥", "Offsuit", "o · different suits")
                keyCard("A♠", "A♥", "Pair", "no letter")
            }

        }
    }

    /// One entry of the key: an example hand and what its letter means.
    private func keyCard(_ first: String, _ second: String, _ title: String, _ detail: String) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 3) {
                ForEach([first, second], id: \.self) { card in
                    Text(card)
                        .font(.system(.callout, design: .rounded).bold())
                        .foregroundStyle(card.hasSuffix("♥") ? .red : .primary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 7)
                        .background(Color(.systemBackground), in: .rect(cornerRadius: 6))
                        .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                }
            }
            Text(title).font(.subheadline.bold())
            Text(detail)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }

    /// Nobody can check unless they're the big blind facing no raise.
    private var legend: [Move] {
        seat == .bigBlind && raise <= 1 ? [.raise, .check] : [.raise, .call, .fold]
    }

    private func cell(_ row: Int, _ column: Int) -> some View {
        let suited = column < row
        let move = preflopMove(row, column, suited: suited, seat: seat, raise: raise)
        let name = handKey(row, column, suited: suited)
        return Text(name)
            .font(.system(size: 10, weight: .semibold))
            .minimumScaleFactor(0.6)
            .lineLimit(1)
            .foregroundStyle(move == .fold || move == .check ? Color.primary : .white)
            .frame(maxWidth: .infinity, minHeight: 28)
            .background(color(move))
            .accessibilityLabel("\(name), \(move.rawValue)")
    }

    private func color(_ move: Move) -> Color {
        switch move {
        case .raise, .bet: .red
        case .call: .green
        case .check, .fold: Color(.systemGray5)
        }
    }
}
