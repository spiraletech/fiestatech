import SwiftUI
import SmartDeviceLink

// The SDK manages the documented registration handshake. No custom vehicle commands.
final class SyncRegistration: NSObject, ObservableObject, SDLManagerDelegate {
    @Published private(set) var state = "Idle"
    @Published private(set) var hmi = "Unknown"
    @Published private(set) var events: [String] = []
    @Published private(set) var active = false
    private var manager: SDLManager?
    private var stopping = false
    private var generation = UUID()
    private var deadline: DispatchWorkItem?

    private func record(_ message: String) {
        events.insert("\(Date().formatted(date: .omitted, time: .standard))  \(message)", at: 0)
        if events.count > 60 { events.removeLast() }
    }

    func start(emulator: Bool, host: String, port: String, appID: String) {
        guard manager == nil else { record("Stop and wait for disconnect before reconnecting."); return }
        let id = appID.trimmingCharacters(in: .whitespacesAndNewlines)
        let lifecycle: SDLLifecycleConfiguration
        if emulator {
            let address = host.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !address.isEmpty, let number = UInt16(port), number > 0 else {
                state = "Enter your emulator address and port."; return
            }
            lifecycle = SDLLifecycleConfiguration(appName: "FiestaTech GPS", fullAppId: "f1e57a00-13a0-4e01-9000-000000000013", ipAddress: address, port: number)
        } else {
            guard !id.isEmpty else {
                state = "Enter the manufacturer-authorized FiestaTech app ID."; return
            }
            lifecycle = SDLLifecycleConfiguration(appName: "FiestaTech GPS", fullAppId: id)
        }
        lifecycle.shortAppName = "FiestaTech"
        lifecycle.appType = .navigation
        // No streaming configuration, audio session, or projection.
        let config = SDLConfiguration(lifecycle: lifecycle, lockScreen: nil, logging: nil, fileManager: nil, encryption: nil)
        let newManager = SDLManager(configuration: config, delegate: self)
        manager = newManager
        stopping = false
        let token = UUID()
        generation = token
        active = true
        hmi = "Unknown"
        state = emulator ? "Waiting for test emulator" : "Waiting for iAP / registration"
        record(state + " • NAVIGATION / non-media")
        let timeout = DispatchWorkItem { [weak self] in
            guard let self, self.generation == token, !self.stopping else { return }
            self.state = "No ready callback within 45 seconds"
            self.record("Timeout: transport or registration not established; not proof of rejection.")
            self.stop()
        }
        deadline = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + 45, execute: timeout)
        newManager.start { [weak self] success, error in
            DispatchQueue.main.async {
                guard let self, self.generation == token, !self.stopping else { return }
                self.deadline?.cancel()
                self.deadline = nil
                if success {
                    self.state = "SDL ready — registration succeeded"
                    self.record("SDK ready. Confirm FiestaTech appears in Mobile Apps.")
                    if let response = self.manager?.registerResponse {
                        self.record("Registration result: \(response.resultCode.rawValue)")
                    }
                } else {
                    self.state = "SDK startup failed"
                    self.record(error.map { "\($0.localizedDescription)" } ?? "No SDK error detail supplied")
                    self.stop()
                }
            }
        }
    }

    func stop() {
        guard let manager, !stopping else { return }
        stopping = true
        deadline?.cancel()
        deadline = nil
        record("Stopping SDK; awaiting disconnect.")
        manager.stop()
    }

    func managerDidDisconnect() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.deadline?.cancel()
            self.deadline = nil
            self.manager = nil
            self.stopping = false
            self.active = false
            self.hmi = "Unknown"
            self.record("SDK disconnected.")
            self.state = "Disconnected"
        }
    }

    func hmiLevel(_ oldLevel: SDLHMILevel, didChangeToLevel newLevel: SDLHMILevel) {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.active, !self.stopping else { return }
            self.hmi = newLevel.rawValue.rawValue
            self.record("HMI: \(oldLevel.rawValue.rawValue) → \(newLevel.rawValue.rawValue)")
        }
    }
}

struct SyncRegistrationView: View {
    let parked: Bool
    @Environment(\.scenePhase) private var phase
    @StateObject private var sync = SyncRegistration()
    @State private var emulator = true
    @State private var host = ""
    @State private var port = "12345"
    @State private var appID = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("ETHERTECH SYNC / REGISTER", systemImage: "link").font(.headline)
            Picker("Connection", selection: $emulator) {
                Text("Emulator").tag(true)
                Text("Ford iAP").tag(false)
            }.pickerStyle(.segmented).disabled(sync.active || !parked)
            if emulator {
                TextField("Your test emulator IP", text: $host)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
                TextField("TCP port", text: $port).keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
            } else {
                TextField("Authorized FiestaTech app ID", text: $appID)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
                Text("Use only an ID issued for FiestaTech. Ford authorization may no longer be available.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            HStack {
                Button("Register") { sync.start(emulator: emulator, host: host, port: port, appID: appID) }
                    .buttonStyle(.borderedProminent).disabled(!parked || sync.active)
                Button("Disconnect") { sync.stop() }.buttonStyle(.bordered).disabled(!sync.active)
            }
            Text(sync.state).font(.subheadline).foregroundStyle(.cyan)
            Text("HMI: \(sync.hmi)").font(.caption.monospaced())
            if !sync.events.isEmpty {
                ShareLink(item: sync.events.joined(separator: "\n")) { Text("Share registration log") }
                ForEach(Array(sync.events.prefix(12).enumerated()), id: \.offset) { event in
                    Text(event.element).font(.caption2.monospaced())
                }
            }
            Text("Parked registration test only. No guidance, media or custom vehicle commands. A ready callback does not prove screen compatibility.")
                .font(.caption).foregroundStyle(.secondary)
        }.padding().background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
        .onChange(of: parked) { value in if !value { sync.stop() } }
        .onChange(of: phase) { value in if value == .background { sync.stop() } }
        .onDisappear { sync.stop() }
    }
}
