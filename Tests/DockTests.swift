import Foundation

@main enum DockTest {
  static func main() {
    let name = "dock.test." + UUID().uuidString
    let store = UserDefaults(suiteName: name)!
    defer { store.removePersistentDomain(forName: name) }
    precondition(DockBoard.count == 100)
    var seen = Set<DockBoard.Piles>()
    var flights = 0
    for level in 0..<100 {
      var b = DockBoard(level)
      precondition(seen.insert(b.piles).inserted && b.distance > 0 && !b.won)
      precondition(!b.perform(DockMove(from: 0, to: 0)))
      let optimal = b.distance
      for _ in 0..<optimal {
        let before = b
        let step = b.hint!
        let lift = DockLift(b, step, startX: 0)
        for frame in 0...240 {
          let t = Double(frame) / 240
          let pose = lift.position(t)
          if pose.attached && t >= 0.41 && t <= 0.68 {
            precondition(pose.y - DockLift.box > Double(b.capacity) * DockLift.box)
          }
          precondition(pose.y >= min(lift.pick, lift.drop) - 0.00001)
        }
        precondition(b.perform(step))
        precondition(b.distance == before.distance - 1)
        b.undo()
        precondition(b == before)
        _ = b.perform(step)
        flights += 1
      }
      precondition(b.won && b.steps == optimal && b.hint == nil)
      b.save(store)
      precondition(DockBoard.load(store) == b)
      precondition(DockBoard.load(store, level: level) == b)
      b.undo()
      precondition(!b.won)
    }
    precondition(DockBoard.cleared(store).count == 100)
    print("PASS 100 distinct solvable docks, \(flights) lifts, clearance, undo and save")
  }
}
