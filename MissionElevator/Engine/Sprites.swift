import Foundation

/// All pixel-art string maps. Characters index the C64 palette in `Pal`.
/// Figures face RIGHT by default; flip with xScale = -1.
enum Sprites {

    // MARK: - The agent (player) — yellow suit, blue trousers

    static let playerStand: [String] = [
        "....9999....",
        "...999999...",
        "...9AAAA....",
        "...9A0AA....",
        "....AAA.....",
        "....777.....",
        "...77777....",
        "..7777777...",
        ".77.777.77..",
        ".7A.777.A7..",
        "..A.777.A...",
        "....666.....",
        "...66666....",
        "...66.66....",
        "...66.66....",
        "...66.66....",
        "...66.66....",
        "...66.66....",
        "..000.000...",
    ]

    static let playerWalk1: [String] = [
        "....9999....",
        "...999999...",
        "...9AAAA....",
        "...9A0AA....",
        "....AAA.....",
        "....777.....",
        "...77777....",
        "..7777777...",
        ".77.777.77..",
        ".7A.777.A7..",
        "..A.777.A...",
        "....666.....",
        "...66666....",
        "..66..66....",
        "..66...66...",
        ".66.....66..",
        ".66.....66..",
        "00.......00.",
    ]

    static let playerWalk2: [String] = [
        "....9999....",
        "...999999...",
        "...9AAAA....",
        "...9A0AA....",
        "....AAA.....",
        "....777.....",
        "...77777....",
        "..7777777...",
        ".77.777.77..",
        ".7A.777.A7..",
        "..A.777.A...",
        "....666.....",
        "...66666....",
        "...66.66....",
        "...66.66....",
        "...66.66....",
        "...66.66....",
        "...00.00....",
    ]

    static let playerJump: [String] = [
        "....9999....",
        "...999999...",
        "...9AAAA....",
        "...9A0AA....",
        "....AAA.....",
        "...7777.7...",
        "..777777....",
        ".7777777....",
        ".7A.777.....",
        "....666.....",
        "...66666....",
        "..66..66....",
        "..66..66....",
        "..00..00....",
    ]

    static let playerDuck: [String] = [
        "....9999....",
        "...999999...",
        "...9AAAA....",
        "...9A0AA....",
        "....AAA.....",
        "...77777....",
        ".777777777..",
        ".7A77777A7..",
        "..666666....",
        "..66..66....",
        "..00..00....",
    ]

    static let playerKneel: [String] = [
        "....9999....",
        "...999999...",
        "...9AAAA....",
        "...9A0AA....",
        "....AAA.....",
        "...7777.....",
        "..777777A...",
        ".77777777...",
        "..66666.....",
        "..66..66....",
        "..00...00...",
    ]

    static let playerShoot: [String] = [
        "....9999....",
        "...999999...",
        "...9AAAA....",
        "...9A0AA....",
        "....AAA.....",
        "....777.....",
        "...777777AA0",
        "..7777777...",
        ".77.777.....",
        ".7A.777.....",
        "....666.....",
        "...66666....",
        "...66.66....",
        "...66.66....",
        "...66.66....",
        "...66.66....",
        "...66.66....",
        "..000.000...",
    ]

    static let playerDuckShoot: [String] = [
        "....9999....",
        "...999999...",
        "...9AAAA....",
        "...9A0AA....",
        "....AAA.....",
        "...77777AA0.",
        ".777777777..",
        "..666666....",
        "..66..66....",
        "..00..00....",
    ]

    // MARK: - Hostile agents — trenchcoat and hat

    static let agentStand: [String] = [
        "...00000....",
        "..0000000...",
        "...AAAA.....",
        "...A0AA.....",
        "....AAA.....",
        "...BBBB.....",
        "..BBBBBB....",
        ".BB.BBB.BB..",
        ".BA.BBB.AB..",
        "..A.BBB.A...",
        "...BBBBB....",
        "...BBBBB....",
        "...BB.BB....",
        "...BB.BB....",
        "...BB.BB....",
        "...BB.BB....",
        "...BB.BB....",
        "..00...00...",
    ]

    static let agentWalk1: [String] = [
        "...00000....",
        "..0000000...",
        "...AAAA.....",
        "...A0AA.....",
        "....AAA.....",
        "...BBBB.....",
        "..BBBBBB....",
        ".BB.BBB.BB..",
        ".BA.BBB.AB..",
        "..A.BBB.A...",
        "...BBBBB....",
        "..BB..BB....",
        "..BB...BB...",
        ".BB.....BB..",
        ".BB.....BB..",
        "00.......00.",
    ]

    static let agentWalk2: [String] = [
        "...00000....",
        "..0000000...",
        "...AAAA.....",
        "...A0AA.....",
        "....AAA.....",
        "...BBBB.....",
        "..BBBBBB....",
        ".BB.BBB.BB..",
        ".BA.BBB.AB..",
        "..A.BBB.A...",
        "...BBBBB....",
        "...BBBBB....",
        "...BB.BB....",
        "...BB.BB....",
        "...BB.BB....",
        "...00.00....",
    ]

    static let agentShoot: [String] = [
        "...00000....",
        "..0000000...",
        "...AAAA.....",
        "...A0AA.....",
        "....AAA.....",
        "...BBBB.....",
        "..BBBBBBAA0.",
        ".BB.BBB.....",
        ".BA.BBB.....",
        "..A.BBB.....",
        "...BBBBB....",
        "...BBBBB....",
        "...BB.BB....",
        "...BB.BB....",
        "...BB.BB....",
        "...BB.BB....",
        "...BB.BB....",
        "..00...00...",
    ]

    static let agentDuck: [String] = [
        "...00000....",
        "..0000000...",
        "...AAAA.....",
        "...A0AA.....",
        "....AAA.....",
        "...BBBB.....",
        ".BBBBBBBBB..",
        ".BABBBBBAB..",
        "..BBBBBB....",
        "..BB..BB....",
        "..00..00....",
    ]

    static let agentDuckShoot: [String] = [
        "...00000....",
        "..0000000...",
        "...AAAA.....",
        "...A0AA.....",
        "....AAA.....",
        "...BBBBBAA0.",
        ".BBBBBBBBB..",
        "..BBBBBB....",
        "..BB..BB....",
        "..00..00....",
    ]

    static let agentStab: [String] = [
        "...00000....",
        "..0000000...",
        "...AAAA.....",
        "...A0AA.....",
        "....AAA.....",
        "...BBBB.....",
        "..BBBBBBA11.",
        ".BB.BBB.....",
        ".BA.BBB.....",
        "..A.BBB.....",
        "...BBBBB....",
        "...BBBBB....",
        "...BB.BB....",
        "...BB.BB....",
        "...BB.BB....",
        "...BB.BB....",
        "...BB.BB....",
        "..00...00...",
    ]

    // MARK: - People behind doors

    static let woman: [String] = [
        "....777.....",
        "...77777....",
        "...7AAA7....",
        "...7A0A7....",
        "....AAA.....",
        "....222.....",
        "...22222....",
        "..2222222...",
        ".A2222222A..",
        "...22222....",
        "..2222222...",
        ".222222222..",
        ".222222222..",
        "....A.A.....",
        "....A.A.....",
        "...00.00....",
    ]

    static let womanUndressed: [String] = [
        "....777.....",
        "...77777....",
        "...7AAA7....",
        "...7A0A7....",
        "....AAA.....",
        "....AAA.....",
        "...A111A....",
        "..A.AAA.A...",
        "..A.AAA.A...",
        "....AAA.....",
        "....111.....",
        "....AAA.....",
        "...AA.AA....",
        "...AA.AA....",
        "...00.00....",
    ]

    static let porter: [String] = [
        "...6666.....",
        "..666666....",
        "...AAAA.....",
        "...A0AA.....",
        "....AAA.....",
        "...6666.....",
        "..667666....",
        ".66.676.66..",
        ".6A.667.A6..",
        "..A.666.A...",
        "...00000....",
        "...00000....",
        "...00.00....",
        "...00.00....",
        "...00.00....",
        "..00...00...",
    ]

    // MARK: - Furniture

    static let candle: [String] = [
        "..77..",
        ".7887.",
        "..11..",
        "..11..",
        ".8888.",
        "..88..",
        ".8888.",
    ]

    static let candleOut: [String] = [
        "......",
        "......",
        "..11..",
        "..11..",
        ".8888.",
        "..88..",
        ".8888.",
    ]

    static let painting: [String] = [
        "7777777777777777",
        "7899888888899887",
        "7896668888866687",
        "7899666886666987",
        "7889966666699887",
        "7888899999988887",
        "7885588888855887",
        "7888888888888887",
        "7777777777777777",
    ]

    static let plant: [String] = [
        "......5D........",
        "....555555......",
        "...5D5555D5.....",
        "..55555D55555...",
        "...D55555555....",
        "....55D5555.....",
        ".....55555......",
        "......555.......",
        ".....88888......",
        "....8888888.....",
        "....8888888.....",
        ".....88888......",
    ]

    static let chair: [String] = [
        "..2222........",
        "..2222........",
        "..2222........",
        "..2222222222..",
        "..2222222222..",
        "..2222222222..",
        "..99.......99.",
        "..99.......99.",
    ]

    static let table: [String] = [
        "9999999999999999",
        "9999999999999999",
        ".99..........99.",
        ".99..........99.",
        ".99..........99.",
        ".99..........99.",
    ]

    static let clock: [String] = [
        ".9999999999.",
        ".9999999999.",
        ".9111111119.",
        ".9110011019.",
        ".9111111119.",
        ".9999999999.",
        ".9900000099.",
        ".9907777099.",
        ".9900770099.",
        ".9900770099.",
        ".9907777099.",
        ".9900000099.",
        ".9999999999.",
        ".9999999999.",
        "999999999999",
    ]

    static let socket: [String] = [
        "FFFFFFFF",
        "F111111F",
        "F1011011",
        "F111111F",
        "FFFFFFFF",
    ]

    static let fireHose: [String] = [
        "222222222222",
        "211111111112",
        "21.111111.12",
        "21.1....1.12",
        "21.1.22.1.12",
        "21.1....1.12",
        "21.111111.12",
        "211111111112",
        "222222222222",
    ]

    static let bomb: [String] = [
        "....2222222222222...",
        "....2222222222222...",
        "....0000000000000...",
        "....2222222222222...",
        "....2222222222222...",
        "....0000000000000...",
        "....2222222222222...",
        "......11111111......",
        "......10000001......",
        "......10220001......",
        "......11111111......",
    ]

    static let flambeau: [String] = [
        ".7..7.",
        ".8..8.",
        ".9889.",
        "..99..",
    ]

    // MARK: - Generated furniture

    static func doorMap(body: Character, frame: Character, knob: Character) -> [String] {
        var rows: [String] = []
        let w = 14, h = 26
        for y in 0..<h {
            var row = ""
            for x in 0..<w {
                var c: Character = body
                if x == 0 || x == w - 1 || y == 0 || y == h - 1 { c = frame }
                // two recessed panels
                else if (3...10).contains(x),
                        (4...10).contains(y) || (14...20).contains(y),
                        x == 3 || x == 10 || y == 4 || y == 10 || y == 14 || y == 20 {
                    c = frame
                }
                if x == 2 && (12...13).contains(y) { c = knob }
                row.append(c)
            }
            rows.append(row)
        }
        return rows
    }

    static let door = doorMap(body: "8", frame: "9", knob: "7")
    static let blueDoor = doorMap(body: "6", frame: "0", knob: "1")
    static let emergencyDoor = doorMap(body: "2", frame: "0", knob: "1")

    static func curtainMap() -> [String] {
        var rows: [String] = []
        rows.append("8888888888888888")
        for y in 0..<28 {
            var row = ""
            for x in 0..<16 {
                let fold = (x % 4 == 3)
                var c: Character = fold ? "0" : "2"
                if y > 22 && (x + y) % 3 == 0 { c = "0" }
                row.append(c)
            }
            rows.append(row)
        }
        rows.append(".00.00.00.00.00.")
        return rows
    }
    static let curtain = curtainMap()

    static func columnMap() -> [String] {
        var rows: [String] = []
        rows.append("CCCCCCCCCC")
        rows.append("FFFFFFFFFF")
        for _ in 0..<26 {
            rows.append(".FCFFCFFC.")
        }
        rows.append("FFFFFFFFFF")
        rows.append("CCCCCCCCCC")
        return rows
    }
    static let column = columnMap()

    static func windowMap() -> [String] {
        var rows: [String] = []
        let w = 14, h = 16
        for y in 0..<h {
            var row = ""
            for x in 0..<w {
                var c: Character = "6"
                if x == 0 || x == w - 1 || y == 0 || y == h - 1 { c = "3" }
                if x == w / 2 || y == h / 2 { c = "3" }
                if (x + y) % 7 == 3 && c == "6" { c = "E" }
                row.append(c)
            }
            rows.append(row)
        }
        return rows
    }
    static let window = windowMap()

    static func deskMap(bottles: Bool) -> [String] {
        var rows: [String] = []
        if bottles {
            rows.append(".....5..2..7....................")
            rows.append(".....5..2..7....................")
            rows.append(".....5..2..7....................")
        } else {
            rows.append("...............77...............")
            rows.append("..............7777..............")
            rows.append("...............99...............")
        }
        rows.append(String(repeating: "9", count: 32))
        rows.append(String(repeating: "9", count: 32))
        for y in 0..<10 {
            var row = ""
            for x in 0..<32 {
                var c: Character = "8"
                if x == 0 || x == 31 { c = "9" }
                if (x % 8 == 4) && y > 1 { c = "9" }
                row.append(c)
            }
            rows.append(row)
        }
        rows.append(String(repeating: "9", count: 32))
        return rows
    }
    static let reception = deskMap(bottles: false)
    static let bar = deskMap(bottles: true)
}
