import SpriteKit

/// Base class for the little in-game mini-game overlays (bar, dice).
class ModalNode: SKNode {
    var finished = false
    weak var game: GameScene?

    let panel = SKNode()

    init(game: GameScene) {
        self.game = game
        super.init()
        zPosition = 800
        let bg = Pix.rect(300, 130, "0", alpha: 0.92)
        bg.position = .zero
        panel.addChild(bg)
        let frame = Pix.rect(300, 4, "3")
        frame.position = CGPoint(x: 0, y: 63)
        panel.addChild(frame)
        let frame2 = Pix.rect(300, 4, "3")
        frame2.position = CGPoint(x: 0, y: -63)
        panel.addChild(frame2)
        addChild(panel)
        position = CGPoint(x: 0, y: 20)
    }
    required init?(coder: NSCoder) { fatalError() }

    func handle(input: InputState, prev: InputState) {}

    var dynamicNodes: [SKNode] = []
    func clearDynamic() {
        for n in dynamicNodes { n.removeFromParent() }
        dynamicNodes.removeAll()
    }
    func label(_ s: String, color: Character = "1", scale: CGFloat = 1,
               x: CGFloat, y: CGFloat) {
        let n = Pix.centeredText(s, color: color, scale: scale, x: x, y: y)
        panel.addChild(n)
        dynamicNodes.append(n)
    }
}

// MARK: - Bar: milk, beer or whisky

final class DrinkModal: ModalNode {
    private var sel = 0
    private let options = ["MILK", "BEER", "WHISKY"]
    private var done = false
    private var closeT = 0.0

    override init(game: GameScene) {
        super.init(game: game)
        redraw()
    }
    required init?(coder: NSCoder) { fatalError() }

    private func redraw() {
        clearDynamic()
        label("THE BARKEEPER ASKS:", color: "7", y: 40, x: 0)
        label("'WHAT WILL IT BE?'", color: "7", y: 26, x: 0)
        for (i, o) in options.enumerated() {
            let x = CGFloat(i - 1) * 90
            label(i == sel ? "▶\(o)◀" : o, color: i == sel ? "1" : "C", x: x, y: -6)
        }
        label("FIRE TO CHOOSE", color: "B", x: 0, y: -44)
    }

    override func handle(input: InputState, prev: InputState) {
        if done {
            closeT -= 1.0 / 60
            if closeT <= 0 || (input.fire && !prev.fire) { finished = true }
            return
        }
        if input.left && !prev.left { sel = (sel + options.count - 1) % options.count; Sound.shared.play(.tap); redraw() }
        if input.right && !prev.right { sel = (sel + 1) % options.count; Sound.shared.play(.tap); redraw() }
        if input.fire && !prev.fire {
            Sound.shared.play(.drink)
            done = true
            closeT = 3.2
            clearDynamic()
            guard let g = game else { finished = true; return }
            if sel == 0 {
                label("'A MILK. GOOD CHOICE,", color: "1", x: 0, y: 14)
                label("AGENT. STAY SHARP!'", color: "1", x: 0, y: 0)
            } else {
                // Alcohol: he names the floors of hidden signs...
                let unfound = g.state.unfoundStepsInSection()
                let floors = unfound.compactMap { g.state.itemForStep($0)?.floor }
                if floors.isEmpty {
                    label("'HICKS... YOU FOUND ALL", color: "1", x: 0, y: 20)
                    label("SIGNS HERE ALREADY!'", color: "1", x: 0, y: 6)
                } else {
                    let list = floors.map(String.init).joined(separator: " AND ")
                    label("'PSST... SIGNS HIDE ON", color: "1", x: 0, y: 20)
                    label("FLOOR \(list)!'", color: "1", x: 0, y: 6)
                }
                // ...but alcohol on duty swaps your controls.
                g.state.controlsSwapped = true
                g.drunkT = 25
                label("YOUR HEAD SPINS -", color: "2", x: 0, y: -20)
                label("CONTROLS ARE SWAPPED!", color: "2", x: 0, y: -34)
            }
        }
    }
}

// MARK: - Table: the dice game

final class DiceModal: ModalNode {
    private enum Phase { case bet, pick, roll, result }
    private var phase = Phase.bet
    private var bet = 100
    private var pick = 1
    private var die = 1
    private var rollT = 0.0
    private var resultT = 0.0

    override init(game: GameScene) {
        super.init(game: game)
        bet = min(100, max(0, game.state.score))
        redraw()
    }
    required init?(coder: NSCoder) { fatalError() }

    private func maxBet() -> Int { min(500, game?.state.score ?? 0) }

    private func redraw() {
        clearDynamic()
        switch phase {
        case .bet:
            label("DICE GAME - YOUR STAKE:", color: "7", x: 0, y: 36)
            label("↑↓  \(bet) POINTS", color: "1", scale: 2, x: 0, y: 0)
            label("FIRE TO CONFIRM", color: "B", x: 0, y: -44)
        case .pick:
            label("PICK YOUR NUMBER:", color: "7", x: 0, y: 36)
            label("←→  \(pick)", color: "1", scale: 2, x: 0, y: 0)
            label("FIRE TO CONFIRM", color: "B", x: 0, y: -44)
        case .roll:
            label("THE DIE IS ROLLING...", color: "7", x: 0, y: 36)
            label("\(die)", color: "1", scale: 3, x: 0, y: -6)
            label("FIRE TO STOP", color: "B", x: 0, y: -44)
        case .result:
            let won = die == pick
            label("\(die)", color: "1", scale: 3, x: 0, y: 6)
            label(won ? "YOU WIN \(bet) POINTS!" : "THE HOUSE WINS. -\(bet)",
                  color: won ? "5" : "2", x: 0, y: -34)
        }
    }

    override func handle(input: InputState, prev: InputState) {
        switch phase {
        case .bet:
            if input.up && !prev.up { bet = min(maxBet(), bet + 50); Sound.shared.play(.tap); redraw() }
            if input.down && !prev.down { bet = max(0, bet - 50); Sound.shared.play(.tap); redraw() }
            if input.fire && !prev.fire {
                if bet == 0 { finished = true; return }
                phase = .pick; Sound.shared.play(.tap); redraw()
            }
        case .pick:
            if input.left && !prev.left { pick = pick == 1 ? 6 : pick - 1; Sound.shared.play(.tap); redraw() }
            if input.right && !prev.right { pick = pick == 6 ? 1 : pick + 1; Sound.shared.play(.tap); redraw() }
            if input.fire && !prev.fire { phase = .roll; redraw() }
        case .roll:
            rollT -= 1.0 / 60
            if rollT <= 0 {
                rollT = 0.09
                die = Int.random(in: 1...6)
                Sound.shared.play(.dice)
                redraw()
            }
            if input.fire && !prev.fire {
                phase = .result
                resultT = 2.0
                if let g = game {
                    if die == pick {
                        g.state.addScore(bet)
                        Sound.shared.play(.money)
                    } else {
                        g.state.addScore(-bet)
                        Sound.shared.play(.close)
                    }
                }
                redraw()
            }
        case .result:
            resultT -= 1.0 / 60
            if resultT <= 0 || (input.fire && !prev.fire) { finished = true }
        }
    }
}

extension GameScene {
    func openDrinkChoice() {
        let m = DrinkModal(game: self)
        camNode.addChild(m)
        modal = m
    }
    func openDiceGame() {
        let m = DiceModal(game: self)
        camNode.addChild(m)
        modal = m
    }
}
