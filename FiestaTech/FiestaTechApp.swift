import SwiftUI
import AVFoundation
import MediaPlayer
import UniformTypeIdentifiers
import UIKit

@main
struct FiestaTechApp: App {
    var body: some Scene {
        WindowGroup { LabView() }
    }
}

@MainActor
final class Lab: ObservableObject {
    @Published var title = "FIESTATECH R01"
    @Published var artist = "GENESIS"
    @Published var artwork = false
    @Published var status = "Select a local audio file while parked."
    @Published var route = "Not checked"
    @Published var log: [String] = []
    @Published var playing = false
    private var player: AVAudioPlayer?
    private var file: URL?

    func record(_ message: String) {
        status = message
        let stamp = Date().formatted(date: .omitted, time: .standard)
        log.insert("\(stamp)  \(message)", at: 0)
        if log.count > 100 { log.removeLast() }
        route = AVAudioSession.sharedInstance().currentRoute.outputs.map {
            "\($0.portName) [\($0.portType.rawValue)]"
        }.joined(separator: ", ")
    }

    func load(_ url: URL) {
        stop()
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let dest = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(url.pathExtension)
        do {
            try FileManager.default.copyItem(at: url, to: dest)
            if let old = file { try? FileManager.default.removeItem(at: old) }
            file = dest
            player = try AVAudioPlayer(contentsOf: dest)
            player?.prepareToPlay()
            record("Loaded: \(url.lastPathComponent)")
        } catch {
            player = nil
            record("Import failed: \(error.localizedDescription)")
        }
    }

    func start() {
        guard let player else { record("Import audio first."); return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            player.numberOfLoops = -1
            guard player.play() else { record("Playback failed."); return }
            playing = true
            publish()
        } catch { record("Audio session error: \(error.localizedDescription)") }
    }

    func stop() {
        player?.stop()
        player?.currentTime = 0
        playing = false
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        record("Stopped; metadata cleared locally.")
    }

    func publish() {
        guard let player, player.isPlaying else {
            record("Start playback before publishing."); return
        }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: title,
            MPMediaItemPropertyArtist: artist,
            MPMediaItemPropertyAlbumTitle: "FIESTATECH LAB",
            MPMediaItemPropertyPlaybackDuration: player.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: player.currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: 1.0
        ]
        if artwork {
            let image = UIGraphicsImageRenderer(size: CGSize(width: 256, height: 256)).image { context in
                UIColor.black.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 256, height: 256))
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.boldSystemFont(ofSize: 24),
                    .foregroundColor: UIColor.cyan
                ]
                (title as NSString).draw(in: CGRect(x: 12, y: 50, width: 232, height: 156), withAttributes: attrs)
            }
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        record("Published locally: \(title) / \(artist) / art \(artwork ? "ON" : "OFF"). Confirm on dash.")
    }

    func preset(_ name: String, _ road: String) {
        title = name
        artist = road
        publish()
    }
}

struct LabView: View {
    @StateObject private var lab = Lab()
    @State private var importing = false
    @State private var parked = false

    var body: some View {
        NavigationStack {
            Form {
                Section("R01 / GENESIS") {
                    Text("Parked-only communication test. This is not a navigation system.")
                    Toggle("Vehicle parked safely", isOn: $parked)
                        .onChange(of: parked) { value in if !value { lab.stop() } }
                    Text(lab.route).font(.caption)
                    Text(lab.status).font(.caption)
                }
                Section("Audio source") {
                    Button("Import local audio") { importing = true }
                    Button(lab.playing ? "Restart / publish" : "Start playback") { lab.start() }
                    Button("Stop and clear", role: .destructive) { lab.stop() }
                }.disabled(!parked)
                Section("Metadata transmitter") {
                    TextField("Title", text: $lab.title)
                    TextField("Artist", text: $lab.artist)
                    Toggle("Test artwork", isOn: $lab.artwork)
                    Button("Publish without changing track") { lab.publish() }
                    Button("Straight / simulation") { lab.preset("↑ CONTINUE 1.2 MI", "TEST ROAD") }
                    Button("Right / simulation") { lab.preset("→ RIGHT IN 400 FT", "TEST AVE") }
                    Button("Left / simulation") { lab.preset("← LEFT IN 200 FT", "TEST STREET") }
                    Button("Long text test") { lab.preset("0123456789 ABCDEFGHIJKLMNOPQRSTUVWXYZ", "LENGTH TEST") }
                }.disabled(!parked)
                Section("Local event log (not receiver confirmation)") {
                    Button("Refresh audio route") { lab.record("Route check") }
                    ShareLink(item: lab.log.joined(separator: "\n")) { Text("Share local log") }
                    ForEach(Array(lab.log.enumerated()), id: \.offset) { entry in
                        Text(entry.element).font(.caption.monospaced())
                    }
                }
            }
            .navigationTitle("FIESTATECH")
            .fileImporter(isPresented: $importing, allowedContentTypes: [.audio]) { result in
                guard parked else { return }
                switch result {
                case .success(let url): lab.load(url)
                case .failure(let error): lab.record("Picker: \(error.localizedDescription)")
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
