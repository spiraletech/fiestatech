import Foundation

@main
struct PathfinderTests {
    static func main() {
        let p = { (x: Double,y: Double) in PFPoint(x:x,y:y) }
        let g = PFGeometry([
            PFSection(instruction:"A",points:[p(0,0),p(100,0)]),
            PFSection(instruction:"B",points:[p(100,0),p(100,100)])
        ])!
        var engine = Pathfinder(geometry:g)
        func fix(_ x: Double,_ y: Double,_ t: Double,_ a: Double=5) -> PFReading {
            engine.update(PFFix(point:p(x,y),accuracy:a,time:t),now:t)
        }
        precondition(fix(0,0,0).section == 0)
        precondition(fix(40,0,2).remainingSection == 60)
        precondition(fix(100,10,4).section == 1)
        precondition(fix(100,40,5).remainingRoute == 60)
        precondition(fix(100,38,6).progress == 140) // jitter cannot regress
        precondition(fix(100,45,6).status == .stale) // duplicate time
        precondition(fix(100,45,7,50).status == .stale)
        precondition(fix(500,500,8).status == .uncertain)
        precondition(fix(500,500,9).status == .uncertain)
        precondition(fix(500,500,10).status == .offRoute)
        precondition(fix(100,80,11).status == .matched)
        precondition(fix(100,100,12).status == .arrived)
        precondition(engine.update(PFFix(point:p(0,0),accuracy:5,time:13),now:100).status == .stale)
        var jump = Pathfinder(geometry:g)
        precondition(jump.update(PFFix(point:p(100,90),accuracy:5,time:0),now:0).status == .uncertain)
        precondition(PFGeometry([PFSection(instruction:"A",points:[p(0,0),p(10,0)]),PFSection(instruction:"B",points:[p(100,0),p(200,0)])]) == nil)
        let crossing = PFGeometry([PFSection(instruction:"loop",points:[p(0,0),p(100,0),p(100,100),p(0,100),p(0,0)])])!
        var ambiguous = Pathfinder(geometry:crossing)
        precondition(ambiguous.update(PFFix(point:p(0,0),accuracy:5,time:0),now:0).status == .uncertain)
        precondition(g.point(at:150) == p(100,50))
        print("17 PATHFINDER regression checks passed")
    }
}
