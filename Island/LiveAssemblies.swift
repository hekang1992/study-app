import SceneKit
import SwiftUI

struct LiveSandwich: UIViewRepresentable {
  let layers: [Int?]
  let done: Bool
  let yaw: Double
  let reduced: Bool
  func makeUIView(context: Context) -> ToyView {
    let v = ToyView()
    v.camera(span: 3.12, pitch: 0.355)
    let bottom = Models.make("toast")
    bottom.position.y = -0.78
    v.content.addChildNode(bottom)
    let plate = SCNCylinder(radius: 1.6, height: 0.10)
    plate.radialSegmentCount = 96
    plate.materials = [Models.coat(.white)]
    let lip = SCNTorus(ringRadius: 1.558, pipeRadius: 0.038)
    lip.ringSegmentCount = 96
    lip.pipeSegmentCount = 12
    lip.materials = [Models.coat(UIColor(toy: "40aeb7"))]
    let rim = SCNNode(geometry: lip)
    rim.position.y = -0.968
    v.content.addChildNode(rim)
    let node = SCNNode(geometry: plate)
    node.position.y = -1.02
    v.content.addChildNode(node)
    return v
  }
  func updateUIView(_ v: ToyView, context: Context) {
    let order = layers + [done ? 3 : nil]
    for (i, slot) in order.enumerated() {
      let kind = slot.map { ["cheese", "slice", "salad", "toast"][$0] }
      guard v.kinds[i] != kind else { continue }
      v.pieces[i]?.removeFromParentNode()
      v.pieces[i] = nil
      v.kinds[i] = kind
      guard let kind else { continue }
      let part = Models.make(kind)
      part.position.y = Float(-0.51 + Double(i) * 0.238)
      part.eulerAngles.y = i.isMultiple(of: 2) ? 0.085 : -0.065
      if !reduced {
        part.position.y += 0.48
        let fall = SCNAction.moveBy(x: 0, y: -0.51, z: 0, duration: 0.24)
        fall.timingMode = .easeIn
        let settle = SCNAction.moveBy(x: 0, y: 0.03, z: 0, duration: 0.1)
        settle.timingMode = .easeOut
        part.runAction(.sequence([fall, settle]))
      }
      v.content.addChildNode(part)
      v.pieces[i] = part
    }
    v.content.eulerAngles.y = Float(yaw)
    v.setNeedsDisplay()
  }
}

struct PatternSculpture: UIViewRepresentable {
  let level: PatternLevel
  let filled: Set<Int>
  let cell: CGFloat
  let reduced: Bool
  func makeUIView(context: Context) -> ToyView {
    let v = ToyView()
    v.camera(span: 1, pitch: 0)
    return v
  }
  func updateUIView(_ v: ToyView, context: Context) {
    let visible = level.items.indices.filter { !level.holes.contains($0) || filled.contains($0) }
    let key = "\(level.items)-\(level.holes)"
    if v.current != key {
      v.pieces.values.forEach { $0.removeFromParentNode() }
      v.pieces = [:]
      v.current = key
    }
    for i in Array(v.pieces.keys) where !visible.contains(i) {
      v.pieces.removeValue(forKey: i)?.removeFromParentNode()
    }
    for i in visible where v.pieces[i] == nil {
      let bead = level.items[i]
      let node = SCNNode()
      let path = UIBezierPath()
      switch bead.shape {
      case 0:
        path.append(UIBezierPath(ovalIn: CGRect(x: -0.34, y: -0.34, width: 0.68, height: 0.68)))
      case 2:
        path.append(
          UIBezierPath(
            roundedRect: CGRect(x: -0.315, y: -0.315, width: 0.63, height: 0.63),
            cornerRadius: 0.067))
      case 4:
        path.move(to: .init(x: 0, y: -0.34))
        for sign: CGFloat in [-1, 1] {
          if sign < 0 {
            path.addCurve(
              to: CGPoint(x: 0, y: 0.19), controlPoint1: CGPoint(x: -0.73, y: 0.19),
              controlPoint2: CGPoint(x: -0.193, y: 0.5))
          } else {
            path.addCurve(
              to: CGPoint(x: 0, y: -0.34), controlPoint1: CGPoint(x: 0.193, y: 0.5),
              controlPoint2: CGPoint(x: 0.73, y: 0.19))
          }
        }
      default:
        let count = bead.shape == 1 ? 3 : bead.shape == 3 ? 10 : 4
        for j in 0..<count {
          let a = Double(j) * 2 * .pi / Double(count)
          let radius = bead.shape == 3 && !j.isMultiple(of: 2) ? 0.174 : 0.364
          let point = CGPoint(x: radius * sin(a), y: radius * cos(a) - (count == 3 ? 0.082 : 0))
          if j == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
      }
      path.close()
      path.flatness = 0.002
      let geom = SCNShape(path: path, extrusionDepth: 0.11)
      geom.chamferRadius = 0.031
      geom.materials = [
        Models.coat(
          UIColor(toy: ["f33432", "ffc206", "1488f6", "23b469", "a34ae0", "ff7800"][bead.color]))
      ]
      // The enamel face and slightly darker edge stay the same hue as the answer.
      if let front = geom.firstMaterial, let edge = front.copy() as? SCNMaterial,
        let pigment = front.diffuse.contents as? UIColor
      {
        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var value: CGFloat = 0
        var alpha: CGFloat = 0
        pigment.getHue(&hue, saturation: &saturation, brightness: &value, alpha: &alpha)
        edge.diffuse.contents = UIColor(
          hue: hue, saturation: saturation,
          brightness: value * 0.78, alpha: alpha)
        geom.materials = [front, front, edge, front, front]
      }
      node.geometry = geom
      node.position.x = Float(Double(i) - Double(level.items.count - 1) * 0.5)
      node.eulerAngles.x = -0.12
      node.eulerAngles.y = 0.11
      if filled.contains(i) && !reduced {
        let settle = SCNAction.rotateBy(x: 0, y: 0.93, z: 0, duration: 0.28)
        settle.timingMode = .easeOut
        node.eulerAngles.y -= 0.93
        node.runAction(settle)
      }
      v.content.addChildNode(node)
      v.pieces[i] = node
    }
    v.setNeedsDisplay()
  }
}
