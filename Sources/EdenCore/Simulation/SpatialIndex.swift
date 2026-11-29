import Foundation

struct SpatialIndex {
    var cellSize: Double = 96
    private var organismBuckets: [Int: [Int]] = [:]
    private var foodBuckets: [Int: [Int]] = [:]
    private var organisms: [Organism] = []
    private var food: [FoodParticle] = []

    mutating func rebuild(organisms: [Organism], food: [FoodParticle]) {
        self.organisms = organisms
        self.food = food
        organismBuckets.removeAll(keepingCapacity: true)
        foodBuckets.removeAll(keepingCapacity: true)
        for (index, organism) in organisms.enumerated() where organism.isAlive {
            organismBuckets[key(for: organism.position), default: []].append(index)
        }
        for (index, particle) in food.enumerated() {
            foodBuckets[key(for: particle.position), default: []].append(index)
        }
    }

    func organismIndices(near point: Vector2, radius: Double, excluding id: UUID? = nil) -> [Int] {
        collect(point: point, radius: radius, buckets: organismBuckets) { index in
            if let id, organisms[index].id == id { return false }
            return organisms[index].isAlive && organisms[index].position.distanceSquared(to: point) <= radius * radius
        }
    }

    func foodIndices(near point: Vector2, radius: Double) -> [Int] {
        collect(point: point, radius: radius, buckets: foodBuckets) { index in
            food[index].position.distanceSquared(to: point) <= radius * radius
        }
    }

    private func collect(
        point: Vector2,
        radius: Double,
        buckets: [Int: [Int]],
        include: (Int) -> Bool
    ) -> [Int] {
        let reach = max(0, Int(ceil(radius / cellSize)))
        let originX = Int(floor(point.x / cellSize))
        let originY = Int(floor(point.y / cellSize))
        var result: [Int] = []
        for x in (originX - reach)...(originX + reach) {
            for y in (originY - reach)...(originY + reach) {
                guard let bucket = buckets[hash(x, y)] else { continue }
                for index in bucket where include(index) {
                    result.append(index)
                }
            }
        }
        return result
    }

    private func key(for point: Vector2) -> Int {
        hash(Int(floor(point.x / cellSize)), Int(floor(point.y / cellSize)))
    }

    private func hash(_ x: Int, _ y: Int) -> Int {
        (x &* 92821) ^ (y &* 68917)
    }
}
