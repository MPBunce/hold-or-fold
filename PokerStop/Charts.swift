import Foundation

/// Hands to re-raise and to call; everything else folds.
/// "AKs" is suited, "AKo" offsuit, "AA" a pair.
struct Chart {
    let raise: Set<String>
    let call: Set<String>

    init(raise: String, call: String) {
        self.raise = Set(raise.split(separator: " ").map(String.init))
        self.call = Set(call.split(separator: " ").map(String.init))
    }

    func move(_ hand: String) -> Move {
        raise.contains(hand) ? .raise : call.contains(hand) ? .call : .fold
    }

    /// Big blind against a small open from the LJ seat.
    static let bigBlindSmallRaise = Chart(
        raise: "AA KK QQ AKs AQs A5s A4s 87s 76s 65s 54s AKo AQo KQo",
        call: "AJs ATs A9s A8s A7s A6s A3s A2s KQs KJs KTs K9s K8s K7s K6s K5s QJs QTs Q9s JTs J9s T9s T8s T7s 98s 97s 96s 86s 85s 75s 64s 53s 43s AJo JJ TT 99 88 77 66 55 44 33 22")

    // Facing a raise to 4x.
    static let notBlind4x = Chart(
        raise: "AA KK QQ AKs AKo",
        call: "AQs AJs ATs KQs KJs QJs JTs T9s AQo JJ TT 99 88 77 66")
    static let smallBlind4x = Chart(
        raise: "AA KK QQ JJ AKs AQs AKo",
        call: "AJs KQs TT 99 88 77")
    static let bigBlind4x = Chart(
        raise: "AA KK QQ AKs AKo",
        call: "AQs AJs ATs A9s A8s A7s A6s A5s A4s A3s A2s KQs KJs KTs K9s QJs QTs Q9s JTs J9s T9s T8s 98s 97s 87s 76s 65s 54s AQo AJo ATo KQo KJo JJ TT 99 88 77 66 55 44 33 22")

    /// The chart covering this spot, if there is one.
    static func covering(seat: Seat, raise: Double) -> Chart? {
        if raise <= 1 || raise > 5 { return nil }
        if raise <= 2.5 && seat == .bigBlind { return bigBlindSmallRaise }
        if raise <= 2.5 { return nil }
        return switch seat {
        case .smallBlind: smallBlind4x
        case .bigBlind: bigBlind4x
        case .other: notBlind4x
        }
    }
}

func handKey(_ a: Int, _ b: Int, suited: Bool) -> String {
    let names = [14: "A", 13: "K", 12: "Q", 11: "J", 10: "T"]
    let high = max(a, b), low = min(a, b)
    let text = (names[high] ?? String(high)) + (names[low] ?? String(low))
    return high == low ? text : text + (suited ? "s" : "o")
}

/// Uses your chart where one applies, otherwise the rule of thumb.
func preflopMove(_ a: Int, _ b: Int, suited: Bool, seat: Seat, raise: Double) -> Move {
    if let chart = Chart.covering(seat: seat, raise: raise) {
        return chart.move(handKey(a, b, suited: suited))
    }
    return advise(score: chenScore(a, b, suited: suited), seat: seat, raise: raise)
}
