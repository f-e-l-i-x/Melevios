import SpriteKit

/// The Commodore 64 palette (Pepto approximation), addressed by single characters
/// used in the sprite string maps. "." is transparent.
enum Pal {
    static let rgba: [Character: (UInt8, UInt8, UInt8, UInt8)] = [
        ".": (0, 0, 0, 0),           // transparent
        "0": (0, 0, 0, 255),         // black
        "1": (255, 255, 255, 255),   // white
        "2": (136, 57, 50, 255),     // red
        "3": (103, 182, 189, 255),   // cyan
        "4": (139, 63, 150, 255),    // purple
        "5": (85, 160, 73, 255),     // green
        "6": (64, 49, 141, 255),     // blue
        "7": (191, 206, 114, 255),   // yellow
        "8": (139, 84, 41, 255),     // orange
        "9": (87, 66, 0, 255),       // brown
        "A": (184, 105, 98, 255),    // light red (skin)
        "B": (80, 80, 80, 255),      // dark grey
        "C": (120, 120, 120, 255),   // grey
        "D": (148, 224, 137, 255),   // light green
        "E": (120, 105, 196, 255),   // light blue
        "F": (159, 159, 159, 255),   // light grey
    ]

    static func color(_ c: Character) -> SKColor {
        let v = rgba[c] ?? (255, 255, 255, 255)
        return SKColor(red: CGFloat(v.0) / 255, green: CGFloat(v.1) / 255,
                       blue: CGFloat(v.2) / 255, alpha: CGFloat(v.3) / 255)
    }
}

/// Builds crisp SKTextures from string pixel maps and renders retro text
/// with an embedded 5x7 pixel font. Everything is cached.
enum Pix {
    private static var textureCache: [String: SKTexture] = [:]

    static func texture(_ rows: [String], key: String) -> SKTexture {
        if let t = textureCache[key] { return t }
        let h = rows.count
        let w = rows.map { $0.count }.max() ?? 1
        var buf = [UInt8](repeating: 0, count: w * h * 4)
        for (y, row) in rows.enumerated() {
            for (x, ch) in row.enumerated() {
                let v = Pal.rgba[ch] ?? (0, 0, 0, 0)
                let i = (y * w + x) * 4
                buf[i] = v.0; buf[i + 1] = v.1; buf[i + 2] = v.2; buf[i + 3] = v.3
            }
        }
        let cs = CGColorSpaceCreateDeviceRGB()
        let info = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        let img: CGImage? = buf.withUnsafeMutableBytes { ptr in
            let ctx = CGContext(data: ptr.baseAddress, width: w, height: h,
                                bitsPerComponent: 8, bytesPerRow: w * 4,
                                space: cs, bitmapInfo: info.rawValue)
            return ctx?.makeImage()
        }
        let tex: SKTexture
        if let img = img {
            tex = SKTexture(cgImage: img)
        } else {
            tex = SKTexture()
        }
        tex.filteringMode = .nearest
        textureCache[key] = tex
        return tex
    }

    /// Bottom-center anchored sprite from a pixel map, scaled up.
    static func sprite(_ rows: [String], key: String, scale: CGFloat = 2) -> SKSpriteNode {
        let n = SKSpriteNode(texture: texture(rows, key: key))
        n.anchorPoint = CGPoint(x: 0.5, y: 0)
        n.setScale(scale)
        return n
    }

    // MARK: - 5x7 pixel font

    static let glyphs: [Character: [String]] = [
        "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
        "B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
        "C": ["01110", "10001", "10000", "10000", "10000", "10001", "01110"],
        "D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
        "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
        "F": ["11111", "10000", "10000", "11110", "10000", "10000", "10000"],
        "G": ["01110", "10001", "10000", "10111", "10001", "10001", "01111"],
        "H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
        "I": ["01110", "00100", "00100", "00100", "00100", "00100", "01110"],
        "J": ["00111", "00010", "00010", "00010", "00010", "10010", "01100"],
        "K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
        "L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
        "M": ["10001", "11011", "10101", "10101", "10001", "10001", "10001"],
        "N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
        "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
        "P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
        "Q": ["01110", "10001", "10001", "10001", "10101", "10010", "01101"],
        "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
        "S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
        "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
        "U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
        "V": ["10001", "10001", "10001", "10001", "10001", "01010", "00100"],
        "W": ["10001", "10001", "10001", "10101", "10101", "10101", "01010"],
        "X": ["10001", "10001", "01010", "00100", "01010", "10001", "10001"],
        "Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
        "Z": ["11111", "00001", "00010", "00100", "01000", "10000", "11111"],
        "0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"],
        "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
        "2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
        "3": ["01110", "10001", "00001", "00110", "00001", "10001", "01110"],
        "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
        "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
        "6": ["00110", "01000", "10000", "11110", "10001", "10001", "01110"],
        "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
        "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
        "9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
        " ": ["00000", "00000", "00000", "00000", "00000", "00000", "00000"],
        ".": ["00000", "00000", "00000", "00000", "00000", "01100", "01100"],
        ",": ["00000", "00000", "00000", "00000", "00110", "00100", "01000"],
        ":": ["00000", "01100", "01100", "00000", "01100", "01100", "00000"],
        ";": ["00000", "01100", "01100", "00000", "01100", "00100", "01000"],
        "!": ["00100", "00100", "00100", "00100", "00100", "00000", "00100"],
        "?": ["01110", "10001", "00001", "00110", "00100", "00000", "00100"],
        "'": ["00100", "00100", "01000", "00000", "00000", "00000", "00000"],
        "-": ["00000", "00000", "00000", "01110", "00000", "00000", "00000"],
        "+": ["00000", "00100", "00100", "11111", "00100", "00100", "00000"],
        "/": ["00001", "00010", "00010", "00100", "01000", "01000", "10000"],
        "(": ["00010", "00100", "01000", "01000", "01000", "00100", "00010"],
        ")": ["01000", "00100", "00010", "00010", "00010", "00100", "01000"],
        "=": ["00000", "00000", "11111", "00000", "11111", "00000", "00000"],
        "*": ["00000", "10101", "01110", "11111", "01110", "10101", "00000"],
        "→": ["00000", "00100", "00010", "11111", "00010", "00100", "00000"],
        "←": ["00000", "00100", "01000", "11111", "01000", "00100", "00000"],
        "↑": ["00100", "01110", "10101", "00100", "00100", "00100", "00100"],
        "↓": ["00100", "00100", "00100", "00100", "10101", "01110", "00100"],
        "♥": ["00000", "01010", "11111", "11111", "01110", "00100", "00000"],
        "▶": ["01000", "01100", "01110", "01111", "01110", "01100", "01000"],
        "◀": ["00010", "00110", "01110", "11110", "01110", "00110", "00010"],
        "█": ["11111", "11111", "11111", "11111", "11111", "11111", "11111"],
    ]

    /// Renders a text string into a single texture using the pixel font.
    /// `color` is a palette character. Anchor is (0, 0) = bottom-left.
    static func text(_ s: String, color: Character = "1", scale: CGFloat = 1) -> SKSpriteNode {
        let up = s.uppercased()
        let key = "T|\(color)|\(up)"
        let tex: SKTexture
        if let t = cachedTextTexture(key) {
            tex = t
        } else {
            let chars = Array(up)
            let w = max(1, chars.count * 6 - 1)
            var rows = [String](repeating: "", count: 7)
            for y in 0..<7 {
                var line = ""
                for (i, ch) in chars.enumerated() {
                    let g = glyphs[ch] ?? glyphs["?"]!
                    for bit in g[y] {
                        line.append(bit == "1" ? color : ".")
                    }
                    if i < chars.count - 1 { line.append(".") }
                }
                while line.count < w { line.append(".") }
                rows[y] = line
            }
            tex = texture(rows, key: key)
        }
        let n = SKSpriteNode(texture: tex)
        n.anchorPoint = CGPoint(x: 0, y: 0)
        n.setScale(scale)
        return n
    }

    private static func cachedTextTexture(_ key: String) -> SKTexture? {
        return textureCache[key]
    }

    /// Width in points of a rendered text string at a given scale.
    static func textWidth(_ s: String, scale: CGFloat = 1) -> CGFloat {
        return CGFloat(max(1, s.count * 6 - 1)) * scale
    }

    /// Convenience: text node centered horizontally on x.
    static func centeredText(_ s: String, color: Character = "1",
                             scale: CGFloat = 1, x: CGFloat, y: CGFloat) -> SKSpriteNode {
        let n = text(s, color: color, scale: scale)
        n.position = CGPoint(x: x - textWidth(s, scale: scale) / 2, y: y)
        return n
    }

    /// A plain filled rect node (crisp, no texture).
    static func rect(_ w: CGFloat, _ h: CGFloat, _ color: Character,
                     alpha: CGFloat = 1) -> SKSpriteNode {
        let n = SKSpriteNode(color: Pal.color(color), size: CGSize(width: w, height: h))
        n.alpha = alpha
        return n
    }
}
