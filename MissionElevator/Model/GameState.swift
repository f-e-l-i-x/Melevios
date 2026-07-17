import Foundation

/// Everything that survives across scenes for one playthrough.
final class GameState {
    var playerName = "AGENT"
    var score = 0
    var lives = GameConfig.startLives
    var countdown = GameConfig.startCountdown
    var sectionIndex = 0
    var currentFloor = 1

    /// The 18 direction signs; nil = not found yet. Index = bomb code step.
    var hints: [Dir?] = Array(repeating: nil, count: 18)
    var hintsFound: Int { hints.compactMap { $0 }.count }

    var hasK1 = false
    var hasED = false
    var carryingMoney = false
    var dark = false
    var controlsSwapped = false

    var rng: SplitMix64
    var puzzle: BombPuzzle
    var sections: [Section]

    init(seed: UInt64 = UInt64(Date().timeIntervalSince1970 * 1000)) {
        var r = SplitMix64(seed: seed)
        let p = HotelGenerator.makePuzzle(rng: &r)
        sections = HotelGenerator.makeSections(puzzle: p, rng: &r)
        puzzle = p
        rng = r
        currentFloor = 1
    }

    var section: Section { sections[sectionIndex] }

    func addScore(_ n: Int) { score = max(0, score + n) }

    func recordHint(_ step: Int) {
        guard step >= 0 && step < 18 else { return }
        hints[step] = puzzle.steps[step]
    }

    /// Unfound hint steps that belong to the current section.
    func unfoundStepsInSection() -> [Int] {
        let s = sectionIndex
        return [s * 2, s * 2 + 1].filter { $0 < 18 && hints[$0] == nil }
    }

    /// Locate the item hiding a given step (for bribes / bar tips).
    func itemForStep(_ step: Int) -> Item? {
        for sec in sections {
            if let it = sec.items.first(where: { $0.hintStep == step }) { return it }
        }
        return nil
    }

    func enterNextSection() {
        sectionIndex = min(sectionIndex + 1, sections.count - 1)
        hasK1 = false
        hasED = false
        carryingMoney = false
        currentFloor = section.firstFloor
    }
}
