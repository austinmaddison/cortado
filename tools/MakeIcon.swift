#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write(Data("Usage: MakeIcon.swift <output.icns>\n".utf8))
    exit(2)
}
let outputIcns = URL(fileURLWithPath: CommandLine.arguments[1])

// MARK: - Palette

let cs = CGColorSpaceCreateDeviceRGB()
func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: cs, components: [r, g, b, a])!
}

let bgOuter     = rgb(0.04, 0.02, 0.01)        // near-black rim
let bgInner     = rgb(0.16, 0.08, 0.04)        // warm espresso at center
let goldBright  = rgb(0.99, 0.82, 0.36)        // main stroke gold
let goldGlow    = rgb(1.00, 0.76, 0.32, 0.55)  // warm glow color

// MARK: - Drawing

func renderIcon(size: Int) -> Data {
    let side = CGFloat(size)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size, pixelsHigh: size,
        bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 32
    )!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    guard let ctx = NSGraphicsContext.current?.cgContext else {
        fatalError("No CG context")
    }

    // Background — rounded square with warm radial gradient (dark).
    let corner = side * 0.2237
    ctx.addPath(CGPath(
        roundedRect: CGRect(x: 0, y: 0, width: side, height: side),
        cornerWidth: corner, cornerHeight: corner, transform: nil
    ))
    ctx.clip()

    let bg = CGGradient(colorsSpace: cs, colors: [bgInner, bgOuter] as CFArray, locations: [0, 1])!
    let c = CGPoint(x: side / 2, y: side / 2)
    ctx.drawRadialGradient(
        bg, startCenter: c, startRadius: 0,
        endCenter: c, endRadius: side * 0.82, options: []
    )

    // All gold strokes share this style.
    let strokeWidth = size >= 64 ? side * 0.045 : side * 0.060
    ctx.setLineWidth(strokeWidth)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.setStrokeColor(goldBright)

    // Subtle warm glow around the gold strokes. Skip the glow at tiny sizes
    // where it just muddies the outline.
    if size >= 64 {
        ctx.setShadow(offset: .zero, blur: side * 0.015, color: goldGlow)
    }

    // --- Geometry (y-up coordinates) -----------------------------------
    // "Top" visually = larger Y. "Bottom" visually = smaller Y.
    let centerX   = side * 0.48          // slightly left, leaves room for handle
    let rimY      = side * 0.56          // flat top of cup, just above vertical middle
    let bowlY     = side * 0.28          // lowest point of cup bowl
    let halfW     = side * 0.21          // half-width of the cup at the rim

    // --- Cup bowl (curve from left-rim down and back up to right-rim) ---
    let bowl = CGMutablePath()
    bowl.move(to: CGPoint(x: centerX - halfW, y: rimY))
    bowl.addCurve(
        to: CGPoint(x: centerX + halfW, y: rimY),
        control1: CGPoint(x: centerX - halfW * 0.85, y: bowlY - side * 0.03),
        control2: CGPoint(x: centerX + halfW * 0.85, y: bowlY - side * 0.03)
    )
    ctx.addPath(bowl)
    ctx.strokePath()

    // --- Rim (flat top connecting the two bowl endpoints) ---
    ctx.move(to: CGPoint(x: centerX - halfW, y: rimY))
    ctx.addLine(to: CGPoint(x: centerX + halfW, y: rimY))
    ctx.strokePath()

    // --- Inner rim detail (short line parallel to the rim, below it) ---
    let innerRimY = rimY - side * 0.050
    ctx.move(to: CGPoint(x: centerX - halfW * 0.86, y: innerRimY))
    ctx.addLine(to: CGPoint(x: centerX + halfW * 0.86, y: innerRimY))
    ctx.strokePath()

    // --- Handle (D curve on the right, attached high on the cup) ---
    let handleAttachX = centerX + halfW * 0.92
    let handleTopY    = rimY - side * 0.03
    let handleBotY    = rimY - side * 0.20
    let handleBulge   = side * 0.12
    let handle = CGMutablePath()
    handle.move(to: CGPoint(x: handleAttachX, y: handleTopY))
    handle.addCurve(
        to: CGPoint(x: handleAttachX, y: handleBotY),
        control1: CGPoint(x: handleAttachX + handleBulge, y: handleTopY),
        control2: CGPoint(x: handleAttachX + handleBulge, y: handleBotY)
    )
    ctx.addPath(handle)
    ctx.strokePath()

    // --- Saucer (shallow arc below the cup) ---
    let saucerY     = bowlY - side * 0.045
    let saucerHalf  = halfW * 1.25
    let saucer = CGMutablePath()
    saucer.move(to: CGPoint(x: centerX - saucerHalf, y: saucerY))
    saucer.addCurve(
        to: CGPoint(x: centerX + saucerHalf, y: saucerY),
        control1: CGPoint(x: centerX - saucerHalf * 0.55, y: saucerY - side * 0.055),
        control2: CGPoint(x: centerX + saucerHalf * 0.55, y: saucerY - side * 0.055)
    )
    ctx.addPath(saucer)
    ctx.strokePath()

    // --- Steam wisps (three gentle S-curves above the cup) ---
    // One cubic Bezier per wisp, with small horizontal sway so the curves
    // look like rising steam but never cross one another.
    let steamBottom = rimY + side * 0.065
    let steamTop    = rimY + side * 0.28
    let sway        = side * 0.035  // small amplitude — keeps wisps separate
    let steamPositions: [(x: CGFloat, dir: CGFloat)] = [
        (centerX - side * 0.115,  1),  // left wisp sways right at bottom, left at top
        (centerX + side * 0.005, -1),  // center wisp opposite direction
        (centerX + side * 0.125,  1),  // right wisp matches left
    ]
    for s in steamPositions {
        let wisp = CGMutablePath()
        wisp.move(to: CGPoint(x: s.x, y: steamBottom))
        wisp.addCurve(
            to: CGPoint(x: s.x, y: steamTop),
            control1: CGPoint(x: s.x + sway * s.dir,      y: steamBottom + (steamTop - steamBottom) * 0.25),
            control2: CGPoint(x: s.x - sway * s.dir,      y: steamBottom + (steamTop - steamBottom) * 0.75)
        )
        ctx.addPath(wisp)
        ctx.strokePath()
    }

    NSGraphicsContext.restoreGraphicsState()

    guard let png = rep.representation(using: .png, properties: [:]) else {
        fatalError("PNG encode failed at size \(size)")
    }
    return png
}

// MARK: - Iconset assembly

let tempDir = FileManager.default.temporaryDirectory
    .appendingPathComponent("cortado-icon-\(UUID().uuidString).iconset")
try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

struct IconSpec { let fileName: String; let size: Int }
let specs: [IconSpec] = [
    .init(fileName: "icon_16x16.png",       size: 16),
    .init(fileName: "icon_16x16@2x.png",    size: 32),
    .init(fileName: "icon_32x32.png",       size: 32),
    .init(fileName: "icon_32x32@2x.png",    size: 64),
    .init(fileName: "icon_128x128.png",     size: 128),
    .init(fileName: "icon_128x128@2x.png",  size: 256),
    .init(fileName: "icon_256x256.png",     size: 256),
    .init(fileName: "icon_256x256@2x.png",  size: 512),
    .init(fileName: "icon_512x512.png",     size: 512),
    .init(fileName: "icon_512x512@2x.png",  size: 1024),
]
for spec in specs {
    let png = renderIcon(size: spec.size)
    try png.write(to: tempDir.appendingPathComponent(spec.fileName))
}

try? FileManager.default.removeItem(at: outputIcns)
try FileManager.default.createDirectory(
    at: outputIcns.deletingLastPathComponent(),
    withIntermediateDirectories: true
)
let proc = Process()
proc.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
proc.arguments = ["-c", "icns", tempDir.path, "-o", outputIcns.path]
try proc.run()
proc.waitUntilExit()
try? FileManager.default.removeItem(at: tempDir)

guard proc.terminationStatus == 0 else {
    FileHandle.standardError.write(Data("iconutil failed (\(proc.terminationStatus))\n".utf8))
    exit(Int32(proc.terminationStatus))
}
print("Wrote \(outputIcns.path)")
