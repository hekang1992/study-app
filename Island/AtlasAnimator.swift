import SceneKit
import UIKit

/// A single display link for the whole map. Bind the articulated parts once,
/// then update only their transforms, without invalidating the SwiftUI overlay.
@MainActor final class AtlasAnimator: NSObject {
  private let railway = AtlasRailway()
  private var poses = [(Double) -> Void]()
  private var gardens = [(Double) -> Void]()
  private var elapsed = 0.0
  private weak var view: ToyView?
  private var clock: CADisplayLink?
  private var previous: CFTimeInterval?

  func mount(_ scene: ToyView) {
    view = scene
    scene.preferredFramesPerSecond = 60
    railway.mount(scene)
    draw()
  }

  func setRunning(_ running: Bool, reduced: Bool) {
    railway.setRunning(running)
    if !running {
      if reduced && elapsed > 0 {
        elapsed = 0
        draw()
      }
      stop()
      return
    }
    guard clock == nil else { return }
    let link = CADisplayLink(target: self, selector: #selector(frame(_:)))
    link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
    link.add(to: .main, forMode: .common)
    clock = link
  }

  func stop() {
    clock?.invalidate()
    clock = nil
    previous = nil
  }

  @objc private func frame(_ link: CADisplayLink) {
    guard let view else {
      stop()
      return
    }
    defer { previous = link.timestamp }
    guard view.window != nil, let previous else { return }
    elapsed += min(0.08, max(0, link.timestamp - previous))
    draw()
    view.setNeedsDisplay()
  }

  private func draw() {
    SCNTransaction.begin()
    SCNTransaction.disableActions = true
    railway.draw(at: elapsed)
    for pose in poses { pose(elapsed) }
    for pose in gardens { pose(elapsed) }
    SCNTransaction.commit()
  }

  // The garden subtree is replaced on edit and undo. Release the old joints
  // together, leaving the train and all permanent characters on the same clock.
  func replaceGardens(_ build: () -> Void) {
    gardens.removeAll(keepingCapacity: true)
    build()
    for pose in gardens { pose(elapsed) }
  }

  func windmill(_ blades: SCNNode, index: Int) {
    gardens.append { time in
      blades.eulerAngles.z = -Float(AtlasMotion.Garden(time, index: index).angle)
    }
  }

  func lantern(_ lens: SCNNode, index: Int) {
    guard let enamel = lens.geometry?.firstMaterial else { return }
    enamel.emission.contents = UIColor(toy: "ffbd36")
    gardens.append { time in
      enamel.emission.intensity = CGFloat(AtlasMotion.Garden(time, index: index).light)
    }
  }

  func pond(_ fish: SCNNode, index: Int) {
    let tail = joints(fish, "Tail pivot").first
    gardens.append { time in
      let pose = AtlasMotion.Garden(time, index: index)
      fish.position.x = Float(pose.x)
      fish.position.z = Float(pose.z)
      fish.eulerAngles.y = Float(pose.heading)
      tail?.eulerAngles.y = Float(pose.tail)
    }
  }

  private func joints(_ root: SCNNode, _ name: String) -> [SCNNode] {
    var nodes = [SCNNode]()
    root.enumerateChildNodes { node, _ in
      if node.name?.split(separator: ".").first == Substring(name) { nodes.append(node) }
    }
    assert(!nodes.isEmpty, "Missing atlas joint: \(name)")
    return nodes
  }

  func chick(_ anchor: SCNNode) {
    guard let model = anchor.childNodes.first else { return }
    // The Blender chick has no neck. Pivot the entire upper body above its feet.
    let body = SCNNode()
    body.position.y = 0.44
    for node in model.childNodes where node.name?.hasPrefix("Pip foot") != true {
      node.position.y -= body.position.y
      body.addChildNode(node)
    }
    model.addChildNode(body)
    let wings = joints(body, "Wing hinge")
    let eyes = joints(body, "Pip eye").map { ($0, $0.scale.y) }
    let lights = joints(body, "Light")
    poses.append { time in
      let pose = AtlasMotion.Chick(time)
      body.eulerAngles = SCNVector3(pose.lean, pose.turn, 0)
      for wing in wings {
        wing.eulerAngles.z = (wing.position.x > 0 ? 1 : -1) * Float(pose.wing)
      }
      for (eye, size) in eyes { eye.scale.y = size * Float(1 - 0.92 * pose.blink) }
      for glint in lights { glint.opacity = 1 - pose.blink }
    }
  }

  func dino(_ anchor: SCNNode) {
    let head = joints(anchor, "Nod").first
    let tail = joints(anchor, "Tail root").first
    let eyes = joints(anchor, "Eyes")
    poses.append { time in
      let pose = AtlasMotion.Dino(time)
      head?.eulerAngles = SCNVector3(0, pose.turn, pose.nod)
      tail?.eulerAngles.y = Float(pose.tail)
      for eye in eyes { eye.scale.y = Float(1 - 0.92 * pose.blink) }
    }
  }

  func bunny(_ anchor: SCNNode, shade: SCNNode) {
    let feet = anchor.position
    let size = anchor.scale.y
    let face = joints(anchor, "Bunny | look").first
    let ears = joints(anchor, "Ear pivot")
    let paws = joints(anchor, "Paw pivot")
    let eyes = joints(anchor, "Blink")
    poses.append { time in
      let pose = AtlasMotion.Bunny(time)
      anchor.position.y = feet.y + Float(pose.height)
      anchor.scale.y = size * Float(pose.stretch)
      shade.opacity = 1 - 1.14 * pose.height
      face?.eulerAngles = SCNVector3(-0.35, 0, pose.tilt)
      for ear in ears {
        ear.eulerAngles.z = (ear.position.x > 0 ? -1 : 1) * Float(0.27 + pose.ear)
      }
      for paw in paws {
        paw.eulerAngles.z =
          paw.position.x > 0 ? Float(0.14 + pose.wave) : -Float(0.16 + pose.height)
      }
      for eye in eyes { eye.scale.y = Float(1 - 0.94 * pose.blink) }
    }
  }

  func fish(_ anchor: SCNNode, trailing: Bool) {
    let level = anchor.position.y
    let tail = joints(anchor, "Tail pivot").first
    let fins = joints(anchor, "Fin")
    poses.append { time in
      let pose = AtlasMotion.Fish(time, trailing: trailing)
      anchor.position = SCNVector3(Float(pose.x), level + Float(pose.lift), Float(pose.z))
      anchor.eulerAngles.y = Float(pose.yaw + pose.tail * 0.14)
      tail?.eulerAngles.y = Float(pose.tail)
      for fin in fins { fin.eulerAngles.x = (fin.position.z > 0 ? 1 : -1) * Float(pose.tail) }
    }
  }
}
