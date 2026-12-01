import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// Renders a clean, tightly cropped copy of the app icon for README use:
// rounded tile, transparent corners, no shadow, no outer padding.

let root = FileManager.default.currentDirectoryPath
let srcPath = root + "/tool/icon/app_icon.png"
let outPath = root + "/docs/assets/icon.png"

guard let srcImage = NSImage(contentsOfFile: srcPath) else {
    fatalError("cannot load source")
}
var srcRect = CGRect.zero
guard let src = srcImage.cgImage(forProposedRect: &srcRect, context: nil, hints: nil) else {
    fatalError("cannot get cgimage")
}

let bottom = CGColor(srgbRed: 253/255, green: 238/255, blue: 214/255, alpha: 1)
let mid1 = CGColor(srgbRed: 253/255, green: 242/255, blue: 224/255, alpha: 1)
let mid2 = CGColor(srgbRed: 254/255, green: 246/255, blue: 232/255, alpha: 1)
let top = CGColor(srgbRed: 254/255, green: 249/255, blue: 238/255, alpha: 1)
let srgb = CGColorSpace(name: CGColorSpace.sRGB)!

func drawGradient(_ ctx: CGContext, _ size: CGFloat) {
    let colors = [bottom, mid1, mid2, top] as CFArray
    let locs: [CGFloat] = [0.0, 0.32, 0.62, 1.0]
    guard let grad = CGGradient(colorsSpace: srgb, colors: colors, locations: locs) else {
        fatalError("gradient")
    }
    ctx.drawLinearGradient(
        grad,
        start: CGPoint(x: 0, y: 0),
        end: CGPoint(x: 0, y: size),
        options: []
    )
}

let size = 512
let canvas = CGFloat(size)
guard let ctx = CGContext(
    data: nil,
    width: size,
    height: size,
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: srgb,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else { fatalError("ctx") }
ctx.interpolationQuality = .high
ctx.setAllowsAntialiasing(true)

let radius = canvas * 0.224
let tile = CGPath(
    roundedRect: CGRect(x: 0, y: 0, width: canvas, height: canvas),
    cornerWidth: radius,
    cornerHeight: radius,
    transform: nil
)
ctx.saveGState()
ctx.addPath(tile)
ctx.clip()
drawGradient(ctx, canvas)
// Draw the source just inside its own squircle so its black corner pixels are
// replaced by the cream gradient instead of becoming dark specks.
let inset = canvas * 0.048
let innerRadius = canvas * 0.210
ctx.saveGState()
ctx.addPath(CGPath(
    roundedRect: CGRect(
        x: inset,
        y: inset,
        width: canvas - inset * 2,
        height: canvas - inset * 2
    ),
    cornerWidth: innerRadius,
    cornerHeight: innerRadius,
    transform: nil
))
ctx.clip()
ctx.draw(src, in: CGRect(x: 0, y: 0, width: canvas, height: canvas))
ctx.restoreGState()
ctx.restoreGState()

guard let image = ctx.makeImage() else { fatalError("image") }
let url = URL(fileURLWithPath: outPath)
try? FileManager.default.createDirectory(
    at: url.deletingLastPathComponent(),
    withIntermediateDirectories: true
)
guard let dest = CGImageDestinationCreateWithURL(
    url as CFURL,
    UTType.png.identifier as CFString,
    1,
    nil
) else { fatalError("destination") }
CGImageDestinationAddImage(dest, image, nil)
if !CGImageDestinationFinalize(dest) { fatalError("write") }
print("wrote \(outPath)")
