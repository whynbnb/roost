import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let root = FileManager.default.currentDirectoryPath
let srcPath = root + "/tool/icon/app_icon.png"

guard let srcImage = NSImage(contentsOfFile: srcPath) else {
    fatalError("cannot load source")
}
var srcRect = CGRect.zero
guard let src = srcImage.cgImage(forProposedRect: &srcRect, context: nil, hints: nil) else {
    fatalError("cannot get cgimage")
}

// Brand colors sampled from the source background edges.
let bottom = CGColor(srgbRed: 253/255, green: 238/255, blue: 214/255, alpha: 1)
let mid1 = CGColor(srgbRed: 253/255, green: 242/255, blue: 224/255, alpha: 1)
let mid2 = CGColor(srgbRed: 254/255, green: 246/255, blue: 232/255, alpha: 1)
let top = CGColor(srgbRed: 254/255, green: 249/255, blue: 238/255, alpha: 1)
let creamFill = CGColor(srgbRed: 254/255, green: 246/255, blue: 232/255, alpha: 1)
let srgb = CGColorSpace(name: CGColorSpace.sRGB)!

func makeContext(_ size: Int, opaque: Bool) -> CGContext {
    let info = opaque
        ? CGImageAlphaInfo.noneSkipLast.rawValue
        : CGImageAlphaInfo.premultipliedLast.rawValue
    guard let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: srgb,
        bitmapInfo: info
    ) else { fatalError("ctx") }
    ctx.interpolationQuality = .high
    ctx.setAllowsAntialiasing(true)
    return ctx
}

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

/// Full-bleed cream square: fill gradient, then draw the source clipped just
/// inside its own rounded edge. Small black corners disappear into the cream.
func drawFullBleed(_ ctx: CGContext, _ size: CGFloat) {
    drawGradient(ctx, size)
    // The source icon is a large squircle (~21% corner radius). Clip just
    // inside it so the black outside-corner pixels are replaced by cream.
    let inset = size * 0.048
    let radius = size * 0.210
    let clip = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    ctx.saveGState()
    ctx.addPath(CGPath(roundedRect: clip, cornerWidth: radius, cornerHeight: radius, transform: nil))
    ctx.clip()
    ctx.draw(src, in: CGRect(x: 0, y: 0, width: size, height: size))
    ctx.restoreGState()
}

/// 把图形缩进画布中央，四周留出安全区；用羽化遮罩衔接，避免出现硬边。
func drawInsetArtwork(_ ctx: CGContext, _ size: CGFloat, scale: CGFloat) {
    let content = size * scale
    let feather = max(1.0, size * 0.012)
    let dx = (size - content) / 2
    ctx.saveGState()
    ctx.clip(
        to: CGRect(x: 0, y: 0, width: size, height: size),
        mask: featheredMask(size, content: content, feather: feather)
    )
    ctx.translateBy(x: dx, y: dx)
    ctx.scaleBy(x: content / size, y: content / size)
    drawFullBleed(ctx, size)
    ctx.restoreGState()
}

func drawRoundedIcon(
    _ ctx: CGContext,
    _ size: CGFloat,
    radiusRatio: CGFloat,
    shadow: Bool,
    scale: CGFloat = 0.86
) {
    let radius = size * radiusRatio
    let path = CGPath(
        roundedRect: CGRect(x: 0, y: 0, width: size, height: size),
        cornerWidth: radius,
        cornerHeight: radius,
        transform: nil
    )
    if shadow {
        ctx.saveGState()
        ctx.setShadow(
            offset: CGSize(width: 0, height: -size * 0.012),
            blur: size * 0.022,
            color: CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.30)
        )
        ctx.setFillColor(creamFill)
        ctx.addPath(path)
        ctx.fillPath()
        ctx.restoreGState()
    }
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    drawGradient(ctx, size)
    drawInsetArtwork(ctx, size, scale: scale)
    ctx.restoreGState()
}

func drawCircleIcon(
    _ ctx: CGContext,
    _ size: CGFloat,
    scale: CGFloat = 0.86
) {
    let path = CGPath(ellipseIn: CGRect(x: 0, y: 0, width: size, height: size), transform: nil)
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    drawGradient(ctx, size)
    drawInsetArtwork(ctx, size, scale: scale)
    ctx.restoreGState()
}

/// 方形不透明图标（iOS / 普通 Web 图标）：系统自己会裁圆角，这里只留安全区。
func drawSquareIcon(_ ctx: CGContext, _ size: CGFloat, scale: CGFloat = 0.86) {
    drawGradient(ctx, size)
    drawInsetArtwork(ctx, size, scale: scale)
}

func featheredMask(_ size: CGFloat, content: CGFloat, feather: CGFloat) -> CGImage {
    let px = Int(size)
    let cs = CGColorSpaceCreateDeviceGray()
    let m = CGContext(
        data: nil,
        width: px,
        height: px,
        bitsPerComponent: 8,
        bytesPerRow: px,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.none.rawValue
    )!
    m.setFillColor(CGColor(gray: 0, alpha: 1))
    m.fill(CGRect(x: 0, y: 0, width: size, height: size))
    m.setShadow(
        offset: .zero,
        blur: feather,
        color: CGColor(gray: 1, alpha: 1)
    )
    m.setFillColor(CGColor(gray: 1, alpha: 1))
    let rect = CGRect(
        x: (size - content) / 2,
        y: (size - content) / 2,
        width: content,
        height: content
    ).insetBy(dx: feather * 0.5, dy: feather * 0.5)
    let radius = rect.width * 0.18
    m.addPath(CGPath(
        roundedRect: rect,
        cornerWidth: radius,
        cornerHeight: radius,
        transform: nil
    ))
    m.fillPath()
    return m.makeImage()!
}

func drawMacIcon(_ ctx: CGContext, _ size: CGFloat) {
    let pad = size * 0.098
    let shapeSize = size - pad * 2
    let shape = CGRect(x: pad, y: pad, width: shapeSize, height: shapeSize)
    let radius = shapeSize * 0.224
    let path = CGPath(roundedRect: shape, cornerWidth: radius, cornerHeight: radius, transform: nil)
    if size >= 64 {
        ctx.saveGState()
        ctx.setShadow(
            offset: CGSize(width: 0, height: -size * 0.010),
            blur: size * 0.024,
            color: CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.32)
        )
        ctx.setFillColor(creamFill)
        ctx.addPath(path)
        ctx.fillPath()
        ctx.restoreGState()
    } else {
        ctx.saveGState()
        ctx.setFillColor(creamFill)
        ctx.addPath(path)
        ctx.fillPath()
        ctx.restoreGState()
    }
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    // macOS icons sit inside a standard 824/1024 shape; scale the artwork
    // down a little so it does not feel cramped against the rounded edge.
    drawGradient(ctx, size)
    let content = size * 0.88
    let feather = max(1.0, size * 0.018)
    let dx = (size - content) / 2
    ctx.saveGState()
    ctx.clip(
        to: CGRect(x: 0, y: 0, width: size, height: size),
        mask: featheredMask(size, content: content, feather: feather)
    )
    ctx.translateBy(x: dx, y: dx)
    ctx.scaleBy(x: content / size, y: content / size)
    drawFullBleed(ctx, size)
    ctx.restoreGState()
    ctx.restoreGState()
}

func drawContentInset(_ ctx: CGContext, _ size: CGFloat, scale: CGFloat) {
    // Opaque cream canvas with the icon scaled down to stay inside the
    // adaptive-icon / maskable safe zone.
    drawGradient(ctx, size)
    let s = size * scale
    let dx = (size - s) / 2
    ctx.saveGState()
    ctx.translateBy(x: dx, y: dx)
    ctx.scaleBy(x: s / size, y: s / size)
    drawFullBleed(ctx, size)
    ctx.restoreGState()
}

func save(_ ctx: CGContext, _ relative: String) {
    let path = root + "/" + relative
    let url = URL(fileURLWithPath: path) as CFURL
    guard let image = ctx.makeImage() else { fatalError("image") }
    guard let dest = CGImageDestinationCreateWithURL(
        url, UTType.png.identifier as CFString, 1, nil
    ) else { fatalError("dest \(path)") }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { fatalError("write \(path)") }
}

// ---------------- iOS / iPad ----------------
let ios: [(String, Int)] = [
    ("Icon-App-20x20@1x.png", 20),
    ("Icon-App-20x20@2x.png", 40),
    ("Icon-App-20x20@3x.png", 60),
    ("Icon-App-29x29@1x.png", 29),
    ("Icon-App-29x29@2x.png", 58),
    ("Icon-App-29x29@3x.png", 87),
    ("Icon-App-40x40@1x.png", 40),
    ("Icon-App-40x40@2x.png", 80),
    ("Icon-App-40x40@3x.png", 120),
    ("Icon-App-60x60@2x.png", 120),
    ("Icon-App-60x60@3x.png", 180),
    ("Icon-App-76x76@1x.png", 76),
    ("Icon-App-76x76@2x.png", 152),
    ("Icon-App-83.5x83.5@2x.png", 167),
    ("Icon-App-1024x1024@1x.png", 1024),
]
for (name, px) in ios {
    let ctx = makeContext(px, opaque: true)
    // 与 macOS 一致：图形四周留白，不贴边。
    drawSquareIcon(ctx, CGFloat(px), scale: 0.86)
    save(ctx, "ios/Runner/Assets.xcassets/AppIcon.appiconset/\(name)")
}

// ---------------- macOS ----------------
let mac: [(String, Int)] = [
    ("app_icon_16.png", 16),
    ("app_icon_32.png", 32),
    ("app_icon_64.png", 64),
    ("app_icon_128.png", 128),
    ("app_icon_256.png", 256),
    ("app_icon_512.png", 512),
    ("app_icon_1024.png", 1024),
]
for (name, px) in mac {
    let ctx = makeContext(px, opaque: false)
    drawMacIcon(ctx, CGFloat(px))
    save(ctx, "macos/Runner/Assets.xcassets/AppIcon.appiconset/\(name)")
}

// ---------------- Android legacy + adaptive foreground ----------------
let android: [(String, Int)] = [
    ("mdpi", 48),
    ("hdpi", 72),
    ("xhdpi", 96),
    ("xxhdpi", 144),
    ("xxxhdpi", 192),
]
for (density, px) in android {
    let legacy = makeContext(px, opaque: false)
    drawRoundedIcon(legacy, CGFloat(px), radiusRatio: 0.22, shadow: false)
    save(legacy, "android/app/src/main/res/mipmap-\(density)/ic_launcher.png")

    let round = makeContext(px, opaque: false)
    drawCircleIcon(round, CGFloat(px))
    save(round, "android/app/src/main/res/mipmap-\(density)/ic_launcher_round.png")
}

let adaptive: [(String, Int)] = [
    ("mdpi", 108),
    ("hdpi", 162),
    ("xhdpi", 216),
    ("xxhdpi", 324),
    ("xxxhdpi", 432),
]
for (density, px) in adaptive {
    let ctx = makeContext(px, opaque: true)
    // Keep the artwork inside the 66/108dp adaptive safe zone.
    drawContentInset(ctx, CGFloat(px), scale: 0.72)
    save(ctx, "android/app/src/main/res/mipmap-\(density)/ic_launcher_foreground.png")
}

// ---------------- Web ----------------
let web: [(String, Int, Bool)] = [
    ("web/icons/Icon-192.png", 192, false),
    ("web/icons/Icon-512.png", 512, false),
    ("web/icons/Icon-maskable-192.png", 192, true),
    ("web/icons/Icon-maskable-512.png", 512, true),
    ("web/favicon.png", 64, false),
]
for (path, px, maskable) in web {
    let ctx = makeContext(px, opaque: true)
    if maskable {
        drawContentInset(ctx, CGFloat(px), scale: 0.80)
    } else {
        drawSquareIcon(ctx, CGFloat(px), scale: 0.86)
    }
    save(ctx, path)
}

// ---------------- Windows / Linux PNG sources ----------------
let winSizes = [16, 24, 32, 48, 64, 128, 256]
for px in winSizes {
    let ctx = makeContext(px, opaque: false)
    drawRoundedIcon(ctx, CGFloat(px), radiusRatio: 0.20, shadow: false)
    save(ctx, "windows/runner/resources/app_icon_\(px).png")
}
let linux = makeContext(512, opaque: false)
drawRoundedIcon(linux, 512, radiusRatio: 0.20, shadow: false)
save(linux, "linux/roost.png")

print("icons generated")
