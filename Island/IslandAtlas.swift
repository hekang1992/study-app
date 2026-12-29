import SceneKit
import SwiftUI

private enum Chart {
  // Coordinates in the horizontal x-z plane, shared by SceneKit and the overlay.
  static let north = CGFloat(AtlasLayout.northRow)
  static let south = CGFloat(AtlasLayout.southRow)
  static let ports: [CGPoint] = [
    .init(x: -7.7, y: north - 0.10), .init(x: -2.7, y: north),
    .init(x: 2.7, y: north), .init(x: 7.65, y: north - 0.10),
    .init(x: -7.55, y: south - 0.02), .init(x: -2.7, y: south),
    .init(x: 2.6, y: south), .init(x: 7.65, y: south - 0.12),
  ]
  static let gardens = AtlasLayout.gardens
  static let names = ["空地", "树林", "小屋", "风车", "花圃", "灯塔", "池塘"]
}

private struct AtlasCamera {
  let size: CGSize
  let zoom: CGFloat
  let pan: CGSize

  // Include the shoreline at both ends when fitting a short landscape view.
  var halfSpan: CGFloat { Chart.south + 3.85 }
  var unit: CGFloat { min(size.width / 23, size.height / (2 * halfSpan * tilt)) * zoom }
  var tilt: CGFloat { min(0.84, max(0.66, size.height * 1.16 / max(size.width, 1))) }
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

  @State private var animator = AtlasAnimator()
  @State private var showingLodge = false
  @State private var trainParked = false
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
        pan.height, delta.height, anchor.y, size.height,
        projection.halfSpan * projection.unit * projection.tilt))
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
        AtlasScene(
          animator: animator, camera: view, rewards: rewards, lots: lots,
          editing: editing, covered: showingLodge
        )
        .allowsHitTesting(false).accessibilityHidden(true)
        // Hit-test only on a completed tap. Project the three current poses with
        // the same camera as the island signs, including zoom and pan.
        Color.clear.contentShape(Rectangle())
          .onTapGesture { point in
            let radius = max(25, view.unit * 0.81)
            let height = view.unit * sqrt(1 - view.tilt * view.tilt)
            for (i, car) in animator.trainPositions().enumerated() {
              let anchor = view.point(CGPoint(x: car.x, y: car.y))
              let y = anchor.y - height * (i == 0 ? 0.77 : 0.55)
              if hypot(anchor.x - point.x, y - point.y) <= radius {
                toggleTrain()
                return
              }
            }
          }
          .accessibilityElement(children: .ignore)
          .accessibilityLabel("小火车")
          .accessibilityValue(trainParked ? "已停车" : "行驶中")
          .accessibilityAddTraits(.isButton)
          .accessibilityAction { toggleTrain() }
        ForEach(Place.stops.indices, id: \.self) { index in
          destination(Place.stops[index], view, at: Chart.ports[index])
        }
        if !editing && !showingLodge {
          KeeperButton(animator: animator, camera: view, open: openLodge)
        }
        let lodge = view.point(AtlasLayout.lodge)
        let roof = view.unit * sqrt(1 - view.tilt * view.tilt) * AtlasLayout.roofHeight
        Button(action: openLodge) {
          // The sign lives on the roof. Limit the tap target to the building.
          Color.clear.frame(
            width: max(44, view.unit * 1.88),
            height: max(44, roof + view.unit * view.tilt * 1.25)
          ).contentShape(Rectangle())
        }
        .position(x: lodge.x, y: lodge.y - roof / 2)
        .disabled(editing)
        .accessibilityLabel("动物小屋")
        .accessibilityHint("打开\(MeadowAnimal.allCases.count)个动物房间")
        .accessibilityIdentifier("animal-lodge")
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
      .fullScreenCover(isPresented: $showingLodge) { AnimalLodge() }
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

  private func openLodge() {
    IslandAudio.shared.play("wood")
    showingLodge = true
  }

  private func toggleTrain() {
    animator.toggleTrain()
    trainParked = animator.parked
  }
  private func destination(_ place: Place, _ view: AtlasCamera, at position: CGPoint) -> some View {
    let active = focus == place.id
    let font = min(24, max(14, view.unit * 0.46))
    let center = view.point(position)
    // Keep the sign between the two lanes on shallow phone cameras. Extend the
    // hit area below the sign without moving the upper edge into the railway.
    let ocean = place == .ocean
    let lift = ocean ? (0.84 - view.tilt) * 1.73 : 0
    let above = view.unit * (place == .forest ? 0.81 : 0.25)
    let below = ocean ? view.unit * (0.92 + lift) : 0
    let offset = view.unit * (ocean ? 0.08 + lift : (position.y < 0 ? 0.23 : -0.17))
    return Button {
      open(place.id)
    } label: {
      HStack(spacing: 4) {
        if active { Image(systemName: "star.fill") }
        Text(place.title)
      }
      .font(.system(size: font, weight: .heavy, design: .rounded))
      .lineLimit(1).fixedSize().padding(.horizontal, font * (ocean ? 0.44 : 0.68)).padding(
        .vertical, font * (ocean ? 0.24 : 0.32)
      )
      .toy(active)
      .overlay { if active { Capsule().stroke(.white, lineWidth: 3) } }
      .shadow(color: .black.opacity(0.14), radius: 3, y: 4)
      .frame(
        width: min(max(90, view.unit * (ocean ? 4.22 : 3.9)), max(48, view.unit * 4.65)),
        height: max(44, view.unit * 2.45), alignment: .bottom
      )
      .padding(.top, above).padding(.bottom, below)
      .contentShape(Rectangle())
    }
    .position(x: center.x, y: center.y - offset + (below - above) / 2)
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

// Only the transparent tap target follows the character. The rest of
// the map, including the SceneKit subtree, stays off this update path.
private struct KeeperButton: View {
  @Environment(\.accessibilityReduceMotion) private var reduced
  let animator: AtlasAnimator
  let camera: AtlasCamera
  let open: () -> Void

  var body: some View {
    TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduced)) { _ in
      let q = animator.meadow.keeper
      let feet = camera.point(CGPoint(x: q.x, y: q.z))
      let vertical = camera.unit * sqrt(1 - camera.tilt * camera.tilt)
      let height = vertical * CGFloat(AtlasLayout.keeperScale) * 5
      Button(action: open) {
        Color.clear.frame(
          width: max(44, camera.unit * 0.94), height: max(44, height + camera.unit * 0.38)
        ).contentShape(Rectangle())
      }
      .position(x: feet.x, y: feet.y - height / 2 - vertical * q.ground)
      .accessibilityLabel("动物小管理员")
      .accessibilityHint("打开动物小屋")
      .accessibilityIdentifier("animal-keeper")
    }
  }
}

private struct AtlasScene: UIViewRepresentable {
  @Environment(\.scenePhase) private var phase
  @Environment(\.accessibilityReduceMotion) private var reduced
  let animator: AtlasAnimator
  func makeCoordinator() -> AtlasAnimator { animator }
  static func dismantleUIView(_ scene: ToyView, coordinator: AtlasAnimator) { coordinator.stop() }
  let camera: AtlasCamera
  let rewards: Int
  let lots: [Int]

  @AppStorage(MeadowSelection.key) private var selection = MeadowSelection.all
  @Environment(Play.self) private var play
  @AppStorage("lodgeStegosaurus") private var stego = false
  let editing: Bool
  let covered: Bool
  func makeUIView(context: Context) -> ToyView {
    let scene = ToyView()
    let world = AtlasModel()
    world.populate(context.coordinator)
    let sign = world.lodgeSign()
    scene.pieces[1] = sign
    scene.content.addChildNode(world.root)
    context.coordinator.mount(scene)
    return scene
  }

  func updateUIView(_ scene: ToyView, context: Context) {
    context.coordinator.setRunning(phase == .active && !reduced && !covered, reduced: reduced)
    guard camera.unit > 0 else { return }
    SCNTransaction.begin()
    SCNTransaction.disableActions = true
    let pitch = asin(Double(camera.tilt))
    scene.pieces[1]?.isHidden = editing
    scene.pieces[1]?.eulerAngles.x = -Float(pitch)
    scene.camera(span: Double(camera.size.height / camera.unit), pitch: pitch)
    scene.content.position = SCNVector3(
      Float(camera.pan.width / camera.unit), 0,
      Float(camera.pan.height / (camera.unit * camera.tilt)))
    // Apply a batch of switch changes when the parent sheet closes.
    let roster = play.parents ? animator.meadow.selection : selection
    let key = "\(lots)-\(rewards)-\(stego)-\(roster.rawValue)"
    if scene.stateKey != key {
      scene.stateKey = key
      scene.pieces[0]?.removeFromParentNode()
      let additions = AtlasModel()
      context.coordinator.replaceGardens(selection: roster) {
        additions.customize(lots, rewards, context.coordinator, stego: stego)
      }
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
    shape.radialSegmentCount = radius > 2 ? 96 : 56
    shape.materials = [Models.coat(UIColor(toy: color))]
    let node = add(parent, SCNNode(geometry: shape), 0, y, 0)
    node.scale.z = depth / radius
  }

  @discardableResult
  private func toy(
    _ parent: SCNNode, _ name: String, _ span: Float, _ x: Float,
    _ z: Float, _ yaw: Float = 0, _ level: Float = 0.05
  ) -> SCNNode {
    let rail = ["schoolBus", "bayStation", "orchard", "blueSpruce", "shoreBoat"]
    let model = rail.contains(name) ? Models.railway(name) : Models.make(name)
    let (lo, hi) = model.boundingBox
    let k = span / max(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z, 0.01)
    let anchor = add(parent, SCNNode(), x, level, z, yaw)
    anchor.simdScale = SIMD3(repeating: k)
    add(anchor, model, -(hi.x + lo.x) / 2, -lo.y, -(hi.z + lo.z) / 2)
    return anchor
  }

  // Keep the authored ground origin, even when the model has an asymmetric roof or flag.
  @discardableResult
  private func prop(_ parent: SCNNode, _ item: AtlasProp) -> SCNNode {
    let anchor = add(parent, SCNNode(), item.x, item.level, item.z, item.yaw)
    anchor.simdScale = SIMD3(repeating: item.scale)
    anchor.addChildNode(Models.landmark(item.name))
    return anchor
  }

  // One shared feathered texture for the small contact shadows. Static geometry
  // stays on the ground when the character jumps or the camera moves.
  private static let shadowMaterial: SCNMaterial = {
    let size = CGSize(width: 96, height: 96)
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let texture = UIGraphicsImageRenderer(size: size, format: format).image { renderer in
      let ink = UIColor(toy: "233e45")
      let colors = [0.35, 0.22, 0].map { ink.withAlphaComponent(CGFloat($0)).cgColor }
      guard
        let gradient = CGGradient(
          colorsSpace: CGColorSpaceCreateDeviceRGB(),
          colors: colors as CFArray, locations: [0, 0.52, 1])
      else { return }
      let center = CGPoint(x: 48, y: 48)
      renderer.cgContext.drawRadialGradient(
        gradient, startCenter: center, startRadius: 0,
        endCenter: center, endRadius: 48, options: [])
    }
    let mat = SCNMaterial()
    mat.diffuse.contents = texture
    mat.lightingModel = .constant
    mat.writesToDepthBuffer = false
    return mat
  }()

  @discardableResult
  private func shade(_ land: SCNNode, _ x: Float, _ z: Float, _ w: CGFloat, _ d: CGFloat) -> SCNNode
  {
    let plane = SCNPlane(width: w, height: d)
    plane.materials = [Self.shadowMaterial]
    let node = add(land, SCNNode(geometry: plane), x + 0.04, 0.009, z + 0.04)
    node.eulerAngles.x = -.pi / 2
    return node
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

  func populate(_ animator: AtlasAnimator) {
    let north = Float(AtlasLayout.northRow)
    let south = Float(AtlasLayout.southRow)
    let treeZ = Float(AtlasLayout.treeZ)
    for sign: Float in [-1, 1] {
      let bank = add(root, SCNNode(), sign * 5.3, -0.02, 0)
      island(bank, 4.95, 5.55, "8fd85c")
      block(bank, "ffe097", 0, 0, Float(MeadowWalk.lane), 8.34, 0.08, 0.56, 0.03)
      for dx: Float in [-1.54, 1.54] {
        let tree = dx * sign < 0 ? "orchard" : "blueSpruce"
        shade(bank, dx, treeZ, 1.40, 1.0)
        toy(bank, tree, 1.22, dx, treeZ, 0, 0.012)
        flowers(bank, dx, Float(AtlasLayout.flowerZ))
      }
      for dx: Float in [-3.02, 0, 3.02] {
        for i: Float in [-1, 0, 1] {
          let stone = block(
            bank, "fff0bf", dx + i * 0.29, 0.043, Float(MeadowWalk.lane), 0.22, 0.025, 0.31, 0.012)
          stone.eulerAngles.y = 0.13 * i
        }
      }
      for row in [north - 0.05, south - 0.06] {
        bridge(sign * 5.16, row, 1.44, sign * 0.04)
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
    for z in MeadowWalk.bridges {
      let onPath = z == MeadowWalk.lane
      bridge(0, Float(z), onPath ? 2.34 : 2.04, 0)
      if !onPath {
        for sign: Float in [-1, 1] {
          for i: Float in [0, 1] {
            let stone = block(
              root, "fff0bf", sign * (1.20 + i * 0.31), 0, Float(z), 0.23, 0.04, 0.32, 0.02)
            stone.eulerAngles.y = sign * (0.12 - i * 0.24)
          }
        }
      }
    }
    bridge(0, north, 1.86, 0)
    bridge(0, south, 1.86, 0)
    for (i, spot) in Chart.ports.enumerated() {
      let land = add(root, SCNNode(), Float(spot.x), 0, Float(spot.y))
      let place = Place.stops[i]
      let color = ["a6dd65", "b4dd57", "fbc87f", "a9df85", "6acd87", "badd61", "ffca83", "4dcfd7"][
        i]
      island(land, 2.32, 2.51, color)
      landmark(land, place, animator)
      if place != .ocean && place != .patterns && place != .town {
        flowers(land, -1.39, 1.08)
        flowers(land, 1.39, 1.08)
      }
    }
  }

  private func landmark(_ land: SCNNode, _ place: Place, _ animator: AtlasAnimator) {
    switch place {
    case .town:
      shade(land, -0.94, -0.54, 1.95, 1.7)
      shade(land, 0.87, -0.48, 2.19, 1.33).eulerAngles.y = -0.67
      for item in AtlasLayout.station { prop(land, item) }
    case .farm:
      shade(land, -0.72, -0.38, 2.37, 2.08)
      shade(land, 1.13, -0.52, 1.53, 1.48)
      for item in AtlasLayout.farm { prop(land, item) }
      for j in 0..<3 {
        let x = 0.35 + Float(j) * 0.48
        toy(land, "carrot", 0.76, x, 0.46)
      }
    case .bonds:
      shade(land, 0, -0.46, 1.77, 1.19)
      animator.chick(prop(land, AtlasLayout.chick))
      for item in AtlasLayout.apples {
        shade(land, item.x, item.z, 0.73, 0.67)
        prop(land, item)
      }
    case .patterns:
      shade(land, 0, -0.77, 2.17, 1.24)
      animator.dino(toy(land, "dino0", 2.27, 0, -0.82, -0.46, 0.005))
      for i in 0..<5 {
        let x = Float(i - 2) * 0.61
        if i.isMultiple(of: 2) {
          block(land, "8e71f7", x, 0.212, 0.09, 0.42, 0.42, 0.42)
        } else {
          SceneDecor.pebble(land, "ff9441", x, 0.22, 0.09, 0.22, 0.22, 0.22)
        }
      }
    case .forest:
      for tree in AtlasLayout.trees {
        shade(land, tree.x, tree.z, 1.55, 1.3)
        prop(land, tree)
      }
      let rabbit = AtlasLayout.bunny
      animator.bunny(prop(land, rabbit), shade: shade(land, rabbit.x, rabbit.z, 1.42, 0.96))
    case .home:
      shade(land, -0.61, 0.02, 2.41, 2.14)
      shade(land, 1.04, -0.05, 1.32, 1.25)
      for item in AtlasLayout.home { prop(land, item) }
    case .kitchen:
      shade(land, 0, 0.02, 3, 3)
      prop(land, AtlasProp("picnicStack", 0, 0.02, 0.86, 0.2))
    case .ocean:
      shade(land, 0, -0.64, 3.22, 1.84)
      prop(land, AtlasLayout.sub)
      for (i, fish) in AtlasLayout.fish.enumerated() {
        animator.fish(prop(land, fish), trailing: i == 1)
      }
    case .shore: break
    }
  }

  private func flowers(_ parent: SCNNode, _ x: Float, _ z: Float, level: Float = 0) {
    prop(parent, AtlasProp("daisyPatch", x, z, 0.88, x * 0.12, level))
  }

  // Keep the name inside the roof silhouette, with normal depth testing so
  // residents passing in front of the lodge are drawn in front of the sign.
  func lodgeSign() -> SCNNode {
    let label = Text("动物小屋")
      .font(.system(size: 32, weight: .heavy, design: .rounded))
      .fixedSize().padding(.horizontal, 14).padding(.vertical, 6).toy()
      .padding(.bottom, 5)
    let renderer = ImageRenderer(content: label)
    renderer.scale = 4
    let material = SCNMaterial()
    material.lightingModel = .constant
    material.diffuse.contents = renderer.uiImage
    material.writesToDepthBuffer = false
    let plate = SCNPlane(width: 1.62, height: 0.58)
    plate.materials = [material]
    let house = AtlasLayout.lodge
    return add(
      root, SCNNode(geometry: plate), Float(house.x), Float(AtlasLayout.roofHeight + 0.21),
      Float(house.y + 0.10))
  }

  func customize(_ lots: [Int], _ rewards: Int, _ animator: AtlasAnimator, stego: Bool) {
    animator.meadow.lots = lots
    let house = AtlasLayout.lodge
    let barn = add(root, Models.lodgeModel("Lodge"), Float(house.x), -0.011, Float(house.y))
    barn.simdScale = SIMD3(repeating: Float(AtlasLayout.lodgeScale))
    shade(root, Float(house.x), Float(house.y), 2.36, 1.65)
    let keeper = Models.keeper()
    root.addChildNode(keeper)
    keeper.simdScale = SIMD3(repeating: AtlasLayout.keeperScale)
    animator.guide(keeper, shadow: shade(root, 0, 0, 1.1, 0.76))
    let selection = animator.meadow.selection
    if selection[.skyfin] {
      let dragon = Models.skyfin()
      root.addChildNode(dragon)
      animator.flyingDragon(dragon, shadow: shade(root, 0, 0, 1.15, 0.78), pose: \.dragon)
    }
    if selection[.moonwing] {
      let mounted = Models.moonwing()
      root.addChildNode(mounted)
      animator.flyingDragon(mounted, shadow: shade(root, 0, 0, 1.38, 0.96), pose: \.moonwing)
    }
    if selection[.starflare] {
      let starflare = Models.starflare()
      root.addChildNode(starflare)
      animator.flyingDragon(starflare, shadow: shade(root, 0, 0, 1.15, 0.78), pose: \.starflare)
    }
    if selection[.dinosaur] {
      let chaser = Models.lodgeModel(stego ? "Sunny" : "Sprout")
      root.addChildNode(chaser)
      chaser.simdScale = SIMD3(repeating: 0.85)
      animator.chase(chaser, shadow: shade(root, 0, 0, 1.27, 0.62))
    }
    for i in animator.meadow.activePets {
      let animal = Models.meadow(MeadowWalk.models[i])
      root.addChildNode(animal)
      animator.wander(animal, shadow: shade(root, 0, 0, 0.93, 0.72), index: i)
    }
    for (i, p) in Chart.gardens.enumerated() where lots.indices.contains(i) && lots[i] > 0 {
      let site = add(root, SCNNode(), Float(p.x), 0.064, Float(p.y))
      site.simdScale = SIMD3(repeating: 0.79)
      if lots[i] != 6 {
        disk(site, "79bf4f", -0.055, 1, 0.82, 0.052, 0.98)
        disk(site, "bae773", -0.016, 0.98, 0.80, 0.032, 0.97)
      }
      switch lots[i] {
      case 1:
        for tree in AtlasLayout.grove {
          shade(site, tree.x, tree.z, 1.02, 0.91)
          prop(site, tree)
        }
      case 2:
        shade(site, 0, 0, 1.79, 1.52)
        prop(site, AtlasLayout.littleHouse)
      case 3:
        shade(site, 0, 0, 1.45, 1.26)
        prop(site, AtlasLayout.mill)
        animator.windmill(prop(site, AtlasLayout.sails), index: i)
      case 4:
        shade(site, 0, 0, 1.73, 1.18)
        for patch in AtlasLayout.flowerBed { prop(site, patch) }
      case 5:
        shade(site, 0, 0, 1.28, 1.14)
        let tower = prop(site, AtlasLayout.beacon)
        let lens = SceneDecor.pebble(tower, "ffc150", 0, 1.367, 0, 0.185, 0.142, 0.185)
        animator.lantern(lens, index: i)
      case 6:
        site.position.y = -0.018
        prop(site, AtlasLayout.pond)
        animator.pond(prop(site, AtlasLayout.koi), index: i)
      default: break
      }
    }
    if rewards & 1 != 0 {
      let gateZ = Float(MeadowWalk.lane) - 0.44
      for x: Float in [-0.88, 0.88] {
        block(root, "ff5b3e", x, 0.75, gateZ, 0.2, 1.5, 0.22)
        SceneDecor.pebble(root, "ffe149", x, 1.56, gateZ, 0.18, 0.18, 0.18)
      }
      block(root, "ff673a", 0, 1.28, gateZ, 2.32, 0.21, 0.27)
    }
    if rewards & 2 != 0 {
      let shelfZ = Float(AtlasLayout.northRow) - 0.84
      // Give the harvest its own wooden shelf along the farm bridge.
      for x: Float in [-0.65, 0.65] {
        block(root, "a35f3d", x, -0.15, shelfZ, 0.14, 0.92, 0.14)
      }
      block(root, "dd9140", 0, 0.32, shelfZ, 1.94, 0.12, 0.59, 0.05)
      for j in 0..<4 {
        toy(root, j % 2 == 0 ? "tomato" : "corn", 0.411, -0.69 + Float(j) * 0.46, shelfZ, 0, 0.38)
      }
    }
    if rewards & 4 != 0 {
      toy(root, "shoreBoat", 1.56, 10.61, Float(AtlasLayout.southRow) - 0.09, -0.48, -0.41)
    }
  }
}
