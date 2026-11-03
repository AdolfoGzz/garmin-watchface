// Reports how close the face's content comes to the round screen edge.
//   swift tools/edge.swift shot.png      (shot from tools/shot.sh)
// Below ~4 px means something is being cut off.
import Foundation; import CoreGraphics; import ImageIO
let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL, nil)!
let img = CGImageSourceCreateImageAtIndex(src, 0, nil)!
let w = img.width, h = img.height
let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w*4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
let p = ctx.data!.assumingMemoryBound(to: UInt8.self)
func lum(_ x: Int, _ y: Int) -> Int { let i = (y*w + x)*4; return (Int(p[i]) + Int(p[i+1]) + Int(p[i+2]))/3 }
// Screen disk edges: walk inward from each side until 6 black pixels in a row.
func edge(_ sx: Int, _ sy: Int, _ dx: Int, _ dy: Int) -> Int {
  var x = sx, y = sy, run = 0
  while run < 6 { if lum(x, y) < 25 { run += 1 } else { run = 0 }; x += dx; y += dy }
  return dx != 0 ? x - 6*dx : y - 6*dy }
let l = edge(0, h/2, 1, 0), r = edge(w-1, h/2, -1, 0), t = edge(w/2, 0, 0, 1), b = edge(w/2, h-1, 0, -1)
let cx = Double(l + r)/2, rad = Double(r - l)/2, cy = Double(t) + rad; _ = b
print("screen l \(l) r \(r) t \(t) b \(b) center (\(cx),\(cy)) radius \(rad)")
var worst = 0.0; var at = (0,0)
for y in 0..<h { for x in 0..<w where lum(x,y) > 60 {
  let d = hypot(Double(x)-cx, Double(y)-cy); if d < rad - 1 && d > worst { worst = d; at = (x,y) } } }
print(String(format: "closest content to edge: %.1f px from edge at (%d,%d)", rad - worst, at.0, at.1))
