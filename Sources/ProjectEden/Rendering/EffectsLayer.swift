import AppKit
import SpriteKit
import EdenCore

final class EffectsLayer: SKNode {
    func play(_ kind: VisualEventKind, at position: CGPoint, hue: CGFloat) {
        guard children.count < 28 else { return }
        switch kind {
        case .birth:
            ring(at: position, color: color(hue, brightness: 1), radius: 10, end: 34, alpha: 0.7)
        case .death:
            puff(at: position, color: color(hue, brightness: 0.7), start: 16, end: 6)
        case .feed:
            spark(at: position, color: color(hue, brightness: 1))
        case .mutation:
            ring(at: position, color: .white, radius: 8, end: 28, alpha: 0.85)
        case .bloom, .recovery:
            ring(at: position, color: color(0.48, brightness: 1), radius: 18, end: 90, alpha: 0.45)
            ring(at: position, color: color(0.10, brightness: 1), radius: 8, end: 50, alpha: 0.35)
        }
    }

    private func color(_ hue: CGFloat, brightness: CGFloat) -> NSColor {
        let wrapped = hue < 0 ? hue + 1 : hue.truncatingRemainder(dividingBy: 1)
        return NSColor(calibratedHue: wrapped, saturation: 0.65, brightness: brightness, alpha: 1)
    }

    private func ring(at position: CGPoint, color: NSColor, radius: CGFloat, end: CGFloat, alpha: CGFloat) {
        let node = SKShapeNode(circleOfRadius: radius)
        node.position = position
        node.strokeColor = color.withAlphaComponent(alpha)
        node.lineWidth = 1.4
        node.fillColor = .clear
        node.glowWidth = 2
        node.zPosition = 2
        addChild(node)
        let scale = end / max(radius, 1)
        node.run(.sequence([
            .group([
                .scale(to: scale, duration: 0.7),
                .fadeOut(withDuration: 0.7)
            ]),
            .removeFromParent()
        ]))
    }

    private func puff(at position: CGPoint, color: NSColor, start: CGFloat, end: CGFloat) {
        let node = SKShapeNode(circleOfRadius: start)
        node.position = position
        node.fillColor = color.withAlphaComponent(0.28)
        node.strokeColor = .clear
        node.zPosition = 2
        addChild(node)
        node.run(.sequence([
            .group([
                .scale(to: end / max(start, 1), duration: 0.55),
                .fadeOut(withDuration: 0.55)
            ]),
            .removeFromParent()
        ]))
    }

    private func spark(at position: CGPoint, color: NSColor) {
        let node = SKSpriteNode(texture: VisualTheme.glowTexture)
        node.position = position
        node.size = CGSize(width: 18, height: 18)
        node.blendMode = .add
        node.color = color
        node.colorBlendFactor = 1
        node.alpha = 0.85
        node.zPosition = 3
        addChild(node)
        node.run(.sequence([
            .group([
                .scale(to: 1.8, duration: 0.28),
                .fadeOut(withDuration: 0.28)
            ]),
            .removeFromParent()
        ]))
    }
}
