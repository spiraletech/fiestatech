import SwiftUI
import ExternalAccessory

private struct AccessoryReport: Identifiable {
    let id: Int
    let name: String
    let manufacturer: String
    let model: String
    let firmware: String
    let protocols: [String]

    var hasCandidate: Bool {
        protocols.contains { $0 == "com.ford.sync.prot0" ||
            $0.hasPrefix("com.smartdevicelink.") }
    }

    var summary: String {
        """
        \(name) / \(manufacturer)
        Model: \(model)
        Firmware: \(firmware)
        Protocols: \(protocols.isEmpty ? "None exposed" : protocols.joined(separator: ", "))
        """
    }
}

struct AccessoryLabView: View {
    @State private var reports: [AccessoryReport] = []
    @State private var checked = false
    @State private var timestamp: Date?

    private func inspect() {
        reports = EAAccessoryManager.shared().connectedAccessories
            .filter { $0.isConnected }
            .map { accessory in
                AccessoryReport(id: accessory.connectionID,
                    name: accessory.name, manufacturer: accessory.manufacturer,
                    model: accessory.modelNumber, firmware: accessory.firmwareRevision,
                    protocols: accessory.protocolStrings.sorted())
            }
        checked = true
        timestamp = Date()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Native display discovery", systemImage: "cable.connector")
                .font(.headline)
            Text("Parked only. Reads the iOS accessory list; opens no sessions and sends no vehicle commands.")
                .font(.caption).foregroundStyle(.secondary)
            Button("Inspect connected accessories") { inspect() }
                .buttonStyle(.borderedProminent)
            if checked {
                Text(reports.isEmpty ? "No accessible iAP accessories reported. This does not rule out legacy SYNC." :
                    "Accessible accessories: \(reports.count)")
                    .font(.subheadline)
                if let timestamp {
                    Text("Snapshot: \(timestamp.formatted(date: .omitted, time: .standard))")
                        .font(.caption)
                }
                ForEach(reports) { report in
                    VStack(alignment: .leading, spacing: 5) {
                        Text(report.name).font(.headline)
                        Text(report.summary).font(.caption.monospaced())
                            .textSelection(.enabled)
                        Text(report.hasCandidate ? "SDL protocol candidate — authorization and display support unknown" :
                            "No recognized SDL protocol in this snapshot")
                            .font(.caption).foregroundStyle(.orange)
                    }
                }
                ShareLink(item: reports.isEmpty ? "FiestaTech: no accessible iAP accessories in snapshot." :
                    reports.map(\.summary).joined(separator: "\n\n")) {
                    Label("Share discovery report", systemImage: "square.and.arrow.up")
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
            .padding().background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
    }
}
