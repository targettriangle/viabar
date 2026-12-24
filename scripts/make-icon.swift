// Draws the app icon and writes Resources/AppIcon.icns.
//   swift scripts/make-icon.swift
import AppKit

func draw(_ pixels: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let context = NSGraphicsContext.current!.cgContext
    context.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
    func color(_ hex: Int, _ alpha: CGFloat = 1) -> NSColor {
        NSColor(srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }
    func shape(_ rect: NSRect, _ radius: CGFloat, top: Int, bottom: Int, shadow: NSColor, blur: CGFloat, drop: CGFloat) {
        let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        NSGraphicsContext.saveGraphicsState()
        let s = NSShadow()
        // Shadows ignore the context's scale, so scale them here.
        s.shadowColor = shadow
        s.shadowBlurRadius = blur * CGFloat(pixels) / 1024
        s.shadowOffset = NSSize(width: 0, height: -drop * CGFloat(pixels) / 1024)
        s.set()
        color(bottom).setFill()
        path.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGradient(starting: color(top), ending: color(bottom))!.draw(in: path, angle: -90)
    }

    // Standard macOS icon grid: an 824 pt body on a 1024 pt canvas.
    shape(NSRect(x: 100, y: 100, width: 824, height: 824), 186, top: 0x3B4670, bottom: 0x1B2038,
          shadow: color(0x000000, 0.35), blur: 24, drop: 12)
    // Three keycaps over a lit space bar.
    for column in 0..<3 {
        shape(NSRect(x: 212 + CGFloat(column) * 208, y: 524, width: 184, height: 184), 44,
              top: 0xFFFFFF, bottom: 0xCBD3EA, shadow: color(0x000000, 0.45), blur: 20, drop: 14)
    }
    shape(NSRect(x: 212, y: 316, width: 600, height: 184), 44, top: 0xFFB45E, bottom: 0xFF6B4A,
          shadow: color(0xFF7A4A, 0.75), blur: 70, drop: 0)
    NSGraphicsContext.current!.flushGraphics()
    return rep.representation(using: .png, properties: [:])!
}

let set = FileManager.default.temporaryDirectory.appendingPathComponent("AppIcon-\(UUID().uuidString).iconset")
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    try draw(size).write(to: set.appendingPathComponent("icon_\(size)x\(size).png"))
    try draw(size * 2).write(to: set.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
}
let output = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("Resources/AppIcon.icns")
let tool = Process()
tool.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
tool.arguments = ["-c", "icns", set.path, "-o", output.path]
try tool.run()
tool.waitUntilExit()
try FileManager.default.removeItem(at: set)
exit(tool.terminationStatus)
