import SwiftUI

/// Which card the picker is filling: 0-1 are yours, 2-6 the board.
private struct Slot: Identifiable { let id: Int }

struct ContentView: View {
    @State private var cards = [Card?](repeating: nil, count: 7)
    @State private var picking: Slot?
    @AppStorage("seat") private var seat = Seat.other
    @AppStorage("opponents") private var opponents = 3
    @State private var raise = 1.0
    @State private var bet = 0.0
    @State private var odds: Double?
    @State private var guide: GuidePage?

    private var hole: [Card] { cards[0..<2].compactMap { $0 } }
    private var board: [Card] { cards[2..<7].compactMap { $0 } }

    /// How many board cards are in play: 0, 3, 4 or 5.
    private var dealt: Int {
        if cards[6] != nil { 5 } else if cards[5] != nil { 4 } else if cards[2...4].contains(where: { $0 != nil }) { 3 } else { 0 }
    }
    private var ready: Bool { hole.count == 2 && board.count == dealt }
    private var street: String {
        switch dealt {
        case 0: "Before the flop"
        case 3: "Flop"
        case 4: "Turn"
        default: "River"
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    advice.overlay(alignment: .topTrailing) {
                        Button("Reset", systemImage: "arrow.counterclockwise") { resetHand() }
                            .labelStyle(.iconOnly)
                            .font(.title3.weight(.semibold))
                            .frame(width: 44, height: 44)
                            .buttonStyle(.borderless)
                    }
                }

                Section("Your cards") {
                    HStack { slot(0); slot(1) }
                }
                if dealt > 0 {
                    Section("Board") {
                        HStack { ForEach(2..<(2 + dealt), id: \.self) { slot($0) } }
                    }
                }

                if dealt == 0 { preflopInputs } else { postflopInputs }

                Section {
                    if dealt < 5 {
                        Button(dealt == 0 ? "Deal the flop" : dealt == 3 ? "Deal the turn" : "Deal the river") {
                            bet = 0
                            picking = Slot(id: dealt == 0 ? 2 : dealt + 2)
                        }
                        .disabled(!ready)
                    }
                    Button("Next hand") { nextHand() }
                }
            }
            .navigationTitle(street)
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.immediately)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Hands to play", systemImage: "square.grid.3x3.fill") { guide = .chart }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Best hands", systemImage: "list.number") { guide = .rankings }
                }
            }
            .sheet(item: $guide) { HandRankingsView(page: $0, seat: seat, raise: raise) }
            .sheet(item: $picking) { picker($0.id) }
            .task(id: "\(cards.hashValue) \(opponents)") { await updateOdds() }
        }
    }

    // MARK: Advice

    @ViewBuilder private var advice: some View {
        VStack(spacing: 6) {
            if !ready {
                Text(hole.count < 2 ? "Tap your cards" : "Finish the board")
                    .font(.title2.bold())
                    .foregroundStyle(.secondary)
            } else if dealt == 0 {
                headline(preflopMove(hole[0].rank, hole[1].rank, suited: hole[0].suit == hole[1].suit,
                                     seat: seat, raise: raise))
                Text(Chart.covering(seat: seat, raise: raise) == nil ? "Rule of thumb" : "From your chart")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if let odds { Text("Wins \(percent(odds)) against \(opponents)").foregroundStyle(.secondary) }
            } else if let odds {
                headline(adviseAfterFlop(equity: odds, opponents: opponents, pot: 1 + bet, toCall: bet))
                Text("\(handName(hole + board)) · wins \(percent(odds))")
                if bet > 0 {
                    Text("Price of calling: \(percent(bet / (1 + 2 * bet)))")
                        .foregroundStyle(.secondary)
                }
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, minHeight: 110)
    }

    private func headline(_ move: Move) -> some View {
        let color: Color = switch move {
        case .fold: .red
        case .check, .call: .orange
        case .bet, .raise: .green
        }
        return Text(move.rawValue)
            .font(.system(size: 52, weight: .heavy, design: .rounded))
            .foregroundStyle(color)
    }

    private func percent(_ x: Double) -> String { x.formatted(.percent.precision(.fractionLength(0))) }

    private func updateOdds() async {
        odds = nil
        guard ready else { return }
        let (hole, board, opponents) = (hole, board, opponents)
        let result = await Task.detached { equity(hole: hole, board: board, opponents: opponents) }.value
        if !Task.isCancelled { odds = result }
    }

    // MARK: Inputs

    private var opponentStepper: some View {
        Stepper("Opponents: \(opponents)", value: $opponents, in: 1...8)
    }

    @ViewBuilder private var preflopInputs: some View {
        Section("Your seat") {
            Picker("Seat", selection: $seat) {
                ForEach(Seat.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
        }
        Section("Raise to you (× big blind)") {
            Picker("Raise", selection: $raise) {
                ForEach([1.0, 2, 3, 4, 5, 10], id: \.self) { size in
                    Text(size == 1 ? "None" : "\(size.formatted())×").tag(size)
                }
            }
            .pickerStyle(.segmented)
        }
        Section { opponentStepper }
    }

    @ViewBuilder private var postflopInputs: some View {
        Section {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(Self.betSizes, id: \.size) { option in
                    Button { bet = option.size } label: {
                        Text(option.label)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(bet == option.size ? .white : .primary)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(bet == option.size ? Color.accentColor : Color(.tertiarySystemFill),
                                        in: .rect(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(bet == option.size ? .isSelected : [])
                }
            }
        } header: {
            Text("Their bet (compared with the pot)")
        } footer: {
            Text("Pick the closest size. Win odds assume random hands, so be more careful against big bets.")
        }
        Section { opponentStepper }
    }

    /// Bets as a share of the pot before the bet. 0 means it's checked to you.
    private static let betSizes: [(label: String, size: Double)] = [
        ("Checked", 0), ("⅓ pot", 1.0 / 3), ("½ pot", 0.5), ("¾ pot", 0.75), ("Full pot", 1), ("2× pot", 2)
    ]

    // MARK: Cards

    private func slot(_ index: Int) -> some View {
        Button { picking = Slot(id: index) } label: {
            Text(cards[index].map { $0.rankName + $0.suitSymbol } ?? "+")
                .font(.title2.bold())
                .foregroundStyle(cards[index]?.isRed == true ? .red : .primary)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }

    private func picker(_ index: Int) -> some View {
        VStack(spacing: 6) {
            Text(index < 2 ? "Your card \(index + 1)" : "Board card \(index - 1)")
                .font(.headline)
                .padding(.top)
            // Rows share the height, so all 52 fit on any screen without scrolling.
            VStack(spacing: 4) {
                ForEach((2...14).reversed(), id: \.self) { rank in
                    HStack(spacing: 6) {
                        ForEach(0..<4, id: \.self) { suit in
                            let card = Card(rank: rank, suit: suit)
                            Button { choose(card, at: index) } label: {
                                Text(card.rankName + card.suitSymbol)
                                    .font(.title3.bold())
                                    .foregroundStyle(card.isRed ? .red : .primary)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: 8))
                            }
                            .buttonStyle(.plain)
                            .disabled(cards.contains(card))
                            .opacity(cards.contains(card) ? 0.2 : 1)
                        }
                    }
                }
            }
            .padding([.horizontal, .bottom])
        }
    }

    /// Fills the slot, then moves on to the next empty one in the same group.
    private func choose(_ card: Card, at index: Int) {
        cards[index] = card
        let lastInGroup = index < 2 ? 1 : index <= 4 ? 4 : index
        picking = index < lastInGroup && cards[index + 1] == nil ? Slot(id: index + 1) : nil
    }

    /// Clears this hand. Your seat and opponent count stay as they are.
    private func resetHand() {
        cards = Array(repeating: nil, count: 7)
        raise = 1
        bet = 0
    }

    private func nextHand() {
        resetHand()
        // The blinds move on: big blind posts the small blind next, then neither.
        if seat == .bigBlind { seat = .smallBlind } else if seat == .smallBlind { seat = .other }
    }
}
