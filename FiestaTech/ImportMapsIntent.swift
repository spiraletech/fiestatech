import AppIntents
import Foundation

struct ImportMapsIntent: AppIntent {
    static var title: LocalizedStringResource = "Import Maps Destination"
    static var description = IntentDescription("Hand a shared Apple Maps or Google Maps link to FiestaTech.")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Maps Link")
    var mapsLink: String

    @MainActor
    func perform() async throws -> some IntentResult {
        // Explicit shortcut input, not reading another app's current session.
        UserDefaults.standard.set(mapsLink, forKey: "autolink.pending")
        return .result()
    }
}
