import SpriteKit

// Examining furniture — the heart of Mission Elevator.
extension GameScene {

    func tryExamine() {
        guard ridingCar == nil, !jumping else { return }
        var bestIdx: Int?
        var bestDist: CGFloat = 30
        let floor = state.section.firstFloor + pRow
        for (i, it) in items.enumerated() where it.floor == floor {
            let d = abs(it.x - px)
            guard d < bestDist else { continue }
            // "Doors can only be opened from the right side."
            let isDoor = it.kind == .door || it.kind == .blueDoor || it.kind == .emergencyDoor
            if isDoor && px < it.x { continue }
            bestDist = d
            bestIdx = i
        }
        guard let idx = bestIdx else {
            kneel()
            hud.show("EXAMINE WALL:", "THERE IS NOTHING!")
            return
        }
        examineTargetIdx = idx
        kneel()
    }

    func kneel() {
        facing = facing == 0 ? 1 : facing
        setPlayerTexture(Sprites.playerKneel, "pKneel")
        frozenT = 0.8
        Sound.shared.play(.tap)
    }

    func resolveExamine(_ idx: Int) {
        guard idx < items.count else { return }
        var it = items[idx]
        let name = it.kind.rawValue

        // Money is put down at the NEXT examined object — that starts the bribe.
        var droppedMoney = false
        if state.carryingMoney && it.kind != .painting {
            state.carryingMoney = false
            droppedMoney = true
            bribeT = Double.random(in: 8...20)
        }

        func sign() -> Bool {
            if let step = it.hintStep, !it.consumed {
                it.consumed = true
                items[idx] = it
                state.recordHint(step)
                let d = state.puzzle.steps[step]
                Sound.shared.play(.sign)
                hud.show("EXAMINE \(name):",
                         "A SIGN! IT POINTS \(d.word) \(d.arrow)  (\(state.hintsFound)/18)")
                return true
            }
            return false
        }

        switch it.kind {
        case .curtain:
            if sign() { break }
            hud.show("EXAMINE CURTAIN:", droppedMoney ? "I PUT THE MONEY DOWN..." : "THERE IS NOTHING!")
        case .candle:
            if sign() { break }
            hud.show("EXAMINE CANDLE:", droppedMoney ? "I PUT THE MONEY DOWN..." : "IT FLICKERS QUIETLY.")
        case .column:
            if sign() { break }
            hud.show("EXAMINE COLUMN:", droppedMoney ? "I PUT THE MONEY DOWN..." : "IT IS A DORIC ONE.")
        case .plant:
            if state.dark {
                setDark(false)
                hud.show("EXAMINE PLANT:", "MATCHES! IT IS LIGHT AGAIN.")
                _ = sign()
                break
            }
            if sign() { break }
            hud.show("EXAMINE PLANT:", droppedMoney ? "I PUT THE MONEY DOWN..." : "THERE IS NOTHING!")
        case .chair:
            if sign() { break }
            // "examine a chair - the agent will sit down and the game will be paused"
            resting = true
            setPlayerTexture(Sprites.playerDuck, "pDuck")
            Sound.shared.play(.rest)
            hud.show("EXAMINE CHAIR: POAAH,", "I'LL REST FOR A WHILE! (ANY KEY)")
        case .clock:
            if sign() { break }
            Sound.shared.play(.clock)
            hud.show("EXAMINE CLOCK:", "LISTEN... THE OLD CHIME PLAYS.")
        case .painting:
            if !it.consumed {
                it.consumed = true
                items[idx] = it
                state.carryingMoney = true
                Sound.shared.play(.money)
                hud.show("EXAMINE PAINTING:", "AH, I FOUND MONEY!")
            } else {
                hud.show("EXAMINE PAINTING:", "A FINE PIECE OF ART.")
            }
        case .socket:
            if Int.random(in: 0..<10) < 6 {
                Sound.shared.play(.zap)
                hud.show("EXAMINE SOCKET:", "BZZZT!!! NEVER DO THAT AGAIN!")
                killPlayer(inElevator: false, reason: "ELECTRIC SHOCK!")
            } else {
                hud.show("EXAMINE SOCKET:", "PHEW... NOTHING HAPPENED.")
            }
        case .fireHose:
            if !state.dark {
                setDark(true)
                hud.show("EXAMINE FIRE HOSE: WATER!", "ALL CANDLES ARE OUT - DARKNESS!")
            } else {
                hud.show("EXAMINE FIRE HOSE:", "THE HOSE IS EMPTY.")
            }
        case .table:
            hud.show("EXAMINE TABLE: THERE", "ARE DICE! LET'S PLAY.")
            openDiceGame()
        case .bar:
            hud.show("EXAMINE BAR: THE BARKEEPER", "INVITES YOU FOR A DRINK.")
            openDrinkChoice()
        case .reception:
            if !state.hasK1 {
                state.hasK1 = true
                Sound.shared.play(.key)
                hud.show("EXAMINE RECEPTION:", "THERE IS A KEY! (K1)")
            } else {
                hud.show("EXAMINE RECEPTION:", "NOTHING ELSE FOR ME HERE.")
            }
        case .door, .blueDoor:
            openDoor(idx)
        case .emergencyDoor:
            if state.hasED {
                Sound.shared.play(.door)
                hud.show("THE EMERGENCY DOOR OPENS...", "THERE IS NO WAY BACK!")
                let wait = SKAction.wait(forDuration: 1.2)
                run(.sequence([wait, .run { [weak self] in self?.advanceSection() }]))
                frozenT = 1.4
            } else {
                Sound.shared.play(.close)
                hud.show("EXAMINE EMERGENCY DOOR:", "LOCKED! THE PORTER HAS THE KEY.")
            }
        case .bomb:
            hud.show("THE BOMB! NOW...", "WHERE ARE MY NOTES?")
            let wait = SKAction.wait(forDuration: 1.4)
            run(.sequence([wait, .run { [weak self] in self?.startBombDefusal() }]))
            frozenT = 1.6
        }
    }

    // MARK: - Doors

    func openDoor(_ idx: Int) {
        var it = items[idx]
        let name = it.kind.rawValue
        if it.kind == .blueDoor && !state.hasK1 {
            Sound.shared.play(.close)
            hud.show("EXAMINE BLUE DOOR:", "LOCKED. THE RECEPTION HAS A KEY.")
            return
        }
        Sound.shared.play(.door)
        showDoorOpening(idx, open: true)

        switch it.doorContent {
        case .porter:
            it.doorContent = .nothing
            it.consumed = true
            items[idx] = it
            state.hasED = true
            Sound.shared.play(.key)
            showOccupant(Sprites.porter, "porter", at: idx)
            hud.show("THE PORTER! HE LIBERALLY", "HANDS YOU THE ED-KEY!")
            closeDoorLater(idx, after: 2.5)
        case .agent:
            it.doorContent = .nothing
            it.consumed = true
            items[idx] = it
            hud.show("EXAMINE \(name):", "A HOSTILE AGENT! SHOOT!")
            spawnDoorAgent(items[idx])
            closeDoorLater(idx, after: 0.8)
        case .woman:
            showOccupant(Sprites.woman, "woman", at: idx)
            hud.show("EXAMINE \(name): A WOMAN!", "CLOSE IT (?) OR LOOK (FIRE)...")
            womanIdx = idx
            womanT = 4.0
        case .nothing:
            hud.show("EXAMINE \(name):", it.consumed ? "THE ROOM IS EMPTY." : "THERE IS NOTHING BEHIND IT.")
            it.consumed = true
            items[idx] = it
            closeDoorLater(idx, after: 1.6)
        }
    }

    func showDoorOpening(_ idx: Int, open: Bool) {
        guard let node = itemNodes[items[idx].id],
              let sprite = node.children.first as? SKSpriteNode else { return }
        let it = items[idx]
        if open {
            sprite.texture = Pix.texture(doorOpenMap(), key: "doorOpen")
        } else {
            let map = it.kind == .blueDoor ? Sprites.blueDoor : Sprites.door
            let key = it.kind == .blueDoor ? "blueDoor" : "door"
            sprite.texture = Pix.texture(map, key: key)
        }
    }

    func doorOpenMap() -> [String] {
        var rows: [String] = []
        for y in 0..<26 {
            var row = ""
            for x in 0..<14 {
                row.append((x == 0 || x == 13 || y == 0 || y == 25) ? "9" : "0")
            }
            rows.append(row)
        }
        return rows
    }

    func showOccupant(_ map: [String], _ key: String, at idx: Int) {
        occupantNode?.removeFromParent()
        guard let node = itemNodes[items[idx].id] else { return }
        let s = Pix.sprite(map, key: key, scale: 2)
        s.zPosition = 0.5
        node.addChild(s)
        occupantNode = s
    }

    func closeDoorLater(_ idx: Int, after: Double) {
        let id = items[idx].id
        run(.sequence([.wait(forDuration: after), .run { [weak self] in
            guard let self = self else { return }
            if let i = self.items.firstIndex(where: { $0.id == id }) {
                self.occupantNode?.removeFromParent()
                self.occupantNode = nil
                self.showDoorOpening(i, open: false)
                Sound.shared.play(.close)
            }
        }]))
    }

    func spawnDoorAgent(_ it: Item) {
        let row = it.floor - state.section.firstFloor
        let node = SKSpriteNode(texture: Pix.texture(Sprites.agentStand, key: "aStand"))
        node.anchorPoint = CGPoint(x: 0.5, y: 0)
        node.zPosition = 6
        node.position = CGPoint(x: it.x, y: feetY(row))
        world.addChild(node)
        let a = HostileAgent(node: node, kind: .shooter, row: row, x: it.x,
                             speed: CGFloat(46 + state.sectionIndex * 6),
                             engage: CGFloat.random(in: 40...90))
        a.st = .aim
        a.t = 0.5
        agents.append(a)
    }

    /// Returns true when it consumed this frame's fire/examine press.
    @discardableResult
    func updateWomanDoor(_ dt: Double, input: InputState) -> Bool {
        guard let idx = womanIdx else { return false }
        womanT -= dt
        // FIRE = "automatic reaction": she undresses, costs 100 points
        if input.fire && !prevInput.fire {
            if let node = occupantNode {
                node.texture = Pix.texture(Sprites.womanUndressed, key: "womanU")
                node.size = node.texture!.size()
            }
            state.addScore(-100)
            Sound.shared.play(.money)
            hud.show("OH LA LA...", "THAT COSTS YOU 100 POINTS!")
            womanT = min(womanT, 1.6)
            womanIdx = nil
            closeDoorLater(idx, after: 1.6)
            return true
        }
        // EXAMINE again = politely close the door
        if input.examine && !prevInput.examine {
            womanIdx = nil
            closeDoorLater(idx, after: 0.05)
            hud.show("YOU CLOSE THE DOOR.", "A GENTLEMAN, AFTER ALL.")
            return true
        }
        if womanT <= 0 {
            womanIdx = nil
            closeDoorLater(idx, after: 0.05)
        }
        return false
    }

    // MARK: - Bribes ("Receive a secret tip")

    func updateBribe(_ dt: Double) {
        guard bribeT > 0 else { return }
        bribeT -= dt
        if bribeT <= 0 {
            bribeT = -1
            let unfound = state.unfoundStepsInSection()
            guard let step = unfound.randomElement(), let it = state.itemForStep(step) else {
                Sound.shared.play(.whisper)
                hud.show("PSST... A VOICE WHISPERS:", "'NO MORE SIGNS ON THIS SECTION.'")
                return
            }
            Sound.shared.play(.whisper)
            hud.show("PSST... A VOICE WHISPERS:",
                     "'CHECK THE \(it.kind.rawValue) ON FLOOR \(it.floor)!'")
        }
    }

    // MARK: - Progress

    func advanceSection() {
        state.enterNextSection()
        buildSection(announce: true)
        updateCamera(1)
    }

    func startBombDefusal() {
        let scene = BombScene(size: CGSize(width: GameConfig.sceneW, height: GameConfig.sceneH),
                              state: state)
        scene.scaleMode = .aspectFit
        view?.presentScene(scene, transition: .fade(with: .black, duration: 1.0))
    }
}
