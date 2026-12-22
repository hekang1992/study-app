import SceneKit
import SwiftUI

// The reference keeps its own viewing angle. It never holds the child's draft.
final class SampleAngle {
  var yaw: Float = 0.23
  var pitch: Float = 0.18
  func reset() {
    yaw = 0.23
    pitch = 0.18
  }
}
/// The stage is the only owner of its camera. The overlay reads the projected
/// anchor and the palette asks the same stage to unproject free drops.
@MainActor final class BenchProjection: ObservableObject {
  weak var canvas: ModuleCanvas?
  @Published private(set) var point: CGPoint?
  private var queued: CGPoint?
  func publish(_ location: CGPoint?) {
    guard queued != location else { return }
    queued = location
    DispatchQueue.main.async { [weak self] in
      guard let self, self.queued == location else { return }
      self.point = location
    }
  }
}

struct ModuleStage: UIViewRepresentable {
  var freeMovement = false
  var blueprint: Int? = nil
  var target: Int? = nil
  var suggestion: PlacedPart? = nil
  var projection: BenchProjection? = nil
  var install: (() -> Void)? = nil

  var sample: SampleAngle? = nil
  let draft: ModuleBuild
  let selected: UUID?
  let display: Bool
  let pick: (UUID?) -> Void
  let drop: (PlacedPart, SIMD3<Double>) -> Void
  func makeUIView(context: Context) -> ModuleCanvas { ModuleCanvas() }
  func updateUIView(_ view: ModuleCanvas, context: Context) { view.show(self) }
}

@MainActor final class ModuleCanvas: SCNView {
  private lazy var shadow = SceneDecor.floorShadow(hub, 1, 1)
  private let guideRoot = SCNNode()
  private var placeholders = [Int: SCNNode]()
  private let hub = SCNNode(), lens = SCNNode()
  private var blocks = [UUID: SCNNode]()
  private var state: ModuleStage?
  private var angle: Float = 0.16, pitch: Float = 0.18
  private var dragged: PlacedPart?
  private var dropPreview: SCNNode?
  private var lastPreview: CFTimeInterval = 0
  private var wasSnapping = false
  private let feedback = UISelectionFeedbackGenerator()
  private var reviewing = false
  private var hintStroke: CGPath?
  private var oldSize = CGSize.zero
  private var factor = 1.0
  init() {
    super.init(frame: .zero, options: nil)
    scene = SCNScene()
    let root = scene!.rootNode
    root.addChildNode(hub)
    hub.addChildNode(guideRoot)
    root.addChildNode(lens)
    lens.camera = SCNCamera()
    lens.camera?.usesOrthographicProjection = true
    lens.camera?.projectionDirection = .vertical
    lens.camera?.zNear = 1
    lens.camera?.zFar = 100000
    pointOfView = lens
    SceneDecor.light(root, shadows: false)
    backgroundColor = .clear
    isOpaque = false
    antialiasingMode = .multisampling2X
    preferredFramesPerSecond = 60
    let pan = UIPanGestureRecognizer(target: self, action: #selector(panScene(_:)))
    pan.maximumNumberOfTouches = 1
    addGestureRecognizer(pan)
    let tap = UITapGestureRecognizer(target: self, action: #selector(touchPart(_:)))
    tap.require(toFail: pan)
    addGestureRecognizer(tap)
    addGestureRecognizer(UIPinchGestureRecognizer(target: self, action: #selector(zoom(_:))))
    let home = UITapGestureRecognizer(target: self, action: #selector(resetCamera))
    home.numberOfTouchesRequired = 2
    home.numberOfTapsRequired = 2
    addGestureRecognizer(home)
  }
  required init?(coder: NSCoder) { fatalError() }
  override func layoutSubviews() {
    super.layoutSubviews()
    if bounds.size != oldSize {
      oldSize = bounds.size
      frameCamera()
    }
  }
  func show(_ change: ModuleStage) {
    let previous = state
    state = change
    change.projection?.canvas = self
    let geometryChanged = previous?.draft != change.draft || previous?.blueprint != change.blueprint
    let hintChanged = previous?.suggestion != change.suggestion
    let focusChanged = previous?.target != change.target || hintChanged
    guard
      previous == nil || geometryChanged || focusChanged || previous?.selected != change.selected
        || reviewing != change.display || change.sample?.yaw != previous?.sample?.yaw
    else { return }
    if previous == nil && change.sample == nil && ((5...9).contains(change.draft.kit) || change.draft.kit >= 21) {
      angle = change.draft.kit == 30 ? 0.69 : change.draft.kit == 25 ? -0.74 : 0.39
      pitch = change.draft.kit == 28 ? 0.48 : 0.28
    }
    if let sample = change.sample {
      angle = sample.yaw
      pitch = sample.pitch
    }
    SCNTransaction.begin()
    SCNTransaction.disableActions = true
    defer {
      SCNTransaction.commit()
      setNeedsDisplay()
    }
    if previous?.blueprint != change.blueprint || hintChanged {
      placeholders.values.forEach { $0.removeFromParentNode() }
      placeholders.removeAll()
      let shapes =
        change.suggestion.map { [$0.part] }
        ?? change.blueprint.map { AssemblyGuide.sequences[$0] } ?? []
      for part in shapes {
        let node = Models.module(part)
        node.simdPosition = SIMD3<Float>(change.suggestion?.center ?? part.center)
        node.enumerateChildNodes { child, _ in
          guard let geometry = child.geometry else { return }
          let material = SCNMaterial()
          material.lightingModel = .lambert
          material.writesToDepthBuffer = false
          material.readsFromDepthBuffer = change.suggestion == nil
          material.diffuse.contents = UIColor(toy: "68a9b5")
          geometry.materials = [material]
          child.castsShadow = false
          child.categoryBitMask = 2
          child.renderingOrder = -20
        }
        placeholders[part.id] = node
        guideRoot.addChildNode(node)
      }
    }
    if focusChanged || previous?.blueprint != change.blueprint
      || previous?.draft != change.draft
    {
      let placed = Set(change.draft.pieces.filter(\.seated).map { $0.part.socketID })
      for (id, node) in placeholders {
        node.isHidden = placed.contains(id)
        let active = change.target == id
        node.opacity = change.suggestion != nil ? 0.74 : active ? 0.96 : 0.37
        node.enumerateChildNodes { child, _ in
          child.renderingOrder = change.suggestion != nil ? 10 : active ? -10 : -20
          child.geometry?.firstMaterial?.diffuse.contents = UIColor(
            toy: active ? "ffb32b" : "64abba")
        }
      }
    }
    if previous?.draft != change.draft {
      let active = Set(change.draft.pieces.map(\.id))
      for id in Array(blocks.keys) where !active.contains(id) {
        blocks.removeValue(forKey: id)?.removeFromParentNode()
      }
      for item in change.draft.pieces {
        let old = previous?.draft.pieces.first { $0.id == item.id }
        if old == item { continue }
        let node = blocks[item.id] ?? Models.module(item.part)
        if node.parent == nil {
          hub.addChildNode(node)
          blocks[item.id] = node
        }
        node.simdPosition = SIMD3<Float>(item.center)
        node.simdScale = SIMD3(repeating: Float(item.scale))
        node.eulerAngles.z = Float(item.turns) * Float.pi / 2
      }
      if change.draft.pieces.isEmpty && change.target == nil { factor = 1 }
    }
    for id in Set([previous?.selected, change.selected].compactMap({ $0 })) {
      guard let node = blocks[id] else { continue }
      let lit = (change.selected == id && !change.display)
      node.enumerateChildNodes { element, _ in
        element.geometry?.firstMaterial?.emission.contents =
          lit ? UIColor(red: 0.24, green: 0.16, blue: 0.01, alpha: 1) : UIColor.black
      }
    }
    let displayChanged = reviewing != change.display
    if displayChanged {
      reviewing = change.display
      hub.removeAllActions()
      hub.eulerAngles.y = 0
      if reviewing && !UIAccessibility.isReduceMotionEnabled {
        hub.runAction(.repeatForever(.rotateBy(x: 0, y: 2 * .pi, z: 0, duration: 10)))
      }
    }
    if geometryChanged || focusChanged || displayChanged { frameCamera() }
    if !UIAccessibility.isReduceMotionEnabled, let id = change.selected, let node = blocks[id],
      let item = change.draft.pieces.first(where: { $0.id == id }), item.native,
      previous?.draft.pieces.first(where: { $0.id == id }) != item
    {
      node.removeAction(forKey: "seat")
      node.opacity = 0.45
      node.runAction(.fadeIn(duration: 0.16), forKey: "seat")
    }
  }
  private static let loads = ModulePart.catalog.filter { $0.isLoad }
  private func frameCamera() {
    guard let state, bounds.width > 0, bounds.height > 0 else { return }
    var low = SIMD3<Double>(repeating: Double.infinity)
    var high = -low
    for item in state.draft.pieces {
      low = simd_min(low, item.center - item.radius)
      high = simd_max(high, item.center + item.radius)
    }
    if let hint = state.suggestion {
      low = simd_min(low, hint.center - hint.radius)
      high = simd_max(high, hint.center + hint.radius)
    }
    if let kit = state.blueprint {
      for p in AssemblyGuide.sequences[kit] {
        let radius = SIMD3(p.size[0], p.size[1], p.size[2]) * 0.5
        low = simd_min(low, p.center - radius)
        high = simd_max(high, p.center + radius)
      }
    } else if state.draft.pieces.isEmpty && state.suggestion == nil {
      low = SIMD3(-185, 0, -55)
      high = SIMD3(185, 190, 55)
    }
    // A shared pulley must not drift on screen when switching the load.
    if state.suggestion?.part.isLoad == true
      || state.draft.pieces.contains(where: { $0.part.isLoad && $0.seated })
    {
      for load in Self.loads {
        let extent = SIMD3(load.size[0], load.size[1], load.size[2]) * 0.5
        low = simd_min(low, load.center - extent)
        high = simd_max(high, load.center + extent)
      }
    }
    let center = (low + high) / 2
    let size = high - low
    let w =
      reviewing
      ? hypot(size.x, size.z) : abs(cos(Double(angle))) * size.x + abs(sin(Double(angle))) * size.z
    let depth =
      reviewing
      ? hypot(size.x, size.z) : abs(sin(Double(angle))) * size.x + abs(cos(Double(angle))) * size.z
    let height = abs(cos(Double(pitch))) * size.y + Double(abs(sin(pitch))) * depth
    let span = max(140, max(w * Double(bounds.height / bounds.width), height) * 1.13)
    SCNTransaction.begin()
    SCNTransaction.disableActions = true
    shadow.isHidden = pitch < 0.04 || (state.draft.pieces.isEmpty && state.blueprint == nil)
    shadow.simdScale = SIMD3(Float(size.x * 0.53), 1, Float(size.z * 0.63))
    shadow.simdPosition = SIMD3(Float(center.x), Float(low.y - 0.5), Float(center.z))
    shadow.opacity = 0.55
    hub.simdPivot = simd_float4x4(translationForModules: SIMD3<Float>(center))
    let rot =
      simd_quatf(angle: angle, axis: [0, 1, 0]) * simd_quatf(angle: -pitch, axis: [1, 0, 0])
    lens.simdOrientation = rot
    lens.simdPosition = rot.act([0, 0, 15000])
    hintStroke = nil
    var half = span / 2 * factor
    if let source = state.target {
      let part = ModulePart.catalog[source]
      let pin = part.installationPoint + ((state.suggestion?.center ?? part.center) - part.center)
      let local = rot.inverse.act(SIMD3<Float>(pin - center))
      // Keep the real socket fully tappable even on the edge of a zoomed model.
      let margin = min(39.0, min(bounds.midX, bounds.midY) * 0.45)
      let fitX = abs(Double(local.x)) * bounds.midY / (bounds.midX - margin)
      let fitY = abs(Double(local.y)) * bounds.midY / (bounds.midY - margin)
      half = max(half, fitX, fitY)
      let pixels = Double(bounds.height) / (2 * half)
      // Project articulated centre lines with the same lens as the pin. A child's
      // finger can cover a thin strut even when no triangle lies at the touch centre.
      let pivots: [SIMD3<Double>]
      switch (part.kit, part.title) {
      case (1, "吊臂"): pivots = [[27, 80, 0], [99, 171, 0], [179, 171, 0]]
      case (0, "大臂"): pivots = [[86, 87, 0], [151, 164, 0]]
      case (0, "小臂"): pivots = [[151, 164, 0], [223, 96, 0]]
      case (1, "木箱"), (1, "铁球"): pivots = [[179, 171, 0], [179, 38, 0]]
      default: pivots = []
      }
      if !pivots.isEmpty {
        let spine = CGMutablePath()
        let translation = pin - part.installationPoint - center
        for (i, pivot) in pivots.enumerated() {
          let v = rot.inverse.act(SIMD3<Float>(pivot + translation))
          let point = CGPoint(
            x: bounds.midX + Double(v.x) * pixels, y: bounds.midY - Double(v.y) * pixels)
          if i == 0 { spine.move(to: point) } else { spine.addLine(to: point) }
        }
        hintStroke = spine.copy(
          strokingWithWidth: max(44, (part.isLoad ? 6 : 24) * pixels + 10), lineCap: .round,
          lineJoin: .round, miterLimit: 1)
      }
      state.projection?.publish(
        CGPoint(
          x: bounds.midX + Double(local.x) * pixels, y: bounds.midY - Double(local.y) * pixels))
    } else {
      state.projection?.publish(nil)
    }
    lens.camera?.orthographicScale = half
    SCNTransaction.commit()
    setNeedsDisplay()
  }
  func unprojectDrop(_ p: CGPoint) -> SIMD3<Double> {
    let step = Float((lens.camera?.orthographicScale ?? 130) * 2 / Double(max(1, bounds.height)))
    let offset = SIMD3<Float>(Float(p.x - bounds.midX), Float(bounds.midY - p.y), 0) * step
    let pivot = hub.simdPivot.columns.3
    return SIMD3<Double>(SIMD3(pivot.x, pivot.y, pivot.z) + lens.simdOrientation.act(offset))
  }
  @objc private func resetCamera() {
    guard dragged == nil else { return }
    factor = 1
    let fleet = state.map { ((5...9).contains($0.draft.kit) || $0.draft.kit >= 21) && $0.sample == nil } ?? false
    let kit = state?.draft.kit
    angle = fleet ? (kit == 30 ? 0.69 : kit == 25 ? -0.74 : 0.39) : (state?.sample == nil ? 0.16 : 0.23)
    pitch = fleet ? (kit == 28 ? 0.48 : 0.28) : 0.18
    state?.sample?.reset()
    frameCamera()
  }
  private func key(at point: CGPoint) -> UUID? {
    if let exact = directHit(point) { return exact }
    // Enlarge the touch target for slender rods and handles, but never
    // select an arbitrary neighbour in a gap between two different parts.
    var candidate: UUID?
    for d in [
      CGPoint(x: 10, y: 0), CGPoint(x: -10, y: 0), CGPoint(x: 0, y: 10), CGPoint(x: 0, y: -10),
    ] {
      if let nearby = directHit(CGPoint(x: point.x + d.x, y: point.y + d.y)) {
        if let candidate, candidate != nearby { return nil }
        candidate = nearby
      }
    }
    return candidate
  }
  private func directHit(_ point: CGPoint) -> UUID? {
    var n = hitTest(point, options: [.ignoreHiddenNodes: true, .categoryBitMask: 1]).first?.node
    while let current = n, current !== hub {
      if let key = blocks.first(where: { $0.value === current })?.key { return key }
      n = current.parent
    }
    return nil
  }
  @objc private func zoom(_ g: UIPinchGestureRecognizer) {
    factor = max(0.4, min(2.5, factor / Double(g.scale)))
    g.scale = 1
    frameCamera()
  }
  func touchesHint(_ p: CGPoint) -> Bool {
    guard let target = state?.target, let node = placeholders[target], !node.isHidden else {
      return false
    }
    if hintStroke?.contains(p) == true { return true }
    return !hitTest(
      p,
      options: [
        .rootNode: node, .ignoreHiddenNodes: true, .categoryBitMask: 2, .firstFoundOnly: true,
      ]
    ).isEmpty
  }
  @objc private func touchPart(_ g: UITapGestureRecognizer) {
    guard let state, state.sample == nil, !reviewing else { return }
    let p = g.location(in: self)
    if touchesHint(p), let install = state.install { install() } else { state.pick(key(at: p)) }
  }
  private func previewDrop(
    _ item: PlacedPart, _ target: SIMD3<Double>, _ state: ModuleStage, _ node: SCNNode
  ) {
    // Keep the moving piece at touch rate, and limit the more expensive
    // neighbour search on large constructions. The same solver handles release.
    let now = CACurrentMediaTime()
    let interval = state.draft.pieces.count < 36 ? 1.0 / 30 : 1.0 / 12
    guard now - lastPreview >= interval else { return }
    lastPreview = now
    var plan = state.draft
    plan.place(item, near: target, allowLoose: true)
    guard let position = plan.pieces.first(where: { $0.id == item.id })?.center else { return }
    let snapping = simd_distance(position, target) > 0.8
    if snapping && !wasSnapping { feedback.selectionChanged() }
    wasSnapping = snapping
    if !snapping {
      dropPreview?.isHidden = true
      return
    }
    if dropPreview == nil {
      let ghost = node.clone()
      ghost.removeAllActions()
      ghost.opacity = 0.64
      let mat = SCNMaterial()
      mat.lightingModel = .lambert
      mat.diffuse.contents = UIColor(toy: "21bca9")
      mat.writesToDepthBuffer = false
      ghost.enumerateChildNodes { part, _ in
        guard let g = part.geometry?.copy() as? SCNGeometry else { return }
        g.materials = [mat]
        part.geometry = g
        part.categoryBitMask = 4
        part.castsShadow = false
      }
      hub.addChildNode(ghost)
      dropPreview = ghost
    }
    dropPreview?.isHidden = false
    dropPreview?.simdPosition = SIMD3<Float>(position)
  }
  @objc private func panScene(_ g: UIPanGestureRecognizer) {
    guard let state else { return }
    if g.state == .began {
      let touch = g.location(in: self)
      let movement = g.translation(in: self)
      let start = CGPoint(x: touch.x - movement.x, y: touch.y - movement.y)
      if reviewing {
        let pose = hub.presentation.simdOrientation
        hub.removeAllActions()
        hub.simdOrientation = pose
      }
      // In guided mode a swipe rotates the assembly. Only free builds move individual parts.
      let id =
        state.sample == nil && state.suggestion == nil && state.blueprint == nil
        ? key(at: start) : nil
      dragged = reviewing ? nil : state.draft.pieces.first { $0.id == id && !$0.part.isRig }
      if let dragged {
        lastPreview = 0
        wasSnapping = false
        feedback.prepare()
        state.pick(dragged.id)
      }
    }
    let d = g.translation(in: self)
    if let dragged {
      let scale = Float((lens.camera?.orthographicScale ?? 130) * 2 / Double(max(1, bounds.height)))
      let delta = lens.simdOrientation.act(SIMD3(Float(d.x), -Float(d.y), 0) * scale)
      let target = dragged.center + SIMD3<Double>(delta)
      guard let node = blocks[dragged.id] else { return }
      SCNTransaction.begin()
      SCNTransaction.disableActions = true
      defer { SCNTransaction.commit() }
      // Freeze draft transforms until the drop is committed, including cancelled gestures.
      let finished = g.state == .ended || g.state == .cancelled || g.state == .failed
      if finished {
        self.dragged = nil
        dropPreview?.removeFromParentNode()
        dropPreview = nil
        node.opacity = 1
        node.simdPosition = SIMD3<Float>(dragged.center)
        if g.state == .ended && bounds.contains(g.location(in: self)) {
          state.drop(dragged, target)
        }
      } else {
        node.opacity = 0.72
        node.simdPosition = SIMD3<Float>(target)
        if state.freeMovement && bounds.contains(g.location(in: self)) {
          previewDrop(dragged, target, state, node)
        } else {
          dropPreview?.isHidden = true
        }
      }
      setNeedsDisplay()
    } else {
      let sensitivity = max(65, Float(bounds.width) / 3.5)
      angle -= Float(d.x) / sensitivity
      pitch = max(-1.12, min(1.12, pitch + Float(d.y) / max(110, sensitivity)))
      state.sample?.yaw = angle
      state.sample?.pitch = pitch
      g.setTranslation(.zero, in: self)
      frameCamera()
    }
  }
}
extension simd_float4x4 {
  fileprivate init(translationForModules p: SIMD3<Float>) {
    self = matrix_identity_float4x4
    columns.3 = SIMD4(p, 1)
  }
}
