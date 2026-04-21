#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write(Data("Usage: MakeIcon.swift <output.icns>\n".utf8))
    exit(2)
}
let outputIcns = URL(fileURLWithPath: CommandLine.arguments[1])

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

    let corner = side * 0.2237
    let rect = CGRect(x: 0, y: 0, width: side, height: side)
    let path = CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil)
    ctx.addPath(path)
    ctx.clip()

    let space = CGColorSpaceCreateDeviceRGB()
    let bgColors = [
        CGColor(red: 0.98, green: 0.92, blue: 0.81, alpha: 1),
        CGColor(red: 0.86, green: 0.70, blue: 0.50, alpha: 1),
    ] as CFArray
    let bg = CGGradient(colorsSpace: space, colors: bgColors, locations: [0, 1])!
    ctx.drawLinearGradient(bg, start: .zero, end: CGPoint(x: side, y: side), options: [])

    let highlight = CGGradient(
        colorsSpace: space,
        colors: [
            CGColor(red: 1, green: 1, blue: 1, alpha: 0.28),
            CGColor(red: 1, green: 1, blue: 1, alpha: 0),
        ] as CFArray,
        locations: [0, 1]
    )!
    ctx.drawLinearGradient(
        highlight,
        start: CGPoint(x: 0, y: side),
        end: CGPoint(x: 0, y: side * 0.55),
        options: []
    )

    let symbolPointSize = side * 0.58
    let config = NSImage.SymbolConfiguration(pointSize: symbolPointSize, weight: .regular)
        .applying(.init(paletteColors: [
            NSColor(calibratedRed: 0.26, green: 0.15, blue: 0.08, alpha: 1)
        ]))
    guard let symbol = NSImage(systemSymbolName: "cup.and.saucer.fill", accessibilityDescription: nil)?
        .withSymbolConfiguration(config) else {
        fatalError("cup.and.saucer.fill unavailable")
    }
    let symbolSize = symbol.size
    let drawRect = CGRect(
        x: (side - symbolSize.width) / 2,
        y: (side - symbolSize.height) / 2 - side * 0.02,
        width: symbolSize.width,
        height: symbolSize.height
    )
    symbol.draw(in: drawRect)

    NSGraphicsContext.restoreGraphicsState()

    guard let png = rep.representation(using: .png, properties: [:]) else {
        fatalError("PNG encode failed at size \(size)")
    }
    return png
}

let tempDir = FileManager.default.temporaryDirectory
    .appendingPathComponent("cortado-icon-\(UUID().uuidString).iconset")
try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

struct IconSpec {
    let fileName: String
    let size: Int
}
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
