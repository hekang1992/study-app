import SceneKit
import SwiftUI

// Installed by workshop_probe.sh into a disposable iPad target.
struct ProbeRoot: UIViewControllerRepresentable {
  func makeUIViewController(context: Context) -> ProbeController { ProbeController() }
  func updateUIViewController(_ uiViewController: ProbeController, context: Context) {}
}

final class FrameMeter: NSObject, SCNSceneRendererDelegate {
  let lock = NSLock()
  var times = [Double]()
  func renderer(
    _ renderer: SCNSceneRenderer, didRenderScene scene: SCNScene, atTime time: TimeInterval
  ) {
    lock.lock()
    times.append(CACurrentMediaTime())
    lock.unlock()
  }
  func read() -> [Double] {
    lock.lock()
    defer { lock.unlock() }
    return times
  }
}
@MainActor final class ProbeController: UIViewController {
  var id = -1, drive = WorkshopDrive(0), car = Machine()
  var clock: CADisplayLink?
  var stage: SCNView?
  var meter = FrameMeter()
  var start = 0.0, prior = 0.0
  let home = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
  var results = [[String: Double]]()
  var updates = [Double]()
  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    if id < 0 { next() }
  }
  // Capture transforms outside the frame measurements. Work in vehicle space
  // to remove camera motion. Store the actual floor transform independently.
  func recordPoses() {
    guard let stage else { return }
    let base = (stage as? FoundryView)?.model ?? (stage as! ClassicView).probeVehicle
    var samples = [[String: [Float]]]()
    func matrix(_ m: simd_float4x4) -> [Float] {
      [m.columns.0, m.columns.1, m.columns.2, m.columns.3].flatMap { [$0.x, $0.y, $0.z] }
    }
    var d = WorkshopDrive(id)
    for j in 0...65 {
      let variant = j >= 33 ? 1 : 0
      let frame = j % 33
      if frame == 0 { d = WorkshopDrive(id) }
      if let v = stage as? FoundryView {
        v.selectSlots([variant, variant, variant, variant])
        d.goal = frame < 16 || frame > 26 ? 1 : 0
        d.input = frame < 8 ? 0 : frame < 18 ? 1 : frame < 24 ? 0 : -1
        for _ in 0..<16 { d.step(1 / 120) }
        v.operate(d, orbit: 0, zoom: 1, reduced: false)
      } else if let v = stage as? ClassicView {
        if variant == 1 {
          _ = car.install(.tire, at: .rear)
          _ = car.install(.tire, at: .front)
        }
        v.apply(ClassicFrame(car, seconds: Double(j) * 0.34, throttle: 0.9))
      }
      var transforms = ["floor": matrix(base.simdWorldTransform)]
      func visit(_ node: SCNNode) {
        guard !node.isHidden else { return }
        if let key = node.name, node.geometry == nil {
          transforms[key] = matrix(simd_inverse(base.simdWorldTransform) * node.simdWorldTransform)
        }
        for child in node.childNodes { visit(child) }
      }
      visit(base)
      samples.append(transforms)
    }
    try! JSONEncoder().encode(samples).write(
      to: home.appendingPathComponent("poses_\(id).json"), options: .atomic)
  }
  func next() {
    clock?.invalidate()
    stage?.delegate = nil
    stage?.removeFromSuperview()
    stage = nil
    id += 1
    guard id <= 30 else {
      try! Data("done".utf8).write(to: home.appendingPathComponent("probe.done"))
      return
    }
    if id == 30 {
      _ = car.install(.motor)
      _ = car.install(.belt)
      _ = car.install(.wheel)
      _ = car.install(.wheel)
      stage = ClassicView()
    } else {
      let foundry = FoundryView(id, stage: true)
      foundry.selectSlots([0, 0, 0, 0])
      stage = foundry
      drive = WorkshopDrive(id)
    }
    stage!.frame = view.bounds
    meter = FrameMeter()
    stage!.delegate = meter
    view.addSubview(stage!)
    view.layoutIfNeeded()
    updates = []
    start = CACurrentMediaTime()
    prior = start
    clock = CADisplayLink(target: self, selector: #selector(refresh))
    clock!.preferredFramesPerSecond = 60
    clock!.add(to: .main, forMode: .common)
  }
  @objc func refresh() {
    let now = CACurrentMediaTime()
    let t = now - start
    if t > 3.3 {
      let values = meter.read().filter { $0 >= start + 0.55 }
      let gaps = zip(values.dropFirst(), values).map { ($0 - $1) * 1000 }.sorted()
      if gaps.count > 2 {
        let fps = Double(gaps.count) / (values.last! - values.first!)
        let row: [String: Double] = [
          "id": Double(id), "fps": fps, "frames": Double(values.count),
          "p95": gaps[Int(Double(gaps.count) * 0.95)], "max": gaps.last!,
          "over25": Double(gaps.filter { $0 > 25 }.count),
          "cpu95": updates.sorted()[Int(Double(updates.count) * 0.95)],
        ]
        results.append(row)
      }
      try! JSONEncoder().encode(results).write(
        to: home.appendingPathComponent("probe.json"), options: .atomic)
      recordPoses()
      next()
      return
    }
    if let rig = stage as? FoundryView {
      drive.input = t < 1.8 ? 1 : -1
      drive.goal = t < 2.1 ? 1 : 0
      drive.step(now - prior)
      rig.operate(drive, orbit: 0.35 * sin(2 * t), zoom: 1, reduced: false)
    } else if let rig = stage as? ClassicView {
      rig.apply(ClassicFrame(car, seconds: t * 9, reduced: false, throttle: 0.82))
    }
    if t > 0.55 { updates.append(1000 * (CACurrentMediaTime() - now)) }
    prior = now
  }
}
