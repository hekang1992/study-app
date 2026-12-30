import SceneKit
import SwiftUI
import simd

extension UIColor {
  convenience init(toy hex: String) {
    let n = Int(hex, radix: 16) ?? 0xffffff
    self.init(
      red: CGFloat(n >> 16) / 255, green: CGFloat(n >> 8 & 255) / 255, blue: CGFloat(n & 255) / 255,
      alpha: 1)
  }
}
private struct MeshLibrary: Decodable {
  struct Mesh: Decodable {
    let vertices, faces: Data
    let rgba: Data?
  }
  struct Node: Decodable {
    let name: String, p: [Float], q: [Float], s: [Float], children: [Node]
    let mesh: String?, color: String?
  }
  let meshes: [String: Mesh], models: [String: Node]
}

@MainActor enum Models {
  private static let shading = read("ModelShading", [String: Data].self)
  private static let library = read("ToyMeshes", MeshLibrary.self)
  private static let harbour = read("HarbourLine", MeshLibrary.self)
  private static let lodge = read("LodgeModels", MeshLibrary.self)
  static func lodgeModel(_ id: String) -> SCNNode {
    guard let source = lodge.models[id] else { preconditionFailure("Missing lodge model \(id)") }
    return unpack(source, tint: nil, local: lodge)
  }
  private static let keeperCast = read("Keeper", MeshLibrary.self)
  static func keeper() -> SCNNode {
    unpack(keeperCast.models["Keeper"]!, tint: nil, local: keeperCast)
  }
  static func butterfly() -> SCNNode {
    guard let insect = keeperCast.models["Keeper"]?.children.first(where: { $0.name == "Butterfly" })
    else { preconditionFailure("Missing butterfly mesh") }
    return unpack(insect, tint: nil, local: keeperCast)
  }
  private static let meadowCast = read("Meadow", MeshLibrary.self)
  private static let moon = read("Moonwing", MeshLibrary.self)
  static func moonwing() -> SCNNode {
    unpack(moon.models["Moonwing"]!, tint: nil, local: moon)
  }
  private static let wings = read("Skyfin", MeshLibrary.self)
  private static let fire = read("Starflare", MeshLibrary.self)
  static func starflare() -> SCNNode {
    unpack(fire.models["Starflare"]!, tint: nil, local: fire)
  }
  static func skyfin() -> SCNNode {
    unpack(wings.models["Skyfin"]!, tint: nil, local: wings)
  }
  static func meadow(_ name: String) -> SCNNode {
    guard let node = meadowCast.models[name] else {
      preconditionFailure("Missing meadow animal " + name)
    }
    return unpack(node, tint: nil, local: meadowCast)
  }
  private static let dockKits = read("DockModels", MeshLibrary.self)
  private static let landmarks = read("AtlasLandmarks", MeshLibrary.self)
  private static let solids = read("ToySolids", [String: [[Double]]].self)
  private static let templates: NSCache<NSString, SCNGeometry> = {
    let cache = NSCache<NSString, SCNGeometry>()
    cache.totalCostLimit = 22 * 1024 * 1024
    return cache
  }()
  private static func read<T: Decodable>(_ name: String, _ type: T.Type) -> T {
    // All catalogs are built and validated with the app, never loaded from user input.
    guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
      let data = try? Data(contentsOf: url), let value = try? JSONDecoder().decode(type, from: data)
    else { preconditionFailure("Invalid bundled catalog " + name) }
    return value
  }
  static func coat(_ color: UIColor, pigment: String? = nil) -> SCNMaterial {
    let mat = SCNMaterial()
    mat.diffuse.contents = color
    mat.lightingModel = .blinn
    let finish: (CGFloat, CGFloat)
    switch pigment {
    case "172138", "213855", "263a50", "354960": finish = (0.07, 0.15)
    case "adbfcb", "8ca1a4", "96afc4", "b2cbd8", "91afc6", "93afc6": finish = (0.42, 0.52)
    case "69ccdd", "53b4d1", "256c97", "55c5de", "2e91d6", "227aaa", "63c5dd", "56cdf2", "197bca":
      finish = (0.34, 0.63)
    case "ac6336", "c97b39", "a85129", "db722a", "f39332": finish = (0.075, 0.18)
    default: finish = (0.18, 0.34)
    }
    mat.specular.contents = UIColor(white: finish.0, alpha: 1)
    mat.shininess = finish.1
    return mat
  }
  private static func unpack(
    _ item: MeshLibrary.Node, tint: String?, rail: Bool = false, local: MeshLibrary? = nil
  ) -> SCNNode {
    let node = SCNNode()
    node.name = item.name
    node.simdPosition = SIMD3(item.p[0], item.p[1], item.p[2])
    node.simdOrientation = simd_quatf(ix: item.q[0], iy: item.q[1], iz: item.q[2], r: item.q[3])
    node.simdScale = SIMD3(item.s[0], item.s[1], item.s[2])
    if let key = item.mesh, let raw = (local ?? (rail ? harbour : library)).meshes[key] {
      let template: SCNGeometry
      if let cached = templates.object(forKey: key as NSString) {
        template = cached
      } else {
        var sources = [SCNGeometrySource.Semantic.vertex, .normal].enumerated().map {
          index, semantic in
          SCNGeometrySource(
            data: raw.vertices, semantic: semantic, vectorCount: raw.vertices.count / 24,
            usesFloatComponents: true, componentsPerVector: 3, bytesPerComponent: 4,
            dataOffset: index * 12, dataStride: 24)
        }
        // Baked visibility is one byte per vertex on disk. Expand once, then
        // share the immutable buffers; individual toys retain their own paint.
        let count = raw.vertices.count / 24
        if let rgba = raw.rgba, rgba.count == count * 4 {
          // Linear vertex paint keeps the blush and iris gradients in a single draw per joint.
          let colors = rgba.map { Float($0) / 255 }
          sources.append(
            SCNGeometrySource(
              data: colors.withUnsafeBytes { Data($0) }, semantic: .color, vectorCount: count,
              usesFloatComponents: true, componentsPerVector: 4, bytesPerComponent: 4,
              dataOffset: 0, dataStride: 16))
        } else if let values = shading[key], values.count == count, values.contains(where: { $0 < 255 }) {
          let tint = values.map { byte -> SIMD4<Float> in
            let k = Float(byte) / 255
            return SIMD4(k, k, k + (1 - k) * 0.08, 1)
          }
          let data = tint.withUnsafeBytes { Data($0) }
          sources.append(
            SCNGeometrySource(
              data: data, semantic: .color, vectorCount: count,
              usesFloatComponents: true, componentsPerVector: 4, bytesPerComponent: 4,
              dataOffset: 0, dataStride: 16))
        }
        let element = SCNGeometryElement(
          data: raw.faces, primitiveType: .triangles, primitiveCount: raw.faces.count / 6,
          bytesPerIndex: 2)
        template = SCNGeometry(sources: sources, elements: [element])
        templates.setObject(
          template, forKey: key as NSString, cost: raw.vertices.count + raw.faces.count + count * 16
        )
      }
      let g = template.copy() as? SCNGeometry
      var hex = item.color ?? "ffffff"
      if let tint, ["ff8430", "ff9851"].contains(hex) { hex = tint }
      g?.materials = [coat(UIColor(toy: hex), pigment: hex)]
      node.geometry = g
    }
    for sub in item.children where !sub.name.hasPrefix("Cotton steam") {
      node.addChildNode(unpack(sub, tint: tint, rail: rail, local: local))
    }
    return node
  }
  private static var lastKit: (String, MeshLibrary)?
  private static var lastLoose: (Int, MeshLibrary)?
  static func module(_ part: ModulePart) -> SCNNode {
    if lastLoose?.0 != part.kit {
      lastLoose = (part.kit, read("Loose" + String(part.kit), MeshLibrary.self))
    }
    guard let store = lastLoose?.1, let node = store.models["brick" + String(part.id)] else {
      return SCNNode()
    }
    return unpack(node, tint: nil, local: store)
  }
  static func workshop(_ name: String) -> SCNNode {
    if lastKit?.0 != name { lastKit = (name, read(name, MeshLibrary.self)) }
    guard let store = lastKit?.1, let design = store.models[name] else {
      preconditionFailure("Missing kit " + name)
    }
    return unpack(design, tint: nil, local: store)
  }
  static func dock(_ name: String) -> SCNNode {
    guard let model = dockKits.models[name] else {
      preconditionFailure("Missing dock model " + name)
    }
    return unpack(model, tint: nil, local: dockKits)
  }

  static func landmark(_ name: String) -> SCNNode {
    if library.models[name] != nil { return make(name) }
    guard let model = landmarks.models[name] else { return railway(name) }
    return unpack(model, tint: nil, local: landmarks)
  }

  static func railway(_ name: String) -> SCNNode {
    guard let model = harbour.models[name] else {
      preconditionFailure("Missing harbour asset " + name)
    }
    return unpack(model, tint: nil, rail: true)
  }
  static func make(_ name: String) -> SCNNode {
    if name.hasPrefix("dino"), let n = Int(name.suffix(1)), let source = library.models["dino"] {
      return unpack(source, tint: ["44bf81", "4897ed", "ff852b", "af6ddc"][n % 4])
    }
    if let source = library.models[name] { return unpack(source, tint: nil) }
    if ["corn", "carrot", "tomato"].contains(name), let plant = landmarks.models[name] {
      return unpack(plant, tint: nil, local: landmarks)
    }
    let root = SCNNode()
    root.name = name
    for row in solids[name] ?? [] {
      let g: SCNGeometry
      let o = SCNNode()
      o.position = SCNVector3(row[0], row[2], -row[1])
      if row[6] < 0 {
        let s = SCNSphere(radius: 1)
        s.segmentCount = 40
        g = s
        o.scale = SCNVector3(row[3], row[5], row[4])
      } else {
        let b = SCNBox(
          width: 2 * row[3], height: 2 * row[5], length: 2 * row[4], chamferRadius: row[6])
        b.chamferSegmentCount = 4
        g = b
      }
      let rx = simd_quatf(angle: Float(row[7]) * .pi / 180, axis: [1, 0, 0])
      let rz = simd_quatf(angle: Float(-row[8]) * .pi / 180, axis: [0, 0, 1])
      let ry = simd_quatf(angle: Float(row[9]) * .pi / 180, axis: [0, 1, 0])
      o.simdOrientation = ry * rz * rx
      g.materials = [coat(UIColor(toy: String(format: "%06x", Int(row[10]))))]
      o.geometry = g
      root.addChildNode(o)
    }
    return root
  }
}

final class ToyView: SCNView {
  let content = SCNNode()
  let pivot = SCNNode()
  let lens = SCNNode()
  var current = ""
  var stateKey = ""
  var setup: [String: [SCNNode]] = [:]
  var pieces: [Int: SCNNode] = [:]
  var kinds: [Int: String] = [:]
  init() {
    super.init(frame: .zero, options: nil)
    scene = SCNScene()
    backgroundColor = .clear
    isOpaque = false
    scene?.background.contents = UIColor.clear
    isUserInteractionEnabled = false
    autoenablesDefaultLighting = false
    antialiasingMode = .multisampling2X
    rendersContinuously = false
    preferredFramesPerSecond = 60
    lens.camera = SCNCamera()
    lens.camera?.usesOrthographicProjection = true
    lens.camera?.projectionDirection = .vertical
    lens.camera?.zNear = 0.01
    lens.camera?.zFar = 180
    scene?.rootNode.addChildNode(lens)
    pointOfView = lens
    scene?.rootNode.addChildNode(pivot)
    pivot.addChildNode(content)
    light(.ambient, 455, [0, 0, 0], UIColor(toy: "f3f5ff"))
    light(.directional, 865, [-0.84, -0.54, 0], UIColor(toy: "fff6e4"))
    light(.directional, 360, [-0.25, 2.1, 0], UIColor(toy: "ccefff"))
    camera(span: 3, pitch: 0.16)
  }
  required init?(coder: NSCoder) { fatalError("Use ToyView()") }
  private func light(
    _ kind: SCNLight.LightType, _ i: CGFloat, _ angles: SIMD3<Float>, _ color: UIColor
  ) {
    let node = SCNNode()
    node.light = SCNLight()
    node.light?.type = kind
    node.light?.color = color
    node.light?.intensity = i
    node.simdEulerAngles = angles
    scene?.rootNode.addChildNode(node)
  }
  func camera(span: Double, pitch: Double) {
    lens.camera?.orthographicScale = span * 0.5
    lens.position = SCNVector3(0, 25 * sin(pitch), 25 * cos(pitch))
    lens.eulerAngles = SCNVector3(-pitch, 0, 0)
  }
  func show(_ kind: String) {
    guard current != kind else { return }
    current = kind
    setup = [:]
    content.childNodes.forEach { $0.removeFromParentNode() }
    let source = Models.make(kind)
    content.addChildNode(source)
    let box = source.boundingBox
    let center = SCNVector3(
      (box.min.x + box.max.x) / 2, (box.min.y + box.max.y) / 2, (box.min.z + box.max.z) / 2)
    source.position = SCNVector3(-center.x, -center.y, -center.z)
    source.enumerateChildNodes { node, _ in
      guard let key = node.name?.split(separator: ".").first else { return }
      self.setup[String(key), default: []].append(node)
    }
    let spans = [
      "train": 3.98, "chick": 1.91, "bunny": 3.15, "sub": 3.22, "fish": 1.91, "carrot": 2.28,
      "corn": 2.04, "tomato": 1.78, "butterfly": 1.01,
    ]
    camera(
      span: spans[kind] ?? 3.32,
      pitch: kind == "train" ? 48 * .pi / 180 : kind == "sub" ? 0.24 : 0.12)
  }
  func pose(_ phase: Double, _ turn: Double, _ tilt: Double, _ active: Bool) {
    // Screen pitch is independent of yaw. The rail heading is already projected by RailBoard.
    pivot.eulerAngles = SCNVector3(0, 0, -tilt)
    content.eulerAngles = SCNVector3(0, turn, 0)
    func each(_ key: String, _ apply: (SCNNode) -> Void) { setup[key]?.forEach(apply) }
    switch current {
    case "train":
      each("Axle") { $0.eulerAngles.z = -Float(phase) }
      each("Connecting rod") {
        $0.position = SCNVector3(0.193 * sin(phase), 0.579 + 0.193 * cos(phase), 0.754)
      }
      each("Spring suspension") { $0.position.y = active ? Float(0.014 * sin(phase * 2)) : 0 }
    case "fish":
      each("Tail pivot") { $0.eulerAngles.y = Float(0.64 * sin(phase)) }
      each("Fin") { $0.eulerAngles.x = Float(0.47 * cos(phase)) }
      content.eulerAngles.y += Float(0.18 * sin(phase))
    case "sub":
      each("Rotor") { $0.eulerAngles.x = Float(phase) }
      each("Glint") { $0.opacity = active ? 1 : 0.44 }
    case "chick":
      each("Wing hinge") {
        $0.eulerAngles.z =
          ($0.position.x > 0 ? 1 : -1) * Float((active ? 0.9 : 0.13) * (0.55 + sin(phase * 3)))
      }
    case "bunny":
      each("Ear pivot") {
        $0.eulerAngles.z = ($0.position.x > 0 ? -1 : 1) * Float(0.23 + sin(phase) * 0.18)
      }
      each("Paw pivot") {
        $0.eulerAngles.z =
          ($0.position.x > 0 ? 1 : -1) * Float(0.15 + (active ? 0.83 + sin(phase * 2) * 0.33 : 0))
      }
    case "carrot", "corn", "tomato":
      let k = Float(max(0, min(1, phase)))
      content.simdScale = SIMD3(repeating: 0.51 + 0.49 * k)
      content.position.y = -0.23 * (1 - k)
      content.eulerAngles.y = (1 - k) * 0.95
    default:
      each("Nod") { $0.eulerAngles.z = Float(-0.074 + 0.19 * sin(phase)) }
      each("Tail root") { $0.eulerAngles.y = Float(0.37 * sin(phase * 1.3)) }
      each("Eyes") { $0.scale.y = Float(1 - 0.93 * pow(max(0, sin(phase)), 18)) }
    }
    setNeedsDisplay()
  }
}
struct LiveToy: UIViewRepresentable {
  let kind: String
  let size: CGFloat
  let motion: Double, turn: Double, tilt: Double
  let active: Bool
  init(
    _ kind: String, size: CGFloat, motion: Double = 0, turn: Double = 0, tilt: Double = 0,
    active: Bool = false
  ) {
    self.kind = kind
    self.size = size
    self.motion = motion
    self.turn = turn
    self.tilt = tilt
    self.active = active
  }
  func makeUIView(context: Context) -> ToyView { ToyView() }
  func sizeThatFits(_ proposal: ProposedViewSize, uiView: ToyView, context: Context) -> CGSize? {
    CGSize(width: size, height: size)
  }
  func updateUIView(_ v: ToyView, context: Context) {
    SCNTransaction.begin()
    SCNTransaction.disableActions = true
    v.show(kind)
    v.pose(motion, turn, tilt, active)
    SCNTransaction.commit()
  }
}
