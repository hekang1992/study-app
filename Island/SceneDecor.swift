import SceneKit
import UIKit

@MainActor enum SceneDecor {
  @discardableResult static func pebble(
    _ parent: SCNNode, _ color: String, _ x: Float, _ y: Float, _ z: Float, _ w: Float, _ h: Float,
    _ d: Float
  ) -> SCNNode {
    let node = SCNNode()
    let shape = SCNSphere(radius: 1)
    shape.segmentCount = max(w,h,d) > 10 ? 24 : 16
    shape.materials = [Models.coat(UIColor(toy: color))]
    node.geometry = shape
    node.simdScale = [w, h, d]
    node.simdPosition = [x, y, z]
    parent.addChildNode(node)
    return node
  }
  static func light(_ root: SCNNode, shadows: Bool) {
    for (index, kind) in [SCNLight.LightType.ambient, .directional, .directional].enumerated() {
      let n = SCNNode()
      let l = SCNLight()
      l.type = kind
      l.intensity = [465, 710, 320][index]
      l.color = UIColor(toy: ["fffaff", "fff5d8", "e0ffff"][index])
      if index == 1 && shadows {
        l.castsShadow = true
        l.orthographicScale = 0.65
        l.shadowMapSize = CGSize(width: 1536, height: 1536)
        l.shadowSampleCount = 12
        l.shadowRadius = 4
        l.shadowBias = 0.00045
        l.shadowColor = UIColor(red: 0.092, green: 0.145, blue: 0.18, alpha: 0.21)
        l.zNear = 0.1
        l.zFar = 4
        n.simdPosition = [-0.42, 1.1, 0.74]
      }
      n.light = l
      n.simdEulerAngles = [-0.91, index == 1 ? -0.54 : 2.1, 0]
      root.addChildNode(n)
    }
  }
  @discardableResult static func floorShadow(_ root: SCNNode, _ width: Float, _ depth: Float)
    -> SCNNode
  {
    let node = SCNNode()
    for j in 0...4 {
      let k = 1 - Float(j) * 0.13
      let n = pebble(node, "44502e", 0, 0.00025, 0, width * k, 0.0002, depth * k)
      n.opacity = 0.068
      n.geometry?.firstMaterial?.writesToDepthBuffer = false
    }
    root.addChildNode(node)
    return node
  }
}
