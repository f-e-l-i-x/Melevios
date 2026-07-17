import SpriteKit

// Hostile agents, bullets and player death.
extension GameScene {

    // MARK: - Spawning

    func updateSpawner(_ dt: Double) {
        guard state.lives > 0 else { return }
        spawnT -= dt
        let s = state.sectionIndex
        let maxAgents = min(3, 1 + s / 3)
        guard spawnT <= 0, agents.count < maxAgents else { return }
        spawnT = max(2.2, 6.0 - 0.4 * Double(s)) + Double.random(in: 0...2)

        // "Agents do not come out of floors that you cannot see."
        var spots: [(row: Int, x: CGFloat)] = []
        for row in visibleRows() {
            let floor = state.section.firstFloor + row
            for it in items where it.floor == floor && it.kind == .curtain {
                // never right in front of the player at a curtain he faces
                if abs(it.x - px) > 46 || row != pRow {
                    spots.append((row, it.x))
                }
            }
            for shaft in shaftsOnRow(row) where abs(shaft.x - px) > 60 || row != pRow {
                spots.append((row, shaft.x + GameConfig.shaftW / 2 + 12))
            }
        }
        guard let spot = spots.randomElement() else { return }

        let roll = Int.random(in: 0..<100)
        let kind: HostileAgent.Kind = roll < 62 ? .shooter : (roll < 82 ? .ducker : .stabber)
        let node = SKSpriteNode(texture: Pix.texture(Sprites.agentStand, key: "aStand"))
        node.anchorPoint = CGPoint(x: 0.5, y: 0)
        node.zPosition = 6
        node.position = CGPoint(x: spot.x, y: feetY(spot.row))
        node.alpha = 0
        node.run(.fadeIn(withDuration: 0.25))
        world.addChild(node)

        // "The higher you get, the faster the agents are on the ball."
        let speed = CGFloat(42 + s * 6) + CGFloat.random(in: 0...14)
        let agent = HostileAgent(node: node, kind: kind, row: spot.row, x: spot.x,
                                 speed: speed, engage: CGFloat.random(in: 70...150))
        agents.append(agent)
    }

    // MARK: - AI

    func setAgentTexture(_ a: HostileAgent, _ map: [String], _ key: String) {
        a.node.texture = Pix.texture(map, key: key)
        a.node.size = a.node.texture!.size()
        a.node.xScale = 2 * a.facing
        a.node.yScale = 2
    }

    func updateAgents(_ dt: Double) {
        var keep: [HostileAgent] = []
        for a in agents {
            if a.st == .dying {
                if a.node.parent != nil { keep.append(a) }
                continue
            }
            // agents on floors that scrolled away just leave
            if !visibleRows().contains(a.row) {
                a.node.removeFromParent()
                continue
            }
            let sameRow = a.row == pRow && ridingCar == nil
            let dx = px - a.x
            a.facing = dx >= 0 ? 1 : -1
            a.t -= dt

            switch a.st {
            case .walk:
                let close = abs(dx) < a.engage
                if a.kind == .stabber || !close || !sameRow {
                    let step = a.speed * CGFloat(dt) * a.facing
                    a.x = walkClamped(from: a.x, dx: step, row: a.row, allowOpenShaft: false)
                    a.animT += dt
                    let f = Int(a.animT / 0.14) % 2
                    setAgentTexture(a, f == 0 ? Sprites.agentWalk1 : Sprites.agentWalk2,
                                    f == 0 ? "aWalk1" : "aWalk2")
                } else {
                    a.st = .aim
                    a.t = Double.random(in: 0.3...0.7)
                    a.ducked = a.kind == .ducker || (a.kind == .shooter && Int.random(in: 0..<5) == 0)
                    setAgentTexture(a, a.ducked ? Sprites.agentDuck : Sprites.agentStand,
                                    a.ducked ? "aDuck" : "aStand")
                }
                // stab kill
                if a.kind == .stabber && sameRow && abs(dx) < 13 && !jumping && invulnT <= 0 {
                    setAgentTexture(a, Sprites.agentStab, "aStab")
                    Sound.shared.play(.stab)
                    killPlayer(inElevator: false, reason: "STABBED!")
                    // killPlayer cleared the agents array — don't overwrite it below
                    return
                }
            case .aim:
                if a.t <= 0 {
                    a.st = .fire
                    a.t = 0.18
                    setAgentTexture(a, a.ducked ? Sprites.agentDuckShoot : Sprites.agentShoot,
                                    a.ducked ? "aDuckShoot" : "aShoot")
                    let h: CGFloat = a.ducked ? 12 : 26
                    spawnBullet(x: a.x + a.facing * 16, y: feetY(a.row) + h,
                                vx: a.facing * GameConfig.enemyBulletSpeed, fromPlayer: false)
                    Sound.shared.play(.enemyShot)
                }
            case .fire:
                if a.t <= 0 {
                    a.st = .pause
                    a.t = Double.random(in: 0.5...1.3)
                    setAgentTexture(a, a.ducked ? Sprites.agentDuck : Sprites.agentStand,
                                    a.ducked ? "aDuck" : "aStand")
                }
            case .pause:
                if a.t <= 0 {
                    a.st = .walk
                    a.engage = CGFloat.random(in: 60...150)
                }
            case .dying:
                break
            }
            a.node.position = CGPoint(x: a.x, y: feetY(a.row))
            keep.append(a)
        }
        agents = keep
    }

    func killAgent(_ a: HostileAgent) {
        a.st = .dying
        Sound.shared.play(.hit)
        state.addScore(state.dark ? 400 : 200)
        // "Shot agents fall to the ground and disappear in it."
        a.node.run(.sequence([
            .group([.rotate(byAngle: -.pi / 2, duration: 0.3),
                    .fadeAlpha(to: 0.7, duration: 0.3)]),
            .fadeOut(withDuration: 0.4),
            .removeFromParent(),
        ]))
    }

    // MARK: - Bullets

    func spawnBullet(x: CGFloat, y: CGFloat, vx: CGFloat, fromPlayer: Bool) {
        let n = Pix.rect(7, 2, fromPlayer ? "1" : "7")
        n.position = CGPoint(x: x, y: y)
        n.zPosition = 600
        world.addChild(n)
        bullets.append(Bullet(node: n, x: x, y: y, vx: vx, fromPlayer: fromPlayer))
    }

    func updateBullets(_ dt: Double) {
        let half = GameConfig.shaftW / 2
        for i in bullets.indices {
            guard !bullets[i].dead else { continue }
            let oldX = bullets[i].x
            bullets[i].x += bullets[i].vx * CGFloat(dt)
            let b = bullets[i]

            // walls
            if b.x < GameConfig.interiorMinX || b.x > GameConfig.interiorMaxX {
                bullets[i].dead = true
                continue
            }
            // shaft columns block shots unless the car happens to be in the way,
            // in which case the shot flies into the cab (and may hit the rider).
            let bulletRow = Int(floor(b.y / GameConfig.floorH))
            for shaft in shaftsOnRow(bulletRow) {
                let crossed = (oldX < shaft.x - half && b.x >= shaft.x - half)
                    || (oldX > shaft.x + half && b.x <= shaft.x + half)
                if crossed {
                    let car = carsOnShaft(shaft)
                    let carCovers = car.map { abs($0.y - (feetY(bulletRow) - GameConfig.slabH)) < 40 } ?? false
                    if !carCovers {
                        bullets[i].dead = true
                    }
                }
            }
            if bullets[i].dead { continue }

            if b.fromPlayer {
                for a in agents where a.st != .dying {
                    let h: CGFloat = a.ducked ? 20 : 36
                    let fy = feetY(a.row)
                    if abs(b.x - a.x) < 10 && b.y >= fy && b.y <= fy + h {
                        bullets[i].dead = true
                        killAgent(a)
                        break
                    }
                }
            } else if invulnT <= 0 {
                // note: an examining (kneeling) agent is NOT safe — classic peril
                let fy = playerFeetWorldY()
                let h: CGFloat = ducking ? 22 : 38
                if abs(b.x - px) < 10 && b.y >= fy && b.y <= fy + h {
                    let between = ridingCar != nil && !(ridingCar!.aligned(atRow: ridingCar!.nearestRow))
                    killPlayer(inElevator: between, reason: "YOU WERE HIT!")
                    // killPlayer cleared the bullets array — the loop range is stale
                    return
                }
            }
        }
        for b in bullets where b.dead { b.node.removeFromParent() }
        bullets.removeAll { $0.dead }
        for b in bullets { b.node.position = CGPoint(x: b.x, y: b.y) }
    }

    // MARK: - Death

    func killPlayer(inElevator: Bool, reason: String) {
        guard invulnT <= 0 else { return }
        Sound.shared.play(.die)
        state.lives -= 1
        // "It gets light again when you lose a life"
        if state.dark { setDark(false, silent: true) }

        if state.lives <= 0 {
            gameOver(win: false, reason: "NO AGENTS LEFT. \(reason)")
            return
        }

        // clear the field
        for a in agents { a.node.removeFromParent() }
        agents.removeAll()
        for b in bullets { b.node.removeFromParent() }
        bullets.removeAll()

        if inElevator, let car = ridingCar {
            // reappear on the entry floor, left of the elevator if possible
            car.occupied = false
            car.y = feetY(car.lowRow)
            car.targetRow = nil
            car.node.position = CGPoint(x: car.shaft.x, y: car.y)
            ridingCar = nil
            pRow = elevatorEntryRow
            let leftX = car.shaft.x - GameConfig.shaftW / 2 - 14
            px = leftX > GameConfig.interiorMinX + 8 ? leftX
                : car.shaft.x + GameConfig.shaftW / 2 + 14
        } else if let car = ridingCar {
            car.occupied = false
            ridingCar = nil
            pRow = car.nearestRow
            px = car.shaft.x + GameConfig.shaftW / 2 + 14
        }
        px = clampToFreeSpot(x: px, row: pRow)
        jumping = false; ducking = false; pJumpY = 0
        invulnT = 2.5
        spawnT = max(spawnT, 3)
        hud.show(reason, "\(state.lives) AGENTS LEFT. GO!")
        setPlayerTexture(Sprites.playerStand, "pStand")
        positionPlayer()
    }

    func setDark(_ on: Bool, silent: Bool = false) {
        state.dark = on
        darkOverlay.isHidden = !on
        for c in candleNodes {
            c.texture = Pix.texture(on ? Sprites.candleOut : Sprites.candle,
                                    key: on ? "candleOut" : "candle")
        }
        if !silent { Sound.shared.play(on ? .dark : .light) }
    }
}
