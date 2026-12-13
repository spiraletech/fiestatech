import Foundation

struct MapHandoff: Equatable {
    let label: String
    let latitude: Double?
    let longitude: Double?

    static func destination(_ value: String, label: String? = nil) -> MapHandoff? {
        let text = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, text.count <= 500 else { return nil }
        let pieces = text.split(separator: ",", omittingEmptySubsequences: false)
        if pieces.count == 2,
           let lat = Double(pieces[0].trimmingCharacters(in: .whitespaces)),
           let lon = Double(pieces[1].trimmingCharacters(in: .whitespaces)) {
            guard lat.isFinite, lon.isFinite, (-90...90).contains(lat), (-180...180).contains(lon) else { return nil }
            return MapHandoff(label: label ?? text, latitude: lat, longitude: lon)
        }
        guard !text.contains("://") else { return nil }
        return MapHandoff(label: text, latitude: nil, longitude: nil)
    }

    static func allowedHost(_ host: String) -> Bool {
        ["maps.apple.com", "maps.apple", "maps.app.goo.gl", "goo.gl", "www.google.com", "google.com", "maps.google.com"].contains(host.lowercased())
    }

    static func parse(_ url: URL) -> MapHandoff? {
        guard url.scheme?.lowercased() == "https", let host = url.host?.lowercased(),
              allowedHost(host), url.user == nil, url.password == nil, url.port == nil,
              let parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        func value(_ key: String) -> String? {
            parts.queryItems?.first(where: { $0.name == key })?.value
        }
        if host == "maps.apple.com" {
            if let dest = value("destination") ?? value("daddr") { return destination(dest) }
            if url.path == "/place", let coordinate = value("coordinate"),
               let result = destination(coordinate, label: value("name") ?? value("address")),
               result.latitude != nil { return result }
            if let address = value("address") { return destination(address) }
            if let query = value("query") ?? value("q") { return destination(query) }
            return nil // Never treat an arbitrary map center as a destination.
        }
        if ["www.google.com", "google.com", "maps.google.com"].contains(host) {
            guard url.path.hasPrefix("/maps") || host == "maps.google.com" else { return nil }
            if let dest = value("destination") ?? value("daddr") { return destination(dest) }
            if let query = value("query") ?? value("q") { return destination(query) }
            let path = url.pathComponents
            if let i = path.firstIndex(of: "place"), path.indices.contains(i + 1) {
                return destination(path[i + 1].replacingOccurrences(of: "+", with: " "))
            }
        }
        return nil
    }
}

final class MapRedirectPolicy: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        guard let url = request.url, url.scheme == "https", let host = url.host,
              MapHandoff.allowedHost(host), url.user == nil, url.password == nil, url.port == nil else {
            completionHandler(nil); return
        }
        completionHandler(request)
    }
}

enum MapHandoffResolver {
    static func resolve(_ text: String) async throws -> MapHandoff {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count <= 4096, let url = URL(string: trimmed), url.scheme == "https",
              let host = url.host, MapHandoff.allowedHost(host), url.user == nil,
              url.password == nil, url.port == nil else { throw ImportError.invalid }
        if let result = MapHandoff.parse(url) { return result }
        // Expand only recognized short-link hosts, using an ephemeral session.
        guard ["maps.apple", "maps.app.goo.gl", "goo.gl"].contains(host.lowercased()) else { throw ImportError.unsupported }
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 12
        config.timeoutIntervalForResource = 18
        config.httpShouldSetCookies = false
        let session = URLSession(configuration: config, delegate: MapRedirectPolicy(), delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        let (_, response) = try await session.data(from: url)
        guard let final = response.url, let result = MapHandoff.parse(final) else { throw ImportError.unsupported }
        return result
    }

    enum ImportError: LocalizedError {
        case invalid, unsupported
        var errorDescription: String? {
            switch self {
            case .invalid: return "Use a supported Apple Maps or Google Maps HTTPS link."
            case .unsupported: return "No explicit destination found. Share a place or directions link, not a map center."
            }
        }
    }
}
