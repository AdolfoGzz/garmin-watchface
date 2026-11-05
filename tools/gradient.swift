// Writes the face's background glow as a PNG that is already in colors the
// fr965 screen can show (RGB565), dithered in x and y so there are no rings.
//
//   swift tools/gradient.swift out.png ACCENT [GLOW_PERCENT] [DITHER] [SIZE]
//
//   ACCENT        e.g. 0xE10600
//   GLOW_PERCENT  brightness at the center, percent of ACCENT (default 24,
//                 must match Theme.ACCENT_GLOW)
//   DITHER        bayer (default), ign (interleaved gradient noise) or none
//   SIZE          image width and height (default 454, the fr965 screen)
//
// Brightness falls with the square of the distance (same as Theme.glowAt):
// center * (1 - d^2 / r^2), black from r outward.
import Foundation; import CoreGraphics; import ImageIO; import UniformTypeIdentifiers

let a = CommandLine.arguments
let out = a[1]
let accent = Int(a[2].replacingOccurrences(of: "0x", with: ""), radix: 16)!
let glow = a.count > 3 ? Double(a[3])! : 24
let mode = a.count > 4 ? a[4] : "bayer"
let size = a.count > 5 ? Int(a[5])! : 454
let radius = Double(size / 2)
let center = Double(size / 2)

// Center color per channel, 0..255.
let base = [(accent >> 16) & 0xFF, (accent >> 8) & 0xFF, accent & 0xFF].map { Double($0) * glow / 100 }
// Spacing of displayable levels per channel: 5 bits red/blue, 6 bits green.
let steps = [8.0, 4.0, 8.0]

// 8x8 Bayer matrix, thresholds in (0, 1).
// Built by doubling: M(2n) = [[4M, 4M+2], [4M+3, 4M+1]].
var m = [[0]]
while m.count < 8 {
    let n = m.count
    var next = [[Int]](repeating: [Int](repeating: 0, count: 2 * n), count: 2 * n)
    for y in 0..<n { for x in 0..<n {
        next[y][x] = 4 * m[y][x]; next[y][x + n] = 4 * m[y][x] + 2
        next[y + n][x] = 4 * m[y][x] + 3; next[y + n][x + n] = 4 * m[y][x] + 1
    } }
    m = next
}
let bayer = m.map { $0.map { (Double($0) + 0.5) / 64 } }

func threshold(_ x: Int, _ y: Int) -> Double {
    switch mode {
    case "bayer": return bayer[y % 8][x % 8]
    case "ign":
        let f = 0.06711056 * Double(x) + 0.00583715 * Double(y)
        let g = 52.9829189 * (f - floor(f))
        return g - floor(g)
    default: return 0.5
    }
}

var pixels = [UInt8](repeating: 0, count: size * size * 4)
for y in 0..<size { for x in 0..<size {
    let dx = Double(x) - center, dy = Double(y) - center
    let d2 = (dx * dx + dy * dy) / (radius * radius)
    let left = max(0, 1 - d2)
    let t = threshold(x, y)
    let i = (y * size + x) * 4
    for c in 0..<3 {
        let v = base[c] * left / steps[c]
        var level = floor(v)
        if v - level > t { level += 1 }
        pixels[i + c] = UInt8(min(255, level * steps[c]))
    }
    pixels[i + 3] = 255
} }

let ctx = CGContext(data: &pixels, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4,
                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
let dst = CGImageDestinationCreateWithURL(URL(fileURLWithPath: out) as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dst, ctx.makeImage()!, nil); CGImageDestinationFinalize(dst)
