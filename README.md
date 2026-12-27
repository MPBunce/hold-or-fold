# Hold or Fold

A Texas Hold'em study helper. Enter your cards and it suggests a move, from preflop to the river.

**[Try it in the browser](https://mpbunce.github.io/hold-or-fold/)**

<p>
  <img src="AppStore/1-preflop.png" width="240" alt="Preflop advice">
  <img src="AppStore/2-flop.png" width="240" alt="Advice on the flop">
  <img src="AppStore/3-hands.png" width="240" alt="Hand rankings">
</p>

## Features

- Preflop advice based on your seat and the raise you face
- Win odds on the flop, turn and river, compared with the pot odds
- A colour-coded chart of which starting hands to play, plus a hand rankings reference
- Reset and Next hand buttons
- No accounts, no data collected

## How it decides

**Preflop.** Some spots use a hand chart: the big blind against a small raise (up to 2.5×), and any seat against a raise above 2.5× and up to 5×. Everything else uses a rule of thumb based on the [Chen formula](https://en.wikipedia.org/wiki/Texas_hold_%27em_starting_hands#Chen_formula).

**After the flop.** It simulates 20,000 deals against random hands to estimate how often you win, then weighs that against the price of calling, with some margin because a bettor usually holds better than a random hand.

This is a study aid, not a solver. It doesn't play "game theory optimal" poker and doesn't model what your opponents are likely to hold.

## Run it

**iOS app** (iOS 17 or later): open `PokerStop.xcodeproj` in Xcode, choose an iPhone or simulator and press Run. To run on your own phone, set your team under Signing & Capabilities.

**Web version:** open `docs/index.html`. It's a single file with no build step, served by GitHub Pages.

## Layout

| Path | What's in it |
| --- | --- |
| `PokerStop/ContentView.swift` | Main screen |
| `PokerStop/Advice.swift` | Move logic |
| `PokerStop/Charts.swift` | Preflop hand charts |
| `PokerStop/Cards.swift` | Cards, hand values and win odds |
| `docs/` | Web version, support and privacy pages |

The app and the web page each have their own copy of the logic, so change both together.
