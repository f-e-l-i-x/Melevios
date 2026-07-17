import SpriteKit
import GameController

struct InputState {
    var left = false, right = false, up = false, down = false
    var fire = false, examine = false
}

/// On-screen buttons (attach to the camera) + hardware keyboard via
/// GameController. The scene forwards raw touches here and polls `state()`.
final class TouchControls: SKNode {
    enum Btn: CaseIterable { case left, right, up, down, fire, examine }

    private var buttons: [Btn: SKSpriteNode] = [:]
    private var touchPoints: [ObjectIdentifier: CGPoint] = [:]

    override init() {
        super.init()
        zPosition = 900

        func make(_ b: Btn, _ label: String, _ x: CGFloat, _ y: CGFloat,
                  w: CGFloat = 42, h: CGFloat = 42) {
            let n = Pix.rect(w, h, "B", alpha: 0.38)
            n.position = CGPoint(x: x, y: y)
            let t = Pix.text(label, color: "1", scale: 2)
            t.position = CGPoint(x: -Pix.textWidth(label, scale: 2) / 2, y: -7)
            t.alpha = 0.8
            n.addChild(t)
            addChild(n)
            buttons[b] = n
        }

        // left cluster: walk
        make(.left, "◀", 34, 78)
        make(.right, "▶", 84, 78)
        // right cluster: jump/duck + fire + examine
        make(.up, "↑", 400, 108)
        make(.down, "↓", 400, 60)
        make(.fire, "*", 448, 84, w: 46, h: 66)
        make(.examine, "?", 352, 60, w: 38, h: 38)
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Touch tracking (scene forwards events; points in camera space)

    func touchDown(_ id: ObjectIdentifier, _ p: CGPoint) { touchPoints[id] = p }
    func touchMoved(_ id: ObjectIdentifier, _ p: CGPoint) { touchPoints[id] = p }
    func touchUp(_ id: ObjectIdentifier) { touchPoints.removeValue(forKey: id) }
    func clearTouches() { touchPoints.removeAll() }

    private func pressed(_ b: Btn) -> Bool {
        guard let n = buttons[b] else { return false }
        let f = n.frame.insetBy(dx: -10, dy: -10)
        for (_, p) in touchPoints where f.contains(p) { return true }
        return false
    }

    func state(swapLR: Bool = false) -> InputState {
        var s = InputState()
        s.left = pressed(.left)
        s.right = pressed(.right)
        s.up = pressed(.up)
        s.down = pressed(.down)
        s.fire = pressed(.fire)
        s.examine = pressed(.examine)

        if let kb = GCKeyboard.coalesced?.keyboardInput {
            func key(_ c: GCKeyCode) -> Bool { kb.button(forKeyCode: c)?.isPressed ?? false }
            s.left = s.left || key(.leftArrow) || key(.keyA)
            s.right = s.right || key(.rightArrow) || key(.keyD)
            s.up = s.up || key(.upArrow) || key(.keyW)
            s.down = s.down || key(.downArrow) || key(.keyS)
            s.fire = s.fire || key(.spacebar) || key(.keyJ)
            s.examine = s.examine || key(.keyE) || key(.keyK)
        }
        for pad in GCController.controllers() {
            if let g = pad.extendedGamepad {
                s.left = s.left || g.dpad.left.isPressed || g.leftThumbstick.xAxis.value < -0.4
                s.right = s.right || g.dpad.right.isPressed || g.leftThumbstick.xAxis.value > 0.4
                s.up = s.up || g.dpad.up.isPressed || g.leftThumbstick.yAxis.value > 0.4
                s.down = s.down || g.dpad.down.isPressed || g.leftThumbstick.yAxis.value < -0.4
                s.fire = s.fire || g.buttonA.isPressed
                s.examine = s.examine || g.buttonX.isPressed
            }
        }

        if swapLR {
            let l = s.left
            s.left = s.right
            s.right = l
        }
        return s
    }
}
