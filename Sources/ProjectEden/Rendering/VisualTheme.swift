import AppKit
import SpriteKit
import EdenCore

enum VisualTheme {
    static let background = NSColor(calibratedRed: 0.012, green: 0.02, blue: 0.045, alpha: 1)
    static let accent = NSColor(calibratedRed: 0.45, green: 0.86, blue: 0.82, alpha: 1)

    static let backgroundShader: SKShader = {
        let source = """
        void main() {
            vec2 uv = v_tex_coord;
            vec3 deep = vec3(0.012, 0.018, 0.043);
            vec3 mid = vec3(0.04, 0.055, 0.12);
            vec3 low = vec3(0.015, 0.075, 0.08);
            vec3 color = mix(low, mid, smoothstep(0.0, 0.48, uv.y));
            color = mix(color, deep, smoothstep(0.40, 1.0, uv.y));
            vec2 pool = uv - vec2(0.66, 0.28);
            color += vec3(0.025, 0.10, 0.095) * exp(-dot(pool, pool) * 7.0);
            vec2 wash = uv - vec2(0.24, 0.74);
            color += vec3(0.07, 0.025, 0.10) * exp(-dot(wash, wash) * 6.0);
            vec2 center = uv - vec2(0.5, 0.46);
            float vignette = smoothstep(0.2, 1.15, length(center));
            color *= mix(1.0, 0.46, vignette);
            gl_FragColor = vec4(color, 1.0);
        }
        """
        return SKShader(source: source)
    }()

    static let whiteTexture: SKTexture = {
        let image = raster(size: CGSize(width: 4, height: 4), scale: 1) { context, rect in
            context.setFillColor(NSColor.white.cgColor)
            context.fill(rect)
        }
        return makeTexture(from: image)
    }()

    static let glowTexture: SKTexture = {
        let image = raster(size: CGSize(width: 64, height: 64), scale: 2) { context, rect in
            let colors = [NSColor.white.withAlphaComponent(0.95).cgColor, NSColor.white.withAlphaComponent(0).cgColor] as CFArray
            let locations: [CGFloat] = [0, 1]
            guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: locations) else { return }
            context.drawRadialGradient(
                gradient,
                startCenter: CGPoint(x: rect.midX, y: rect.midY),
                startRadius: 0,
                endCenter: CGPoint(x: rect.midX, y: rect.midY),
                endRadius: rect.width * 0.5,
                options: []
            )
        }
        let glow = makeTexture(from: image)
        glow.usesMipmaps = true
        return glow
    }()

    static let nutrientTexture: SKTexture = {
        makeTexture(from: foodImage(hue: 0.48, saturation: 0.35, brightness: 0.95))
    }()

    static let droppedTexture: SKTexture = {
        makeTexture(from: foodImage(hue: 0.09, saturation: 0.55, brightness: 1))
    }()

    static let crumbTexture: SKTexture = {
        makeTexture(from: foodImage(hue: 0.45, saturation: 0.2, brightness: 0.7))
    }()

    private static var bodyCache: [String: SKTexture] = [:]

    static func bodyTexture(species: SpeciesKind, hueShift: Double) -> SKTexture {
        let bucket = Int((hueShift * 50).rounded())
        let key = "\(species.rawValue)-\(bucket)"
        if let cached = bodyCache[key] { return cached }
        let image = raster(size: CGSize(width: 128, height: 128), scale: 2) { context, rect in
            drawOrganism(species: species, hueShift: Double(bucket) / 50, in: context, rect: rect)
        }
        let body = makeTexture(from: image)
        body.usesMipmaps = true
        bodyCache[key] = body
        return body
    }

    static func color(species: SpeciesKind, hueShift: Double, brightness: CGFloat, alpha: CGFloat = 1) -> NSColor {
        let hue = CGFloat(species.baseHue + hueShift).truncatingRemainder(dividingBy: 1)
        let wrapped = hue < 0 ? hue + 1 : hue
        return NSColor(calibratedHue: wrapped, saturation: species == .hunter ? 0.62 : 0.72, brightness: brightness, alpha: alpha)
    }

    static func menuBarIcon() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            let ring = NSBezierPath(ovalIn: rect.insetBy(dx: 1.6, dy: 1.6))
            ring.lineWidth = 1.35
            NSColor.black.setStroke()
            ring.stroke()
            let core = NSBezierPath(ovalIn: rect.insetBy(dx: 5.4, dy: 5.4))
            NSColor.black.setFill()
            core.fill()
            let mote = NSBezierPath(ovalIn: NSRect(x: rect.midX + 3.1, y: rect.midY - 1.1, width: 2.2, height: 2.2))
            mote.fill()
            return true
        }
        image.isTemplate = true
        return image
    }

    private static func foodImage(hue: CGFloat, saturation: CGFloat, brightness: CGFloat) -> CGImage {
        raster(size: CGSize(width: 32, height: 32), scale: 2) { context, rect in
            let color = NSColor(calibratedHue: hue, saturation: saturation, brightness: brightness, alpha: 1)
            context.setFillColor(color.withAlphaComponent(0.95).cgColor)
            let diamond = CGMutablePath()
            diamond.move(to: CGPoint(x: rect.midX, y: rect.maxY - 4))
            diamond.addLine(to: CGPoint(x: rect.maxX - 6, y: rect.midY))
            diamond.addLine(to: CGPoint(x: rect.midX, y: rect.minY + 4))
            diamond.addLine(to: CGPoint(x: rect.minX + 6, y: rect.midY))
            diamond.closeSubpath()
            context.addPath(diamond)
            context.fillPath()
            context.setFillColor(NSColor.white.withAlphaComponent(0.85).cgColor)
            context.fillEllipse(in: CGRect(x: rect.midX - 2.5, y: rect.midY - 2.5, width: 5, height: 5))
        }
    }

    private static func drawOrganism(species: SpeciesKind, hueShift: Double, in context: CGContext, rect: CGRect) {
        let core = color(species: species, hueShift: hueShift, brightness: 1)
        let membrane = color(species: species, hueShift: hueShift, brightness: 0.72, alpha: 0.55)
        let deep = color(species: species, hueShift: hueShift, brightness: 0.45, alpha: 0.9)
        switch species {
        case .glider:
            let path = CGMutablePath()
            path.move(to: CGPoint(x: rect.width * 0.86, y: rect.midY))
            path.addQuadCurve(to: CGPoint(x: rect.width * 0.22, y: rect.height * 0.66),
                              control: CGPoint(x: rect.width * 0.58, y: rect.height * 0.84))
            path.addQuadCurve(to: CGPoint(x: rect.width * 0.16, y: rect.midY),
                              control: CGPoint(x: rect.width * 0.08, y: rect.height * 0.58))
            path.addQuadCurve(to: CGPoint(x: rect.width * 0.22, y: rect.height * 0.34),
                              control: CGPoint(x: rect.width * 0.08, y: rect.height * 0.42))
            path.addQuadCurve(to: CGPoint(x: rect.width * 0.86, y: rect.midY),
                              control: CGPoint(x: rect.width * 0.58, y: rect.height * 0.16))
            context.setFillColor(membrane.cgColor)
            context.addPath(path)
            context.fillPath()
            let fin = CGMutablePath()
            fin.move(to: CGPoint(x: rect.width * 0.48, y: rect.midY))
            fin.addQuadCurve(to: CGPoint(x: rect.width * 0.34, y: rect.height * 0.8),
                             control: CGPoint(x: rect.width * 0.52, y: rect.height * 0.78))
            fin.addQuadCurve(to: CGPoint(x: rect.width * 0.42, y: rect.midY),
                             control: CGPoint(x: rect.width * 0.36, y: rect.height * 0.62))
            context.setFillColor(deep.withAlphaComponent(0.65).cgColor)
            context.addPath(fin)
            context.fillPath()
            context.setFillColor(core.cgColor)
            context.fillEllipse(in: CGRect(x: rect.width * 0.48, y: rect.midY - 11, width: 28, height: 22))
            context.setFillColor(NSColor.white.withAlphaComponent(0.92).cgColor)
            context.fillEllipse(in: CGRect(x: rect.width * 0.58, y: rect.midY - 4, width: 9, height: 8))
        case .hunter:
            let wing = CGMutablePath()
            wing.move(to: CGPoint(x: rect.width * 0.78, y: rect.midY))
            wing.addQuadCurve(to: CGPoint(x: rect.width * 0.18, y: rect.height * 0.8),
                              control: CGPoint(x: rect.width * 0.62, y: rect.height * 0.92))
            wing.addQuadCurve(to: CGPoint(x: rect.width * 0.34, y: rect.midY),
                              control: CGPoint(x: rect.width * 0.2, y: rect.height * 0.62))
            wing.addQuadCurve(to: CGPoint(x: rect.width * 0.18, y: rect.height * 0.2),
                              control: CGPoint(x: rect.width * 0.2, y: rect.height * 0.38))
            wing.addQuadCurve(to: CGPoint(x: rect.width * 0.78, y: rect.midY),
                              control: CGPoint(x: rect.width * 0.62, y: rect.height * 0.08))
            context.setFillColor(membrane.cgColor)
            context.addPath(wing)
            context.fillPath()
            context.setFillColor(deep.cgColor)
            context.move(to: CGPoint(x: rect.width * 0.7, y: rect.midY))
            context.addLine(to: CGPoint(x: rect.width * 0.4, y: rect.height * 0.62))
            context.addLine(to: CGPoint(x: rect.width * 0.4, y: rect.height * 0.38))
            context.closePath()
            context.fillPath()
            context.setFillColor(core.cgColor)
            context.fillEllipse(in: CGRect(x: rect.width * 0.46, y: rect.midY - 10, width: 26, height: 20))
            context.setFillColor(NSColor.white.withAlphaComponent(0.9).cgColor)
            context.fillEllipse(in: CGRect(x: rect.width * 0.6, y: rect.midY + 2, width: 5, height: 5))
            context.fillEllipse(in: CGRect(x: rect.width * 0.6, y: rect.midY - 7, width: 5, height: 5))
        case .bloomer:
            context.setStrokeColor(membrane.cgColor)
            context.setLineWidth(3)
            context.strokeEllipse(in: rect.insetBy(dx: 18, dy: 18))
            context.setFillColor(membrane.withAlphaComponent(0.28).cgColor)
            context.fillEllipse(in: rect.insetBy(dx: 22, dy: 22))
            context.setFillColor(deep.cgColor)
            context.fillEllipse(in: rect.insetBy(dx: 40, dy: 40))
            context.setFillColor(core.cgColor)
            context.fillEllipse(in: CGRect(x: rect.midX - 12, y: rect.midY - 12, width: 24, height: 24))
            context.setFillColor(NSColor.white.withAlphaComponent(0.9).cgColor)
            context.fillEllipse(in: CGRect(x: rect.midX - 4, y: rect.midY - 4, width: 8, height: 8))
            for turn in 0..<3 {
                let angle = CGFloat(turn) * (.pi * 2 / 3) - .pi / 2
                let radius = rect.width * 0.28
                let center = CGPoint(x: rect.midX + cos(angle) * radius, y: rect.midY + sin(angle) * radius)
                context.setFillColor(core.withAlphaComponent(0.9).cgColor)
                context.fillEllipse(in: CGRect(x: center.x - 4, y: center.y - 4, width: 8, height: 8))
            }
        }
    }

    private static func raster(size: CGSize, scale: CGFloat, draw: (CGContext, CGRect) -> Void) -> CGImage {
        let pixelsWide = max(1, Int(size.width * scale))
        let pixelsHigh = max(1, Int(size.height * scale))
        let context = CGContext(
            data: nil,
            width: pixelsWide,
            height: pixelsHigh,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.scaleBy(x: scale, y: scale)
        context.clear(CGRect(origin: .zero, size: size))
        draw(context, CGRect(origin: .zero, size: size))
        return context.makeImage()!
    }

    private static func makeTexture(from image: CGImage) -> SKTexture {
        let texture = SKTexture(cgImage: image)
        texture.filteringMode = .linear
        return texture
    }
}
