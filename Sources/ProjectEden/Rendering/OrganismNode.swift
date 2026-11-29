import SpriteKit
import EdenCore

final class OrganismNode: SKNode {
    let organismID: UUID
    private let glow: SKSpriteNode
    private let body: SKSpriteNode
    private let mote: SKSpriteNode
    private(set) var species: SpeciesKind
    private var hueShift: Double

    init(organism: Organism) {
        organismID = organism.id
        species = organism.species
        hueShift = organism.genome.hueShift
        glow = SKSpriteNode(texture: VisualTheme.glowTexture)
        body = SKSpriteNode(texture: VisualTheme.bodyTexture(species: organism.species, hueShift: organism.genome.hueShift))
        mote = SKSpriteNode(texture: VisualTheme.glowTexture)
        super.init()
        glow.blendMode = .add
        glow.color = VisualTheme.color(species: organism.species, hueShift: organism.genome.hueShift, brightness: 1)
        glow.colorBlendFactor = 0.85
        body.size = CGSize(width: 52, height: 52)
        glow.size = CGSize(width: 96, height: 96)
        mote.size = CGSize(width: 10, height: 10)
        mote.blendMode = .add
        mote.alpha = 0.8
        addChild(glow)
        addChild(body)
        addChild(mote)
        apply(organism, time: 0, lowPower: false, beat: 0)
    }

    required init?(coder aDecoder: NSCoder) { nil }

    func apply(_ organism: Organism, time: TimeInterval, lowPower: Bool, beat: Double) {
        species = organism.species
        position = CGPoint(x: organism.position.x, y: organism.position.y)
        zRotation = organism.species == .bloomer ? 0 : organism.heading
        if abs(hueShift - organism.genome.hueShift) > 0.012 {
            hueShift = organism.genome.hueShift
            body.texture = VisualTheme.bodyTexture(species: organism.species, hueShift: hueShift)
            glow.color = VisualTheme.color(species: organism.species, hueShift: hueShift, brightness: 1)
        }
        let breath = lowPower ? 1.0 : 1.0 + 0.04 * sin(time * 1.55 + Double(organism.lineageID % 9))
        let beatScale = 1 + beat * 0.14
        let scale = organism.genome.size / 14.0 * breath * beatScale
        body.setScale(scale)
        glow.setScale(scale * (organism.species == .bloomer ? 1.45 : 1.2))
        glow.alpha = (lowPower ? 0.2 : 0.34) * CGFloat(organism.genome.glow)
        alpha = organism.state == .dying ? 0.28 : 0.98
        zPosition = 5 + CGFloat(organism.genome.size) * 0.02
        if lowPower {
            mote.alpha = 0
        } else {
            mote.alpha = 0.75
            let spin = time * (organism.species == .hunter ? 1.4 : 0.85) + Double(organism.generation)
            let radius: CGFloat = organism.species == .bloomer ? 16 : 11
            mote.position = CGPoint(x: cos(spin) * radius, y: sin(spin) * radius * 0.72)
            mote.setScale(max(0.45, scale))
        }
    }
}
