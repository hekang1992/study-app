import SceneKit
import SwiftUI

struct BuilderView: UIViewRepresentable {
  let id: Int
  let slots: [Int?]
  let progress: Double, yaw: Double
  let stage: Bool
  var dispatch: DispatchModel? = nil
  var motion: WorkshopMove? = nil
  func makeUIView(context: Context) -> FoundryView {
    let view = FoundryView(id, stage: stage)
    if let dispatch { ExpeditionArt.equip(view, dispatch) }
    return view
  }
  func updateUIView(_ view: FoundryView, context: Context) {
    if let motion {
      view.play(
        slots, from: motion.start, offset: 0, duration: motion.duration, angle: yaw, hold: nil,
        move: motion)
    } else {
      view.endTicks()
      view.drawKit(slots, phase: progress, yaw: yaw)
    }
  }
  static func dismantleUIView(_ view: FoundryView, coordinator: ()) { view.endTicks() }
}

@MainActor final class FoundryView: SCNView {
  var contacts: [(SCNNode, FootProfile)] = []
  let model: SCNNode
  let world = SCNNode(), lens = SCNNode()
  let id: Int, show: Bool
  var joints = [String: [SCNNode]]()
  var bits = [SCNNode](), extras = [SCNNode]()
  var cameraX = 0.0, cameraY = 95.0
  var previous = [Int?]()
  // Resolve rig paths once on a socket change. The display link only reads the four nodes.
  var fitted = [SCNNode?](repeating: nil, count: 4)
  var fishTails = [SCNNode?]()
  var hideVacancies = false
  private var lastViewport = CGSize.zero
  override func layoutSubviews() {
    super.layoutSubviews()
    guard show || hideVacancies, bounds.size != lastViewport, let pose = previousFrame else {
      return
    }
    lastViewport = bounds.size
    previousFrame = nil
    drawKit(previous, phase: pose.0, yaw: pose.1)
  }
  private var paintIndex = 0
  private var enamel = [(SCNMaterial, UIColor, Int)]()
  private static let palettes = [
    ["10ab9e", "fe9259", "ffd267"],
    ["e95062", "448cd9", "ffce58"],
    ["426cd6", "ffc350", "7bd7ca"],
    ["9571d8", "ed769a", "ffcc76"],
    ["69af4e", "f48634", "ffe083"],
  ]
  func repaint(_ choice: Int) {
    guard (0...Self.palettes.count).contains(choice), paintIndex != choice else { return }
    if enamel.isEmpty {
      // Match the named Blender coatings, leaving glass, tyres, joints and chrome intact.
      let groups = [
        ["ffb522", "ff693a", "f5a654", "9964ed", "ff991c"], ["ed4038", "ec5487", "79c732", "169960", "fc4b45"],
        ["009595", "0dbaba", "ffda50", "fa8072", "00aa99", "197bca"],
      ]
      model.enumerateChildNodes { node, _ in
        guard let material = node.geometry?.firstMaterial,
          let c = material.diffuse.contents as? UIColor,
          let hex = node.name?.split(separator: " ").last,
          let index = groups.firstIndex(where: { $0.contains(String(hex)) })
        else { return }
        self.enamel.append((material, c, index))
      }
    }
    paintIndex = choice
    for (material, old, group) in enamel {
      material.diffuse.contents = choice == 0 ? old : UIColor(toy: Self.palettes[choice - 1][group])
    }
    setNeedsDisplay()
  }
  let releasePoints: [[SIMD3<Float>]]
  private var previousFrame: (Double, Double)?
  // Optional display-clock transport. SwiftUI only publishes controls, not every 3D frame.
  var link: CADisplayLink?
  var playback: (Date, Double, Double)?
  private var timestamp: CFTimeInterval = 0
  private var move: WorkshopMove?
  var heading = 0.0
  func play(
    _ slots: [Int?], from start: Date, offset: Double, duration: Double, angle: Double,
    hold: Double?, move: WorkshopMove? = nil
  ) {
    heading = angle
    if let hold {
      endTicks()
      drawKit(slots, phase: hold, yaw: angle)
      return
    }
    let origin = move?.start ?? start
    if playback?.0 != origin || self.move != move {
      timestamp = CACurrentMediaTime() - max(0, Date().timeIntervalSince(origin))
    }
    self.move = move
    playback = (origin, offset, duration)
    selectSlots(slots)
    if link == nil {
      let l = CADisplayLink(target: self, selector: #selector(refresh(_:)))
      l.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
      l.add(to: .main, forMode: .common)
      link = l
    }
  }
  @objc private func refresh(_ tick: CADisplayLink) {
    guard let (_, offset, duration) = playback else { return }
    let elapsed = max(0, tick.timestamp - timestamp)
    let t = move?.position(elapsed) ?? min(1, offset + elapsed / duration)
    drawKit(previous, phase: t, yaw: heading)
    if let move { if elapsed >= move.duration { endTicks() } } else if t >= 1 { endTicks() }
  }
  func endTicks() {
    link?.invalidate()
    link = nil
    playback = nil
  }
  override func didMoveToWindow() {
    super.didMoveToWindow()
    if window == nil { endTicks() }
  }

  init(_ id: Int, stage: Bool) {
    releasePoints =
      id == 0
      ? [false, true].map { grab in
        let action = WorkshopAction(0, grab ? 8 : 0, 0)
        return (0..<36).map { action.release($0, grab: grab) }
      } : []
    self.id = id
    show = stage
    model = Models.workshop("Forge" + String(id))
    super.init(frame: .zero, options: nil)
    let scene = SCNScene()
    self.scene = scene
    scene.rootNode.addChildNode(world)
    world.addChildNode(model)
    scene.rootNode.addChildNode(lens)
    lens.camera = SCNCamera()
    lens.camera?.usesOrthographicProjection = true
    lens.camera?.projectionDirection = .vertical
    lens.camera?.zNear = 320
    lens.camera?.zFar = 2900
    pointOfView = lens
    isUserInteractionEnabled = false
    backgroundColor = .clear
    isOpaque = false
    scene.background.contents = UIColor.clear
    antialiasingMode = .multisampling2X
    preferredFramesPerSecond = 60
    model.enumerateChildNodes { child, _ in
      guard let key = child.name?.components(separatedBy: ".").first, child.geometry == nil else {
        return
      }
      self.joints[key, default: []].append(child)
    }
    if stage && (10...14).contains(id) {
      let names: [String]
      switch id {
      case 10: names = ["Boot"]
      case 12: names = ["Bug foot"]
      case 14: names = ["S20", "S21", "S30", "S31"]
      default: names = ["S00", "S01", "S10", "S11"]
      }
      for key in names {
        for joint in joints[key] ?? [] { contacts.append((joint, FootProfile(joint))) }
      }
    }
    for (n, kind) in [SCNLight.LightType.ambient, .directional, .directional].enumerated() {
      let l = SCNLight()
      let source = SCNNode()
      l.type = kind
      l.intensity = [458, 752, 389][n]
      l.color = UIColor(toy: ["f3f8ff", "fff0ce", "d4f8ff"][n])
      source.light = l
      source.eulerAngles = SCNVector3(-0.88, n == 1 ? -0.57 : 2.27, 0)
      if n == 1 && stage {
        l.castsShadow = true
        l.orthographicScale = 600
        l.shadowMapSize = CGSize(width: 768, height: 768)
        l.zNear = 2
        l.zFar = 2700
        l.shadowRadius = 3
        l.shadowSampleCount = 3
        l.shadowBias = 0.5
        l.shadowColor = UIColor(red: 0.09, green: 0.125, blue: 0.19, alpha: 0.25)
        source.position = SCNVector3(-370, 778, 549)
        source.look(at: SCNVector3Zero)
      }
      scene.rootNode.addChildNode(source)
    }
    if show {
      designStage()
      if id == 8 { fishTails = extras.map { $0.childNode(withName:"Tail pivot", recursively:true) } }
      optimizeStage()
    }
  }
  required init?(coder: NSCoder) { fatalError("Use FoundryView.init") }
  func one(_ k: String) -> SCNNode? { joints[k]?.first }
  func selectSlots(_ slots: [Int?]) {
    guard previous != slots else { return }
    for i in 0..<4 {
      for v in 0...1 {
        let node = one("S\(i)\(v)")
        node?.isHidden = (hideVacancies && slots[i] == nil) || (slots[i] ?? 0) != v
        node?.opacity = slots[i] == nil ? 0.165 : 1
      }
    }
    fitted = (0..<4).map { one("S\($0)\(slots[$0] ?? 0)") }
    previous = slots
    previousFrame = nil
  }
  func drawKit(_ slots: [Int?], phase: Double, yaw: Double) {
    if let p = previousFrame, p.0 == phase, p.1 == yaw, previous == slots { return }
    SCNTransaction.begin()
    SCNTransaction.disableActions = true
    defer {
      SCNTransaction.commit()
      setNeedsDisplay()
    }
    selectSlots(slots)
    previousFrame = (phase, yaw)
    let mask = slots.enumerated().reduce(0) { $0 | (($1.element ?? 0) << $1.offset) }
    let a = WorkshopAction(id, mask, phase)
    let t = a.t
    let cycle = a.cycle
    let spin = cycle * 6
    let walk = a.travel
    let travel = show ? walk : 0
    let fly = show ? a.lift : 0
    var pitch = show ? 0.235 : 0.14
    var span = show ? 364.0 : 250.0
    var turn = yaw + (show ? 0.31 : 0.16)
    var roll = 0.0
    var loc = SCNVector3(travel, fly, 0)
    cameraX = 0
    cameraY = show ? 119 : 96
    func part(_ i: Int) -> SCNNode? { one("S\(i)\(slots[i] ?? 0)") }
    func z(_ i: Int, _ angle: Double) { part(i)?.eulerAngles.z = Float(angle) }
    func x(_ i: Int, _ angle: Double) { part(i)?.eulerAngles.x = Float(angle) }
    func y(_ i: Int, _ angle: Double) { part(i)?.eulerAngles.y = Float(angle) }
    if (5...9).contains(id) && !show && hideVacancies {
      pitch = 0.28
      turn = yaw + 0.39
      span = id==5 ? 284 : 263
    }
    if id < 5 {
      if show { turn = yaw }
      for i in 0...1 { z(i, -walk / 33) }
      if show {
        cameraX = travel * 0.63 + (id < 2 ? 44 : 0)
        span = 327
      }
      part(2)?.opacity = slots[2] == nil ? 0.16 : CGFloat(0.86 + 0.14 * cos(57 * t))
    }
    if id >= 20 {
      let view = id == 24 ? -0.74 : id == 29 ? 0.69 : -0.31
      turn = yaw + view
      pitch = id == 27 ? 0.48 : 0.23
      cameraY = [25, 28].contains(id) ? 112 : id == 27 ? 72 : 96
      span = show ? 334 : 278
      if show {
        cameraX = travel * 0.76
        cameraY += fly * 0.78
        if id == 23 { cameraY += 11 + a.stroke * 0.5; span = 364 + a.stroke * 1.18 }
        if id == 24 { cameraX += 25; span = 365 }
        if id == 25 { span = 365; cameraY += fly * 0.22 }
        if id == 27 { span = 402 }
        if bounds.width > 0 { span = max(span, 494 * Double(bounds.height / bounds.width)) }
      } else if id == 27 { span = 315 }
      if id <= 24 {
        let distance = walk - WorkshopAction(id, mask, 0).travel
        z(0, -distance / 30)
        z(1, -distance / (id == 20 ? 44 : 30))
      }
    }
    switch id {
    case 0:
      let k = a.excavator
      one("Boom")?.eulerAngles.z = Float(k.boom)
      one("Stick")?.eulerAngles.z = Float(k.stick)
      z(3, k.curl)
      for finger in joints["Finger"] ?? [] {
        finger.eulerAngles.z = Float(finger.position.x > 0 ? 1 : -1) * Float(a.jaw)
      }
      if show {
        turn = yaw + a.slew
        cameraX = -76 + 78 * a.ramp(0.38, 0.72) - 62 * a.ramp(0.86, 1)
        cameraY = 108
        span = max(350, 615 * Double(bounds.height / max(1, bounds.width)))
        if bounds.isEmpty { span = 350 }
      } else {
        cameraX = 49
        span = 260
      }
    case 1:
      if show {
        turn = yaw
        cameraX = -22
        span = max(327, 548 * Double(bounds.height / max(1, bounds.width)))
      }
      let dy = 77 * (a.ramp(0.13, 0.39) - a.ramp(0.68, 0.93))
      for cable in joints["Cable"] ?? [] {
        cable.scale.y = Float(1 - dy / 96)
        cable.position.y = 0
      }
      for cargo in joints["Cargo"] ?? [] { cargo.position.y = Float(-92 + dy) }
      z(3, 0.052 * sin(t * 28) * a.arc(0.285, 0.79))
    case 2:
      z(3, a.dumpTilt)
      if show { cameraX = 4 }
    case 3:
      z(3, a.bladeTilt)
      if show {
        cameraX = travel + 58
        turn = yaw + 0.18
      }
    case 4:
      x(3, a.drumSpin)
      if show { cameraX = 32 }
    case 5:
      x(0, (a.alt(0) ? 78 : 102) * a.rotorTime)
      z(1, -0.12 * a.arc(0.3, 0.65))
      if show {
        let climb = a.ramp(0.34, 0.55)
        roll = a.noseUp
        turn = yaw + a.heading
        pitch = 0.275 + 0.09 * climb
        span = 338 + climb * 59
        loc.x -= 119
        cameraX = walk - 152 * a.ramp(0, 0.64)
        cameraY = 112 + fly * 0.958
        model.eulerAngles.x = Float(a.bank)
      }
      for name in ["RunwayWheel", "TailWheel"] {
        for w in joints[name] ?? [] {
          w.eulerAngles.z = Float(-a.wheelDistance / (name == "TailWheel" ? 11 : 17))
        }
      }
    case 6:
      y(0, spin * 3 + a.rotorTime * 49)
      z(1, -spin * 4 - a.rotorTime * 22)
      z(2, a.skidAngle)
      if show {
        cameraX = travel * 0.7
        cameraY = fly * 0.80 + 106
        roll = a.helicopterPitch
        turn += 0.31 * sin(cycle)
      }
    case 7:
      if show {
        cameraY = fly + 100
        span = 340 + 113 * a.ramp(0.4, 1)
        turn += cycle * 0.23
        roll = -0.12 * a.ramp(0.5, 1)
      }
      for i in 1...2 {
        let q = a.ramp(0.53, 0.85)
        part(i)?.position.x = Float((i == 1 ? -1.0 : 1.0) * (74 + 123 * q))
        part(i)?.position.y = Float(39 - 338 * q * q)
        z(i, (i == 1 ? 1 : -1) * q)
      }
    case 8:
      part(0)?.position.y = Float(151 - 16 * a.ramp(0.16, 0.38))
      x(1, spin * 2 + t * 25)
      z(2, 0.22 * sin(t * 13))
      if show {
        cameraX = travel * 0.67
        cameraY = 48
        turn += 0.19 * cos(cycle)
        roll = -0.23 * a.arc(0.14, 0.56) + 0.11 * a.arc(0.52, 1)
      }
    case 9:
      z(0, -(walk + 168) / 40)
      z(2, 0.125 * sin(t * 26))
      if show {
        cameraX = travel * 0.55
        roll = 0.048 * sin(19 * t)
      }
    case 10:
      for i in 0...1 { z(i, show ? a.shoulder(i) : 0) }
      one("Head")?.eulerAngles.y = Float(0.29 * sin(cycle * 2))
      for leg in joints["Boot"] ?? [] {
        let side: Float = leg.position.x < 0 ? 1 : -1
        let stride = a.ramp(0.37, 0.41) - a.ramp(0.82, 0.86)
        leg.eulerAngles.z = Float(sin(walk / 14) * 0.14 * stride) * side
        leg.position.y = 46 + 8 * max(0, side * Float(cos(walk / 14) * stride))
      }
      z(3, a.alt(3) ? spin : 0.39 * sin(19 * t))
    case 11, 13:
      for i in 0...1 {
        let side = i == 0 ? -1.0 : 1.0
        let gait =
          id == 11
          ? a.ramp(0.16, 0.19) - a.ramp(0.58, 0.61) + a.ramp(0.69, 0.72) - a.ramp(0.97, 1)
          : a.ramp(0.13, 0.16) - a.ramp(0.71, 0.74)
        z(i, a.alt(i) ? -walk / 31 : side * 0.28 * sin(walk / 14) * gait)
        part(i)?.position.y = Float(52 + (a.alt(i) ? 0 : max(0, side * cos(walk / 14)) * 12 * gait))
      }
      z(2, a.alt(2) ? spin : sin(33 * t) * (id == 11 ? 0.39 : 0.24))
      z(3, id == 11 ? 0.25 * sin(t * 25) : 0)
      one("Head")?.eulerAngles.z = Float(
        id == 11 ? 0.11 * sin(13 * t) - 0.36 * a.arc(0.46, 0.63) : -0.62 * a.arc(0.74, 1))
      if show {
        cameraX = travel * 0.57
        turn += id == 11 ? .pi * a.ramp(0.59, 0.715) : 0.27 * sin(cycle)
      }
    case 12:
      let open = a.ramp(0.02, 0.2) - a.ramp(0.83, 1)
      x(0, (0.86 + 0.52 * sin(75 * t)) * open)
      x(1, -(0.86 + 0.52 * sin(75 * t)) * open)
      z(2, 0.31 * sin(16 * t))
      let tuck = a.ramp(0.22, 0.32) - a.ramp(0.78, 0.89)
      for foot in joints["Bug foot"] ?? [] { foot.eulerAngles.z = Float(0.6 * tuck) }
      if show {
        turn += 0.55 * open
        cameraY = 103 + fly * 0.58
        cameraX = travel * 0.72
        roll = a.beetleBank
      }
    case 14:
      z(0, -0.57 * sin(18 * t))
      z(1, -0.62 * a.arc(0.33, 0.72) + 0.18 * sin(19 * t))
      for i in 2...3 { z(i, a.alt(i) ? -walk / 30 : 0.085 * sin(walk / 10) * (i == 2 ? 1 : -1)) }
      for joint in joints["Pincer"] ?? [] {
        joint.eulerAngles.z = Float(sin(t * 23) * 0.31) * (joint.position.x < 0 ? 1 : -1)
      }
      if show {
        cameraX = travel * 0.68
        turn = yaw + 0.16 * cos(8 * t)
      }
    case 15:
      if show { loc.y = -4 }
      z(0, cycle * (a.alt(0) ? -2 : -3))
      z(1, spin)
      z(2, -spin)
      z(3, 0.155 * sin(22 * t))
    case 16:
      one("Rim")?.eulerAngles.z = Float(-cycle)
      for i in 0...3 { z(i, cycle + sin(cycle * 3) * 0.051) }
      if show {
        turn += 0.34 * sin(cycle)
        span = 311
      }
    case 17, 18:
      for i in 0...2 {
        let pose = a.rideSeat(i)
        part(i)?.position.x = Float(pose.x)
        part(i)?.position.z = Float(pose.z)
        y(i, pose.yaw)
        if id == 17 {
          // Slide the horse on the pole. The pole remains attached to both decks.
          let rider = part(i)?.childNodes.first { $0.name?.hasPrefix("Pony") == true }
          rider?.position.y = Float(pose.bob)
        }
      }
      if id == 18 {
        z(3, -spin)
        pitch = 0.39
      } else {
        z(3, 0.1 * sin(25 * t))
      }
    case 19:
      y(0, cycle * 2)
      z(3, 0.115 * sin(19 * t))
      for i in 1...2 {
        part(i)?.position.y = Float(36 + sin(22 * t + Double(i) * 2) * 5)
        z(i, 0.14 * sin(t * 21 + Double(i)))
      }
    case 21:
      part(2)?.position.y = Float(9 + a.stroke)
      part(3)?.position.y = Float(16 + a.stroke)
    case 22:
      for brush in joints["Broom"] ?? [] {
        brush.eulerAngles.y = Float(11 * a.propellerTurn) * (brush.position.z > 0 ? 1 : -1)
      }
    case 23:
      for ram in joints["Ram"] ?? [] { ram.scale.y = Float(1 + a.stroke / 10) }
      part(3)?.position.y = Float(165 + a.stroke)
    case 24:
      for shaft in joints["Slide"] ?? [] {
        shaft.scale.x = Float(a.shaftScale)
        shaft.position.x = Float(a.shaftOffset)
      }
      part(3)?.position.x = Float(121 + a.stroke)
      x(3, a.propellerTurn * 6)
    case 25:
      one("Fire")?.scale.y = Float(0.25 + (0.62 + 0.1 * sin(64 * t)) * (a.ramp(0, 0.15) - a.ramp(0.6, 0.78)))
      y(3, 0.19 * sin(t * 33))
      roll = 0.042 * sin(t * 12) * a.arc(0.2, 0.93)
    case 26:
      x(0, 12 * a.propellerTurn)
      roll = 0.044 * sin(2 * .pi * t)
    case 27:
      for i in 0..<4 { y(i, (i == 0 || i == 3 ? 1 : -1) * a.propellerTurn * 19) }
      roll = -0.105 * a.arc(0.43, 0.76)
    case 28:
      y(1, a.sailAngle)
      y(2, -0.65 * a.sailAngle)
      y(3, 0.13 * sin(28 * t))
      roll = 0.035 * sin(13 * t)
    case 29:
      x(0, -14 * a.propellerTurn)
      roll = 0.032 * sin(19 * t) * a.arc(0.28, 0.9)
    default: break
    }
    if show {
      // Rotate the camera about the action, not the vehicle relative to its load.
      turn -= yaw
    }
    if hideVacancies && !show {
      // Keep the assembly centre fixed while orbiting asymmetrical machines.
      let pivot = id == 0 ? 63.0 : id == 1 ? 38.0 : id == 3 ? 33.0 : 0.0
      cameraX = pivot
      loc.x = Float(pivot * (1 - cos(turn)))
      loc.z = Float(pivot * sin(turn))
      if bounds.width > 0 {
        let width = id == 0 ? 466.0 : 435.0
        span = max(span, width * Double(bounds.height / bounds.width))
      }
    }
    if show && !contacts.isEmpty {
      var low = Float.infinity
      for (joint, profile) in contacts where !joint.isHidden {
        low = min(low, profile.bottom(joint))
      }
      if low.isFinite {
        let jump: Double
        switch id {
        case 11: jump = 47 * a.arc(0.4, 0.62)
        case 12: jump = fly
        case 13: jump = 39 * a.arc(0.18, 0.70)
        default: jump = 0
        }
        loc.y = Float(jump) - low + (id == 10 ? 0.32 : 0.05)
      }
    }
    model.position = loc
    model.eulerAngles.y = Float(turn)
    model.eulerAngles.z = Float(roll)
    if show {
      if id == 8 { span = 329 }
      if id == 9 { cameraY = 108 }
      act(a)
    }
    lens.camera?.orthographicScale = span / 2
    let orbit = show ? -yaw : 0
    lens.position = SCNVector3(
      cameraX + 1300 * cos(pitch) * sin(orbit), cameraY + 1300 * sin(pitch),
      1300 * cos(pitch) * cos(orbit))
    lens.simdOrientation =
      simd_quatf(angle: Float(orbit), axis: [0, 1, 0])
      * simd_quatf(angle: Float(-pitch), axis: [1, 0, 0])
  }
}
