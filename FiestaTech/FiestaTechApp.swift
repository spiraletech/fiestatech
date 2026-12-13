import SwiftUI
import CoreLocation
import MapKit

@main
struct FiestaTechApp: App {
    var body: some Scene {
        WindowGroup { GPSView() }
    }
}

@MainActor
final class GPSModel: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var location: CLLocation?
    @Published private(set) var route: MKRoute?
    @Published private(set) var destinationName = ""
    @Published private(set) var results: [MKMapItem] = []
    @Published private(set) var status = "Enable GPS while parked."
    @Published private(set) var busy = false
    @Published var stepIndex = 0
    private let manager = CLLocationManager()
    private var wantsGPS = false
    private var search: MKLocalSearch?
    private var directions: MKDirections?
    private var generation = UUID()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 5
    }

    var steps: [MKRoute.Step] {
        route?.steps.filter { !$0.instructions.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } ?? []
    }

    func usableFix(_ now: Date = Date()) -> Bool {
        guard let location else { return false }
        return location.horizontalAccuracy >= 0 &&
            location.horizontalAccuracy <= 65 &&
            abs(now.timeIntervalSince(location.timestamp)) <= 20
    }

    func enableGPS() {
        wantsGPS = true
        switch manager.authorizationStatus {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.startUpdatingLocation()
            status = "Acquiring GPS..."
        case .restricted, .denied:
            status = "Location permission unavailable. Check iOS Settings."
        @unknown default: status = "Unknown location permission."
        }
    }

    func disableGPS() {
        wantsGPS = false
        manager.stopUpdatingLocation()
        cancelWork()
        location = nil
        route = nil
        results = []
        destinationName = ""
        stepIndex = 0
        status = "GPS stopped."
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .denied, .restricted: disableGPS(); status = "Location permission unavailable."
        case .authorizedWhenInUse, .authorizedAlways:
            if wantsGPS { manager.startUpdatingLocation(); status = "Acquiring GPS..." }
        default: break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard wantsGPS, let last = locations.last, last.horizontalAccuracy >= 0 else { return }
        location = last
        if !busy && route == nil && results.isEmpty { status = "GPS fix received." }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        guard wantsGPS else { return }
        location = nil
        status = "GPS error: \(error.localizedDescription)"
    }

    private func cancelWork() {
        generation = UUID()
        search?.cancel()
        directions?.cancel()
        busy = false
    }

    func find(_ query: String) async {
        cancelWork()
        let token = generation
        results = []
        route = nil
        destinationName = ""
        stepIndex = 0
        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            status = "Enter a destination."; return
        }
        guard usableFix(), let location else { status = "Wait for a recent GPS fix."; return }
        busy = true
        defer { if token == generation { busy = false } }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        request.region = MKCoordinateRegion(center: location.coordinate,
            latitudinalMeters: 40000, longitudinalMeters: 40000)
        let operation = MKLocalSearch(request: request)
        search = operation
        do {
            let response = try await operation.start()
            guard token == generation else { return }
            results = Array(response.mapItems.prefix(8))
            status = results.isEmpty ? "No destinations found." : "Choose the correct destination."
        } catch {
            if token == generation { status = "Search failed: \(error.localizedDescription)" }
        }
    }

    func calculate(to item: MKMapItem) async {
        cancelWork()
        let token = generation
        route = nil
        stepIndex = 0
        guard usableFix(), let location else { status = "Wait for a recent GPS fix."; return }
        busy = true
        defer { if token == generation { busy = false } }
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: location.coordinate))
        request.destination = item
        request.transportType = .automobile
        let operation = MKDirections(request: request)
        directions = operation
        do {
            let response = try await operation.calculate()
            guard token == generation else { return }
            guard let first = response.routes.first else { status = "No driving route found."; return }
            route = first
            destinationName = item.name ?? "Destination"
            results = []
            status = "Route ready. Parked preview only."
        } catch {
            if token == generation { status = "Routing failed: \(error.localizedDescription)" }
        }
    }

    static func distance(_ meters: Double) -> String {
        if meters >= 804.672 { return String(format: "%.1f mi", meters / 1609.344) }
        return "\(Int((meters * 3.28084).rounded())) ft"
    }
}

struct GPSView: View {
    @StateObject private var gps = GPSModel()
    @Environment(\.scenePhase) private var phase
    @State private var query = ""
    @State private var parked = false
    @AppStorage("autolink.pending") private var sharedLink = ""
    @State private var imported: MapHandoff?
    @State private var importStatus = "Share a destination via Shortcuts, or paste a Maps link."
    @State private var importToken = UUID()
    @State private var importingLink = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("R01.6 / PATHFINDER").font(.caption.monospaced()).foregroundStyle(.cyan)
                    Toggle("Parked safely", isOn: $parked)
                        .onChange(of: parked) { value in
                            if value { gps.enableGPS(); routeImportedIfReady() }
                            else { gps.disableGPS() }
                        }
                    HStack {
                        Button("Enable GPS") { gps.enableGPS() }.buttonStyle(.borderedProminent)
                        Button("Stop") { gps.disableGPS() }.buttonStyle(.bordered)
                    }.disabled(!parked)
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        if let fix = gps.location {
                            Text(gps.usableFix(context.date) ?
                                 "GPS active • ±\(Int(fix.horizontalAccuracy)) m" :
                                 "GPS weak or stale").font(.caption.monospaced())
                        } else {
                            Text("No GPS fix").font(.caption.monospaced())
                        }
                    }
                    Text(gps.status).font(.caption).foregroundStyle(.secondary)
                    autolinkPanel
                    RouteMap(location: gps.location, route: gps.route)
                        .frame(height: 260).clipShape(RoundedRectangle(cornerRadius: 14))
                    HStack {
                        TextField("Destination or address", text: $query)
                            .textFieldStyle(.roundedBorder)
                        Button("Find") { Task { await gps.find(query) } }
                            .buttonStyle(.borderedProminent)
                    }.disabled(!parked || gps.busy)
                    if gps.busy { ProgressView() }
                    ForEach(Array(gps.results.enumerated()), id: \.offset) { entry in
                        Button {
                            Task { await gps.calculate(to: entry.element) }
                        } label: {
                            VStack(alignment: .leading) {
                                Text(entry.element.name ?? "Destination").font(.headline)
                                Text(entry.element.placemark.title ?? "").font(.caption)
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }.disabled(!parked || gps.busy)
                    }
                    if let route = gps.route {
                        Text(gps.destinationName).font(.title2.bold())
                        Text("\(GPSModel.distance(route.distance)) • approx. \(Int(ceil(route.expectedTravelTime / 60))) min")
                            .foregroundStyle(.secondary)
                        dashPreview
                        PathfinderLab(route: route, parked: parked).id(ObjectIdentifier(route))
                        HStack {
                            Button("Previous") { gps.stepIndex = max(0, gps.stepIndex - 1) }
                                .disabled(gps.stepIndex == 0)
                            Spacer()
                            Button("Next") { gps.stepIndex = min(gps.steps.count - 1, gps.stepIndex + 1) }
                                .disabled(gps.stepIndex + 1 >= gps.steps.count)
                        }.buttonStyle(.bordered).disabled(!parked || gps.steps.isEmpty)
                        Text("Step distance is the planned segment length, not a live countdown.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    AccessoryLabView().disabled(!parked)
                    SyncRegistrationView(parked: parked)
                    Label("Navigation display transmission: not implemented", systemImage: "rectangle.slash")
                        .font(.subheadline).foregroundStyle(.orange)
                    Text("Parked route planning and registration research only. No navigation data is sent to the factory display. Use a verified navigation app for driving.")
                        .font(.caption).foregroundStyle(.secondary)
                }.padding()
            }
            .navigationTitle("FIESTATECH")
            .onAppear { consumeSharedLink() }
            .onChange(of: sharedLink) { _ in consumeSharedLink() }
            .onChange(of: gps.location?.timestamp) { _ in routeImportedIfReady() }
            .onChange(of: gps.busy) { busy in if !busy { routeImportedIfReady() } }
            .onChange(of: phase) { value in
                if value == .background { parked = false; gps.disableGPS() }
                if value == .active { consumeSharedLink() }
            }
        }.preferredColorScheme(.dark)
    }

    private var autolinkPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("AUTOLINK", systemImage: "link").font(.headline)
            Text(importStatus).font(.caption)
            PasteButton(payloadType: String.self) { values in
                if let first = values.first { importLink(first) }
            }.disabled(!parked || importingLink)
            if importingLink { ProgressView() }
            if let imported {
                Text("Imported: " + imported.label).font(.subheadline.bold())
                Button("Use imported destination") { routeImportedIfReady() }
                    .buttonStyle(.bordered).disabled(!parked || !gps.usableFix() || gps.busy)
                Button("Clear imported destination", role: .destructive) {
                    self.imported = nil
                    importStatus = "Import cleared."
                }.buttonStyle(.bordered)
            }
            Text("Destination handoff only. FiestaTech recalculates its own route; it cannot read another app's live navigation session.")
                .font(.caption).foregroundStyle(.secondary)
        }.padding().frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
    }

    private func consumeSharedLink() {
        guard !sharedLink.isEmpty else { return }
        let link = sharedLink
        sharedLink = ""
        importLink(link)
    }

    private func importLink(_ link: String) {
        let token = UUID()
        importToken = token
        importingLink = true
        imported = nil
        importStatus = "Resolving shared destination..."
        Task { @MainActor in
            defer { if importToken == token { importingLink = false } }
            do {
                let result = try await MapHandoffResolver.resolve(link)
                guard importToken == token else { return }
                imported = result
                importStatus = "Destination received. Confirm parked and allow GPS."
                routeImportedIfReady()
            } catch {
                guard importToken == token else { return }
                importStatus = error.localizedDescription
            }
        }
    }

    private func routeImportedIfReady() {
        guard parked, gps.usableFix(), !gps.busy, let item = imported else { return }
        imported = nil
        query = item.label
        if let lat = item.latitude, let lon = item.longitude {
            let mapItem = MKMapItem(placemark: MKPlacemark(coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon)))
            mapItem.name = item.label
            importStatus = "Imported coordinate. Calculating parked route preview."
            Task { await gps.calculate(to: mapItem) }
        } else {
            importStatus = "Imported place name. Choose the correct matching result."
            Task { await gps.find(item.label) }
        }
    }

    private var dashPreview: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("FIESTATECH • DASH PREVIEW").font(.caption.monospaced())
            if gps.steps.indices.contains(gps.stepIndex) {
                let step = gps.steps[gps.stepIndex]
                Text(GPSModel.distance(step.distance)).font(.system(size: 34, weight: .bold, design: .monospaced))
                Text(step.instructions).font(.headline)
                Text("MANEUVER \(gps.stepIndex + 1) / \(gps.steps.count)").font(.caption.monospaced())
            } else {
                Text("No maneuver available")
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
            .padding().foregroundStyle(.cyan)
            .background(Color(red: 0.03, green: 0.10, blue: 0.15), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct RouteMap: UIViewRepresentable {
    let location: CLLocation?
    let route: MKRoute?

    final class Coordinator: NSObject, MKMapViewDelegate {
        var shownRoute: MKRoute?
        var centered = false
        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            guard let line = overlay as? MKPolyline else { return MKOverlayRenderer(overlay: overlay) }
            let renderer = MKPolylineRenderer(polyline: line)
            renderer.strokeColor = .systemCyan
            renderer.lineWidth = 5
            return renderer
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.delegate = context.coordinator
        map.showsUserLocation = location != nil
        return map
    }
    func updateUIView(_ map: MKMapView, context: Context) {
        map.showsUserLocation = location != nil
        if let route {
            if context.coordinator.shownRoute !== route {
                map.removeOverlays(map.overlays)
                map.addOverlay(route.polyline)
                map.setVisibleMapRect(route.polyline.boundingMapRect,
                    edgePadding: UIEdgeInsets(top: 35, left: 35, bottom: 35, right: 35), animated: false)
                context.coordinator.shownRoute = route
            }
        } else {
            if context.coordinator.shownRoute != nil {
                map.removeOverlays(map.overlays)
                context.coordinator.shownRoute = nil
                context.coordinator.centered = false
            }
            if location == nil { context.coordinator.centered = false }
            if let location, !context.coordinator.centered {
                map.setRegion(MKCoordinateRegion(center: location.coordinate,
                    latitudinalMeters: 2500, longitudinalMeters: 2500), animated: false)
                context.coordinator.centered = true
            }
        }
    }
}
