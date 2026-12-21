import SceneKit
import SwiftUI

private enum Chart {
  // Coordinates in the horizontal x-z plane, shared by SceneKit and the overlay.
  static let ports: [CGPoint] = [
    .init(x: -7.7, y: -4.65), .init(x: -2.7, y: -4.85),
    .init(x: 2.7, y: -4.85), .init(x: 7.65, y: -4.65),
    .init(x: -7.55, y: 4.84), .init(x: -2.7, y: 4.86),
    .init(x: 2.6, y: 4.86), .init(x: 7.65, y: 4.74),
  ]
  static let gardens: [CGPoint] = [-8.4, -5.2, -2, 2, 5.2, 8.4].map {
    CGPoint(x: $0, y: 0.38)
  }
  static let names = ["空地", "树林", "小屋", "风车", "花圃", "灯塔", "池塘"]
}

private struct AtlasCamera {
  let size: CGSize
  let zoom: CGFloat
  let pan: CGSize

  var unit: CGFloat { min(size.width / 23, size.height / 11.3) * zoom }
  var tilt: CGFloat { min(0.84, max(0.66, size.height * 1.28 / max(size.width, 1))) }
  func point(_ position: CGPoint) -> CGPoint {
    CGPoint(
      x: size.width / 2 + position.x * unit + pan.width,
      y: size.height / 2 + position.y * unit * tilt + pan.height)
  }
}

struct IslandAtlas: View {
  let focus: Int?
  let rewards: Int
  let editing: Bool
  let lots: [Int]
  let reset: Int
  let open: (Int) -> Void
  let build: (Int) -> Void

  @State private var zoom: CGFloat = 1
  @State private var pan: CGSize = .zero
  @GestureState private var gesture = MapTouch()
  private struct MapTouch {
    var drag = CGSize.zero
    var pinch: MagnifyGesture.Value?
  }

  private func camera(_ size: CGSize, _ delta: CGSize, _ magnify: MagnifyGesture.Value?)
    -> AtlasCamera
  {
    let scale = min(3.2, max(1, zoom * (magnify?.magnification ?? 1)))
    let ratio = scale / zoom
    let anchor = magnify?.startAnchor ?? .center
    let projection = AtlasCamera(size: size, zoom: scale, pan: .zero)
    func offset(
      _ current: CGFloat, _ move: CGFloat, _ pivot: CGFloat, _ span: CGFloat, _ extent: CGFloat
    ) -> CGFloat {
      let limit = max(min(span * 0.14, extent * 0.28), extent - span * 0.43)
      let shift = current * ratio + (pivot - 0.5) * span * (1 - ratio) + move
      return min(limit, max(-limit, shift))
    }
    let translation = CGSize(
      width: offset(pan.width, delta.width, anchor.x, size.width, 11 * projection.unit),
      height: offset(
        pan.height, delta.height, anchor.y, size.height, 6.7 * projection.unit * projection.tilt))
    return AtlasCamera(size: size, zoom: scale, pan: translation)
  }

  var body: some View {
    GeometryReader { proxy in
      let size = proxy.size
      let view = camera(size, gesture.drag, gesture.pinch)
      ZStack {
        LinearGradient(
          colors: [Color(uiColor: UIColor(toy: "85e7ed")), Color(uiColor: UIColor(toy: "29b8dd"))],
          startPoint: .top, endPoint: .bottom)
        Canvas { context, bounds in
          for i in 0..<175 {
            let x = CGFloat(i * 73 % 179) / 179 * bounds.width
            let y = CGFloat(i * i * 19 % 353) / 353 * bounds.height
            let length = CGFloat(4 + i % 18)
            context.fill(
              Path(roundedRect: CGRect(x: x, y: y, width: length, height: 2.4), cornerRadius: 2),
              with: .color(.white.opacity(0.32)))
          }
        }
        AtlasScene(camera: view, rewards: rewards, lots: lots)
          .allowsHitTesting(false).accessibilityHidden(true)
        ForEach(Place.stops.indices, id: \.self) { index in
          destination(Place.stops[index], view, at: Chart.ports[index])
        }
        if editing {
          ForEach(Chart.gardens.indices, id: \.self) { index in
            garden(index, view)
          }
        }
      }
      .frame(width: size.width, height: size.height)
      .clipped().contentShape(Rectangle())
      .highPriorityGesture(
        DragGesture(minimumDistance: 9)
          .simultaneously(with: MagnifyGesture())
          .updating($gesture) { value, state, _ in
            if let pinch = value.second { state.pinch = pinch }
            if state.pinch == nil { state.drag = value.first?.translation ?? .zero }
          }.onEnded { value in
            let pinch = value.second
            let translation = pinch == nil ? value.first?.translation ?? .zero : .zero
            let final = camera(size, translation, pinch)
            zoom = final.zoom
            pan = final.pan
          }
      )
      .onChange(of: reset) {
        zoom = 1
        pan = .zero
      }
      .onChange(of: size) {
        zoom = 1
        pan = .zero
      }
    }
  }

  private func destination(_ place: Place, _ view: AtlasCamera, at position: CGPoint) -> some View {
    let active = focus == place.id
    let font = min(24, max(14, view.unit * 0.46))
    let center = view.point(position)
    return Button {
      open(place.id)
    } label: {
      HStack(spacing: 4) {
        if active { Image(systemName: "star.fill") }
        Text(place.title)
      }
      .font(.system(size: font, weight: .heavy, design: .rounded))
      .lineLimit(1).fixedSize().padding(.horizontal, font * 0.68).padding(.vertical, font * 0.32)
      .toy(active)
      .overlay { if active { Capsule().stroke(.white, lineWidth: 3) } }
      .shadow(color: .black.opacity(0.14), radius: 3, y: 4)
      .frame(
        width: min(max(90, view.unit * 3.9), max(48, view.unit * 4.65)),
        height: max(44, view.unit * 2.45), alignment: .bottom
      )
      .contentShape(Rectangle())
    }
    .position(x: center.x, y: center.y - view.unit * (position.y < 0 ? 0.48 : 0.08))
    .disabled(editing)
    .accessibilityLabel(place == .patterns ? "找规律，100关" : place.title)
    .accessibilityHint(active ? "下一站，\(place.hint)" : place.hint)
    .accessibilityIdentifier("atlas-\(place.id)")
  }

  private func garden(_ index: Int, _ view: AtlasCamera) -> some View {
    let value = lots.indices.contains(index) ? lots[index] : 0
    let name = Chart.names.indices.contains(value) ? Chart.names[value] : Chart.names[0]
    let diameter = max(44, min(60, view.unit * 1.28))
    return Button {
      build(index)
    } label: {
      Image(systemName: value == 0 ? "plus" : "pencil")
        .font(.system(size: diameter * 0.51, weight: .bold))
        .foregroundStyle(.white).frame(width: diameter, height: diameter)
        .background(Color(uiColor: UIColor(toy: "008593")), in: Circle())
        .overlay(Circle().strokeBorder(.white, lineWidth: 3))
        .shadow(color: .black.opacity(0.18), radius: 3, y: 3)
    }
    .position(view.point(Chart.gardens[index]))
    .accessibilityLabel("第\(index + 1)块地，\(name)")
    .accessibilityHint("选择要建造的景物")
    .accessibilityIdentifier("lot-\(index)")
  }
}

private struct AtlasScene: UIViewRepresentable {
  @Environment(\.scenePhase) private var phase
  @Environment(\.accessibilityReduceMotion) private var reduced
  func makeCoordinator() -> AtlasRailway { AtlasRailway() }
  static func dismantleUIView(_ scene: ToyView, coordinator: AtlasRailway) { coordinator.stop() }
  let camera: AtlasCamera
  let rewards: Int
  let lots: [Int]

  func makeUIView(context: Context) -> ToyView {
    let scene = ToyView()
    let world = AtlasModel()
    world.populate()
    scene.content.addChildNode(world.root)
    context.coordinator.mount(scene)
    return scene
  }

  func updateUIView(_ scene: ToyView, context: Context) {
    context.coordinator.setRunning(phase == .active && !reduced)
    guard camera.unit > 0 else { return }
    SCNTransaction.begin()
    SCNTransaction.disableActions = true
    let pitch = asin(Double(camera.tilt))
    scene.camera(span: Double(camera.size.height / camera.unit), pitch: pitch)
    scene.content.position = SCNVector3(
      Float(camera.pan.width / camera.unit), 0,
      Float(camera.pan.height / (camera.unit * camera.tilt)))
    let key = "\(lots)-\(rewards)"
    if scene.stateKey != key {
      scene.stateKey = key
      scene.pieces[0]?.removeFromParentNode()
      let additions = AtlasModel()
      additions.customize(lots, rewards)
      scene.pieces[0] = additions.root
      scene.content.addChildNode(additions.root)
    }
    SCNTransaction.commit()
    scene.setNeedsDisplay()
  }
}

@MainActor private final class AtlasModel {
  let root = SCNNode()

  @discardableResult
  private func add(
    _ parent: SCNNode, _ node: SCNNode, _ x: Float, _ y: Float, _ z: Float,
    _ yaw: Float = 0
  ) -> SCNNode {
    node.simdPosition = [x, y, z]
    node.eulerAngles.y = yaw
    parent.addChildNode(node)
    return node
  }

  @discardableResult
  private func block(
    _ parent: SCNNode, _ color: String, _ x: Float, _ y: Float, _ z: Float,
    _ w: Float, _ h: Float, _ d: Float, _ radius: Float = 0.07
  ) -> SCNNode {
    let box = SCNBox(
      width: CGFloat(w), height: CGFloat(h), length: CGFloat(d),
      chamferRadius: CGFloat(radius))
    box.chamferSegmentCount = 3
    box.materials = [Models.coat(UIColor(toy: color))]
    return add(parent, SCNNode(geometry: box), x, y, z)
  }

  private func disk(
    _ parent: SCNNode, _ color: String, _ y: Float, _ radius: Float,
    _ depth: Float, _ h: Float, _ taper: Float = 1
  ) {
    let shape = SCNCone(
      topRadius: CGFloat(radius * taper), bottomRadius: CGFloat(radius), height: CGFloat(h))
    shape.radialSegmentCount = 40
    shape.materials = [Models.coat(UIColor(toy: color))]
    let node = add(parent, SCNNode(geometry: shape), 0, y, 0)
    node.scale.z = depth / radius
  }

  private func toy(
    _ parent: SCNNode, _ name: String, _ span: Float, _ x: Float,
    _ z: Float, _ yaw: Float = 0, _ level: Float = 0.05
  ) {
    let rail = ["schoolBus", "bayStation", "orchard", "blueSpruce", "shoreBoat"]
    let model = rail.contains(name) ? Models.railway(name) : Models.make(name)
    let (lo, hi) = model.boundingBox
    let k = span / max(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z, 0.01)
    let anchor = add(parent, SCNNode(), x, level, z, yaw)
    anchor.simdScale = SIMD3(repeating: k)
    add(anchor, model, -(hi.x + lo.x) / 2, -lo.y, -(hi.z + lo.z) / 2)
  }

  private func island(_ parent: SCNNode, _ w: Float, _ d: Float, _ grass: String) {
    disk(parent, "89e2e0", -0.67, w + 0.53, d + 0.52, 0.04)
    disk(parent, "d7ffff", -0.62, w + 0.36, d + 0.37, 0.05)
    disk(parent, "ffd687", -0.42, w + 0.27, d + 0.26, 0.37, 0.94)
    disk(parent, grass, -0.16, w, d, 0.32, 0.96)
  }

  private func bridge(_ x: Float, _ z: Float, _ width: Float, _ yaw: Float) {
    let pier = add(root, SCNNode(), x, 0, z, yaw)
    let boards = Int(width * 3.5)
    let step = width / Float(boards)
    for j in 0..<boards {
      let dx = (Float(j) + 0.5) * step - width / 2
      block(pier, j % 2 == 0 ? "f9b65c" : "f7c37e", dx, 0, 0, step - 0.01, 0.16, 0.94, 0.035)
    }
    for side: Float in [-1, 1] {
      for sign: Float in [-1, 1] {
        block(pier, "a35f3d", sign * width * 0.38, -0.15, side * 0.44, 0.16, 1, 0.16)
      }
      block(pier, "fff5d3", 0, 0.27, side * 0.44, width * 0.87, 0.11, 0.1, 0.04)
    }
  }

  func populate() {
    for sign: Float in [-1, 1] {
      let bank = add(root, SCNNode(), sign * 5.3, -0.02, 0)
      island(bank, 4.85, 3.82, "8fd85c")
      block(bank, "ffe097", 0, 0, 0.68, 8, 0.08, 0.58, 0.03)
      for i in 0..<5 {
        let dx = Float(i) * 1.7 - 3.4
        toy(bank, i % 2 == 0 ? "orchard" : "blueSpruce", 0.95, dx, -0.91)
        flowers(bank, dx, 1.36)
      }
      for row: Float in [-1, 1] {
        bridge(sign * 5.2, row * 4.3, 2.3, sign * row * 0.14)
      }
    }
    for z in [
      IslandCircuit.centerZ - IslandCircuit.halfDepth,
      IslandCircuit.centerZ + IslandCircuit.halfDepth,
    ] {
      for x: Float in [-1.1, -0.46, 0.46, 1.1] {
        block(root, "875139", x, -0.42, Float(z), 0.24, 0.76, 0.83)
      }
    }
    bridge(0, 0.65, 2.45, 0)
    bridge(0, -4.45, 2.35, 0)
    bridge(0, 4.45, 2.35, 0)
    for (i, spot) in Chart.ports.enumerated() {
      let land = add(root, SCNNode(), Float(spot.x), 0, Float(spot.y))
      let place = Place.stops[i]
      let color = ["a6dd65", "b4dd57", "fbc87f", "a9df85", "6acd87", "badd61", "ffca83", "4dcfd7"][
        i]
      island(land, 2.32, 2.51, color)
      SceneDecor.pebble(
        land, place == .ocean ? "23b1c7" : "678642", 0.08, 0, 0.08, 1.61, 0.035, 1.01
      ).opacity = 0.32
      landmark(land, place)
      if place != .ocean {
        flowers(land, -1.55, 0.63)
        flowers(land, 1.63, 0.3)
      }
    }
  }

  private func landmark(_ land: SCNNode, _ place: Place) {
    switch place {
    case .town:
      toy(land, "bayStation", 2.24, -0.48, -0.69, 0.12)
      toy(land, "schoolBus", 2.52, 0.15, 0.59, -0.12)
    case .farm:
      cottage(add(land, SCNNode(), -0.72, 0, -0.38, 0.24), "fa5645")
      toy(land, "orchard", 1.88, 0.96, -0.52)
      for j in 0..<3 {
        let x = 0.36 + Float(j) * 0.42
        toy(land, "carrot", 0.85, x, 0.25)
      }
    case .bonds:
      toy(land, "chick", 1.96, 0, -0.38, -0.22)
      for i in 0..<3 {
        let x: Float = i == 0 ? -1.24 : (i == 1 ? 0.98 : 1.52)
        SceneDecor.pebble(land, "ff5349", x, 0.32, 0.14, 0.33, 0.34, 0.32)
        SceneDecor.pebble(land, "419751", x, 0.69, 0.14, 0.17, 0.08, 0.09)
      }
    case .patterns:
      toy(land, "dino0", 2.18, 0, -0.47, -0.46)
      for i in 0..<5 {
        let x = Float(i - 2) * 0.61
        if i.isMultiple(of: 2) {
          block(land, "8e71f7", x, 0.27, 0.69, 0.52, 0.52, 0.52)
        } else {
          SceneDecor.pebble(land, "ff9441", x, 0.28, 0.69, 0.28, 0.28, 0.28)
        }
      }
    case .forest:
      toy(land, "blueSpruce", 2.08, -1.07, -0.36)
      toy(land, "orchard", 1.72, 1.11, -0.48)
      toy(land, "bunny", 2.14, 0.08, 0.18, 0.19)
    case .home:
      cottage(add(land, SCNNode(), -0.46, 0, -0.27, -0.28), "488af5")
      let tower = add(land, SCNNode(), 0.76, 0, -0.31)
      disk(tower, "ffae3f", 0.72, 0.59, 0.59, 1.44)
      disk(tower, "ff5543", 1.88, 0.78, 0.78, 0.94, 0.04)
      block(tower, "305d77", 1e-3, 0.77, 0.55, 0.37, 0.55, 0.14)
    case .kitchen:
      disk(land, "fffcde", 0.1, 1.72, 1.61, 0.16)
      for (i, name) in ["toast", "salad", "slice", "cheese", "toast"].enumerated() {
        toy(land, name, 2.12, 0, -0.12, i % 2 == 0 ? 0.23 : -0.16, 0.18 + Float(i) * 0.22)
      }
      SceneDecor.pebble(land, "fa3a32", 0, 1.57, -0.12, 0.36, 0.36, 0.36)
    case .ocean:
      toy(land, "sub", 3, -0.12, -0.47, 0.23)
      toy(land, "fish", 0.9, -1.27, 0.9)
      toy(land, "fish", 0.75, 1.39, 0.38)
    case .shore: break
    }
  }

  private func cottage(_ parent: SCNNode, _ color: String) {
    block(parent, "ffedb9", 0, 0.62, 0, 1.72, 1.24, 1.36)
    for sign: Float in [-1, 1] {
      block(parent, color, sign * 0.49, 1.4, 0, 1.26, 0.23, 1.7).eulerAngles.z = -sign * 0.52
      block(parent, "56c2e3", sign * 0.56, 0.75, 0.69, 0.34, 0.4, 0.1)
    }
    block(parent, "935338", 0, 0.41, 0.71, 0.44, 0.8, 0.13)
    block(parent, "fff4d7", 0.54, 1.59, -0.28, 0.26, 0.68, 0.34)
  }

  private func flowers(_ parent: SCNNode, _ x: Float, _ z: Float) {
    for i in 0..<3 {
      let dx = x + Float(i - 1) * 0.23
      let dz = i == 1 ? z - 0.23 : z
      SceneDecor.pebble(parent, "489849", dx, 0.08, dz, 0.16, 0.13, 0.17)
      SceneDecor.pebble(parent, ["ff7e88", "ffcf22", "fff9ef"][i], dx, 0.23, dz, 0.13, 0.13, 0.13)
    }
  }

  func customize(_ lots: [Int], _ rewards: Int) {
    for (i, p) in Chart.gardens.enumerated() where lots.indices.contains(i) && lots[i] > 0 {
      let site = add(root, SCNNode(), Float(p.x), 0.04, Float(p.y))
      disk(site, "b2e275", 0, 1.03, 0.89, 0.12)
      switch lots[i] {
      case 1:
        toy(site, "orchard", 1.48, -0.3, 0)
        toy(site, "blueSpruce", 1.16, 0.43, 0.15)
      case 2:
        let house = add(site, SCNNode(), 0, 0, 0, 0.28)
        house.simdScale = SIMD3(repeating: 0.72)
        cottage(house, "ff7437")
      case 3:
        disk(site, "ffefb9", 0.62, 0.51, 0.51, 1.2, 0.7)
        disk(site, "fe5749", 1.35, 0.51, 0.51, 0.45, 0.08)
        for angle: Float in [-0.75, 0.82] {
          block(site, "fffaf1", 0, 1.08, 0.52, 1.7, 0.18, 0.13).eulerAngles.z = angle
        }
        SceneDecor.pebble(site, "e27023", 0, 1.08, 0.63, 0.16, 0.16, 0.16)
      case 4:
        for j in -1...1 { flowers(site, Float(j) * 0.52, Float(j * j) * 0.28) }
      case 5:
        for j in 0..<4 {
          disk(site, j % 2 == 0 ? "f84844" : "fff9ed", 0.21 + Float(j) * 0.32, 0.41, 0.41, 0.32)
        }
        disk(site, "ffe44c", 1.49, 0.34, 0.34, 0.32)
        disk(site, "eb413a", 1.79, 0.51, 0.51, 0.32, 0.08)
      case 6:
        disk(site, "51ccef", 0.06, 0.91, 0.76, 0.05)
        toy(site, "fish", 0.73, 0, 0.08, 0.31, 0.09)
      default: break
      }
    }
    if rewards & 1 != 0 {
      for x: Float in [-0.88, 0.88] {
        block(root, "ff5b3e", x, 0.75, 0.22, 0.2, 1.5, 0.22)
        SceneDecor.pebble(root, "ffe149", x, 1.56, 0.22, 0.18, 0.18, 0.18)
      }
      block(root, "ff673a", 0, 1.28, 0.22, 2.32, 0.21, 0.27)
    }
    if rewards & 2 != 0 {
      for j in 0..<4 {
        toy(root, j % 2 == 0 ? "tomato" : "corn", 0.79, -3.72 + Float(j) * 0.65, -5.86)
      }
    }
    if rewards & 4 != 0 { toy(root, "shoreBoat", 1.98, 10.45, 3.65, -0.48, -0.41) }
  }
}
