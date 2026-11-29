import SpriteKit
import EdenCore

final class EdenScene: SKScene {
    let engine: SimulationEngine
    private let background = SKSpriteNode(texture: VisualTheme.whiteTexture)
    private let hazeLayer = SKNode()
    private let ambientLayer = SKNode()
    private let trailLayer = SKNode()
    private let foodLayer = SKNode()
    private let organismLayer = SKNode()
    private let effects = EffectsLayer()
    private var organismNodes: [UUID: OrganismNode] = [:]
    private var foodNodes: [UUID: SKSpriteNode] = [:]
    private var trails: [UUID: [SKSpriteNode]] = [:]
    private var trailAnchors: [UUID: CGPoint] = [:]
    private var ambient: [SKSpriteNode] = []
    private var lastTime: TimeInterval = 0
    private var suppressRemovalEffects = false
    var sampleInfluence: (() -> WorldInfluence)?
    private var sizedBackground = CGSize.zero

    init(size: CGSize, engine: SimulationEngine) {
        self.engine = engine
        super.init(size: size)
        backgroundColor = VisualTheme.background
        anchorPoint = .zero
        scaleMode = .resizeFill
        background.shader = VisualTheme.backgroundShader
        background.zPosition = 0
        hazeLayer.zPosition = 1
        ambientLayer.zPosition = 2
        trailLayer.zPosition = 3
        foodLayer.zPosition = 4
        organismLayer.zPosition = 5
        effects.zPosition = 8
        addChild(background)
        addChild(hazeLayer)
        addChild(ambientLayer)
        addChild(trailLayer)
        addChild(foodLayer)
        addChild(organismLayer)
        addChild(effects)
        installHaze()
        installAmbient()
        layoutBackground()
    }

    required init?(coder aDecoder: NSCoder) { nil }

    func noteReset() {
        suppressRemovalEffects = true
        effects.removeAllChildren()
    }

    func setLowPower(_ enabled: Bool) {
        if enabled {
            for nodes in trails.values {
                for node in nodes { node.alpha = 0 }
            }
        }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        layoutBackground()
    }

    override func update(_ currentTime: TimeInterval) {
        let delta: Double
        if lastTime == 0 {
            delta = 1.0 / 30.0
        } else {
            delta = min(0.1, max(0, currentTime - lastTime))
        }
        lastTime = currentTime
        if let sampleInfluence {
            engine.influence = sampleInfluence()
        }
        engine.update(frameDelta: delta)
        sync(time: currentTime)
    }

    private func layoutBackground() {
        guard size.width > 1, size.height > 1 else { return }
        background.position = CGPoint(x: size.width / 2, y: size.height / 2)
        background.size = size
        sizedBackground = size
        for (index, node) in hazeLayer.children.enumerated() {
            let fractionX = index == 0 ? 0.62 : 0.28
            let fractionY = index == 0 ? 0.32 : 0.7
            node.position = CGPoint(x: size.width * fractionX, y: size.height * fractionY)
        }
    }

    private func installHaze() {
        for (color, alpha) in [(NSColor.systemTeal, 0.07), (NSColor.systemPurple, 0.05)] {
            let node = SKSpriteNode(texture: VisualTheme.glowTexture)
            node.size = CGSize(width: 520, height: 360)
            node.alpha = alpha
            node.blendMode = .add
            node.color = color
            node.colorBlendFactor = 1
            hazeLayer.addChild(node)
        }
    }

    private func installAmbient() {
        for index in 0..<34 {
            let node = SKSpriteNode(texture: VisualTheme.glowTexture)
            let span = CGFloat(3 + (index % 4))
            node.size = CGSize(width: span, height: span)
            node.alpha = index % 5 == 0 ? 0.22 : 0.1
            node.blendMode = .add
            node.color = index % 3 == 0
                ? NSColor(calibratedRed: 0.7, green: 0.85, blue: 1, alpha: 1)
                : NSColor(calibratedWhite: 0.8, alpha: 1)
            node.colorBlendFactor = 0.4
            node.position = CGPoint(x: CGFloat(index * 47 % 800), y: CGFloat(index * 29 % 500))
            node.userData = NSMutableDictionary()
            node.userData?["vx"] = CGFloat((index % 7) - 3) * 1.6
            node.userData?["vy"] = CGFloat((index % 5) - 2) * 1.1
            ambientLayer.addChild(node)
            ambient.append(node)
        }
    }

    private func sync(time: TimeInterval) {
        let lowPower = engine.lowPower
        if lowPower, ambient.count > 12 {
            for node in ambient.dropFirst(12) { node.isHidden = true }
        } else {
            for node in ambient { node.isHidden = false }
        }
        driftAmbient(lowPower: lowPower)

        var living: Set<UUID> = []
        for organism in engine.organisms {
            living.insert(organism.id)
            let node: OrganismNode
            if let existing = organismNodes[organism.id] {
                node = existing
            } else {
                node = OrganismNode(organism: organism)
                organismNodes[organism.id] = node
                organismLayer.addChild(node)
            }
            let beat = engine.paused ? 0 : engine.influence.beat
            node.apply(organism, time: time, lowPower: lowPower, beat: beat)
            updateTrail(for: organism, lowPower: lowPower)
        }
        for (id, node) in organismNodes where !living.contains(id) {
            if !suppressRemovalEffects {
                effects.play(.death, at: node.position, hue: CGFloat(node.species.baseHue))
            }
            node.removeFromParent()
            organismNodes.removeValue(forKey: id)
            trails[id]?.forEach { $0.removeFromParent() }
            trails.removeValue(forKey: id)
            trailAnchors.removeValue(forKey: id)
        }

        var meals: Set<UUID> = []
        for food in engine.foods {
            meals.insert(food.id)
            let node: SKSpriteNode
            if let existing = foodNodes[food.id] {
                node = existing
            } else {
                let texture: SKTexture
                switch food.kind {
                case .nutrient: texture = VisualTheme.nutrientTexture
                case .dropped: texture = VisualTheme.droppedTexture
                case .crumb: texture = VisualTheme.crumbTexture
                }
                node = SKSpriteNode(texture: texture)
                node.size = food.kind == .dropped ? CGSize(width: 9, height: 9) : CGSize(width: 7, height: 7)
                node.blendMode = .add
                node.alpha = food.kind == .crumb ? 0.55 : 0.9
                foodNodes[food.id] = node
                foodLayer.addChild(node)
            }
            let bob = lowPower ? 0 : sin(time * 1.3 + food.position.x * 0.01) * 1.6
            node.position = CGPoint(x: food.position.x, y: food.position.y + bob)
        }
        for (id, node) in foodNodes where !meals.contains(id) {
            node.removeFromParent()
            foodNodes.removeValue(forKey: id)
        }

        if !lowPower {
            for event in engine.drainVisualEvents() {
                effects.play(event.kind, at: CGPoint(x: event.position.x, y: event.position.y), hue: CGFloat(event.hue))
            }
        } else {
            _ = engine.drainVisualEvents()
        }
        suppressRemovalEffects = false
    }

    private func updateTrail(for organism: Organism, lowPower: Bool) {
        if lowPower || organism.state == .dying || organism.velocity.length < 8 {
            trails[organism.id]?.forEach { $0.alpha = 0 }
            return
        }
        var nodes = trails[organism.id] ?? []
        if nodes.isEmpty {
            for index in 0..<3 {
                let sprite = SKSpriteNode(texture: VisualTheme.glowTexture)
                sprite.blendMode = .add
                sprite.size = CGSize(width: 16 - CGFloat(index * 3), height: 16 - CGFloat(index * 3))
                sprite.color = VisualTheme.color(species: organism.species, hueShift: organism.genome.hueShift, brightness: 1)
                sprite.colorBlendFactor = 0.8
                sprite.alpha = 0
                trailLayer.addChild(sprite)
                nodes.append(sprite)
            }
            trails[organism.id] = nodes
        }
        let point = CGPoint(x: organism.position.x, y: organism.position.y)
        let anchor = trailAnchors[organism.id] ?? point
        let moved = hypot(point.x - anchor.x, point.y - anchor.y)
        if moved > 8 {
            nodes[2].position = nodes[1].position
            nodes[1].position = nodes[0].position
            nodes[0].position = anchor
            trailAnchors[organism.id] = point
        }
        let intensity = min(0.22, CGFloat(organism.velocity.length / 220))
        for (index, node) in nodes.enumerated() where node.position != .zero {
            node.alpha = intensity * (1 - CGFloat(index) * 0.3)
        }
    }

    private func driftAmbient(lowPower: Bool) {
        let limit = lowPower ? 12 : ambient.count
        guard size.width > 1, size.height > 1 else { return }
        for node in ambient.prefix(limit) {
            let vx = node.userData?["vx"] as? CGFloat ?? 1
            let vy = node.userData?["vy"] as? CGFloat ?? 0.4
            node.position.x += vx * (lowPower ? 0.4 : 0.18)
            node.position.y += vy * (lowPower ? 0.4 : 0.18)
            if node.position.x < -10 { node.position.x = size.width + 8 }
            if node.position.x > size.width + 10 { node.position.x = -8 }
            if node.position.y < -10 { node.position.y = size.height + 8 }
            if node.position.y > size.height + 10 { node.position.y = -8 }
        }
    }
}
