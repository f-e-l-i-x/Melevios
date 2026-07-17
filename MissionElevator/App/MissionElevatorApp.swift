import SwiftUI
import SpriteKit

@main
struct MissionElevatorApp: App {
    var body: some Scene {
        WindowGroup {
            GameRootView()
        }
    }
}

struct GameRootView: View {
    @State private var scene: SKScene = {
        let s = TitleScene(size: CGSize(width: GameConfig.sceneW, height: GameConfig.sceneH))
        s.scaleMode = .aspectFit
        return s
    }()

    var body: some View {
        SpriteView(scene: scene, options: [.ignoresSiblingOrder])
            .ignoresSafeArea()
            .background(Color.black.ignoresSafeArea())
            .statusBarHidden(true)
            .persistentSystemOverlays(.hidden)
            .onAppear { Sound.shared.warmUp() }
    }
}
