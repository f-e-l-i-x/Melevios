import SpriteKit

/// Title screen with the classic "enter your name" ritual.
final class TitleScene: SKScene {
    private var name: String
    private var nameNode: SKNode?
    private var startedT: TimeInterval = 0

    init(size: CGSize, name: String = "") {
        self.name = name
        super.init(size: size)
        scaleMode = .aspectFit
        backgroundColor = Pal.color("0")
    }
    required init?(coder: NSCoder) { fatalError() }

    override func didMove(to view: SKView) {
        removeAllChildren()
        let cx = size.width / 2

        // marquee
        let stripe = Pix.rect(size.width, 60, "4")
        stripe.anchorPoint = .zero
        stripe.position = CGPoint(x: 0, y: size.height - 74)
        addChild(stripe)
        addChild(Pix.centeredText("MISSION", color: "7", scale: 3, x: cx - 90, y: size.height - 48))
        addChild(Pix.centeredText("ELEVATOR", color: "2", scale: 4, x: cx + 60, y: size.height - 62))
        addChild(Pix.centeredText("A LOVING REMAKE OF THE 1986 C64 CLASSIC", color: "3",
                                  scale: 1, x: cx, y: size.height - 92))

        // briefing
        let story = [
            "THE FBI IS BEING BLACKMAILED. A BOMB TICKS ON FLOOR 62.",
            "FIGHT UP THE HOTEL. EXAMINE EVERYTHING - 18 SIGNS SHOW",
            "THE DEFUSE CODE. THE PORTER HAS THE EMERGENCY DOOR KEY.",
        ]
        for (i, s) in story.enumerated() {
            addChild(Pix.centeredText(s, color: "F", scale: 1, x: cx,
                                      y: size.height - 116 - CGFloat(i) * 13))
        }

        addChild(Pix.centeredText("ENTER YOUR NAME, AGENT:", color: "7", scale: 1,
                                  x: cx, y: size.height - 162))
        drawName()

        // letter grid
        let rows = ["ABCDEFGHIJKLM", "NOPQRSTUVWXYZ", "0123456789"]
        for (r, row) in rows.enumerated() {
            let totalW = CGFloat(row.count) * 26
            for (c, ch) in row.enumerated() {
                let btn = keyButton(String(ch))
                btn.position = CGPoint(x: cx - totalW / 2 + CGFloat(c) * 26 + 13,
                                       y: 78 - CGFloat(r) * 24)
                addChild(btn)
            }
        }
        let del = keyButton("DEL", w: 44)
        del.position = CGPoint(x: cx + 150, y: 30)
        addChild(del)
        let go = keyButton("GO!", w: 60, color: "5")
        go.position = CGPoint(x: cx, y: 4)
        addChild(go)
    }

    private func keyButton(_ label: String, w: CGFloat = 22, color: Character = "B") -> SKNode {
        let n = SKNode()
        n.name = "key:\(label)"
        let bg = Pix.rect(w, 20, color, alpha: 0.85)
        bg.name = n.name
        n.addChild(bg)
        let t = Pix.text(label, color: "1", scale: 1)
        t.position = CGPoint(x: -Pix.textWidth(label, scale: 1) / 2, y: -3)
        t.name = n.name
        n.addChild(t)
        return n
    }

    private func drawName() {
        nameNode?.removeFromParent()
        let n = Pix.centeredText((name.isEmpty ? "_" : name + "_"), color: "1", scale: 2,
                                 x: size.width / 2, y: size.height - 186)
        addChild(n)
        nameNode = n
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        Sound.shared.warmUp()
        guard let t = touches.first else { return }
        let p = t.location(in: self)
        for node in nodes(at: p) {
            guard let id = node.name, id.hasPrefix("key:") else { continue }
            let key = String(id.dropFirst(4))
            Sound.shared.play(.tap)
            switch key {
            case "DEL":
                if !name.isEmpty { name.removeLast() }
                drawName()
            case "GO!":
                startGame()
            default:
                if name.count < 10 { name += key }
                drawName()
            }
            return
        }
    }

    private func startGame() {
        let state = GameState()
        state.playerName = name.isEmpty ? "AGENT" : name

        // "With a 'Good Luck' and your service weapon you are sent on the journey."
        removeAllChildren()
        backgroundColor = Pal.color("0")
        addChild(Pix.centeredText("GOOD LUCK, \(state.playerName)!", color: "7", scale: 2,
                                  x: size.width / 2, y: size.height / 2 + 10))
        addChild(Pix.centeredText("HERE IS YOUR SERVICE WEAPON.", color: "F", scale: 1,
                                  x: size.width / 2, y: size.height / 2 - 20))
        Sound.shared.play(.key)
        run(.sequence([.wait(forDuration: 2.0), .run { [weak self] in
            guard let self = self, let view = self.view else { return }
            let scene = GameScene(size: CGSize(width: GameConfig.sceneW,
                                               height: GameConfig.sceneH), state: state)
            view.presentScene(scene, transition: .fade(with: .black, duration: 0.8))
        }]))
    }
}
