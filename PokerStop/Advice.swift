import Foundation

enum Seat: String, CaseIterable, Identifiable {
    case smallBlind = "Small blind"
    case bigBlind = "Big blind"
    case other = "Neither"
    var id: Self { self }
}

enum Move: String {
    case fold = "Fold", check = "Check", call = "Call", raise = "Raise", bet = "Bet"
}

/// Ranks run 2...14, where 14 is the ace.
/// Chen formula: a standard quick score for two starting cards.
func chenScore(_ a: Int, _ b: Int, suited: Bool) -> Int {
    let high = max(a, b), low = min(a, b)
    var score: Double = switch high {
    case 14: 10
    case 13: 8
    case 12: 7
    case 11: 6
    default: Double(high) / 2
    }
    if high == low { return Int(max(score * 2, 5).rounded(.up)) }
    if suited { score += 2 }
    let gap = high - low - 1
    score -= [0, 1, 2, 4, 5][min(gap, 4)]
    if gap <= 1 && high < 12 { score += 1 }
    return Int(score.rounded(.up))
}

/// `raise` is the bet you're facing in big blinds. 1 means nobody has raised.
func advise(score: Int, seat: Seat, raise: Double) -> Move {
    if raise <= 1 {
        switch seat {
        case .bigBlind: return score >= 9 ? .raise : .check
        case .smallBlind: return score >= 8 ? .raise : score >= 5 ? .call : .fold
        case .other: return score >= 8 ? .raise : score >= 7 ? .call : .fold
        }
    }

    // The bigger the raise, the better the hand you need.
    var (callAt, raiseAt): (Int, Int) = switch raise {
    case ...2.5: (7, 10)
    case ...4: (8, 10)
    case ...10: (10, 12)
    default: (12, 14)
    }
    // The big blind already has a full blind in, so can call a bit wider.
    if seat == .bigBlind && raise <= 4 { callAt -= 1 }

    return score >= raiseAt ? .raise : score >= callAt ? .call : .fold
}

/// Flop, turn and river. `pot` includes any bet you're facing.
func adviseAfterFlop(equity: Double, opponents: Int, pot: Double, toCall: Double) -> Move {
    // How often you must win to be "ahead": well above an even share of the pot.
    let strong = min(0.65, 1.5 / Double(opponents + 1))
    if toCall <= 0 { return equity >= strong ? .bet : .check }

    // Someone who bets usually has better than a random hand, so ask for a cushion.
    let needed = toCall / (pot + toCall)
    if equity >= strong + 0.15 { return .raise }
    return equity >= needed + 0.08 ? .call : .fold
}
