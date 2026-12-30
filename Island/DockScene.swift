import SceneKit
import SwiftUI

struct DockCamera {
  let size: CGSize
  let pitch = 0.24
  let center = 2.06
  var unit: CGFloat { max(1, min(size.width / 11.96, size.height / 8.12)) }
  func x(_ lane: Int, _ count: Int) -> CGFloat {
    size.width / 2 + unit * DockLift.lane(lane, count: count)
  }
  func y(_ height: Double, front: Double = 0) -> CGFloat {
    size.height / 2 - unit * ((height - center) * cos(pitch) - front * sin(pitch))
  }
}

struct DockScene: UIViewRepresentable {
  let board: DockBoard
  let flight: DockMove?
  let active: Bool
  let reduced: Bool
  let finish: (DockMove) -> Void
  func makeUIView(context: Context) -> HarborView { HarborView() }
  func updateUIView(_ view: HarborView, context: Context) {
    view.update(board, move: flight, active: active, reduced: reduced, finish: finish)
  }
  static func dismantleUIView(_ view: HarborView, coordinator: ()) { view.stop() }
}

@MainActor final class HarborView: SCNView {
  private let lens = SCNNode()
  private let yard = SCNNode()
  private let cart = Models.dock("trolley")
  private let magnet = Models.dock("spreader")
  private var cables = [SCNNode]()
  private var crates = [[SCNNode]]()
  private var displayed: DockBoard?
  private var cargo: SCNNode?
  private var link: CADisplayLink?
  private var lift: DockLift?
  private var finish: ((DockMove) -> Void)?
  private var elapsed = 0.0
  private var last: Double?
  private var reduced = false
  private var duration = 1.0

  init() {
    super.init(frame: .zero, options: nil)
    let world = SCNScene()
    scene = world
    let root = world.rootNode
    backgroundColor = .clear
    isOpaque = false
    autoenablesDefaultLighting = false
    isUserInteractionEnabled = false
    rendersContinuously = false
    preferredFramesPerSecond = 60
    antialiasingMode = .multisampling2X
    lens.camera = SCNCamera()
    lens.camera?.usesOrthographicProjection = true
    lens.camera?.projectionDirection = .vertical
    lens.camera?.zNear = 0.1
    lens.camera?.zFar = 68
    root.addChildNode(lens)
    pointOfView = lens
    SceneDecor.light(root, shadows: false)
    for node in root.childNodes where node.light?.type == .directional {
      guard let light = node.light, light.intensity > 650 else { continue }
      light.castsShadow = true
      light.orthographicScale = 7
      light.shadowMapSize = CGSize(width: 1024, height: 1024)
      light.shadowColor = UIColor(red: 0.05, green: 0.12, blue: 0.19, alpha: 0.34)
      light.shadowRadius = 3
      light.shadowSampleCount = 4
      light.shadowBias = 0.003
      light.zNear = 0.3
      light.zFar = 36
      node.position = SCNVector3(-6, 12, 7)
      node.look(at: SCNVector3Zero)
    }
    let frame = Models.dock("dockFrame")
    frame.position.z = -0.34
    for item in [frame, Models.dock("pier"), yard, cart, magnet] { root.addChildNode(item) }
    for _ in 0..<2 {
      let cable = SCNCylinder(radius: 0.026, height: 1)
      cable.radialSegmentCount = 20
      cable.materials = [Models.coat(UIColor(toy: "273951"))]
      let node = SCNNode(geometry: cable)
      root.addChildNode(node)
      cables.append(node)
    }
    let scenery = SCNNode()
    for side: Float in [-1, 1] {
      for i in 0..<3 {
        let x = side * (5.73 + Float(i) * 1.14)
        SceneDecor.pebble(
          scenery, i == 0 ? "76c9b3" : "85d4bc", x, -1.29, -8.6, 1.58, 1.32 + Float(i) * 0.25, 1.29)
      }
      let boat = Models.railway("shoreBoat")
      boat.simdScale = SIMD3(repeating: 1.82)
      boat.position = SCNVector3(side * 2.6, -1.18, -8.72)
      boat.eulerAngles.y = side * -0.41
      scenery.addChildNode(boat)
    }
    let beacon = Models.landmark("gardenBeacon")
    beacon.position = SCNVector3(-5.92, 0.06, -8.6)
    beacon.simdScale = SIMD3(repeating: 0.76)
    scenery.addChildNode(beacon)
    SceneDecor.pebble(beacon, "ffdb79", 0, 1.36, 0, 0.19, 0.14, 0.19)
    for x: Float in [5.7, 6.34, 6.86] {
      let pine = Models.railway("blueSpruce")
      pine.simdScale = SIMD3(repeating: 0.94)
      pine.position = SCNVector3(x, 0, -8.6)
      scenery.addChildNode(pine)
    }
    for i in 0..<4 {
      for dx in -1...1 {
        SceneDecor.pebble(
          scenery, "fffaf0", Float(i) * 4.1 - 6.1 + Float(dx) * 0.53,
          1.7 + Float(i % 2) * 0.75, -7.9, 0.69, dx == 0 ? 0.4 : 0.23, 0.35)
      }
    }
    // The imported props contain their own transformed children. Preserve the
    // hierarchy so the beacon and sailboats retain their shore coordinates.
    scenery.enumerateChildNodes { n, _ in n.castsShadow = false }
    root.addChildNode(scenery)
  }
  required init?(coder: NSCoder) { fatalError() }

  override func layoutSubviews() {
    super.layoutSubviews()
    guard bounds.height > 0 else { return }
    let camera = DockCamera(size: bounds.size)
    lens.camera?.orthographicScale = bounds.height / (2 * camera.unit)
    lens.position = SCNVector3(0, camera.center + 28 * sin(camera.pitch), 28 * cos(camera.pitch))
    lens.eulerAngles.x = -Float(camera.pitch)
    setNeedsDisplay()
  }

  private func assemble(_ board: DockBoard) {
    yard.childNodes.forEach { $0.removeFromParentNode() }
    crates.removeAll()
    for (i, stack) in board.piles.enumerated() {
      let x = DockLift.lane(i, count: board.piles.count)
      let pad: SCNNode
      if i == board.buffer {
        let shape = SCNBox(width: 1.7, height: 0.6, length: 1.44, chamferRadius: 0.08)
        shape.chamferSegmentCount = 4
        shape.materials = [Models.coat(UIColor(toy: "446782"))]
        pad = SCNNode()
        let body = SCNNode(geometry: shape)
        body.position.y = -0.3
        pad.addChildNode(body)
        for j in -2...2 {
          let strip = SCNBox(width: 0.12, height: 0.29, length: 0.03, chamferRadius: 0.014)
          strip.materials = [Models.coat(UIColor(toy: "fff3c9"))]
          let node = SCNNode(geometry: strip)
          node.position = SCNVector3(Float(j) * 0.26, -0.32, 0.726)
          node.eulerAngles.z = -0.43
          pad.addChildNode(node)
        }
      } else {
        pad = Models.dock("berth" + String(i))
      }
      pad.position.x = Float(x)
      yard.addChildNode(pad)
      crates.append(
        stack.enumerated().map { row, kind in
          let node = Models.dock("cargo" + String(kind))
          node.position = SCNVector3(x, Double(row) * DockLift.box, 0)
          yard.addChildNode(node)
          return node
        })
    }
    place(x: 0, y: Double(board.capacity + 1) * DockLift.box + 0.16)
    displayed = board
  }

  private func place(x: Double, y: Double) {
    let top = 4.46
    cart.position = SCNVector3(x, top, 0)
    magnet.position = SCNVector3(x, y, 0)
    let bottom = y + 0.31
    for (i, cable) in cables.enumerated() {
      cable.position = SCNVector3(x + (i == 0 ? -0.26 : 0.26), (bottom + top) / 2, 0)
      cable.scale.y = Float(top - bottom)
    }
  }

  func update(
    _ board: DockBoard, move: DockMove?, active: Bool, reduced: Bool,
    finish: @escaping (DockMove) -> Void
  ) {
    self.reduced = reduced
    if displayed != board {
      stop()
      assemble(board)
      setNeedsDisplay()
    }
    if let move, lift == nil, board.accepts(move) {
      let plan = DockLift(board, move, startX: Double(cart.position.x))
      lift = plan
      duration = 1.34 + 0.07 * abs(plan.toX - plan.fromX)
      elapsed = 0
      self.finish = finish
      cargo = crates[move.from].last
    }
    if !active || move == nil {
      pause()
      return
    }
    if link == nil && lift != nil {
      let timer = CADisplayLink(target: self, selector: #selector(tick(_:)))
      timer.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
      timer.add(to: .main, forMode: .common)
      link = timer
    }
  }

  private func pause() {
    link?.invalidate()
    link = nil
    last = nil
  }
  func stop() {
    pause()
    finish = nil
    lift = nil
    cargo = nil
  }
  @objc private func tick(_ clock: CADisplayLink) {
    guard let lift, let cargo, var board = displayed else {
      stop()
      return
    }
    guard window != nil else {
      last = nil
      return
    }
    elapsed += min(0.06, max(0, clock.timestamp - (last ?? clock.timestamp)))
    last = clock.timestamp
    let t = reduced ? 1 : min(1, elapsed / duration)
    let position = lift.position(t)
    SCNTransaction.begin()
    SCNTransaction.disableActions = true
    place(x: position.x, y: position.y)
    if position.attached {
      cargo.position = SCNVector3(position.x, position.y - DockLift.box, 0)
    } else if t >= 0.85 {
      cargo.position = SCNVector3(lift.toX, lift.drop - DockLift.box, 0)
    }
    SCNTransaction.commit()
    setNeedsDisplay()
    if t >= 1 {
      let done = finish
      crates[lift.move.from].removeLast()
      crates[lift.move.to].append(cargo)
      board.perform(lift.move)
      displayed = board
      stop()
      done?(lift.move)
    }
  }
}
