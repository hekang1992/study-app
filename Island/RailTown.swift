import SceneKit
import SwiftUI

struct RailTown: View, Animatable {
  let board: RailBoard
  let bus: Bool
  let truck: DispatchModel?
  let cargo: [Int: Produce]
  let bridgeLights: [Int]?
  let layout: TownProjection
  let guide: Int?, suggestion: Int?
  let alert: Set<Int>, boarded: Set<Int>
  let driving: Bool, won: Bool, reduced: Bool
  var progress: Double
  var animatableData: Double {
    get { progress }
    set { progress = newValue }
  }
  let zoom: CGFloat
  let focus: Int
  let unit: CGFloat
  var body: some View {
    GeometryReader { geo in
      let u = unit * zoom
      let pos =
        driving
        ? board.pose(at: progress).point
        : CGPoint(x: Double(focus % board.columns) + 0.5, y: Double(focus / board.columns) + 0.5)
      let p = layout.project(
        x: pos.x - Double(board.columns) / 2, z: (pos.y - Double(board.rows) / 2) * layout.depth)
      let delta = layout.pan(p, unit: u, viewport: geo.size)
      TownSurface(state: self)
        .frame(width: u * layout.across, height: u * layout.span)
        .position(x: geo.size.width / 2 - delta.x, y: geo.size.height / 2 - delta.y)
        .animation(reduced || driving ? nil : .easeOut(duration: 0.19), value: focus)
    }.clipped()
  }
}

private struct TownSurface: UIViewRepresentable {
  let state: RailTown
  func makeUIView(context: Context) -> TownView { TownView(state) }
  func updateUIView(_ view: TownView, context: Context) { view.apply(state) }
}

@MainActor private final class TownView: SCNView {
  let lens = SCNNode(), land = SCNNode(), route = SCNNode(), markers = SCNNode(),
    station = SCNNode()
  let engine = SCNNode(), cart = SCNNode(), coupler = SCNNode()
  var friends = [Int: SCNNode](), wheels = [SCNNode](), rods = [SCNNode](),
    trailerWheels = [SCNNode](), platforms = [Int: SCNNode]()
  var coaches = [SCNNode](), links = [SCNNode]()
  var busBody: SCNNode?
  private var truck: TripVehicle?
  var steam = [SCNNode]()
  private struct Markers: Equatable {
    let overhead: Bool, route: [Int], guide: Int?, suggestion: Int?, alert: Set<Int>, driving: Bool,
      won: Bool
  }
  private var previous: [Int] = []
  private var oldMarkers: Markers?
  private var lastCamera: Bool?
  private var orderedStops = [Int]()
  private var arcLengths: [Double] = []
  private func measure(_ b: RailBoard) {
    orderedStops = b.arrivalOrder
    arcLengths = [0]
    var old = point(b.pose(at: 0).point)
    for n in 0..<((b.route.count - 1) * 32) {
      let sample = point(b.pose(at: Double(n + 1) / 32).point)
      arcLengths.append(arcLengths.last! + Double(hypot(sample.x - old.x, sample.z - old.z)))
      old = sample
    }
  }
  private func distance(_ p: Double) -> Double {
    guard arcLengths.count > 1 else { return 0 }
    let x = max(0, min(Double(arcLengths.count - 1), p * 32))
    let i = min(arcLengths.count - 2, Int(x))
    return arcLengths[i] + (x - Double(i)) * (arcLengths[i + 1] - arcLengths[i])
  }
  var model: TownProjection
  var baseDepth: Double { Double(model.rows) * model.depth }
  var baseWidth: Double { Double(model.columns) }
  var materials = [String: SCNMaterial]()
  func mat(_ hex: String) -> SCNMaterial {
    if let found = materials[hex] { return found }
    let value = Models.coat(UIColor(toy: hex))
    materials[hex] = value
    return value
  }
  @discardableResult func box(
    _ parent: SCNNode, _ color: String, _ x: Double, _ y: Double, _ z: Double, _ w: Double,
    _ h: Double, _ d: Double, _ bevel: Double = 0.02
  ) -> SCNNode {
    let geo = SCNBox(width: w, height: h, length: d, chamferRadius: min(bevel, min(w, h, d) * 0.48))
    geo.chamferSegmentCount = 3
    geo.materials = [mat(color)]
    let n = SCNNode(geometry: geo)
    n.position = SCNVector3(x, y, z)
    parent.addChildNode(n)
    return n
  }
  @discardableResult func disk(
    _ parent: SCNNode, _ color: String, _ x: Double, _ y: Double, _ z: Double, _ radius: Double,
    _ height: Double
  ) -> SCNNode {
    let g = SCNCylinder(radius: radius, height: height)
    g.radialSegmentCount = 32
    g.materials = [mat(color)]
    let n = SCNNode(geometry: g)
    n.position = SCNVector3(x, y, z)
    parent.addChildNode(n)
    return n
  }
  func point(_ xy: CGPoint, _ h: Double = 0) -> SCNVector3 {
    SCNVector3(xy.x - baseWidth / 2, h, xy.y * model.depth - baseDepth / 2)
  }
  func cell(_ i: Int, _ h: Double = 0) -> SCNVector3 {
    point(CGPoint(x: Double(i % model.columns) + 0.5, y: Double(i / model.columns) + 0.5), h)
  }
  init(_ state: RailTown) {
    model = state.layout
    super.init(frame: .zero, options: nil)
    let world = SCNScene()
    scene = world
    backgroundColor = .clear
    isOpaque = false
    world.background.contents = UIColor.clear
    isUserInteractionEnabled = false
    antialiasingMode = .multisampling2X
    preferredFramesPerSecond = 60
    for n in [lens, land, route, markers, engine, cart, coupler] { world.rootNode.addChildNode(n) }
    lens.camera = SCNCamera()
    lens.camera?.projectionDirection = .vertical
    lens.camera?.zNear = 0.1
    lens.camera?.zFar = 54
    pointOfView = lens
    for (i, type) in [SCNLight.LightType.ambient, .directional, .directional].enumerated() {
      let node = SCNNode()
      let light = SCNLight()
      light.type = type
      light.intensity = [408, 760, 325][i]
      light.color = UIColor(toy: ["e5eeff", "fff1d6", "ccecff"][i])
      if i == 1 {
        node.simdPosition = [-4, 8, 5]
        node.look(at: SCNVector3Zero)
        light.castsShadow = true
        light.orthographicScale = 10
        light.shadowColor = UIColor(red: 0.06, green: 0.15, blue: 0.19, alpha: 0.35)
        light.shadowSampleCount = 5
        light.shadowRadius = 5
        light.shadowMapSize = CGSize(width: 1024, height: 1024)
        light.zNear = 0.2
        light.zFar = 24
        light.shadowBias = 0.003
      } else {
        node.eulerAngles = SCNVector3(-0.66, 2.32, 0)
      }
      node.light = light
      world.rootNode.addChildNode(node)
    }
    scenery(state)
    if let machine = state.truck {
      cart.isHidden = true
      coupler.isHidden = true
      let vehicle = TripVehicle(machine)
      engine.addChildNode(vehicle.model)
      truck = vehicle
    } else if state.bus {
      cart.isHidden = true
      coupler.isHidden = true
      let van = Models.railway("schoolBus")
      engine.addChildNode(van)
      van.enumerateChildNodes { n, _ in
        if n.name?.hasPrefix("Tyre") == true { self.wheels.append(n) }
        if n.name?.hasPrefix("Suspension") == true { self.busBody = n }
        if n.name?.hasPrefix("Headlight") == true && !state.reduced {
          self.blink(n, interval: 3.75)
        }
      }
    } else {
      for (body, asset) in [(engine, "harbourEngine"), (cart, "harbourCoach")] {
        let vehicle = Models.railway(asset)
        body.addChildNode(vehicle)
        vehicle.enumerateChildNodes { n, _ in
          if n.name?.hasPrefix("Driving wheel") == true {
            if body === self.engine { self.wheels.append(n) } else { self.trailerWheels.append(n) }
          }
          if n.name?.hasPrefix("Piston bar") == true { self.rods.append(n) }
        }
      }
      for _ in 0..<4 {
        let puff = SceneDecor.pebble(engine, "fff9e7", 0, 0, 0, 0.05, 0.05, 0.05)
        puff.geometry?.firstMaterial?.writesToDepthBuffer = false
        puff.castsShadow = false
        steam.append(puff)
      }
      box(coupler, "425260", 0, 0, 0, 1, 0.056, 0.072)
      coaches = [cart]
      links = [coupler]
      for _ in 1..<state.board.passengers.count {
        let wagon = cart.clone()
        let joint = coupler.clone()
        wagon.enumerateChildNodes { n, _ in
          if n.name?.hasPrefix("Driving wheel") == true { self.trailerWheels.append(n) }
        }
        coaches.append(wagon)
        links.append(joint)
        world.rootNode.addChildNode(wagon)
        world.rootNode.addChildNode(joint)
      }
    }
  }
  required init?(coder: NSCoder) { fatalError("Use TownView(state)") }
  private lazy var penumbra: SCNMaterial = {
    let m = SCNMaterial()
    let dim = CGSize(width: 128, height: 128)
    let f = UIGraphicsImageRendererFormat()
    f.scale = 1
    m.diffuse.contents = UIGraphicsImageRenderer(size: dim, format: f).image { ctx in
      let c = ctx.cgContext
      let colors = [0.56, 0.32, 0.08, 0].map {
        UIColor(red: 0.052, green: 0.149, blue: 0.166, alpha: $0).cgColor
      }
      if let g = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray,
        locations: [0, 0.49, 0.8, 1])
      {
        c.drawRadialGradient(
          g, startCenter: CGPoint(x: 64, y: 64), startRadius: 0, endCenter: CGPoint(x: 64, y: 64),
          endRadius: 64, options: [])
      }
    }
    m.lightingModel = .constant
    m.writesToDepthBuffer = false
    return m
  }()
  @discardableResult func shade(_ parent: SCNNode, _ w: Double, _ d: Double, _ y: Double) -> SCNNode
  {
    let plane = SCNPlane(width: w, height: d)
    plane.materials = [penumbra]
    let n = SCNNode(geometry: plane)
    n.position.y = Float(y)
    n.eulerAngles.x = -.pi / 2
    n.castsShadow = false
    n.renderingOrder = 3
    parent.addChildNode(n)
    return n
  }
  private func crate(_ food: Produce) -> SCNNode {
    let root = SCNNode()
    box(root, "b56831", 0, 0.094, 0, 0.55, 0.188, 0.51, 0.035)
    box(root, "ffcf71", 0, 0.18, 0, 0.58, 0.064, 0.54)
    for side in [-1.0, 1.0] {
      box(root, "ffd887", side * 0.211, 0.1, 0, 0.062, 0.2, 0.53)
    }
    let carrot = food == .carrot
    let vegetable = Models.make(carrot ? "carrot" : "tomato")
    vegetable.position.y = 0.159
    vegetable.eulerAngles.z = carrot ? -0.26 : 0
    vegetable.simdScale = SIMD3(repeating: carrot ? 0.29 : 0.37)
    root.addChildNode(vegetable)
    return root
  }

  private func pizzeria() -> SCNNode {
    let shop = SCNNode()
    box(shop, "fff1cb", 0, 0.36, 0, 1.06, 0.72, 0.83, 0.08)
    box(shop, "12686d", 0, 0.28, 0.41, 0.81, 0.5, 0.055)
    box(shop, "f48535", 0, 0.23, 0.45, 0.26, 0.46, 0.051)
    for i in -3...3 {
      box(shop, i.isMultiple(of: 2) ? "ed5039" : "fff9ef", Double(i) * 0.16, 0.68,
          0.42, 0.162, 0.15, 0.27).eulerAngles.x = 0.37
    }
    let sign = Models.make("tomato")
    sign.simdScale = SIMD3(repeating: 0.40)
    sign.position.y = 0.72
    shop.addChildNode(sign)
    return shop
  }

  private func scenery(_ state: RailTown) {
    let board = state.board
    let w = baseWidth
    let d = baseDepth
    // Blue shallows, exposed sandstone, grass lip and soft edged individual plots.
    box(land, "7fdfdb", 0, -0.498, 0, w + 0.53, 0.103, d + 0.53, 0.05)
    box(land, "fbe3a2", 0, -0.403, 0, w + 0.337, 0.142, d + 0.337, 0.07)
    box(land, "d08445", 0, -0.305, 0, w + 0.192, 0.208, d + 0.192, 0.102)
    box(land, "f2b967", 0, -0.224, 0, w + 0.174, 0.117, d + 0.174, 0.055)
    box(land, "67af62", 0, -0.147, 0, w + 0.139, 0.177, d + 0.139, 0.081)
    for side: Double in [-1, 1] {
      for k in 0..<(board.columns * 2) {
        let x = 0.25 - w / 2 + Double(k) * 0.50
        let z = side * (d / 2 + 0.077)
        box(
          land, k % 3 == 0 ? "ffd582" : "e8a15c", x, -0.311, z, 0.21 + 0.058 * sin(Double(k) * 2),
          0.089, 0.08, 0.038)
        if k % 3 == 1 {
          box(land, "fff1c6", x, -0.442, side * (d / 2 + 0.215), 0.244, 0.015, 0.039, 0.007)
        }
      }
    }
    let boat = Models.railway("shoreBoat")
    boat.position = SCNVector3(-w / 2 + 1.9, -0.405, d / 2 + 0.616)
    boat.eulerAngles.y = -0.24
    land.addChildNode(boat)
    if !state.reduced {
      let rock = SCNAction.rotateBy(x: 0, y: 0, z: 0.19, duration: 1.72)
      rock.timingMode = .easeInEaseOut
      boat.eulerAngles.z = -0.095
      boat.runAction(.repeatForever(.sequence([rock, rock.reversed()])))
    }
    for k in 0..<3 {
      box(
        land, "d2ffff", -w / 2 + 1.9 - 0.19 * Double(k), -0.437, d / 2 + 0.755 - 0.038 * Double(k),
        0.35, 0.014, 0.022, 0.007)
    }
    for i in board.tiles.indices {
      let tile = SCNNode()
      tile.position = cell(i)
      land.addChildNode(tile)
      let light = (i / model.columns + i % model.columns).isMultiple(of: 2)
      box(tile, light ? "bcdf77" : "a3d869", 0, -0.081, 0, 0.986, 0.162, model.depth - 0.014, 0.078)
      let seed = i * 13 + board.station
      let px: Float = seed % 2 == 0 ? -0.315 : 0.315
      let pz: Float = seed % 3 == 0 ? 0.372 : -0.372
      for j in -1...1 {
        let blade = SceneDecor.pebble(
          tile, j == 0 ? "6fbc58" : "8ec950", px + Float(j) * 0.026, 0.026, pz, 0.013, 0.044, 0.015)
        blade.eulerAngles.z = Float(-j) * 0.62
      }
      if seed % 4 == 0 {
        for j in 0..<5 {
          let a = Float(j) * 1.257
          SceneDecor.pebble(
            tile, "fff7cf", -px + 0.033 * sin(a), 0.022, pz + 0.033 * cos(a), 0.025, 0.018, 0.026)
        }
        SceneDecor.pebble(tile, "ffb038", -px, 0.04, pz, 0.026, 0.021, 0.026)
      }
      if board.tiles[i] == "#" {
        let tree = Models.railway(i % 2 == 0 ? "orchard" : "blueSpruce")
        tree.simdScale = SIMD3(repeating: i % 3 == 1 ? 0.68 : 0.76)
        tree.eulerAngles.y = Float(0.35 * sin(Double(i)))
        tile.addChildNode(tree)
        shade(tile, 1.09, 0.91, 0.01)
      } else if board.passengers.contains(i) {
        let rider = state.cargo[i].map { crate($0) } ?? Models.railway(board.childModel(i))
        let seat = SCNNode()
        seat.addChildNode(rider)
        land.addChildNode(seat)
        friends[i] = seat
        let pad = SCNNode()
        tile.addChildNode(pad)
        platforms[i] = pad
        shade(pad, 0.91, 0.88, 0.009)
        disk(pad, "dc8f38", 0, 0.041, 0, 0.339, 0.073)
        disk(pad, "fff0bc", 0, 0.079, 0, 0.318, 0.023)
        rider.eulerAngles.x = -0.15
        rider.position.z = -0.052
        if !state.reduced && state.truck == nil {
          let delay = Double(i % 6) * 0.19
          rider.enumerateChildNodes { part, _ in
            if part.name?.hasPrefix("Look") == true { self.blink(part, interval: 2.5 + delay) }
            if part.name?.hasPrefix("Face") == true {
              let glance = SCNAction.rotateBy(x: -0.108, y: 0.22, z: -0.116, duration: 0.69)
              glance.timingMode = .easeInEaseOut
              part.runAction(
                .repeatForever(
                  .sequence([
                    .wait(duration: delay), glance, glance.reversed(), .wait(duration: 0.52),
                  ])))
            }
            if part.name?.hasPrefix("Jumper") == true {
              let inhale = SCNAction.moveBy(x: 0, y: 0.019, z: 0, duration: 0.77 + delay / 3)
              inhale.timingMode = .easeInEaseOut
              part.runAction(.repeatForever(.sequence([inhale, inhale.reversed()])))
            }
            if part.name?.hasPrefix("Wave") == true && part.position.x > 0 {
              let lift = SCNAction.rotateBy(x: 0, y: 0, z: 1.97, duration: 0.39)
              lift.timingMode = .easeInEaseOut
              let wave = SCNAction.rotateBy(x: 0, y: 0, z: -0.64, duration: 0.19)
              wave.timingMode = .easeInEaseOut
              part.runAction(
                .repeatForever(
                  .sequence([
                    .wait(duration: delay), lift,
                    .repeat(.sequence([wave, wave.reversed()]), count: 2), lift.reversed(),
                    .wait(duration: 1.16),
                  ])))
            }
          }
        }
      }
    }
    land.addChildNode(station)
    station.addChildNode(state.truck == nil ? Models.railway("bayStation") : pizzeria())
    // A platform canopy replaces the solid building when the route reaches the station.
    let arch = SCNNode()
    arch.name = "Platform"
    land.addChildNode(arch)
    for side in [-1.0, 1.0] {
      box(arch, "107a84", 0.19, 0.56, side * 0.49, 0.075, 1.12, 0.075, 0.02)
      box(arch, "ffcd53", 0.19, 0.13, side * 0.49, 0.10, 0.26, 0.10, 0.02)
    }
    box(arch, "f45d41", 0.19, 1.13, 0, 0.41, 0.12, 1.15, 0.05)
    for i in -3...3 {
      box(
        arch, i.isMultiple(of: 2) ? "fff4d4" : "ffae4f", 0.19, 1.19,
        Double(i) * 0.15, 0.43, 0.055, 0.15, 0.02)
    }
    shade(station, 1.42, 1.29, 0.01)
    shade(engine, state.bus ? 1.51 : 1.27, 0.786, state.bus ? -0.041 : -0.108)
    shade(cart, 0.98, 0.712, -0.108)
  }
  private func blink(_ node: SCNNode, interval: Double) {
    let close = SCNAction.customAction(duration: 0.175) { n, t in
      n.scale.y = Float(1 - 0.94 * sin(t * CGFloat.pi / 0.175))
    }
    node.runAction(.repeatForever(.sequence([.wait(duration: interval), close])))
  }
  private func street(_ board: RailBoard) {
    var verts = [SCNVector3]()
    var asphalt = [Int32]()
    var trim = [Int32]()
    var paint = [Int32]()
    let section: [(Double, Double)] = [
      (-0.305, 0.008), (-0.297, 0.045), (-0.26, 0.047), (-0.026, 0.047), (0.026, 0.047),
      (0.26, 0.047), (0.297, 0.045), (0.305, 0.008),
    ]
    for i in 0...(board.route.count - 1) * 24 {
      let pose = board.pose(at: Double(i) / 24)
      let angle = model.yaw(pose.heading)
      let pt = point(pose.point)
      for (width, h) in section {
        verts.append(
          SCNVector3(Double(pt.x) + width * sin(angle), h, Double(pt.z) + width * cos(angle)))
      }
      if i > 0 {
        for j in 0..<7 {
          let a = Int32(8 * (i - 1) + j)
          let poly = [a, a + 1, a + 8, a + 1, a + 9, a + 8]
          if j == 1 || j == 5 {
            trim += poly
          } else if j == 3 && i % 8 < 4 {
            paint += poly
          } else {
            asphalt += poly
          }
        }
      }
    }
    for (j, sign) in [(0.0, -1.0), (Double(board.route.count - 1), 1.0)] {
      let pose = board.pose(at: j)
      let angle = model.yaw(pose.heading)
      let center = point(pose.point)
      let pad = box(
        route, "516277", Double(center.x) + sign * 0.188 * cos(angle), 0.021,
        Double(center.z) - sign * 0.188 * sin(angle), 0.402, 0.043, 0.607, 0.018)
      pad.eulerAngles.y = Float(angle)
    }
    let geo = SCNGeometry(
      sources: [SCNGeometrySource(vertices: verts)],
      elements: [asphalt, trim, paint].map {
        SCNGeometryElement(indices: $0, primitiveType: .triangles)
      })
    geo.materials = ["516277", "fff2c4", "ffcf42"].map { c in
      let m = mat(c)
      m.isDoubleSided = true
      return m
    }
    route.addChildNode(SCNNode(geometry: geo))
  }
  private func bridge(_ board: RailBoard, lights: [Int]) {
    // Follow the final approach, including a possible bend before the station.
    let palette = ["fa413e", "ffcd31", "238df0"]
    let end = Double(board.route.count - 1)
    let colors = lights.isEmpty ? [0, 1, 0, 1] : lights
    for i in 0..<16 {
      let pose = board.pose(at: end - 1.66 + 0.1 * Double(i))
      let plank = SCNNode()
      plank.position = point(pose.point)
      plank.eulerAngles.y = Float(model.yaw(pose.heading))
      route.addChildNode(plank)
      box(plank, i.isMultiple(of: 2) ? "c87939" : "da944f", 0, 0.025, 0, 0.112, 0.05, 0.89)
    }
    for (i, color) in colors.enumerated() {
      let p = end - 1.63 + 1.44 * Double(i) / Double(max(1, colors.count - 1))
      let pose = board.pose(at: p)
      let post = SCNNode()
      post.position = point(pose.point)
      post.eulerAngles.y = Float(model.yaw(pose.heading))
      route.addChildNode(post)
      for side in [-0.42, 0.42] {
        disk(post, "176b79", 0, 0.15, side, 0.042, 0.29)
        SceneDecor.pebble(post, palette[color], 0, 0.323, Float(side), 0.081, 0.084, 0.081)
      }
    }
  }

  // A single continuous swept profile for each rail, with a bright crown and darker web.
  private func rails(_ board: RailBoard) {
    route.childNodes.forEach { $0.removeFromParentNode() }
    guard board.route.count > 1 else { return }
    if busBody != nil || truck != nil {
      street(board)
      return
    }
    let count = (board.route.count - 1) * 16
    var distance: Float = 1
    var last = point(board.pose(at: 0).point)
    var pairs = [[SCNVector3](), [SCNVector3]()]
    var sides = [Int32]()
    var tops = [Int32]()
    let ties = SCNNode()
    let profile: [(Double, Double)] = [
      (-0.034, 0.061), (-0.036, 0.101), (-0.025, 0.119), (0.025, 0.119), (0.036, 0.101),
      (0.034, 0.061),
    ]
    for j in 0...count {
      let pose = board.pose(at: Double(j) / 16)
      let a = model.yaw(pose.heading)
      let p = point(pose.point)
      distance += hypot(last.x - p.x, last.z - p.z)
      if distance >= 0.196 || j == count {
        let tile = box(
          ties, j % 3 == 0 ? "c87a3e" : "a35933", Double(p.x), 0.038, Double(p.z), 0.109, 0.061,
          0.615, 0.015)
        tile.eulerAngles.y = Float(a)
        for s: Double in [-1, 1] {
          disk(
            ties, "ffcb68", Double(p.x) + s * 0.252 * sin(a), 0.072,
            Double(p.z) + s * 0.252 * cos(a), 0.021, 0.016)
        }
        distance = 0
      }
      for (k, side) in [-1.0, 1.0].enumerated() {
        for (r, h) in profile {
          let offset = side * 0.196 + r
          pairs[k].append(
            SCNVector3(Double(p.x) + offset * sin(a), h, Double(p.z) + offset * cos(a)))
        }
      }
      if j > 0 {
        for l in 0..<5 {
          let n = Int32((j - 1) * 6 + l)
          let quad = [n, n + 1, n + 6, n + 1, n + 7, n + 6]
          if l == 2 { tops += quad } else { sides += quad }
        }
      }
      last = p
    }
    route.addChildNode(ties.flattenedClone())
    for points in pairs {
      let geo = SCNGeometry(
        sources: [SCNGeometrySource(vertices: points)],
        elements: [
          SCNGeometryElement(indices: sides, primitiveType: .triangles),
          SCNGeometryElement(indices: tops, primitiveType: .triangles),
        ])
      let steel = mat("253955")
      let shine = mat("cfe3e9")
      steel.isDoubleSided = true
      shine.isDoubleSided = true
      geo.materials = [steel, shine]
      route.addChildNode(SCNNode(geometry: geo))
    }
  }
  func showMarkers(_ state: RailTown) {
    let board = state.board
    markers.childNodes.forEach { $0.removeFromParentNode() }
    for i in board.tiles.indices {
      let good = board.canExtend(to: i) && (i != board.station || board.missing.isEmpty)
      let guided = state.guide == i || state.suggestion == i
      let warn = state.alert.contains(i)
      let next = good && !state.driving && !state.won
      if !next && !warn && !guided { continue }
      let tag = SCNNode()
      markers.addChildNode(tag)
      tag.position = cell(i)
      box(
        tag, warn ? "ff594c" : guided ? "ff9632" : "fff8dd", 0, 0.022, 0, 0.938, 0.047,
        model.depth - 0.04)
      box(tag, guided ? "ffdb57" : "ddec88", 0, 0.047, 0, 0.84, 0.034, model.depth - 0.142)
      if next || guided {
        let dx: Double = board.tiles[i] == "." ? 0 : 0.26
        let dz: Double = dx == 0 ? 0 : 0.325
        // Always draw the cross above the train roof or a nearby foreground tree.
        let sign = SCNNode()
        sign.position = SCNVector3(dx, 0.113, dz)
        sign.eulerAngles.x = Float.pi / 2 - Float(model.pitch)
        tag.addChildNode(sign)
        let ring = disk(sign, "fff9df", 0, 0, 0, 0.239, 0.029)
        let center = disk(sign, guided ? "db571e" : "087457", 0, 0.02, 0, 0.206, 0.027)
        let x = box(sign, "ffffff", 0, 0.041, 0, 0.27, 0.021, 0.073, 0.01)
        let y = box(sign, "ffffff", 0, 0.042, 0, 0.073, 0.021, 0.27, 0.01)
        for (index, n) in [ring, center, x, y].enumerated() {
          let m = SCNMaterial()
          m.diffuse.contents = n.geometry?.firstMaterial?.diffuse.contents
          m.lightingModel = .constant
          m.readsFromDepthBuffer = false
          m.writesToDepthBuffer = false
          n.geometry?.materials = [m]
          n.renderingOrder = 20 + index
          n.castsShadow = false
        }
      }
    }
    if board.route.count > 1 && !state.driving && !board.arrived {
      let cap = SCNNode()
      cap.position = cell(board.route.last!)
      markers.addChildNode(cap)
      disk(cap, "fff9e6", 0, 0.127, 0, 0.136, 0.037)
      disk(cap, "ff891e", 0, 0.151, 0, 0.107, 0.033)
    }
  }
  func apply(_ state: RailTown) {
    SCNTransaction.begin()
    SCNTransaction.disableActions = true
    defer {
      SCNTransaction.commit()
      setNeedsDisplay()
    }
    model = state.layout
    if lastCamera != model.overhead {
      lastCamera = model.overhead
      let pitch = model.pitch
      let yaw = model.azimuth
      let dist = model.distance
      lens.camera?.fieldOfView = 2 * atan(model.span / (2 * dist)) * 180 / Double.pi
      lens.position = SCNVector3(
        dist * cos(pitch) * sin(yaw) + model.shift * cos(yaw), dist * sin(pitch),
        dist * cos(pitch) * cos(yaw) - model.shift * sin(yaw))
      lens.simdOrientation =
        simd_quatf(angle: Float(yaw), axis: [0, 1, 0])
        * simd_quatf(angle: Float(-pitch), axis: [1, 0, 0])
    }
    let b = state.board
    if previous != b.route {
      measure(b)
      previous = b.route
      rails(b)
      if b.arrived, let lights = state.bridgeLights { bridge(b, lights: lights) }
    }
    let key = Markers(
      overhead: model.overhead, route: b.route, guide: state.guide, suggestion: state.suggestion,
      alert: state.alert, driving: state.driving, won: state.won)
    if key != oldMarkers {
      showMarkers(state)
      oldMarkers = key
    }
    let p = state.progress
    let head = b.pose(at: p)
    let a = point(head.point, state.bus ? 0.05 : 0.119)
    engine.simdScale = SIMD3(
      repeating: Float(state.bus ? RailBoard.busScale : RailBoard.trainScale))
    engine.position = a
    engine.eulerAngles.y = Float(model.yaw(head.heading))
    if let body = busBody, !state.reduced {
      let delta = b.pose(at: p + 0.14).heading - b.pose(at: p - 0.14).heading
      body.eulerAngles.x = Float(-sin(delta) * 0.09)
      body.position.y = Float(0.137 + 0.008 * sin(p * 9))
    }
    for (n, puff) in steam.enumerated() {
      let f = (p * 1.4 + Double(n) / 4).truncatingRemainder(dividingBy: 1)
      puff.isHidden = !state.driving || state.reduced
      puff.opacity = 0.75 * (1 - f)
      puff.position = SCNVector3(0.257 - f * 0.40, 0.81 + 0.27 * f, 0)
      puff.simdScale = SIMD3(repeating: Float(0.036 + 0.067 * f))
    }
    let spin = distance(p) / (state.bus ? 0.132 * RailBoard.busScale : 0.13 * RailBoard.trainScale)
    for w in wheels { w.eulerAngles.z = Float(-spin) }
    truck?.roll(distance: distance(p), scale: engine.scale.x)
    for lever in rods {
      lever.position.x = Float(-0.019 + 0.053 * sin(spin))
      lever.position.y = Float(0.132 + 0.053 * cos(spin))
    }

    var prior = a
    for (j, wagon) in coaches.enumerated() {
      let offset = p - Double(j) * RailBoard.carGap
      let car = b.pose(at: offset - RailBoard.carGap)
      let angle = Float(-distance(offset - RailBoard.carGap) / (0.087 * RailBoard.trainScale))
      for k in trailerWheels.indices where k / 4 == j { trailerWheels[k].eulerAngles.z = angle }
      let c = point(car.point, 0.119)
      let show = Float(RailBoard.coachScale(offset))
      wagon.position = c
      wagon.eulerAngles.y = Float(model.yaw(car.heading))
      wagon.isHidden = show == 0
      wagon.simdScale = SIMD3(repeating: show)
      let link = links[j]
      link.isHidden = show == 0
      link.position = SCNVector3((prior.x + c.x) / 2, 0.218, (prior.z + c.z) / 2)
      link.eulerAngles.y = -atan2(prior.z - c.z, prior.x - c.x)
      link.scale.x = hypot(prior.x - c.x, prior.z - c.z)
      prior = c
    }
    let riders = orderedStops.filter(state.boarded.contains)
    for (i, node) in friends {
      platforms[i]?.isHidden = b.route.contains(i)
      if let j = riders.firstIndex(of: i) {
        let target: SCNVector3
        if let truck {
          target = truck.cargoPosition(j, in: land)
        } else if state.bus {
          let seat = SCNVector3(0.089 - Double(j) * 0.249, 0.355, 0)
          target = (busBody ?? engine).convertPosition(seat, to: land)
        } else {
          let c = coaches[j].position
          target = SCNVector3(c.x, c.y + coaches[j].scale.y * 0.28, c.z)
        }
        if node.name != "Seated" && !state.reduced {
          let start = node.position
          node.enumerateChildNodes { leg, _ in
            guard leg.name?.hasPrefix("Step") == true else { return }
            let stride = SCNAction.rotateBy(
              x: leg.position.x > 0 ? 0.62 : -0.62, y: 0, z: 0, duration: 0.148)
            leg.runAction(.repeat(.sequence([stride, stride.reversed()]), count: 2))
          }
          node.runAction(
            .customAction(duration: 0.59) { n, t in
              let u = min(1, Float(t / 0.59))
              // Clear the side panel vertically before crossing it, then settle onto the seat.
              let slide = min(1, max(0, (u - 0.29) / 0.53))
              let f = slide * slide * (3 - 2 * slide)
              let rise = min(1, u / 0.34)
              let settle = max(0, (u - 0.67) / 0.33)
              let h = start.y + (target.y - start.y) * rise * rise * (3 - 2 * rise)
              let arc = 0.31 * sin(Float.pi * (rise + settle) * 0.5)
              n.position = SCNVector3(
                start.x + (target.x - start.x) * f, h + arc,
                start.z + (target.z - start.z) * f)
            }, forKey: "hop")
        }
        node.name = "Seated"
        if node.action(forKey: "hop") == nil { node.position = target }
        let vehicle = state.bus ? engine : coaches[j]
        let loadScale: Float = truck?.crateScale ?? (state.bus ? 0.31 : 0.58)
        node.simdScale = SIMD3(repeating: vehicle.scale.x * loadScale)
        node.eulerAngles.y = vehicle.eulerAngles.y
        node.childNodes.first?.eulerAngles.x = 0
        node.childNodes.first?.position.z = 0
      } else {
        node.name = nil
        node.childNodes.first?.eulerAngles.x = -0.15
        node.childNodes.first?.position.z = -0.052
        node.removeAction(forKey: "hop")
        let linked = b.route.contains(i)
        var pt = cell(i, linked ? 0.016 : 0.115)
        node.eulerAngles.y = state.reduced ? 0.13 : max(-0.89, min(0.89, (a.x - pt.x) * 0.34))
        if linked {
          let index = Double(b.route.firstIndex(of: i) ?? 0)
          let tangent = model.yaw(b.pose(at: index).heading)
          // Wait on the outside of a bend. The inside is swept by the following carriage.
          let turn = sin(b.pose(at: index + 0.5).heading - b.pose(at: index - 0.5).heading)
          let direction: Double =
            abs(turn) > 0.1 ? (turn > 0 ? -1 : 1) : (cos(tangent) < 0 ? 1 : -1)
          let margin = abs(turn) > 0.1 ? 0.42 : 0.54
          pt.x += Float(direction * margin * sin(tangent))
          pt.z += Float(direction * margin * cos(tangent))
        }
        node.position = pt
        node.simdScale = SIMD3(repeating: linked ? 0.54 : 1)
      }
    }
    station.position = cell(b.station)
    station.eulerAngles.y = 0.12
    station.simdScale = SIMD3(repeating: 0.75)
    station.isHidden = b.arrived
    if let arch = land.childNode(withName: "Platform", recursively: false) {
      arch.isHidden = !b.arrived
      arch.position = station.position
      arch.eulerAngles.y = Float(model.yaw(b.pose(at: Double(b.route.count - 1)).heading))
    }
  }
}
