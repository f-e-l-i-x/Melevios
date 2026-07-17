import SpriteKit

final class GameOverScene: SKScene {
    let state: GameState
    let win: Bool
    let reason: String

    init(size: CGSize, state: GameState, win: Bool, reason: String) {
        self.state = state
        self.win = win
        self.reason = reason
        super.init(size: size)
        scaleMode = .aspectFit
        backgroundColor = Pal.color(win ? "5" : "0")
    }
    required init?(coder: NSCoder) { fatalError() }

    override func didMove(to view: SKView) {
        let cx = size.width / 2
        if win {
            addChild(Pix.centeredText("MISSION ACCOMPLISHED!", color: "1", scale: 3,
                                      x: cx, y: size.height - 70))
            addChild(Pix.centeredText("THE HOSTAGE SPIES ARE SAFE.", color: "0", scale: 1,
                                      x: cx, y: size.height - 100))
            addChild(Pix.centeredText("WELL DONE, AGENT \(state.playerName)!", color: "7", scale: 2,
                                      x: cx, y: size.height - 130))
        } else {
            addChild(Pix.centeredText("MISSION FAILED", color: "2", scale: 4,
                                      x: cx, y: size.height - 80))
            addChild(Pix.centeredText(reason, color: "1", scale: 1,
                                      x: cx, y: size.height - 116))
        }
        addChild(Pix.centeredText("FINAL SCORE: \(String(format: "%07d", state.score))",
                                  color: win ? "0" : "7", scale: 2, x: cx, y: 120))
        addChild(Pix.centeredText("SIGNS FOUND: \(state.hintsFound)/18   FLOOR REACHED: \(state.currentFloor)",
                                  color: win ? "0" : "F", scale: 1, x: cx, y: 96))
        let tap = Pix.centeredText("TAP TO PLAY AGAIN", color: "1", scale: 2, x: cx, y: 40)
        tap.run(.repeatForever(.sequence([.fadeAlpha(to: 0.2, duration: 0.5),
                                          .fadeAlpha(to: 1, duration: 0.5)])))
        addChild(tap)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let view = view else { return }
        let scene = TitleScene(size: size, name: state.playerName)
        view.presentScene(scene, transition: .fade(with: .black, duration: 0.6))
    }
}
