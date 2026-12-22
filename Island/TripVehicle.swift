import SceneKit

// The workshop assets face +X, as do the town road tangent and the reef's right arrow.
@MainActor final class TripVehicle {
  let model: SCNNode
  private var wheels: [(node: SCNNode, radius: Float)] = []
  private var bed: SCNNode?
  private var propeller: SCNNode?
  private let boosted: Bool

  init(_ machine: DispatchModel) {
    model = ExpeditionArt.model(machine)
    boosted = machine.boosted

    for piece in machine.draft.pieces where piece.seated && piece.part.kit == machine.kit {
      guard let node = model.childNode(withName: "part-\(piece.id.uuidString)", recursively: false)
      else {
        continue
      }
      switch ModulePart.catalog[piece.part.socketID].title {
      case "前轮内侧", "前轮外侧", "后轮内侧", "后轮外侧":
        wheels.append((node, Float(piece.radius.y)))
      case "货斗":
        bed = node
      case "静音桨":
        // The three- and five-blade meshes have asymmetric bounds. Rotate both around
        // the shaft at y = 85, z = 0 in the original workshop assembly.
        let hub = SCNVector3(0, 85 - piece.center.y, -piece.center.z)
        node.position = node.convertPosition(hub, to: model)
        node.pivot = SCNMatrix4MakeTranslation(hub.x, hub.y, hub.z)
        propeller = node
      default: break
      }
    }

    if machine.kit == 2 {
      let bounds = model.boundingBox
      let scale = 1.26 / max(1, bounds.max.x - bounds.min.x, bounds.max.z - bounds.min.z)
      model.simdScale = SIMD3(repeating: scale)
      model.position.y = -bounds.min.y * scale
    }
  }

  func roll(distance: Double, scale: Float) {
    for wheel in wheels {
      wheel.node.eulerAngles.z = -Float(distance) / (wheel.radius * model.scale.x * scale)
    }
  }

  // A crate is 0.58 town units wide. The two slots are 63 workshop units apart.
  var crateScale: Float { 100 * model.scale.x }

  func cargoPosition(_ index: Int, in scene: SCNNode) -> SCNVector3 {
    let offset = SCNVector3(Float(29 - 63 * index), -18, 0)
    return (bed ?? model).convertPosition(offset, to: scene)
  }

  func spin(phase: Double) {
    propeller?.eulerAngles.x = Float(phase * (boosted ? 3.6 : 2.4))
  }
}
