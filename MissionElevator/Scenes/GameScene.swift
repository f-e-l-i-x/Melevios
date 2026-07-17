import SpriteKit

// MARK: - Runtime entities

final class ElevCar {
    let shaft: Shaft
    let node: SKNode
    var lowRow: Int
    var highRow: Int
    var y: CGFloat            // baseline (walking surface) in world coords
    var targetRow: Int?
    var waitT: Double = 1.5
    var dirUp = true
    var occupied = false

    init(shaft: Shaft, node: SKNode, lowRow: Int, highRow: Int, y: CGFloat) {
        self.shaft = shaft; self.node = node
        self.lowRow = lowRow; self.highRow = highRow; self.y = y
    }
    var nearestRow: Int {
        Int(((y - GameConfig.slabH) / GameConfig.floorH).rounded())
    }
    func aligned(atRow r: Int) -> Bool {
        abs(y - (CGFloat(r) * GameConfig.floorH + GameConfig.slabH)) < 2
    }
}

final class HostileAgent {
    enum Kind { case shooter, ducker, stabber }
    enum St { case walk, aim, fire, pause, dying }
    let node: SKSpriteNode
    var kind: Kind
    var st: St = .walk
    var row: Int
    var x: CGFloat
    var facing: CGFloat = 1
    var speed: CGFloat
    var engage: CGFloat
    var t: Double = 0
    var animT: Double = 0
    var ducked = false

    init(node: SKSpriteNode, kind: Kind, row: Int, x: CGFloat, speed: CGFloat, engage: CGFloat) {
        self.node = node; self.kind = kind; self.row = row
        self.x = x; self.speed = speed; self.engage = engage
    }
}

struct Bullet {
    let node: SKSpriteNode
    var x: CGFloat
    var y: CGFloat            // absolute world y
    var vx: CGFloat
    let fromPlayer: Bool
    var dead = false
}

// MARK: - Main gameplay scene

final class GameScene: SKScene {
    let state: GameState

    let world = SKNode()
    let camNode = SKCameraNode()
    let hud = HUDNode()
    let controls = TouchControls()
    var darkOverlay: SKSpriteNode!

    // player
    var playerNode: SKSpriteNode!
    var px: CGFloat = 60
    var pRow = 0                 // section-relative floor row
    var pJumpY: CGFloat = 0      // vertical offset while jumping
    var pVy: CGFloat = 0
    var jumping = false
    var ducking = false
    var facing: CGFloat = 1
    var walkAnimT: Double = 0
    var stepSoundT: Double = 0
    var shootCooldown: Double = 0
    var invulnT: Double = 0
    var frozenT: Double = 0      // generic input freeze (kneeling etc.)
    var examineTargetIdx: Int?
    var resting = false

    // elevator riding
    var ridingCar: ElevCar?
    var elevatorEntryRow = 0

    // world content
    var cars: [ElevCar] = []
    var agents: [HostileAgent] = []
    var bullets: [Bullet] = []
    var itemNodes: [Int: SKNode] = [:]
    var candleNodes: [SKSpriteNode] = []
    var items: [Item] {
        get { state.sections[state.sectionIndex].items }
        set { state.sections[state.sectionIndex].items = newValue }
    }

    // timing
    var lastTime: TimeInterval = 0
    var countdownAccum: Double = 0
    var spawnT: Double = 5
    var bribeT: Double = -1      // >0: whisper pending
    var drunkT: Double = 0
    var prevInput = InputState()

    // open-door (woman) handling
    var womanIdx: Int?
    var womanT: Double = 0
    var occupantNode: SKSpriteNode?

    // modal minigames
    var modal: ModalNode?

    var sectionH: CGFloat {
        CGFloat(state.section.floorCount) * GameConfig.floorH
    }

    init(size: CGSize, state: GameState) {
        self.state = state
        super.init(size: size)
        scaleMode = .aspectFit
        backgroundColor = Pal.color("0")
    }
    required init?(coder: NSCoder) { fatalError() }

    override func didMove(to view: SKView) {
        addChild(world)
        camera = camNode
        addChild(camNode)

        let hudRoot = SKNode()
        hudRoot.position = CGPoint(x: -GameConfig.sceneW / 2, y: -GameConfig.sceneH / 2)
        hudRoot.addChild(hud)
        hudRoot.addChild(controls)
        camNode.addChild(hudRoot)

        darkOverlay = Pix.rect(GameConfig.sceneW, GameConfig.sceneH, "0", alpha: 0.62)
        darkOverlay.zPosition = 500
        darkOverlay.isHidden = !state.dark
        camNode.addChild(darkOverlay)

        buildSection(announce: true)
        updateCamera(1)
    }

    // MARK: - Section construction

    func feetY(_ row: Int) -> CGFloat {
        CGFloat(row) * GameConfig.floorH + GameConfig.slabH
    }

    func buildSection(announce: Bool) {
        world.removeAllChildren()
        itemNodes.removeAll()
        candleNodes.removeAll()
        cars.removeAll()
        agents.removeAll()
        bullets.removeAll()
        ridingCar = nil
        womanIdx = nil
        occupantNode = nil
        modal?.removeFromParent()
        modal = nil
        resting = false

        let sec = state.section
        let n = sec.floorCount
        let h = sectionH

        // side walls
        for (x0, w) in [(CGFloat(0), GameConfig.interiorMinX),
                        (GameConfig.interiorMaxX, GameConfig.sceneW - GameConfig.interiorMaxX)] {
            let wall = Pix.rect(w, h + GameConfig.slabH, "F")
            wall.anchorPoint = .zero
            wall.position = CGPoint(x: x0, y: 0)
            wall.zPosition = 0
            world.addChild(wall)
            var y: CGFloat = 14
            while y < h {
                let brick = Pix.rect(w - 6, 3, "C")
                brick.anchorPoint = .zero
                brick.position = CGPoint(x: x0 + 3, y: y)
                brick.zPosition = 0.1
                world.addChild(brick)
                y += 18
            }
        }

        // wallpaper + slabs + ceiling lights
        for r in 0..<n {
            let paper = Pix.rect(GameConfig.interiorMaxX - GameConfig.interiorMinX,
                                 GameConfig.floorH - GameConfig.slabH, "4")
            paper.anchorPoint = .zero
            paper.position = CGPoint(x: GameConfig.interiorMinX,
                                     y: CGFloat(r) * GameConfig.floorH + GameConfig.slabH)
            paper.zPosition = 0.2
            world.addChild(paper)

            for fx in stride(from: GameConfig.interiorMinX + 60,
                             to: GameConfig.interiorMaxX - 30, by: 120) {
                let fl = Pix.sprite(Sprites.flambeau, key: "flambeau", scale: 2)
                fl.position = CGPoint(x: fx, y: CGFloat(r + 1) * GameConfig.floorH - 9)
                fl.zPosition = 0.6
                world.addChild(fl)
            }
        }
        for r in 0...n {
            let slab = Pix.rect(GameConfig.sceneW, GameConfig.slabH, "3")
            slab.anchorPoint = .zero
            slab.position = CGPoint(x: 0, y: CGFloat(r) * GameConfig.floorH)
            slab.zPosition = 1
            world.addChild(slab)
        }

        // elevator shafts + cars
        for shaft in sec.shafts {
            let lowRow = shaft.lowFloor - sec.firstFloor
            let highRow = shaft.highFloor - sec.firstFloor
            let shaftH = CGFloat(highRow - lowRow + 1) * GameConfig.floorH
            let col = Pix.rect(GameConfig.shaftW, shaftH, "0")
            col.anchorPoint = .zero
            col.position = CGPoint(x: shaft.x - GameConfig.shaftW / 2,
                                   y: CGFloat(lowRow) * GameConfig.floorH)
            col.zPosition = 2
            world.addChild(col)

            let carNode = SKNode()
            let body = Pix.rect(GameConfig.shaftW - 6, GameConfig.floorH - 14, "E")
            body.anchorPoint = CGPoint(x: 0.5, y: 0)
            body.position = .zero
            carNode.addChild(body)
            let ceilingBar = Pix.rect(GameConfig.shaftW - 6, 4, "6")
            ceilingBar.anchorPoint = CGPoint(x: 0.5, y: 0)
            ceilingBar.position = CGPoint(x: 0, y: GameConfig.floorH - 16)
            carNode.addChild(ceilingBar)
            let floorBar = Pix.rect(GameConfig.shaftW - 6, 4, "6")
            floorBar.anchorPoint = CGPoint(x: 0.5, y: 0)
            floorBar.position = CGPoint(x: 0, y: -4)
            carNode.addChild(floorBar)
            carNode.zPosition = 3

            var rng = state.rng
            let startRow = Int.random(in: lowRow...highRow, using: &rng)
            state.rng = rng
            let car = ElevCar(shaft: shaft, node: carNode,
                              lowRow: lowRow, highRow: highRow, y: feetY(startRow))
            carNode.position = CGPoint(x: shaft.x, y: car.y)
            world.addChild(carNode)
            cars.append(car)
        }

        // furniture
        for it in items { addItemNode(it) }

        // player
        if playerNode == nil {
            playerNode = SKSpriteNode(texture: Pix.texture(Sprites.playerStand, key: "pStand"))
            playerNode.anchorPoint = CGPoint(x: 0.5, y: 0)
        }
        playerNode.removeFromParent()
        playerNode.zPosition = 6
        world.addChild(playerNode)
        pRow = 0
        px = clampToFreeSpot(x: GameConfig.interiorMinX + 34, row: 0)
        jumping = false; ducking = false; pJumpY = 0
        setPlayerTexture(Sprites.playerStand, "pStand")
        state.currentFloor = state.section.firstFloor

        spawnT = 5
        if announce {
            hud.show("SECTION \(state.sectionIndex + 1) OF 9.",
                     "FIND THE SIGNS. REACH FLOOR 62!")
        }
    }

    func addItemNode(_ it: Item) {
        let row = it.floor - state.section.firstFloor
        let y = feetY(row)
        let node = SKNode()
        node.position = CGPoint(x: it.x, y: y)
        node.zPosition = 4

        func add(_ map: [String], _ key: String, dy: CGFloat = 0, scale: CGFloat = 2) {
            let s = Pix.sprite(map, key: key, scale: scale)
            s.position = CGPoint(x: 0, y: dy)
            node.addChild(s)
        }

        switch it.kind {
        case .door: add(Sprites.door, "door")
        case .blueDoor: add(Sprites.blueDoor, "blueDoor")
        case .emergencyDoor:
            add(Sprites.emergencyDoor, "edDoor")
            let t = Pix.text("EXIT", color: "1", scale: 1)
            t.position = CGPoint(x: -Pix.textWidth("EXIT", scale: 1) / 2, y: 54)
            node.addChild(t)
        case .curtain: add(Sprites.curtain, "curtain")
        case .candle:
            let s = Pix.sprite(state.dark ? Sprites.candleOut : Sprites.candle,
                               key: state.dark ? "candleOut" : "candle", scale: 2)
            s.position = CGPoint(x: 0, y: 26)
            node.addChild(s)
            candleNodes.append(s)
        case .painting: add(Sprites.painting, "painting", dy: 28)
        case .plant: add(Sprites.plant, "plant")
        case .chair: add(Sprites.chair, "chair")
        case .table: add(Sprites.table, "table")
        case .clock: add(Sprites.clock, "clock")
        case .socket: add(Sprites.socket, "socket", dy: 8)
        case .fireHose: add(Sprites.fireHose, "fireHose", dy: 22)
        case .column: add(Sprites.column, "column")
        case .reception:
            add(Sprites.reception, "reception")
            let t = Pix.text("RECEPTION", color: "7", scale: 1)
            t.position = CGPoint(x: -Pix.textWidth("RECEPTION", scale: 1) / 2, y: 34)
            node.addChild(t)
        case .bar:
            add(Sprites.bar, "bar")
            let t = Pix.text("BAR", color: "7", scale: 1)
            t.position = CGPoint(x: -Pix.textWidth("BAR", scale: 1) / 2, y: 34)
            node.addChild(t)
        case .bomb:
            add(Sprites.bomb, "bomb", dy: 6)
            let blink = Pix.rect(4, 4, "2")
            blink.position = CGPoint(x: 8, y: 24)
            blink.run(.repeatForever(.sequence([.fadeOut(withDuration: 0.25),
                                                .fadeIn(withDuration: 0.25)])))
            node.addChild(blink)
        }
        world.addChild(node)
        itemNodes[it.id] = node
    }

    func clampToFreeSpot(x: CGFloat, row: Int) -> CGFloat {
        var v = x
        for shaft in shaftsOnRow(row) where abs(shaft.x - v) < GameConfig.shaftW / 2 + 10 {
            v = shaft.x + GameConfig.shaftW / 2 + 12
        }
        return v
    }

    func shaftsOnRow(_ row: Int) -> [Shaft] {
        let f = state.section.firstFloor + row
        return state.section.shafts.filter { f >= $0.lowFloor && f <= $0.highFloor }
    }

    func carsOnShaft(_ shaft: Shaft) -> ElevCar? {
        cars.first { $0.shaft.x == shaft.x && $0.shaft.lowFloor == shaft.lowFloor }
    }

    // MARK: - Touch plumbing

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

    // MARK: - Main loop

    override func update(_ currentTime: TimeInterval) {
        let dt = lastTime == 0 ? 1.0 / 60 : min(1.0 / 30, currentTime - lastTime)
        lastTime = currentTime

        let input = controls.state(swapLR: state.controlsSwapped)
        defer { prevInput = input }

        hud.update(dt)
        updateCountdown(dt, paused: resting || modal != nil)
        updateBribe(dt)
        if drunkT > 0 {
            drunkT -= dt
            if drunkT <= 0 {
                state.controlsSwapped = false
                hud.show("YOUR HEAD IS CLEAR AGAIN.")
            }
        }

        if let m = modal {
            m.handle(input: input, prev: prevInput)
            if m.finished {
                m.removeFromParent()
                modal = nil
            }
            refreshHUD()
            return
        }

        if resting {
            if anyPressed(input) && !anyPressed(prevInput) {
                resting = false
                setPlayerTexture(Sprites.playerStand, "pStand")
                hud.show("BACK TO WORK!")
            }
            refreshHUD()
            return
        }

        var filtered = input
        if updateWomanDoor(dt, input: input) {
            // that fire/close press was for the door, not the gun
            filtered.fire = false
            filtered.examine = false
        }
        updatePlayer(dt, input: filtered)
        updateElevators(dt, input: input)
        updateAgents(dt)
        updateBullets(dt)
        updateSpawner(dt)
        updateCamera(dt)
        refreshHUD()

        darkOverlay.isHidden = !state.dark
        if invulnT > 0 {
            invulnT -= dt
            playerNode.alpha = Int(invulnT * 12) % 2 == 0 ? 1 : 0.25
            if invulnT <= 0 { playerNode.alpha = 1 }
        }
    }

    func anyPressed(_ s: InputState) -> Bool {
        s.left || s.right || s.up || s.down || s.fire || s.examine
    }

    func refreshHUD() {
        let key = state.hasED ? "ED" : (state.hasK1 ? "K1" : "--")
        state.currentFloor = state.section.firstFloor + pRow
        hud.refresh(score: state.score, lives: state.lives, key: key,
                    floor: state.currentFloor, countdown: state.countdown)
    }

    func updateCountdown(_ dt: Double, paused: Bool) {
        guard !paused else { return }
        countdownAccum += dt
        while countdownAccum >= GameConfig.countdownTick {
            countdownAccum -= GameConfig.countdownTick
            state.countdown -= 1
            if state.countdown <= 0 {
                gameOver(win: false, reason: "THE BOMB EXPLODED!")
                return
            }
        }
    }

    // MARK: - Player

    func setPlayerTexture(_ map: [String], _ key: String) {
        playerNode.texture = Pix.texture(map, key: key)
        playerNode.size = playerNode.texture!.size()
        playerNode.xScale = 2 * facing
        playerNode.yScale = 2
    }

    func playerFeetWorldY() -> CGFloat {
        if let car = ridingCar { return car.y }
        return feetY(pRow) + pJumpY
    }

    func updatePlayer(_ dt: Double, input: InputState) {
        if frozenT > 0 {
            frozenT -= dt
            if frozenT <= 0, let idx = examineTargetIdx {
                examineTargetIdx = nil
                resolveExamine(idx)
            }
            positionPlayer()
            return
        }

        shootCooldown = max(0, shootCooldown - dt)

        if ridingCar != nil {
            updateRiding(dt, input: input)
            positionPlayer()
            return
        }

        // duck
        ducking = input.down && !jumping

        // standing in a cab opening? then up/down steers, never jumps
        let atCarCenter = cars.contains {
            $0.aligned(atRow: pRow) && abs(px - $0.shaft.x) < 10
        }

        // jump ("no jumping when you are in an elevator")
        if input.up && !prevInput.up && !jumping && !ducking && !atCarCenter {
            jumping = true
            pVy = 200
        }
        if jumping {
            pJumpY += CGFloat(pVy * dt)
            pVy -= 640 * dt
            if pJumpY <= 0 {
                pJumpY = 0
                jumping = false
            }
        }

        // walk
        var moved = false
        if !ducking {
            var dx: CGFloat = 0
            if input.left { dx -= GameConfig.playerSpeed * CGFloat(dt); facing = -1 }
            if input.right { dx += GameConfig.playerSpeed * CGFloat(dt); facing = 1 }
            if dx != 0 {
                px = walkClamped(from: px, dx: dx, row: pRow)
                moved = true
                stepSoundT -= dt
                if stepSoundT <= 0 && !jumping {
                    stepSoundT = 0.24
                    Sound.shared.play(.step)
                }
            }
        }

        // board an elevator: stand at car center and press up/down
        if !jumping, (input.up || input.down) {
            for car in cars where car.aligned(atRow: pRow) && abs(px - car.shaft.x) < 10 {
                ridingCar = car
                car.occupied = true
                elevatorEntryRow = pRow
                px = car.shaft.x
                Sound.shared.play(.ding)
                break
            }
        }
        if ridingCar != nil {
            setPlayerTexture(Sprites.playerStand, "pStand")
            positionPlayer()
            return
        }

        // shoot
        if input.fire && !prevInput.fire && !jumping && shootCooldown <= 0 {
            shootCooldown = 0.35
            let h: CGFloat = ducking ? 12 : 26
            spawnBullet(x: px + facing * 16, y: feetY(pRow) + h,
                        vx: facing * GameConfig.bulletSpeed, fromPlayer: true)
            Sound.shared.play(.shot)
            setPlayerTexture(ducking ? Sprites.playerDuckShoot : Sprites.playerShoot,
                             ducking ? "pDuckShoot" : "pShoot")
            frozenT = 0.12
            positionPlayer()
            return
        }

        // examine
        if input.examine && !prevInput.examine && !jumping {
            tryExamine()
            positionPlayer()
            return
        }

        // animation
        if jumping {
            setPlayerTexture(Sprites.playerJump, "pJump")
        } else if ducking {
            setPlayerTexture(Sprites.playerDuck, "pDuck")
        } else if moved {
            walkAnimT += dt
            let f = Int(walkAnimT / 0.12) % 2
            setPlayerTexture(f == 0 ? Sprites.playerWalk1 : Sprites.playerWalk2,
                             f == 0 ? "pWalk1" : "pWalk2")
        } else {
            setPlayerTexture(Sprites.playerStand, "pStand")
        }
        positionPlayer()
    }

    func positionPlayer() {
        playerNode.position = CGPoint(x: px, y: playerFeetWorldY())
    }

    /// Horizontal movement with wall and shaft blocking. The player may walk
    /// into a cab that is aligned at their floor; hostile agents never do.
    func walkClamped(from x: CGFloat, dx: CGFloat, row: Int,
                     allowOpenShaft: Bool = true) -> CGFloat {
        var nx = x + dx
        nx = max(GameConfig.interiorMinX + 8, min(GameConfig.interiorMaxX - 8, nx))
        for shaft in shaftsOnRow(row) {
            let half = GameConfig.shaftW / 2
            let leftEdge = shaft.x - half - 8
            let rightEdge = shaft.x + half + 8
            let open = allowOpenShaft && (carsOnShaft(shaft)?.aligned(atRow: row) ?? false)
            if open { continue }
            if x <= leftEdge && nx > leftEdge { nx = leftEdge }
            if x >= rightEdge && nx < rightEdge { nx = rightEdge }
        }
        return nx
    }

    func updateRiding(_ dt: Double, input: InputState) {
        guard let car = ridingCar else { return }
        // steering
        if car.targetRow == nil {
            let r = car.nearestRow
            if input.up && r < car.highRow { car.targetRow = r + 1 }
            else if input.down && r > car.lowRow { car.targetRow = r - 1 }
            else if (input.left || input.right) && car.aligned(atRow: r) {
                // step out
                ridingCar = nil
                car.occupied = false
                pRow = r
                px = car.shaft.x + (input.right ? GameConfig.shaftW / 2 + 12
                                                : -(GameConfig.shaftW / 2 + 12))
                px = max(GameConfig.interiorMinX + 8,
                         min(GameConfig.interiorMaxX - 8, px))
                return
            }
        }
        moveCar(car, dt: dt)
        setPlayerTexture(input.down && car.targetRow == nil ? Sprites.playerDuck : Sprites.playerStand,
                         input.down && car.targetRow == nil ? "pDuck" : "pStand")
        px = car.shaft.x
        if car.targetRow == nil {
            pRow = car.nearestRow
        }
    }

    // MARK: - Elevators

    func moveCar(_ car: ElevCar, dt: Double) {
        guard let target = car.targetRow else { return }
        let ty = feetY(target)
        let dir: CGFloat = ty > car.y ? 1 : -1
        car.y += dir * GameConfig.elevatorSpeed * CGFloat(dt)
        if (dir > 0 && car.y >= ty) || (dir < 0 && car.y <= ty) {
            car.y = ty
            car.targetRow = nil
            car.waitT = Double.random(in: 1.5...3.5)
            Sound.shared.play(.ding)
        }
        car.node.position = CGPoint(x: car.shaft.x, y: car.y)
    }

    func updateElevators(_ dt: Double, input: InputState) {
        for car in cars {
            if car.occupied { continue }
            // hold the car if the player stands inside the cab opening
            if car.aligned(atRow: pRow) && abs(px - car.shaft.x) < GameConfig.shaftW / 2 {
                car.waitT = max(car.waitT, 0.6)
                car.node.position = CGPoint(x: car.shaft.x, y: car.y)
                continue
            }
            if car.targetRow == nil {
                car.waitT -= dt
                if car.waitT <= 0 {
                    let r = car.nearestRow
                    if car.dirUp && r >= car.highRow { car.dirUp = false }
                    if !car.dirUp && r <= car.lowRow { car.dirUp = true }
                    car.targetRow = car.dirUp ? r + 1 : r - 1
                }
            }
            moveCar(car, dt: dt)
        }
    }

    // MARK: - Camera

    func updateCamera(_ dt: Double) {
        let playH = GameConfig.sceneH - GameConfig.hudH
        let feet = playerFeetWorldY()
        var bottom = feet - GameConfig.slabH - GameConfig.floorH
        bottom = max(0, min(sectionH + GameConfig.slabH - playH, bottom))
        let targetY = bottom - GameConfig.hudH + GameConfig.sceneH / 2
        let cur = camNode.position.y
        let ny = cur + (targetY - cur) * min(1, CGFloat(dt) * 8)
        camNode.position = CGPoint(x: GameConfig.sceneW / 2, y: ny)
    }

    /// Rows currently on screen (for spawning rules).
    func visibleRows() -> ClosedRange<Int> {
        let lo = max(0, pRow - 1)
        let hi = min(state.section.floorCount - 1, pRow + 1)
        return lo...hi
    }

    // MARK: - Scene flow

    func gameOver(win: Bool, reason: String) {
        Sound.shared.play(win ? .win : .boom)
        let scene = GameOverScene(size: CGSize(width: GameConfig.sceneW, height: GameConfig.sceneH),
                                  state: state, win: win, reason: reason)
        scene.scaleMode = .aspectFit
        view?.presentScene(scene, transition: .fade(with: .black, duration: 1.0))
    }
}
