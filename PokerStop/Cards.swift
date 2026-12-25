import Foundation

/// Ranks run 2...14 (14 is the ace), suits 0...3.
struct Card: Hashable, Sendable {
    let rank: Int
    let suit: Int

    static let deck = (0...3).flatMap { s in (2...14).map { Card(rank: $0, suit: s) } }

    var rankName: String {
        switch rank {
        case 14: "A"
        case 13: "K"
        case 12: "Q"
        case 11: "J"
        default: String(rank)
        }
    }
    var suitSymbol: String { ["♠", "♥", "♦", "♣"][suit] }
    var isRed: Bool { suit == 1 || suit == 2 }
}

let handNames = ["High card", "Pair", "Two pair", "Three of a kind", "Straight",
                 "Flush", "Full house", "Four of a kind", "Straight flush"]

/// Highest card of the best straight in a bit set of ranks, or nil.
private func straightHigh(_ mask: Int) -> Int? {
    let m = mask | ((mask >> 14) & 1) << 1   // the ace also plays low
    for high in stride(from: 14, through: 5, by: -1) where (m >> (high - 4)) & 0b11111 == 0b11111 {
        return high
    }
    return nil
}

/// Scores the best five-card hand in up to seven cards. Higher wins.
func handValue(_ cards: [Card]) -> Int {
    var counts = [Int](repeating: 0, count: 15)
    var suitMasks = [0, 0, 0, 0]
    var mask = 0
    for c in cards {
        counts[c.rank] += 1
        suitMasks[c.suit] |= 1 << c.rank
        mask |= 1 << c.rank
    }

    func pack(_ category: Int, _ ranks: [Int]) -> Int {
        var v = category
        for i in 0..<5 { v = v << 4 | (i < ranks.count ? ranks[i] : 0) }
        return v
    }
    func top(_ bits: Int, _ n: Int) -> [Int] {
        var out: [Int] = []
        for r in stride(from: 14, through: 2, by: -1) where bits & (1 << r) != 0 && out.count < n {
            out.append(r)
        }
        return out
    }

    let flush = suitMasks.first { $0.nonzeroBitCount >= 5 }
    if let flush, let high = straightHigh(flush) { return pack(8, [high]) }

    var quads: [Int] = [], trips: [Int] = [], pairs: [Int] = []
    for r in stride(from: 14, through: 2, by: -1) {
        switch counts[r] {
        case 4: quads.append(r)
        case 3: trips.append(r)
        case 2: pairs.append(r)
        default: break
        }
    }

    if let q = quads.first { return pack(7, [q] + top(mask & ~(1 << q), 1)) }
    if let t = trips.first, let p = (Array(trips.dropFirst()) + pairs).max() { return pack(6, [t, p]) }
    if let flush { return pack(5, top(flush, 5)) }
    if let high = straightHigh(mask) { return pack(4, [high]) }
    if let t = trips.first { return pack(3, [t] + top(mask & ~(1 << t), 2)) }
    if pairs.count >= 2 {
        let a = pairs[0], b = pairs[1]
        return pack(2, [a, b] + top(mask & ~(1 << a) & ~(1 << b), 1))
    }
    if let p = pairs.first { return pack(1, [p] + top(mask & ~(1 << p), 3)) }
    return pack(0, top(mask, 5))
}

func handName(_ cards: [Card]) -> String { handNames[handValue(cards) >> 20] }

/// Share of the pot you win on average against random hands, by dealing it out many times.
func equity(hole: [Card], board: [Card], opponents: Int, trials: Int = 20_000) -> Double {
    var deck = Card.deck.filter { !hole.contains($0) && !board.contains($0) }
    var rng = SystemRandomNumberGenerator()
    var won = 0.0
    let needed = 5 - board.count + opponents * 2
    for _ in 0..<trials {
        for i in 0..<needed { deck.swapAt(i, Int.random(in: i..<deck.count, using: &rng)) }
        var next = 5 - board.count
        let full = board + deck[0..<next]
        let mine = handValue(hole + full)
        var tied = 1, lost = false
        for _ in 0..<opponents {
            let theirs = handValue([deck[next], deck[next + 1]] + full)
            next += 2
            if theirs > mine { lost = true; break }
            if theirs == mine { tied += 1 }
        }
        if !lost { won += 1 / Double(tied) }
    }
    return won / Double(trials)
}
