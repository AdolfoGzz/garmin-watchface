// Crops a simulator window capture to the watch screen.
//   swift tools/crop.swift window.png out.png
import Foundation; import CoreGraphics; import ImageIO; import UniformTypeIdentifiers

let args = CommandLine.arguments
let img = CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath: args[1]) as CFURL, nil)!, 0, nil)!
// Screen position in a 1x capture of the fr965 window (682px wide); scaled for retina.
let crop = CGRect(x: 111, y: 247, width: 460, height: 460)
let k = CGFloat(img.width) / 682
let cut = img.cropping(to: CGRect(x: crop.minX * k, y: crop.minY * k, width: crop.width * k, height: crop.height * k))!
let ctx = CGContext(data: nil, width: 460, height: 460, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.interpolationQuality = .high
ctx.draw(cut, in: CGRect(x: 0, y: 0, width: 460, height: 460))
let dst = CGImageDestinationCreateWithURL(URL(fileURLWithPath: args[2]) as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dst, ctx.makeImage()!, nil); CGImageDestinationFinalize(dst)
