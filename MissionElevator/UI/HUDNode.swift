import SpriteKit

/// The bottom status bar, laid out like the original:
/// score + lives/key/floor on the left, typed message in the middle,
/// big bomb countdown on the right.
final class HUDNode: SKNode {
    private var scoreNode: SKSpriteNode?
    private var statusNode: SKNode?
    private var floorNode: SKSpriteNode?
    private var countdownNode: SKSpriteNode?
    private var line1: SKSpriteNode?
    private var line2: SKSpriteNode?

    private var fullLines: [String] = []
    private var shown = 0
    private var typeAccum = 0.0
    private var holdTime = 0.0

    private var lastScore = -1
    private var lastLives = -1
    private var lastKey = ""
    private var lastFloor = -1
    private var lastCountdown = -1

    override init() {
        super.init()
        let h = GameConfig.hudH
        let bg = Pix.rect(GameConfig.sceneW, h, "0")
        bg.anchorPoint = .zero
        bg.position = .zero
        addChild(bg)

        let leftPanel = Pix.rect(92, h - 8, "B")
        leftPanel.anchorPoint = .zero
        leftPanel.position = CGPoint(x: 4, y: 4)
        addChild(leftPanel)

        let msgPanel = Pix.rect(268, h - 8, "C")
        msgPanel.anchorPoint = .zero
        msgPanel.position = CGPoint(x: 100, y: 4)
        addChild(msgPanel)

        let cdPanel = Pix.rect(104, h - 8, "9")
        cdPanel.anchorPoint = .zero
        cdPanel.position = CGPoint(x: 372, y: 4)
        addChild(cdPanel)

        zPosition = 1000
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) { fatalError() }

    func refresh(score: Int, lives: Int, key: String, floor: Int, countdown: Int) {
        if score != lastScore {
            lastScore = score
            scoreNode?.removeFromParent()
            let s = String(format: "%07d", score)
            let n = Pix.text(s, color: "1", scale: 1)
            n.position = CGPoint(x: 10, y: 26)
            addChild(n)
            scoreNode = n
        }
        if lives != lastLives || key != lastKey {
            lastLives = lives; lastKey = key
            statusNode?.removeFromParent()
            let n = Pix.text("\(lives) \(key)", color: "3", scale: 1)
            n.position = CGPoint(x: 10, y: 10)
            addChild(n)
            statusNode = n
        }
        if floor != lastFloor {
            lastFloor = floor
            floorNode?.removeFromParent()
            let n = Pix.text(String(format: "%02d", floor), color: "7", scale: 1)
            n.position = CGPoint(x: 70, y: 10)
            addChild(n)
            floorNode = n
        }
        if countdown != lastCountdown {
            lastCountdown = countdown
            countdownNode?.removeFromParent()
            let n = Pix.text(String(format: "%03d", max(0, countdown)), color: "7", scale: 3.4)
            n.position = CGPoint(x: 396, y: 10)
            addChild(n)
            countdownNode = n
        }
    }

    /// Show up to two lines with a typewriter effect.
    func show(_ a: String, _ b: String = "") {
        fullLines = [a, b]
        shown = 0
        typeAccum = 0
        holdTime = 6
        renderLines()
    }

    func update(_ dt: TimeInterval) {
        let total = fullLines.joined().count
        if shown < total {
            typeAccum += dt * 45
            let add = Int(typeAccum)
            if add > 0 {
                typeAccum -= Double(add)
                shown = min(total, shown + add)
                if shown % 2 == 0 { Sound.shared.play(.tick) }
                renderLines()
            }
        } else if holdTime > 0 {
            holdTime -= dt
            if holdTime <= 0 {
                fullLines = []
                renderLines()
            }
        }
    }

    private func renderLines() {
        line1?.removeFromParent(); line2?.removeFromParent()
        line1 = nil; line2 = nil
        guard !fullLines.isEmpty else { return }
        let a = fullLines[0]
        let b = fullLines.count > 1 ? fullLines[1] : ""
        let aShown = String(a.prefix(shown))
        let bShown = shown > a.count ? String(b.prefix(shown - a.count)) : ""
        if !aShown.isEmpty {
            let n = Pix.text(aShown, color: "1", scale: 1)
            n.position = CGPoint(x: 106, y: 26)
            addChild(n); line1 = n
        }
        if !bShown.isEmpty {
            let n = Pix.text(bShown, color: "1", scale: 1)
            n.position = CGPoint(x: 106, y: 10)
            addChild(n); line2 = n
        }
    }
}
