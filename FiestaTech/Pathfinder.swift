import Foundation

struct PFPoint: Equatable {
    let x: Double
    let y: Double
    func distance(_ p: PFPoint) -> Double { hypot(x - p.x, y - p.y) }
    var valid: Bool { x.isFinite && y.isFinite }
}

struct PFSection {
    let instruction: String
    let points: [PFPoint]
}

struct PFGeometry {
    struct Edge {
        let a: PFPoint
        let b: PFPoint
        let start: Double
        let length: Double
        let section: Int
    }
    let edges: [Edge]
    let ends: [Double]
    let instructions: [String]
    let total: Double

    init?(_ sections: [PFSection]) {
        var edges = [Edge](), ends = [Double](), instructions = [String]()
        var total = 0.0
        var previous: PFPoint?
        for section in sections {
            guard section.points.count >= 2, section.points.allSatisfy({ $0.valid }) else { return nil }
            guard let first = section.points.first else { return nil }
            if let last = previous {
                // Refuse disconnected geometry instead of inventing a traversable gap.
                guard last.distance(first) <= 5 else { return nil }
            }
            let index = instructions.count
            let before = total
            for (a,b) in zip(section.points, section.points.dropFirst()) {
                let length = a.distance(b)
                guard length.isFinite else { return nil }
                if length <= 0.01 { continue }
                edges.append(Edge(a: a, b: b, start: total, length: length, section: index))
                total += length
            }
            guard total > before else { continue }
            previous = section.points.last
            ends.append(total)
            instructions.append(section.instruction)
        }
        guard !edges.isEmpty, total.isFinite, total <= 100_000 else { return nil }
        self.edges = edges; self.ends = ends; self.instructions = instructions; self.total = total
    }

    func point(at distance: Double) -> PFPoint {
        let d = min(total, max(0, distance))
        let edge = edges.first { d <= $0.start + $0.length } ?? edges[edges.count-1]
        let t = min(1, max(0, (d-edge.start)/edge.length))
        return PFPoint(x: edge.a.x + (edge.b.x-edge.a.x)*t, y: edge.a.y + (edge.b.y-edge.a.y)*t)
    }
}

struct PFFix {
    let point: PFPoint
    let accuracy: Double
    let time: Double
}

struct PFReading: Equatable {
    enum Status: String { case matched, uncertain, offRoute, stale, arrived }
    let status: Status
    let section: Int?
    let remainingSection: Double?
    let remainingRoute: Double?
    let progress: Double?
    static func unavailable(_ status: Status) -> PFReading {
        PFReading(status: status, section: nil, remainingSection: nil, remainingRoute: nil, progress: nil)
    }
}

struct Pathfinder {
    let geometry: PFGeometry
    private var accepted: Double?
    private var acceptedTime: Double?
    private var lastSample: Double?
    private var misses = 0

    init(geometry: PFGeometry) { self.geometry = geometry }

    mutating func update(_ fix: PFFix, now: Double) -> PFReading {
        guard now.isFinite, fix.time.isFinite, fix.point.valid, fix.accuracy.isFinite,
              fix.accuracy >= 0, fix.accuracy <= 25, abs(now-fix.time) <= 10 else {
            misses = 0
            return .unavailable(.stale)
        }
        if let lastSample, fix.time <= lastSample { return .unavailable(.stale) }
        // After a long gap, do not silently jump to another road or loop.
        if let lastSample, fix.time-lastSample > 30 { accepted = nil; acceptedTime = nil; misses = 0 }
        lastSample = fix.time
        let candidates = geometry.edges.map { edge -> (along: Double, offset: Double) in
            let dx = edge.b.x-edge.a.x, dy = edge.b.y-edge.a.y
            let t = max(0, min(1, ((fix.point.x-edge.a.x)*dx+(fix.point.y-edge.a.y)*dy)/(edge.length*edge.length)))
            let p = PFPoint(x: edge.a.x+dx*t, y: edge.a.y+dy*t)
            return (edge.start+edge.length*t, p.distance(fix.point))
        }
        guard let nearest = candidates.min(by: { $0.offset < $1.offset }) else { return .unavailable(.uncertain) }
        let threshold = max(30, fix.accuracy*2)
        if nearest.offset > threshold {
            misses += 1
            return .unavailable(misses >= 3 ? .offRoute : .uncertain)
        }
        misses = 0
        guard nearest.offset <= max(12, fix.accuracy) else { return .unavailable(.uncertain) }
        // Intersections and close parallel branches must not produce false turns.
        if candidates.contains(where: { abs($0.along-nearest.along) > 45 && $0.offset <= nearest.offset + 8 }) {
            return .unavailable(.uncertain)
        }
        if let accepted, let acceptedTime {
            let allowance = max(20, min(250, (fix.time-acceptedTime)*45 + 15))
            guard nearest.along >= accepted-15, nearest.along <= accepted+allowance else { return .unavailable(.uncertain) }
        } else if nearest.along > 60 {
            return .unavailable(.uncertain)
        }
        let progress = max(accepted ?? 0, nearest.along)
        accepted = progress
        acceptedTime = fix.time
        let remaining = max(0, geometry.total-progress)
        if remaining <= 5, fix.point.distance(geometry.point(at: geometry.total)) <= 8 {
            return PFReading(status: .arrived, section: nil, remainingSection: 0, remainingRoute: 0, progress: progress)
        }
        let section = geometry.ends.firstIndex(where: { $0 > progress }) ?? geometry.ends.count-1
        return PFReading(status: .matched, section: section, remainingSection: max(0,geometry.ends[section]-progress), remainingRoute: remaining, progress: progress)
    }
}
