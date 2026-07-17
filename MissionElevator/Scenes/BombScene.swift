import SpriteKit

/// The finale: the bomb's keypad. Starting from the flashing button, follow
/// the 18 collected signs and press FIRE on the final button.
final class BombScene: SKScene {
    let state: GameState
    private let controls = TouchControls()

    private var cursorCol = 0
    private var cursorRow = 0
    private var cursorNode: SKSpriteNode!
    private var prevInput = InputState()
    private var lastTime: TimeInterval = 0
    private var countdownAccum = 0.0
    private var countdownNode: SKSpriteNode?
    private var resolved = false

    private let gridOrigin = CGPoint(x: 130, y: 190)
    private let cellW: CGFloat = 32
    private let cellH: CGFloat = 26

    init(size: CGSize, state: GameState) {
        self.state = state
        super.init(size: size)
        scaleMode = .aspectFit
        backgroundColor = Pal.color("9")
    }
    required init?(coder: NSCoder) { fatalError() }

    private func cellPos(_ c: Int, _ r: Int) -> CGPoint {
        CGPoint(x: gridOrigin.x + CGFloat(c) * cellW,
                y: gridOrigin.y - CGFloat(r) * cellH)
    }

    override func didMove(to view: SKView) {
        // checkered wall like the original end screen
        for y in 0..<14 {
            for x in 0..<25 {
                if (x + y) % 2 == 0 {
                    let sq = Pix.rect(20, 20, "7", alpha: 0.15)
                    sq.position = CGPoint(x: CGFloat(x) * 20 + 10, y: CGFloat(y) * 20 + 10)
                    sq.zPosition = -2
                    addChild(sq)
                }
            }
        }

        addChild(Pix.centeredText("THE BOMB. ONE BUTTON DEFUSES IT.", color: "1",
                                  scale: 1, x: size.width / 2, y: size.height - 20))
        addChild(Pix.centeredText("FROM THE FLASHING BUTTON, FOLLOW YOUR NOTES.", color: "7",
                                  scale: 1, x: size.width / 2, y: size.height - 34))

        // keypad body
        let body = Pix.rect(CGFloat(state.puzzle.cols) * cellW + 30,
                            CGFloat(state.puzzle.rows) * cellH + 30, "6")
        body.position = CGPoint(x: gridOrigin.x + CGFloat(state.puzzle.cols - 1) * cellW / 2,
                                y: gridOrigin.y - CGFloat(state.puzzle.rows - 1) * cellH / 2)
        body.zPosition = -1
        addChild(body)

        for r in 0..<state.puzzle.rows {
            for c in 0..<state.puzzle.cols {
                let btn = Pix.rect(24, 18, "F")
                btn.position = cellPos(c, r)
                addChild(btn)
                let inner = Pix.rect(18, 12, "C")
                inner.position = btn.position
                addChild(inner)
            }
        }
        // flashing start button
        let start = Pix.rect(24, 18, "2")
        start.position = cellPos(state.puzzle.startCol, state.puzzle.startRow)
        start.run(.repeatForever(.sequence([.fadeAlpha(to: 0.2, duration: 0.3),
                                            .fadeAlpha(to: 1, duration: 0.3)])))
        addChild(start)

        // cursor
        cursorCol = state.puzzle.startCol
        cursorRow = state.puzzle.startRow
        cursorNode = Pix.rect(28, 22, "7", alpha: 0.55)
        cursorNode.position = cellPos(cursorCol, cursorRow)
        cursorNode.zPosition = 5
        addChild(cursorNode)

        // your notes: the 18 signs (or ? for the ones you missed)
        addChild(Pix.centeredText("YOUR NOTES:", color: "1", scale: 1,
                                  x: size.width - 90, y: size.height - 60))
        var line = ""
        var lines: [String] = []
        for h in state.hints {
            line += (h?.arrow ?? "?")
            if line.count == 6 { lines.append(line); line = "" }
        }
        if !line.isEmpty { lines.append(line) }
        for (i, l) in lines.enumerated() {
            addChild(Pix.centeredText(l, color: "7", scale: 2,
                                      x: size.width - 90, y: size.height - 84 - CGFloat(i) * 18))
        }
        addChild(Pix.centeredText("\(state.hintsFound)/18 FOUND", color: "3", scale: 1,
                                  x: size.width - 90, y: size.height - 160))

        addChild(Pix.centeredText("HELP ME, SHOW ME THE RIGHT KEY TO PRESS!", color: "1",
                                  scale: 1, x: size.width / 2 - 60, y: 56))

        let controlsRoot = SKNode()
        controlsRoot.addChild(controls)
        addChild(controlsRoot)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches { controls.touchDown(ObjectIdentifier(t), t.location(in: controls)) }
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches { controls.touchMoved(ObjectIdentifier(t), t.location(in: controls)) }
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches { controls.touchUp(ObjectIdentifier(t)) }
    }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches { controls.touchUp(ObjectIdentifier(t)) }
    }

    override func update(_ currentTime: TimeInterval) {
        let dt = lastTime == 0 ? 1.0 / 60 : min(1.0 / 30, currentTime - lastTime)
        lastTime = currentTime
        guard !resolved else { return }

        // the countdown never stops...
        countdownAccum += dt
        while countdownAccum >= GameConfig.countdownTick {
            countdownAccum -= GameConfig.countdownTick
            state.countdown -= 1
            if state.countdown <= 0 {
                explode("TIME RAN OUT!")
                return
            }
        }
        countdownNode?.removeFromParent()
        let cd = Pix.text(String(format: "%03d", max(0, state.countdown)), color: "2", scale: 3)
        cd.position = CGPoint(x: 16, y: 16)
        addChild(cd)
        countdownNode = cd

        let input = controls.state()
        defer { prevInput = input }

        var moved = false
        if input.left && !prevInput.left { cursorCol = max(0, cursorCol - 1); moved = true }
        if input.right && !prevInput.right { cursorCol = min(state.puzzle.cols - 1, cursorCol + 1); moved = true }
        if input.up && !prevInput.up { cursorRow = max(0, cursorRow - 1); moved = true }
        if input.down && !prevInput.down { cursorRow = min(state.puzzle.rows - 1, cursorRow + 1); moved = true }
        if moved {
            Sound.shared.play(.tap)
            cursorNode.position = cellPos(cursorCol, cursorRow)
        }

        if input.fire && !prevInput.fire {
            let end = state.puzzle.endCell
            if cursorCol == end.col && cursorRow == end.row {
                resolved = true
                state.addScore(100)   // defusing rewards 100 points
                Sound.shared.play(.win)
                present(win: true, reason: "THE BOMB IS DEFUSED!")
            } else {
                explode("WRONG BUTTON!")
            }
        }
    }

    private func explode(_ reason: String) {
        resolved = true
        Sound.shared.play(.boom)
        let flash = Pix.rect(size.width, size.height, "1")
        flash.anchorPoint = .zero
        flash.zPosition = 100
        addChild(flash)
        flash.run(.sequence([.fadeOut(withDuration: 0.9)]))
        run(.sequence([.wait(forDuration: 1.0), .run { [weak self] in
            self?.present(win: false, reason: reason + " THE BOMB EXPLODED!")
        }]))
    }

    private func present(win: Bool, reason: String) {
        guard let view = view else { return }
        let scene = GameOverScene(size: size, state: state, win: win, reason: reason)
        scene.scaleMode = .aspectFit
        view.presentScene(scene, transition: .fade(with: .black, duration: 1.0))
    }
}
