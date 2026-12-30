import SceneKit
import SwiftUI

final class AtlasMeter: NSObject, SCNSceneRendererDelegate {
  let lock = NSLock()
  var frames = [(Double, Bool)]()
  private var flapping = false
  func wings(_ moving: Bool) {
    lock.lock()
    flapping = moving
    lock.unlock()
  }
  func renderer(
    _ renderer: SCNSceneRenderer, didRenderScene scene: SCNScene, atTime time: TimeInterval
  ) {
    lock.lock()
    frames.append((CACurrentMediaTime(), flapping))
    lock.unlock()
  }
  func report(_ name: String) {
    lock.lock()
    let t = frames
    frames.removeAll()
    lock.unlock()
    let values = Array(t.dropFirst(35))
    guard values.count > 3 else { return }
    let pairs = zip(values.dropFirst(), values)
    let gaps = pairs.map { ($0.0 - $1.0) * 1000 }.sorted()
    let active = pairs.filter { $0.0.1 && $0.1.1 }.map { ($0.0.0 - $0.1.0) * 1000 }.sorted()
    let stats: [String: Double] = [
      "count": Double(values.count), "fps": Double(gaps.count) / (values.last!.0 - values.first!.0),
      "p95": gaps[Int(Double(gaps.count) * 0.95)], "max": gaps.last!,
      "wingFrames": Double(active.count), "wingMax": active.last ?? 0,
      "wingOver25": Double(active.filter { $0 > 25 }.count),
      "wingFPS": Double(active.count) * 1000 / max(1, active.reduce(0, +)),
      "over25": Double(gaps.filter { $0 > 25 }.count),
    ]
    let dest = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    try! JSONEncoder().encode(stats).write(
      to: dest.appendingPathComponent(name + ".json"), options: .atomic)
  }
}
struct MeasuredIsland: View {
  @State private var lots = [Int](repeating: 0, count: 6)
  static let meter = AtlasMeter()
  var body: some View {
    IslandAtlas(
      focus: nil, rewards: 0, editing: false, lots: lots, reset: 0, open: { _ in }, build: { _ in }
    )
    .task {
      try? await Task.sleep(for: .seconds(24))
      Self.meter.report("empty")
      lots = [1, 2, 3, 4, 5, 6]
      try? await Task.sleep(for: .seconds(24))
      Self.meter.report("full")
    }
  }
}
