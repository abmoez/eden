import AppKit

let size: CGFloat = 1024
let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
    guard let context = NSGraphicsContext.current?.cgContext else { return false }
    let colors = [
        NSColor(calibratedRed: 0.03, green: 0.07, blue: 0.14, alpha: 1).cgColor,
        NSColor(calibratedRed: 0.01, green: 0.02, blue: 0.05, alpha: 1).cgColor
    ] as CFArray
    if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
        context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: size), end: CGPoint(x: size, y: 0), options: [])
    }
    let glowColors = [
        NSColor(calibratedRed: 0.3, green: 0.95, blue: 0.9, alpha: 0.55).cgColor,
        NSColor(calibratedRed: 0.3, green: 0.95, blue: 0.9, alpha: 0).cgColor
    ] as CFArray
    if let glow = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: glowColors, locations: [0, 1]) {
        context.drawRadialGradient(
            glow,
            startCenter: CGPoint(x: size * 0.5, y: size * 0.48),
            startRadius: 20,
            endCenter: CGPoint(x: size * 0.5, y: size * 0.48),
            endRadius: 430,
            options: []
        )
    }
    context.setFillColor(NSColor(calibratedRed: 0.2, green: 0.85, blue: 0.82, alpha: 0.35).cgColor)
    context.fillEllipse(in: CGRect(x: 210, y: 250, width: 600, height: 500))
    context.setFillColor(NSColor(calibratedRed: 0.15, green: 0.55, blue: 0.62, alpha: 0.95).cgColor)
    let body = CGMutablePath()
    body.move(to: CGPoint(x: 760, y: 500))
    body.addQuadCurve(to: CGPoint(x: 300, y: 650), control: CGPoint(x: 560, y: 820))
    body.addQuadCurve(to: CGPoint(x: 250, y: 500), control: CGPoint(x: 180, y: 580))
    body.addQuadCurve(to: CGPoint(x: 300, y: 350), control: CGPoint(x: 180, y: 420))
    body.addQuadCurve(to: CGPoint(x: 760, y: 500), control: CGPoint(x: 560, y: 180))
    context.addPath(body)
    context.fillPath()
    context.setFillColor(NSColor(calibratedRed: 0.75, green: 1, blue: 0.96, alpha: 1).cgColor)
    context.fillEllipse(in: CGRect(x: 470, y: 445, width: 150, height: 110))
    context.setFillColor(NSColor.white.cgColor)
    context.fillEllipse(in: CGRect(x: 545, y: 478, width: 42, height: 42))
    return true
}

let iconset = URL(fileURLWithPath: "build/AppIcon.iconset", isDirectory: true)
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for dimension in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = dimension * scale
        let suffix = scale == 2 ? "@2x" : ""
        let name = "icon_\(dimension)x\(dimension)\(suffix).png"
        guard let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff) else { continue }
        let resized = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pixels,
            pixelsHigh: pixels,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )!
        resized.size = NSSize(width: dimension, height: dimension)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: resized)
        image.draw(in: NSRect(x: 0, y: 0, width: dimension, height: dimension))
        NSGraphicsContext.restoreGraphicsState()
        let png = resized.representation(using: .png, properties: [:])!
        try png.write(to: iconset.appendingPathComponent(name))
    }
}
print(iconset.path)
