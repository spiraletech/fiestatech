import Foundation

@main
struct MapHandoffTests {
    static func main() {
        func parse(_ s: String) -> MapHandoff? { MapHandoff.parse(URL(string: s)!) }
        precondition(parse("https://maps.apple.com/place?coordinate=37.33,-122.01&name=Test")?.latitude == 37.33)
        precondition(parse("https://maps.apple.com/directions?destination=City%20Hall")?.label == "City Hall")
        precondition(parse("https://maps.apple.com/?daddr=32.7,-117.1")?.longitude == -117.1)
        precondition(parse("https://www.google.com/maps/dir/?api=1&destination=City%20Hall")?.label == "City Hall")
        precondition(parse("https://www.google.com/maps/search/?api=1&query=32.7,-117.1")?.latitude == 32.7)
        precondition(parse("https://www.google.com/maps/place/City+Hall/")?.label == "City Hall")
        precondition(parse("https://maps.apple.com/?ll=32.7,-117.1") == nil)
        precondition(parse("https://maps.apple.com/place?coordinate=100,200") == nil)
        precondition(parse("https://maps.apple.com.evil.example/?daddr=City") == nil)
        precondition(parse("https://maps.apple.com:444/?daddr=City") == nil)
        precondition(parse("http://maps.apple.com/?daddr=City") == nil)
        precondition(parse("https://maps.app.goo.gl/abc") == nil) // requires resolver, not a guessed destination
        print("12 AUTOLINK parser tests passed")
    }
}
