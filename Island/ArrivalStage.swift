import SceneKit
import SwiftUI

/// A short in-engine curtain call using the exact passenger list for the completed trip.
struct ArrivalStage: UIViewRepresentable {
  let bus: Bool
  let children: [String]
  let reduced: Bool
  func makeUIView(context: Context) -> SCNView {
    let v = SCNView()
    v.isUserInteractionEnabled = false
    v.scene = SCNScene()
    v.scene?.background.contents = UIColor(toy: "98e5f8")
    v.layer.cornerRadius = 32
    v.clipsToBounds = true
    v.antialiasingMode = .multisampling2X
    v.preferredFramesPerSecond = 60
    let root = v.scene!.rootNode
    SceneDecor.light(root, shadows: false)
    let lens = SCNNode()
    lens.camera = SCNCamera()
    lens.camera?.zNear = 0.05
    lens.camera?.fieldOfView = 37
    lens.position = SCNVector3(0, 1.09, 3.07)
    lens.look(at: SCNVector3(0, 0.56, 0))
    root.addChildNode(lens)
    v.pointOfView = lens
    if !reduced {
      lens.position.z += 0.65
      let enter = SCNAction.moveBy(x: 0, y: 0, z: -0.65, duration: 0.55)
      enter.timingMode = .easeOut
      lens.runAction(enter)
    }
    func block(
      _ hex: String, _ x: Double, _ y: Double, _ z: Double, _ w: Double, _ h: Double, _ d: Double
    ) {
      let g = SCNBox(width: w, height: h, length: d, chamferRadius: min(0.045, h * 0.4))
      g.materials = [Models.coat(UIColor(toy: hex))]
      g.chamferSegmentCount = 4
      let n = SCNNode(geometry: g)
      n.position = SCNVector3(x, y, z)
      root.addChildNode(n)
    }
    block("96ce68", 0, -0.19, -0.9, 10, 0.32, 6)
    block("cc7d41", 0, -0.047, 0.15, 6, 0.11, 1.61)
    for i in 0..<8 { block("ffcf83", 0, 0.012, Double(i) * 0.19 - 0.55, 5, 0.05, 0.186) }
    for i in 0..<8 {
      SceneDecor.pebble(
        root, i % 2 == 0 ? "65bd91" : "74d6aa", Float(i - 4) * 1.22, 0, -3.6, 1.46,
        1.29 + sin(Float(i) * 5) * 0.22, 1)
    }
    for i in [-3, -2, 2, 3] {
      let plant = Models.railway(i % 2 == 0 ? "orchard" : "blueSpruce")
      plant.position = SCNVector3(Double(i) * 1.16, 0, -2.04)
      plant.simdScale = SIMD3(repeating: 1.54)
      root.addChildNode(plant)
    }
    let station = Models.railway("bayStation")
    station.simdScale = SIMD3(repeating: 1.57)
    station.position = SCNVector3(0.90, 0, -1.61)
    station.eulerAngles.y = -0.2
    root.addChildNode(station)
    let train = Models.railway(bus ? "schoolBus" : "harbourEngine")
    train.position = SCNVector3(-1.27, 0.04, -1.18)
    train.eulerAngles.y = 0.47
    train.simdScale = SIMD3(repeating: 1.16)
    root.addChildNode(train)
    for (idx, model) in children.enumerated() {
      let x = Float(Double(idx) - Double(children.count - 1) / 2) * 0.92
      let kid = Models.railway(model)
      kid.simdPosition = [x, 0.04, 0.21]
      kid.eulerAngles.y = -x * 0.19
      kid.simdScale = SIMD3(repeating: 1.06)
      root.addChildNode(kid)
      let shadow = SceneDecor.floorShadow(root, 0.36, 0.23)
      shadow.simdPosition = [x, 0.04, 0.19]
      let delay = Double(idx) * 0.092
      kid.enumerateChildNodes { n, _ in
        if n.name?.hasPrefix("Wave") == true {
          let angle: CGFloat = n.position.x > 0 ? 1.93 : -1.93
          n.eulerAngles.z = Float(angle)
          if !reduced {
            n.eulerAngles.z = 0
            let up = SCNAction.rotateBy(x: 0, y: 0, z: angle, duration: 0.28)
            up.timingMode = .easeOut
            let flap = SCNAction.rotateBy(x: 0, y: 0, z: angle * -0.29, duration: 0.18)
            n.runAction(
              .sequence([
                .wait(duration: delay), up, .repeat(.sequence([flap, flap.reversed()]), count: 5),
              ]))
          }
        }
        if !reduced && n.name?.hasPrefix("Wrist") == true {
          let flick = SCNAction.rotateBy(x: 0.44, y: 0, z: 0.25, duration: 0.125)
          n.runAction(
            .sequence([
              .wait(duration: delay), .repeat(.sequence([flick, flick.reversed()]), count: 8),
            ]))
        }
        if !reduced && n.name?.hasPrefix("Step") == true {
          let kick = SCNAction.rotateBy(
            x: n.position.x > 0 ? -0.52 : 0.3, y: 0, z: 0, duration: 0.30)
          n.runAction(
            .sequence([
              .wait(duration: delay), .repeat(.sequence([kick, kick.reversed()]), count: 3),
            ]))
        }
        if !reduced && n.name?.hasPrefix("Face") == true {
          let nod = SCNAction.rotateBy(x: 0.15, y: 0, z: 0.11, duration: 0.27)
          n.runAction(.repeat(.sequence([nod, nod.reversed()]), count: 4))
        }
      }
      if !reduced {
        let leap = SCNAction.customAction(duration: 0.64) { node, t in
          let u = max(0, min(1, (Float(t) - 0.07) / 0.49))
          node.position.y = 0.04 + 0.286 * 4 * u * (1 - u)
        }
        kid.runAction(.sequence([.wait(duration: delay + 0.08), .repeat(leap, count: 3)]))
      }
    }
    if !reduced {
      let colors = ["ff5164", "ffe236", "008a93", "fff7d5", "a278fc"]
      for i in 0..<56 {
        let paper = SCNBox(width: 0.049, height: 0.088, length: 0.012, chamferRadius: 0.004)
        paper.materials = [Models.coat(UIColor(toy: colors[i % colors.count]))]
        let bit = SCNNode(geometry: paper)
        let x = Float(i * 317 % 701) / 701 * 3.98 - 1.99
        bit.position = SCNVector3(x, 1.89, Float(i % 4) * 0.28 - 0.53)
        root.addChildNode(bit)
        let action = SCNAction.customAction(duration: 1.35 + 0.08 * Double(i % 5)) { node, t in
          let u = Float(t)
          node.position.y = 1.89 - 0.68 * u - 0.62 * u * u
          node.position.x = x + sin(u * 5 + Float(i)) * 0.19
          node.simdEulerAngles = [u * 6, Float(i) + u * 4, u * 3]
        }
        bit.runAction(
          .sequence([.wait(duration: Double(i % 15) * 0.061), action, .removeFromParentNode()]))
      }
    }
    return v
  }
  func updateUIView(_ v: SCNView, context: Context) {}
}
