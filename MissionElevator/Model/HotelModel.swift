import Foundation
import CoreGraphics

enum GameConfig {
    static let sceneW: CGFloat = 480
    static let sceneH: CGFloat = 270
    static let hudH: CGFloat = 46
    static let floorH: CGFloat = 74
    static let slabH: CGFloat = 6
    static let wallW: CGFloat = 18
    static let interiorMinX: CGFloat = 24
    static let interiorMaxX: CGFloat = 456
    static let shaftW: CGFloat = 38
    static let floorsTotal = 62
    static let sectionFloors: [Int] = [7, 7, 7, 7, 7, 7, 7, 7, 6]
    static let startLives = 8
    static let startCountdown = 999
    static let countdownTick = 1.8      // seconds per countdown unit
    static let playerSpeed: CGFloat = 92
    static let bulletSpeed: CGFloat = 280
    static let enemyBulletSpeed: CGFloat = 190
    static let elevatorSpeed: CGFloat = 66
}

/// Deterministic RNG so a whole game run is reproducible from one seed.
struct SplitMix64: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state = state &+ 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

enum Dir: Int, CaseIterable {
    case left = 0, right, up, down
    var arrow: String { ["←", "→", "↑", "↓"][rawValue] }
    var word: String { ["LEFT", "RIGHT", "UP", "DOWN"][rawValue] }
}

enum ItemKind: String {
    case door = "DOOR"
    case blueDoor = "BLUE DOOR"
    case curtain = "CURTAIN"
    case candle = "CANDLE"
    case painting = "PAINTING"
    case plant = "PLANT"
    case chair = "CHAIR"
    case table = "TABLE"
    case clock = "CLOCK"
    case socket = "SOCKET"
    case fireHose = "FIRE HOSE"
    case column = "COLUMN"
    case reception = "RECEPTION"
    case bar = "BAR"
    case emergencyDoor = "EMERGENCY DOOR"
    case bomb = "BOMB"

    /// Kinds that may secretly carry one of the 18 direction signs.
    var canHideHint: Bool {
        switch self {
        case .curtain, .candle, .plant, .chair, .clock, .column: return true
        default: return false
        }
    }
}

enum DoorContent { case nothing, woman, agent, porter }

struct Item {
    let id: Int
    let kind: ItemKind
    let x: CGFloat          // center x in scene coords
    let floor: Int          // global floor number, 1-based
    var hintStep: Int?      // 0..17 index into the bomb code
    var doorContent: DoorContent = .nothing
    var consumed = false    // one-shot payloads already taken
}

struct Shaft {
    let x: CGFloat          // center x
    let lowFloor: Int       // global floors served (inclusive)
    let highFloor: Int
}

struct Section {
    let index: Int          // 0..8
    let firstFloor: Int     // global, 1-based
    let floorCount: Int
    var shafts: [Shaft]
    var items: [Item]
    var lastFloor: Int { firstFloor + floorCount - 1 }
}

struct BombPuzzle {
    let cols = 7
    let rows = 5
    var startCol = 0
    var startRow = 0
    var steps: [Dir] = []   // 18 directions; applying all from start = correct button

    var endCell: (col: Int, row: Int) {
        var c = startCol, r = startRow
        for d in steps {
            switch d {
            case .left: c -= 1
            case .right: c += 1
            case .up: r -= 1
            case .down: r += 1
            }
        }
        return (c, r)
    }
}

/// Builds a fresh randomized hotel: sections, elevator shafts, furniture,
/// hidden signs, porter placement and the bomb keypad code.
enum HotelGenerator {

    static func makePuzzle(rng: inout SplitMix64) -> BombPuzzle {
        var p = BombPuzzle()
        p.startCol = Int.random(in: 1...5, using: &rng)
        p.startRow = Int.random(in: 1...3, using: &rng)
        var c = p.startCol, r = p.startRow
        for _ in 0..<18 {
            var options: [Dir] = []
            if c > 0 { options.append(.left) }
            if c < p.cols - 1 { options.append(.right) }
            if r > 0 { options.append(.up) }
            if r < p.rows - 1 { options.append(.down) }
            let d = options.randomElement(using: &rng)!
            p.steps.append(d)
            switch d {
            case .left: c -= 1
            case .right: c += 1
            case .up: r -= 1
            case .down: r += 1
            }
        }
        return p
    }

    static func makeSections(puzzle: BombPuzzle, rng: inout SplitMix64) -> [Section] {
        var sections: [Section] = []
        var firstFloor = 1
        var nextItemId = 1

        for s in 0..<GameConfig.sectionFloors.count {
            let count = GameConfig.sectionFloors[s]
            let lastFloor = firstFloor + count - 1

            // ---- Elevator shafts: chain of overlapping shafts guarantees a
            // route from the bottom to the top floor of the section.
            var xOptions: [CGFloat] = [70, 145, 240, 335, 410]
            xOptions.shuffle(using: &rng)
            var shafts: [Shaft] = []
            var reach = firstFloor
            while reach < lastFloor && !xOptions.isEmpty {
                let x = xOptions.removeFirst()
                let low = shafts.isEmpty ? firstFloor
                    : Int.random(in: max(firstFloor, reach - 2)...reach, using: &rng)
                let span = Int.random(in: 2...4, using: &rng)
                // every shaft must extend the reachable range or the top
                // floor (emergency door / bomb) could become unreachable
                let high = min(lastFloor, max(reach + 1, low + span))
                shafts.append(Shaft(x: x, lowFloor: low, highFloor: high))
                reach = max(reach, high)
            }
            if let x = xOptions.first, Bool.random(using: &rng) {
                // one bonus shaft for dodging
                let low = Int.random(in: firstFloor...max(firstFloor, lastFloor - 2), using: &rng)
                let high = min(lastFloor, low + Int.random(in: 2...4, using: &rng))
                shafts.append(Shaft(x: x, lowFloor: low, highFloor: high))
            }

            // ---- Furniture slots per floor, avoiding shaft columns.
            var items: [Item] = []
            func shaftsOn(_ floor: Int) -> [Shaft] {
                shafts.filter { floor >= $0.lowFloor && floor <= $0.highFloor }
            }
            func freeSlots(_ floor: Int) -> [CGFloat] {
                var slots: [CGFloat] = []
                var x = GameConfig.interiorMinX + 22
                let blocked = shaftsOn(floor).map { $0.x }
                while x < GameConfig.interiorMaxX - 20 {
                    let clear = blocked.allSatisfy { abs($0 - x) > GameConfig.shaftW / 2 + 16 }
                    if clear { slots.append(x) }
                    x += 36
                }
                return slots.shuffled(using: &rng)
            }

            var hintCapable: [Int] = []   // indices into items
            var blueDoorIdx: [Int] = []
            var hasBar = false

            for floor in firstFloor...lastFloor {
                var slots = freeSlots(floor)

                func place(_ kind: ItemKind) {
                    guard !slots.isEmpty else { return }
                    let x = slots.removeFirst()
                    // wide furniture eats its neighbouring slots
                    if kind == .reception || kind == .bar {
                        slots.removeAll { abs($0 - x) < 46 }
                    }
                    var it = Item(id: nextItemId, kind: kind, x: x, floor: floor)
                    nextItemId += 1
                    if kind == .door {
                        let roll = Int.random(in: 0..<100, using: &rng)
                        it.doorContent = roll < 30 ? .woman : (roll < 65 ? .agent : .nothing)
                    }
                    if kind == .blueDoor {
                        let roll = Int.random(in: 0..<100, using: &rng)
                        it.doorContent = roll < 40 ? .woman : (roll < 75 ? .agent : .nothing)
                        blueDoorIdx.append(items.count)
                    }
                    if kind.canHideHint { hintCapable.append(items.count) }
                    items.append(it)
                }

                // Fixed placements first
                if floor == firstFloor { place(.reception) }
                if floor == lastFloor {
                    if s == GameConfig.sectionFloors.count - 1 {
                        place(.bomb)
                    } else {
                        place(.emergencyDoor)
                    }
                }

                // Random fill
                let fillCount = min(slots.count, Int.random(in: 4...6, using: &rng))
                for _ in 0..<fillCount {
                    let roll = Int.random(in: 0..<100, using: &rng)
                    let kind: ItemKind
                    switch roll {
                    case 0..<16: kind = .door
                    case 16..<26: kind = .blueDoor
                    case 26..<42: kind = .curtain
                    case 42..<52: kind = .candle
                    case 52..<60: kind = .painting
                    case 60..<68: kind = .plant
                    case 68..<75: kind = .chair
                    case 75..<82: kind = .column
                    case 82..<88: kind = .clock
                    case 88..<92: kind = .table
                    case 92..<95: kind = .socket
                    case 95..<97: kind = .fireHose
                    default:
                        if !hasBar { kind = .bar; hasBar = true } else { kind = .curtain }
                    }
                    place(kind)
                }
            }

            // Guarantee at least one blue door (the porter must live somewhere).
            if blueDoorIdx.isEmpty {
                if let i = items.firstIndex(where: { $0.kind == .door }) {
                    items[i] = Item(id: items[i].id, kind: .blueDoor,
                                    x: items[i].x, floor: items[i].floor)
                    blueDoorIdx.append(i)
                } else {
                    let it = Item(id: nextItemId, kind: .blueDoor,
                                  x: GameConfig.interiorMaxX - 40, floor: firstFloor)
                    nextItemId += 1
                    blueDoorIdx.append(items.count)
                    items.append(it)
                }
            }
            if let pIdx = blueDoorIdx.shuffled(using: &rng).first {
                items[pIdx].doorContent = .porter
            }

            // Hide this section's two signs (steps 2s and 2s+1).
            // Both MUST exist somewhere or the bomb code becomes unwinnable.
            let picks = hintCapable.shuffled(using: &rng)
            var assigned = 0
            if picks.count >= 1 { items[picks[0]].hintStep = s * 2; assigned += 1 }
            if picks.count >= 2 { items[picks[1]].hintStep = s * 2 + 1; assigned += 1 }
            while assigned < 2 {
                let step = s * 2 + assigned
                let floor = Int.random(in: firstFloor...lastFloor, using: &rng)
                let it = Item(id: nextItemId, kind: .curtain,
                              x: GameConfig.interiorMinX + 30
                                + CGFloat(assigned) * 26,
                              floor: floor, hintStep: step)
                nextItemId += 1
                items.append(it)
                assigned += 1
            }

            sections.append(Section(index: s, firstFloor: firstFloor, floorCount: count,
                                    shafts: shafts, items: items))
            firstFloor += count
        }
        return sections
    }
}
