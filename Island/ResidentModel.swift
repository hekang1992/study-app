import SceneKit
import SwiftUI

/// A single live SceneKit viewport, independent of the room artwork.
struct ResidentModel: UIViewRepresentable, Animatable {
  let resident: MeadowAnimal
  var yaw, zoom: Double
  let trigger: Int
  let stego: Bool
  @Environment(\.accessibilityReduceMotion) private var reduced
  @Environment(\.scenePhase) private var phase
  var animatableData: AnimatablePair<Double, Double> {
    get { AnimatablePair(yaw, zoom) }
    set {
      yaw = newValue.first
      zoom = newValue.second
    }
  }

  init(resident: MeadowAnimal, yaw: Double, zoom: Double, trigger: Int, stego: Bool) {
    self.stego = stego
    self.resident = resident
    self.yaw = yaw
    self.zoom = zoom
    self.trigger = trigger
  }

  func makeCoordinator() -> LodgeStage { LodgeStage() }
  func makeUIView(context: Context) -> ToyView { LodgeStage.makeView() }
  func updateUIView(_ view: ToyView, context: Context) {
    context.coordinator.update(
      view, stego: stego, cast: [resident], aspect: 0, yaw: yaw, zoom: zoom, trigger: trigger,
      active: phase == .active, reduced: reduced)
  }
  static func dismantleUIView(_ view: ToyView, coordinator: LodgeStage) { coordinator.stop() }
}

/// The cabinet has one shared viewport. All residents use the same
/// meshes, joint names, lighting and shaders as the enlarged viewer.
struct LodgeCast: UIViewRepresentable {
  let size: CGSize
  let stego: Bool
  @Environment(\.scenePhase) private var phase
  @Environment(\.accessibilityReduceMotion) private var reduced
  func makeCoordinator() -> LodgeStage { LodgeStage() }
  func makeUIView(context: Context) -> ToyView { LodgeStage.makeView() }
  func updateUIView(_ view: ToyView, context: Context) {
    context.coordinator.update(
      view, stego: stego, cast: MeadowAnimal.allCases, aspect: size.width / max(1, size.height),
      yaw: 0, zoom: 1,
      trigger: 0, active: phase == .active, reduced: reduced)
  }
  static func dismantleUIView(_ view: ToyView, coordinator: LodgeStage) { coordinator.stop() }
}

@MainActor final class LodgeStage: NSObject {
  static func makeView() -> ToyView {
    let v = ToyView()
    v.camera(span: 1, pitch: 0)
    v.antialiasingMode = .multisampling4X
    v.scene?.rootNode.childNodes.compactMap(\.light).forEach { light in
      if light.type == .ambient { light.intensity = 535 } else { light.intensity *= 0.89 }
    }
    let rim = SCNNode()
    let light = SCNLight()
    light.type = .directional
    light.color = UIColor(toy: "ffe3ae")
    light.intensity = 480
    rim.light = light
    rim.eulerAngles = SCNVector3(-0.69, 2.64, 0)
    v.scene?.rootNode.addChildNode(rim)
    return v
  }
  private weak var view: ToyView?
  private var selectedStego = false
  private var actors = [LodgeActor]()
  private var clock: CADisplayLink?
  private var reaction = -10.0, yaw = 0.0, zoom = 1.0, aspect = 0.0
  private var trigger = 0
  private var reduced = false
  func update(
    _ view: ToyView, stego: Bool, cast: [MeadowAnimal], aspect: Double, yaw: Double, zoom: Double,
    trigger: Int,
    active: Bool, reduced: Bool
  ) {
    self.view = view
    self.aspect = aspect
    self.yaw = yaw
    self.zoom = zoom
    self.reduced = reduced
    if actors.map(\.resident) != cast || selectedStego != stego {
      selectedStego = stego
      view.content.childNodes.forEach { $0.removeFromParentNode() }
      actors = cast.map { LodgeActor($0, parent: view.content, stego: stego) }
      self.trigger = trigger
      reaction = -10
    }
    let now = CACurrentMediaTime()
    if trigger != self.trigger {
      self.trigger = trigger
      reaction = now
    }
    if !active || reduced {
      stop()
    } else if clock == nil {
      let c = CADisplayLink(target: self, selector: #selector(tick))
      c.preferredFramesPerSecond = cast.count > 1 ? 30 : 60
      c.add(to: .main, forMode: .common)
      clock = c
    }
    draw(now)
  }
  func stop() {
    clock?.invalidate()
    clock = nil
  }
  @objc private func tick(_ link: CADisplayLink) {
    guard let view else {
      stop()
      return
    }
    if view.window != nil { draw(link.timestamp) }
  }
  private func draw(_ now: Double) {
    guard let view else { return }
    SCNTransaction.begin()
    SCNTransaction.disableActions = true
    for actor in actors {
      actor.draw(
        time: now, elapsed: now - reaction, aspect: aspect, yaw: yaw, zoom: zoom, reduced: reduced)
    }
    SCNTransaction.commit()
    view.setNeedsDisplay()
  }
}

@MainActor private final class LodgeActor {
  let resident: MeadowAnimal
  private let stego: Bool
  private let mount = SCNNode(), pivot = SCNNode(), model: SCNNode
  private var joints = [String: [SCNNode]]()
  private var dragon: SkyfinRig?
  private static let contact: SCNPlane = {
    let plane = SCNPlane(width: 1.28, height: 1.06)
    let image = UIGraphicsImageRenderer(size: CGSize(width: 128, height: 128)).image { renderer in
      let ink = UIColor(toy: "562715")
      let colors = [0.55, 0.38, 0].map { ink.withAlphaComponent(CGFloat($0)).cgColor }
      if let g = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray,
        locations: [0, 0.44, 1])
      {
        let center = CGPoint(x: 64, y: 64)
        renderer.cgContext.drawRadialGradient(
          g, startCenter: center, startRadius: 0, endCenter: center, endRadius: 63, options: [])
      }
    }
    let m = SCNMaterial()
    m.lightingModel = .constant
    m.diffuse.contents = image
    m.writesToDepthBuffer = false
    plane.materials = [m]
    return plane
  }()

  private let height: Double
  init(_ resident: MeadowAnimal, parent: SCNNode, stego: Bool) {
    self.stego = stego
    self.resident = resident
    switch resident {
    case .dinosaur: model = Models.lodgeModel(stego ? "Sunny" : "Sprout")
    case .skyfin: model = Models.skyfin()
    case .starflare: model = Models.starflare()
    case .moonwing: model = Models.moonwing()
    case .butterfly: model = Models.butterfly()
    default: model = Models.meadow(MeadowWalk.models[resident.id])
    }
    height =
      [0.765, 0.725, 0.825, 0.72, 0.695, 0.756, stego ? 0.99 : 1.12, 1.08, 1.11, 1.62, 1.48][resident.id]
    parent.addChildNode(mount)
    let shadow = SCNNode(geometry: Self.contact)
    shadow.simdScale = SIMD3(repeating: Float(height))
    shadow.eulerAngles.x = -.pi / 2
    shadow.renderingOrder = -1
    mount.addChildNode(shadow)
    mount.addChildNode(pivot)
    pivot.addChildNode(model)
    // Preserve the original baked vertex shading. Use a narrower catchlight
    // on polished eyes and a broader highlight on fur and wing leather.
    model.enumerateChildNodes { node, _ in
      if let mat = node.geometry?.firstMaterial {
        let dark = ["Enamel 2d2031", "Enamel 231834", "Enamel 192743", "Enamel 121934"].contains(
          node.name ?? "")
        mat.specular.contents = UIColor(white: dark ? 0.66 : 0.16, alpha: 1)
        mat.shininess = dark ? 0.56 : 0.18
      }
    }
    if resident == .skyfin || resident == .starflare || resident == .moonwing {
      dragon = SkyfinRig(model, shadow: SCNNode())
    } else {
      model.enumerateChildNodes { [self] n, _ in
        if let name = n.name?.split(separator: ".").first {
          joints[String(name), default: []].append(n)
        }
      }
    }
  }
  func draw(time: Double, elapsed: Double, aspect: Double, yaw: Double, zoom: Double, reduced: Bool)
  {
    let index = resident.id
    let shelf = aspect > 0
    let t = reduced ? 0 : time + Double(index) * 1.97
    let u = min(1, max(0, elapsed / (resident == .starflare ? 2.25 : 1.5)))
    let pulse = reduced ? 0 : pow(sin(.pi * u), 2)
    let wave = sin(4 * .pi * u) * pulse
    let breath = reduced ? 0 : sin(t * 2.7)
    let blink =
      reduced ? 1 : 1 - 0.9 * max(0, 1 - abs(t.truncatingRemainder(dividingBy: 3.7) - 2.3) / 0.088)
    let fit = 1 - pulse * (dragon == nil ? 0 : 0.23)
    let fraction = shelf ? 0.124 : (dragon == nil ? 0.475 : 0.432) * zoom * fit
    let slot = resident.shelf
    let x = shelf ? (slot.x / 1920 - 0.5) * aspect : 0
    let y = shelf ? 0.5 - (slot.top + 224) / 1440 : -0.199 - (zoom - 1) * 0.094
    mount.position = SCNVector3(x, y, 0)
    mount.eulerAngles.x = shelf ? 0.255 : 0.24
    mount.simdScale = SIMD3(repeating: Float(fraction / height))
    pivot.eulerAngles.y = Float(
      (resident == .dinosaur && stego ? -0.87 : resident.angle) + yaw + (shelf ? breath * 0.075 : 0)
    )
    func joint(_ key: String, _ block: (SCNNode) -> Void) { joints[key]?.forEach(block) }
    if let dragon {
      var f = MeadowWalk.Flight()
      // The map's initial Z is a footpath coordinate. The room origin is the rug.
      f.body.x = 0
      f.body.z = 0
      f.clock = t
      f.phase = t * 13.8
      f.spread = min(1, pulse * 1.45)
      f.power = f.spread * 0.84
      if resident == .moonwing {
        f.height = 0.47 * pulse
        f.tuck = min(1, 1.5 * pulse)
        f.bank = 0.17 * wave
        f.pitch = 0.12 * pulse
        f.body.x = 0.27 * wave
      } else if resident == .skyfin {
        f.height = 0.25 * pulse
        f.tuck = pulse
      }
      if resident == .starflare {
        f.inhale = sin(.pi * min(1, u * 3)) * pulse
        f.breath = min(1, pulse * 1.4)
      }
      f.body.yaw = resident == .starflare ? pulse * 0.37 : 0
      dragon.draw(f)
      model.position.y += 0.017
    } else if resident == .butterfly {
      // Turn the dorsal wing pattern towards the viewer and keep the contact
      // shadow on the rug while the insect moves in a small arc above it.
      let flap = 0.34 + (0.19 + 0.35 * pulse) * sin(t * 8.3 + 7 * u)
      joint("WingL") { $0.eulerAngles.z = -Float(flap) }
      joint("WingR") { $0.eulerAngles.z = Float(flap) }
      model.position = SCNVector3(0.48 * wave, 0.69 + 0.052 * breath + 0.34 * pulse, 0)
      model.eulerAngles = SCNVector3(-1.57, 0.12 * breath, -0.15 * breath - 0.38 * wave)
    } else if resident == .dinosaur {
      joint("Nod") {
        $0.eulerAngles = SCNVector3(-0.12 + 0.05 * breath + 0.22 * wave, 0.07 * breath, 0)
      }

      joint("Eyes") { $0.scale.y = Float(blink) }
      joint("Tail root") { $0.eulerAngles.y = Float(0.17 * breath + 0.34 * wave) }
      for side in ["L", "R"] {
        let dir = side == "L" ? 1.0 : -1.0
        joint("Hind" + side) { $0.position.y = 0.193 + Float(0.048 * max(0, dir * wave)) }
        joint("Front" + side) { $0.position.y = 0.193 + Float(0.082 * max(0, -dir * wave)) }
      }
    } else {
      let hop = resident == .sheep ? 0.18 * abs(wave) : 0
      model.position.y = Float(hop)
      model.eulerAngles.y = Float(resident == .corgi ? 0.40 * wave : 0)
      joint("Sniff") { n in
        let nod = resident == .fawn ? 0.68 * wave : resident == .pig ? 0.54 * pulse : 0.05 * wave
        n.eulerAngles = SCNVector3(
          -0.26 + nod + 0.036 * breath, 0.12 * breath + 0.19 * wave, 0.07 * wave)
      }
      joint("Wag") {
        $0.eulerAngles.y = Float(
          0.17 * sin(t * 3.8) + (resident == .fox ? 1.1 : 0.44) * sin(u * 22) * pulse)
      }
      joint("Breathe") { $0.scale.y = Float(1 + 0.021 * breath) }
      joint("FrontL") { $0.eulerAngles.x = Float(resident == .panda ? -1.46 * pulse : 0) }
      for s in ["L", "R"] {
        joint("Blink" + s) { $0.scale.y = Float(blink) }
        joint("Ear" + s) {
          $0.eulerAngles.z = Float((s == "L" ? -1.0 : 1.0) * (0.07 * breath + 0.24 * wave))
        }
      }
    }
  }
}
