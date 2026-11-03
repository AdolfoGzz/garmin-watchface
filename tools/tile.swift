// Tiles screenshots into one sheet for side-by-side comparison.
//   swift tools/tile.swift out.png COLUMNS CELL_PX a.png b.png ...
import Foundation; import CoreGraphics; import ImageIO; import UniformTypeIdentifiers
let a = CommandLine.arguments; let out = a[1]; let cols = Int(a[2])!; let cell = Int(a[3])!; let files = Array(a[4...])
let rows = (files.count + cols - 1) / cols
let ctx = CGContext(data: nil, width: cols*cell, height: rows*cell, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.interpolationQuality = .high
for (i, f) in files.enumerated() {
  let img = CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath: f) as CFURL, nil)!, 0, nil)!
  ctx.draw(img, in: CGRect(x: (i % cols)*cell, y: (rows - 1 - i / cols)*cell, width: cell, height: cell)) }
let dst = CGImageDestinationCreateWithURL(URL(fileURLWithPath: out) as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dst, ctx.makeImage()!, nil); CGImageDestinationFinalize(dst)
