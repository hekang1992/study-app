import SceneKit

/// The mouth owns a small pool of solid curls. Animate them in mouth space
/// so head pitch, shoulder motion and bank all carry through to the flame.
@MainActor final class FireBreath {
  let mouth, chin: SCNNode
  private let puffs, sparks: [SCNNode]
  init(_ mouth: SCNNode, _ chin: SCNNode) {
    self.mouth = mouth
    self.chin = chin
    puffs = (0..<3).map { mouth.childNode(withName: "Puff\($0)", recursively: false)! }
    sparks = (0..<10).map { mouth.childNode(withName: "Spark\($0)", recursively: false)! }
    mouth.enumerateChildNodes { piece, _ in
      guard let m = piece.geometry?.firstMaterial else { return }
      m.lightingModel = .blinn
      m.emission.contents = m.diffuse.contents
      m.emission.intensity = 0.68
      piece.castsShadow = false
    }
  }
  private func ramp(_ x: Double) -> Double {
    let u = min(1, max(0, x))
    return u * u * (3 - 2 * u)
  }
  func draw(_ f: MeadowWalk.Flight) {
    let strength = f.breath
    chin.eulerAngles.x = Float(0.12 * f.inhale + 0.53 * sqrt(strength))
    mouth.isHidden = strength < 0.008
    if mouth.isHidden { return }
    let clock = f.clock
    mouth.simdScale = SIMD3(repeating: Float(sqrt(strength)))
    for (i, p) in puffs.enumerated() {
      let k = Double(i)
      let u = (clock * 1.23 + k / 3).truncatingRemainder(dividingBy: 1)
      let size = Float(
        (0.24 + 0.70 * ramp(u * 2.1)) * ramp((1 - u) * 2.45) * ramp(u * 14) * sqrt(strength))
      p.simdScale = SIMD3(size, size, size * 0.85)
      p.position = SCNVector3(
        0.065 * sin(6 * u + k) * u, 0.265 * u * u + 0.035 * sin(8 * u), 0.08 + 1.42 * u)
      p.eulerAngles = SCNVector3(0.23 * u - 0.08, 0, -0.44 * sin(4 * u + k))
    }
    for (i, p) in sparks.enumerated() {
      let k = Double(i)
      let u = (clock * 1.27 + k / 10).truncatingRemainder(dividingBy: 1)
      p.position = SCNVector3(
        0.37 * cos(k * 2.4) * u, u * (0.51 + 0.45 * sin(k * 2.4)), 0.33 + u * (1.28 + 0.18 * sin(k))
      )
      p.simdScale = SIMD3(repeating: Float(sin(.pi * u) * strength))
    }
  }
}
