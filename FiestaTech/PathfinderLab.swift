import SwiftUI
import MapKit

// Research only. Route steps are segments, not a verified next-turn instruction feed.
struct PathfinderLab: View {
    let route: MKRoute
    let parked: Bool
    @State private var geometry: PFGeometry?
    @State private var tracker: Pathfinder?
    @State private var reading: PFReading?
    @State private var distance = 0.0
    @State private var sampleTime = 0.0
    @State private var playing = false
    private let timer = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("PATHFINDER / REPLAY LAB", systemImage: "location.north.line").font(.headline)
            Text("Synthetic GPS • parked testing only").font(.caption.monospaced()).foregroundStyle(.orange)
            if let geometry {
                ProgressView(value: min(distance, geometry.total), total: geometry.total)
                if let reading {
                    Text(reading.status.rawValue.uppercased()).font(.caption.monospaced())
                    if let section = reading.section, geometry.instructions.indices.contains(section),
                       let remaining = reading.remainingSection, let total = reading.remainingRoute {
                        Text(GPSModel.distance(remaining)).font(.system(size: 30, weight: .bold, design: .monospaced))
                        Text("Simulated distance to segment boundary").font(.caption)
                        Text("Segment \(section+1) / \(geometry.instructions.count)")
                        Text(geometry.instructions[section]).font(.subheadline)
                        Text("Route remaining: \(GPSModel.distance(total))").font(.caption)
                    } else if reading.status == .arrived {
                        Text("SIMULATED ARRIVAL").font(.headline)
                    } else {
                        Text("Progress withheld: uncertain, stale or off-route fix.").font(.caption)
                    }
                }
                HStack {
                    Button(playing ? "Pause" : "Replay") {
                        if distance >= geometry.total { reset() }
                        playing.toggle()
                    }.buttonStyle(.borderedProminent).disabled(!parked)
                    Button("Reset") { reset() }.buttonStyle(.bordered).disabled(!parked)
                    Button("Off-route test") {
                        playing = false
                        let p = geometry.point(at: distance)
                        for _ in 0..<3 {
                            sampleTime += 1
                            reading = tracker?.update(PFFix(point: PFPoint(x: p.x+2000,y: p.y+2000), accuracy: 5, time: sampleTime), now: sampleTime)
                        }
                    }.buttonStyle(.bordered).disabled(!parked)
                }
            } else {
                Text("Route geometry is discontinuous, too long, or unavailable. Manual preview remains available.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Text("Replay estimates geometry-based progress. It does not use actual vehicle motion, reroute, or send directions to SYNC.")
                .font(.caption).foregroundStyle(.secondary)
        }.padding().frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
        .onAppear { rebuild() }
        .onChange(of: parked) { if !$0 { reset() } }
        .onDisappear { playing = false }
        .onReceive(timer) { _ in
            guard playing, parked, let geometry else { return }
            distance = min(geometry.total,distance+10)
            sampleTime += 1
            reading = tracker?.update(PFFix(point: geometry.point(at: distance), accuracy: 5, time: sampleTime), now: sampleTime)
            if distance >= geometry.total { playing = false }
        }
    }

    private func reset() {
        playing = false
        distance = 0
        sampleTime = 0
        reading = nil
        if let geometry {
            tracker = Pathfinder(geometry: geometry)
            reading = tracker?.update(PFFix(point: geometry.point(at: 0), accuracy: 5, time: 0), now: 0)
        }
    }

    private func rebuild() {
        guard route.polyline.pointCount > 0 else { geometry = nil; return }
        let origin = route.polyline.points()[0]
        let scale = MKMetersPerMapPointAtLatitude(origin.coordinate.latitude)
        guard scale.isFinite, scale > 0 else { geometry = nil; return }
        var sections: [PFSection] = []
        for step in route.steps {
            let line = step.polyline
            guard line.pointCount >= 2 else { continue }
            let points = line.points()
            let translated = (0..<line.pointCount).map { i in
                PFPoint(x: (points[i].x-origin.x)*scale, y: (points[i].y-origin.y)*scale)
            }
            guard translated.allSatisfy({ $0.valid && abs($0.x) <= 100_000 && abs($0.y) <= 100_000 }) else { geometry = nil; return }
            let instruction = step.instructions.isEmpty ? "Route segment" : step.instructions
            sections.append(PFSection(instruction: instruction, points: translated))
        }
        geometry = PFGeometry(sections)
        reset()
    }
}
