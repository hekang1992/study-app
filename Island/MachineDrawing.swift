import SceneKit
import SwiftUI
import simd

// The car and the assembly buttons share one orthographic projection. The pivot
// sits on the axle line so a raised front wheel leaves the rear tire on the road.
struct ClassicFrame {
  let machine: Machine
  let pose: MachinePose
  let power: Float
  let orientation: simd_quatf
  let body: simd_quatf
  let origin: SIMD3<Float>
  let travel: Float
  let scale: Float
  static let ground: Float = 188

  init(_ machine: Machine, seconds: Double = 0, reduced: Bool = false, throttle: Double? = nil) {
    self.machine = machine
    pose = throttle.map { machine.driven(shaft: seconds, power: $0) } ?? machine.pose(at: seconds)
    power = Float(throttle ?? sin(.pi * min(1, max(0, seconds / Machine.duration))))
    func radius(_ part: MachinePart?) -> Float {
      part == .tire ? 41 : part == .fan ? 34 : 33
    }
    let rear = radius(machine[.rear])
    let front = radius(machine[.front])
    let slope = asin((front - rear) / 156)
    var tilt = slope
    switch machine.experiment {
    case .wheelie: tilt -= Float(pose.angle)
    case .wobble: tilt += Float(pose.angle)
    case .uneven: tilt += 0.012 * power * sin(Float(pose.axle))
    default: break
    }
    let contact = max(rear + 78 * sin(tilt), front - 78 * sin(tilt))
    let lift =
      machine.experiment == .fly || machine.experiment == .drive
        || machine.experiment == .race || machine.experiment == .reverse ? Float(pose.lift) : 0
    // Match road motion to the circumference of the fitted wheels. With one
    // fan only the tire still touching the road determines the distance.
    let rollingRadius =
      machine[.rear] == .fan ? front : machine[.front] == .fan ? rear : (front + rear) / 2
    travel = pose.travel == 0 ? 0 : Float(pose.axle) * rollingRadius
    let shift = reduced ? 0 : 68 * tanh(travel / 125) * power
    origin = [shift, contact + lift, 0]
    body = simd_quatf(angle: tilt, axis: [0, 0, 1])
    let yaw: Float = -0.14 - (reduced ? 0 : 0.12 * power)
    orientation =
      simd_quatf(angle: 0.14, axis: [1, 0, 0]) * simd_quatf(angle: yaw, axis: [0, 1, 0])
    let headroom = contact + lift + 118 + 96 * abs(sin(tilt))
    scale = min(1.13, 177 / headroom)
  }

  func point(_ socket: MachineSocket) -> CGPoint {
    let local: SIMD3<Float>
    switch socket {
    case .motor: local = [-50, 63, 44]
    case .drive: local = [12, 63, 44]
    case .rear: local = [-78, 0, 44]
    case .front: local = [78, 0, 44]
    }
    let p = orientation.act(origin + body.act(local))
    return CGPoint(x: CGFloat(350 + p.x * scale), y: CGFloat(Self.ground - p.y * scale))
  }
}

extension MachinePart {
  fileprivate func model(_ socket: MachineSocket) -> String {
    switch self {
    case .motor: return "Motor"
    case .belt: return "Belt"
    case .gear: return "Gear"
    case .wheel, .tire, .fan:
      return (socket == .front ? "Front" : "Rear") + rawValue.capitalized
    }
  }
}

extension SCNNode {
  fileprivate var classicKey: String { String(name?.prefix { $0 != "." } ?? "") }
}

@MainActor private final class ClassicStage {
  let scene = SCNScene()
  let lens = SCNNode()
  let table = SCNNode()

  init() {
    scene.background.contents = UIColor.clear
    scene.rootNode.addChildNode(table)
    lens.camera = SCNCamera()
    lens.camera?.usesOrthographicProjection = true
    lens.camera?.projectionDirection = .vertical
    lens.camera?.zNear = 1
    lens.camera?.zFar = 1600
    lens.position.z = 700
    scene.rootNode.addChildNode(lens)
    func light(
      _ kind: SCNLight.LightType, _ strength: CGFloat, _ tint: String, _ angles: SIMD3<Float>
    ) {
      let node = SCNNode()
      node.light = SCNLight()
      node.light?.type = kind
      node.light?.intensity = strength
      node.light?.color = UIColor(toy: tint)
      node.simdEulerAngles = angles
      scene.rootNode.addChildNode(node)
    }
    light(.ambient, 510, "eff5ff", .zero)
    light(.directional, 830, "fff8e9", [-0.85, -0.47, 0])
    light(.directional, 375, "dcefff", [-0.35, 2.1, 0])
  }
}

// Render the same meshes in the tray and drag preview without keeping six
// additional interactive SceneKit views alive.
struct MachinePartArt: View {
  let part: MachinePart
  @MainActor private static let thumbnails: [MachinePart: UIImage] = {
    let stage = ClassicStage()
    let renderer = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)
    renderer.scene = stage.scene
    renderer.pointOfView = stage.lens
    let source = Models.workshop("Classic")
    var images: [MachinePart: UIImage] = [:]
    for part in MachinePart.allCases {
      guard let node = source.childNodes.first(where: { $0.classicKey == part.model(.front) })
      else { continue }
      node.removeFromParentNode()
      node.position = SCNVector3Zero
      let mount = SCNNode()
      mount.addChildNode(node)
      mount.simdEulerAngles = [0.17, -0.22, 0]
      stage.table.addChildNode(mount)
      let box = stage.table.boundingBox
      let mid = (box.min.y + box.max.y) / 2
      stage.lens.position = SCNVector3((box.min.x + box.max.x) / 2, mid, 700)
      let span = max(box.max.x - box.min.x, box.max.y - box.min.y)
      stage.lens.camera?.orthographicScale = Double(span) * 0.535
      images[part] = renderer.snapshot(
        atTime: 0, with: CGSize(width: 192, height: 192), antialiasingMode: .multisampling2X)
      mount.removeFromParentNode()
    }
    return images
  }()

  var body: some View {
    Image(uiImage: Self.thumbnails[part] ?? UIImage()).resizable().scaledToFit()
      .frame(width: 90, height: 90).shadow(color: .black.opacity(0.18), radius: 2, y: 3)
      .accessibilityHidden(true)
  }
}

struct ClassicRig: UIViewRepresentable {
  let frame: ClassicFrame
  func makeUIView(context: Context) -> ClassicView { ClassicView() }
  func updateUIView(_ view: ClassicView, context: Context) { view.apply(frame) }
}

final class ClassicView: SCNView {
  private let stage = ClassicStage()
  private let pivot = SCNNode()
  private let vehicle = Models.workshop("Classic")
  private let shadow = SCNNode()
  private var parts = [String: SCNNode]()
  private var shafts = [(node: SCNNode, rest: simd_quatf, input: Bool)]()
  private var tread = [SCNNode]()
  private var stripes = [SCNNode]()
  private var air = [MachineSocket: [SCNNode]]()

  init() {
    super.init(frame: .zero, options: nil)
    scene = stage.scene
    pointOfView = stage.lens
    backgroundColor = .clear
    isOpaque = false
    isUserInteractionEnabled = false
    antialiasingMode = .multisampling2X
    rendersContinuously = false
    preferredFramesPerSecond = 60
    stage.table.addChildNode(pivot)
    pivot.addChildNode(vehicle)
    vehicle.position.y = -33
    for node in vehicle.childNodes where node.classicKey != "Chassis" {
      parts[node.classicKey] = node
      if node.classicKey.hasPrefix("Front") || node.classicKey.hasPrefix("Rear") {
        shafts.append((node, node.simdOrientation, false))
      }
      node.enumerateChildNodes { child, _ in
        switch child.classicKey {
        case "MotorShaft", "Input": self.shafts.append((child, child.simdOrientation, true))
        case "Output": self.shafts.append((child, child.simdOrientation, false))
        default: break
        }
      }
    }
    if let belt = parts["Belt"] {
      for _ in 0..<15 {
        let link = box(5.4, 2.4, 1.5, "ffdf86")
        belt.addChildNode(link)
        tread.append(link)
      }
    }
    makeTrack()
    for socket in [MachineSocket.rear, .front] {
      for i in 0..<12 {
        let fleck = box(10, 4, 2.5, ["fff6c9", "5fe9f5", "ffa89b", "ffcf3f"][i % 4])
        stage.table.addChildNode(fleck)
        air[socket, default: []].append(fleck)
      }
    }
  }

  required init?(coder: NSCoder) { fatalError("Use ClassicView()") }

  private func box(_ w: CGFloat, _ h: CGFloat, _ d: CGFloat, _ hex: String) -> SCNNode {
    let block = SCNBox(width: w, height: h, length: d, chamferRadius: min(w, h, d) * 0.45)
    block.chamferSegmentCount = 3
    block.materials = [Models.coat(UIColor(toy: hex))]
    return SCNNode(geometry: block)
  }

  private func makeTrack() {
    let road = box(452, 7, 131, "627b92")
    road.position.y = -3.5
    stage.table.addChildNode(road)
    for _ in 0..<10 {
      let stripe = box(23, 0.8, 5, "fff5d5")
      stripes.append(stripe)
      stage.table.addChildNode(stripe)
    }
    let surface = SCNPlane(width: 307, height: 124)
    let texture = UIGraphicsImageRenderer(size: CGSize(width: 128, height: 128)).image { image in
      let context = image.cgContext
      let colors = [UIColor(white: 0, alpha: 0.58).cgColor, UIColor.clear.cgColor]
      if let gradient = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: nil)
      {
        let center = CGPoint(x: 64, y: 64)
        context.drawRadialGradient(
          gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: 64,
          options: [])
      }
    }
    surface.firstMaterial?.diffuse.contents = texture
    surface.firstMaterial?.lightingModel = .constant
    surface.firstMaterial?.writesToDepthBuffer = false
    shadow.geometry = surface
    shadow.eulerAngles.x = -.pi / 2
    shadow.position.y = 0.15
    stage.table.addChildNode(shadow)
  }

  // Two straight spans and two semicircular returns. The markers maintain the
  // same linear speed across the tangent points and around both pulleys.
  private func moveBelt(_ shaft: Float) {
    let radius: Float = 15
    let arc = radius * Float.pi
    let loop = 72 + 2 * arc
    for (i, node) in tread.enumerated() {
      let cursor = (shaft * radius + loop * Float(i) / Float(tread.count)).truncatingRemainder(
        dividingBy: loop)
      let side: Float = cursor < loop / 2 ? 1 : -1
      let s = cursor.truncatingRemainder(dividingBy: loop / 2)
      let angle = max(0, s - 36) / radius
      let x = s <= 36 ? s - 18 : 18 + radius * sin(angle)
      node.simdPosition = [side * x, side * radius * cos(angle), 5]
      node.eulerAngles.z = -angle
    }
  }

  func apply(_ frame: ClassicFrame) {
    SCNTransaction.begin()
    SCNTransaction.disableActions = true
    defer {
      SCNTransaction.commit()
      setNeedsDisplay()
    }
    stage.lens.camera?.orthographicScale = 150 / Double(frame.scale)
    stage.table.position.y = (150 - ClassicFrame.ground) / frame.scale
    stage.table.simdOrientation = frame.orientation
    pivot.simdPosition = frame.origin
    pivot.simdOrientation = frame.body
    let fitted = MachineSocket.allCases.compactMap { frame.machine[$0]?.model($0) }
    for (name, node) in parts { node.isHidden = !fitted.contains(name) }
    for shaft in shafts {
      let name = shaft.node.classicKey
      var angle = Float(shaft.input ? frame.pose.shaft : frame.pose.axle)
      if name.hasSuffix("Fan") { angle *= 1.5 }
      if frame.travel != 0 && name.hasSuffix("Tire") { angle = frame.travel / 41 }
      if frame.travel != 0 && name.hasSuffix("Wheel") { angle = frame.travel / 33 }
      shaft.node.simdOrientation =
        simd_quatf(angle: -angle, axis: [0, 0, 1]) * shaft.rest
    }
    if frame.machine[.drive] == .belt { moveBelt(Float(frame.pose.shaft)) }
    shadow.position.x = frame.origin.x
    shadow.opacity = CGFloat(max(0.32, 1 - frame.pose.lift / 66))
    let travel = frame.travel - frame.origin.x
    for (i, stripe) in stripes.enumerated() {
      let x = Float(i * 45) - 202.5 - travel.truncatingRemainder(dividingBy: 45)
      stripe.simdPosition = [x, 0.4, 57]
      stripe.opacity = CGFloat(min(1, max(0, (215 - abs(x)) / 14)))
    }
    airflow(frame)
  }

  private func airflow(_ frame: ClassicFrame) {
    for (socket, flecks) in air {
      let active = frame.machine[socket] == .fan && frame.pose.axle != 0
      let side: Float = socket == .front ? 1 : -1
      let source = frame.origin + frame.body.act([side * 78, 0, 44])
      for (i, node) in flecks.enumerated() {
        node.isHidden = !active
        guard active else { continue }
        let u = (Float(abs(frame.pose.axle)) * 0.26 + Float(i) / Float(flecks.count))
          .truncatingRemainder(dividingBy: 1)
        let wave = 14 * sin(7 * u + Float(i) * 3)
        let up: Float = frame.pose.axle < 0 ? 95 : -52
        let height = max(6, source.y + wave + up * u)
        node.simdPosition = [source.x + side * (32 + u * 135), height, 51 + wave]
        node.simdEulerAngles = [u * 5, 0, side * u * 8]
        node.opacity = CGFloat(frame.power * sin(.pi * u))
      }
    }
  }
}
