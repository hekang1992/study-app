import SceneKit
import simd

/// Bind the closed membrane, trim and fingers once. Every material in a wing
/// shares its bone chain. Only six bone rotations change during a wingbeat.
@MainActor final class SkyfinRig {
  private struct Wing {
    let sign: Float
    let bones: [SCNNode]

    init(_ sail: SCNNode, _ sign: Float) {
      self.sign = sign
      let pivots: [SIMD3<Float>] = [
        .zero, [sign * 0.184, 0.125, 0.024], [sign * 0.58, 0.224, 0.07],
        [sign * 0.98, 0.196, 0.05],
      ]
      let bones = pivots.map { _ in SCNNode() }
      let pieces = sail.childNodes
      var inverse = [NSValue]()
      for i in pivots.indices {
        let parent = i == 0 ? sail : bones[i - 1]
        bones[i].simdPosition = pivots[i] - (i == 0 ? .zero : pivots[i - 1])
        parent.addChildNode(bones[i])
        let p = pivots[i]
        inverse.append(NSValue(scnMatrix4: SCNMatrix4MakeTranslation(-p.x, -p.y, -p.z)))
      }
      self.bones = bones
      let bands: [(Float, Float)] = [(0.205, 0.093), (0.58, 0.146), (0.98, 0.156)]
      for piece in pieces {
        guard let g = piece.geometry, let source = g.sources(for: .vertex).first else { continue }
        let count = source.vectorCount
        var weights = [SIMD4<Float>](repeating: .zero, count: count)
        source.data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
          for i in 0..<count {
            let x = abs(
              raw.loadUnaligned(
                fromByteOffset: source.dataOffset + i * source.dataStride, as: Float.self))
            var previous: Float = 1
            for (j, band) in bands.enumerated() {
              let t = min(1, max(0, (x - band.0 + band.1) / (2 * band.1)))
              let u = t * t * (3 - 2 * t)
              weights[i][j] = previous - u
              previous = u
            }
            weights[i][3] = previous
          }
        }
        let indices = [SIMD4<UInt16>](repeating: [0, 1, 2, 3], count: count)
        let ws = SCNGeometrySource(
          data: weights.withUnsafeBytes { Data($0) }, semantic: .boneWeights,
          vectorCount: count, usesFloatComponents: true, componentsPerVector: 4,
          bytesPerComponent: 4, dataOffset: 0, dataStride: 16)
        let ids = SCNGeometrySource(
          data: indices.withUnsafeBytes { Data($0) }, semantic: .boneIndices,
          vectorCount: count, usesFloatComponents: false, componentsPerVector: 4,
          bytesPerComponent: 2, dataOffset: 0, dataStride: 8)
        let skin = SCNSkinner(
          baseGeometry: g, bones: bones, boneInverseBindTransforms: inverse, boneWeights: ws,
          boneIndices: ids)
        skin.skeleton = bones[0]
        piece.skinner = skin
        piece.boundingBox = (SCNVector3(-1.6, -1.5, -1.6), SCNVector3(1.6, 1.6, 1.6))
      }
    }

    func beat(_ f: MeadowWalk.Flight) {
      let open = Float(f.spread)
      let fold = 1 - open
      let power = Float(f.power)
      let phase = Float(f.phase.truncatingRemainder(dividingBy: 2 * .pi))
      let sweep = SIMD3<Float>(1.14, 0.31, 0.18) * fold + SIMD3<Float>(0.035, 0.03, 0.02) * open
      let stroke = SIMD3<Float>(0.91, -1.00, -0.45) * fold + SIMD3<Float>(0.21, -0.03, -0.09) * open
      let amplitude = SIMD3<Float>(0.63, 0.25, 0.20) * power
      let twist = SIMD3<Float>(0.22, -0.06, -0.14) * fold
      for j in 0..<3 {
        let lag = SIMD3<Float>(0, 0.94, 1.64)[j]
        let flap = stroke[j] + amplitude[j] * sin(phase - lag)
        let pitch = twist[j] + power * 0.1 * cos(phase - Float(j) * 0.48)
        let sweepRotation = simd_quatf(angle: sign * sweep[j], axis: [0, 1, 0])
        let hinge = simd_quatf(angle: sign * flap, axis: [0, 0, 1])
        bones[j + 1].simdOrientation =
          sweepRotation * hinge * simd_quatf(angle: pitch, axis: [1, 0, 0])
      }
    }
  }

  // The pilot, seat and stirrups are authored in the dragon's chest space.
  // Hands and boots stay fixed while the torso absorbs pitch and bank.
  private struct MountedFlight {
    let pilot, face, scarf: SCNNode
    let feathers: [(sign: Float, shoulder: SCNNode, fan: SCNNode)]
    let eyes: [(eye: SCNNode, lash: SCNNode, rest: SIMD3<Float>)]

    init(_ joint: (String) -> SCNNode) {
      pilot = joint("Pilot")
      face = joint("PilotFace")
      scarf = joint("Stream")
      feathers = [(-1, joint("SailL"), joint("FanL")), (1, joint("SailR"), joint("FanR"))]
      eyes = ["L", "R"].map { tag in
        let eye = joint("PilotEye" + tag)
        return (eye, joint("PilotLash" + tag), eye.simdPosition)
      }
    }

    func draw(_ f: MeadowWalk.Flight) {
      let open = Float(f.spread)
      let beat = Float(f.phase.truncatingRemainder(dividingBy: 2 * .pi))
      let drive = Float(f.power) * open
      for (sign, shoulder, fan) in feathers {
        let sweep = simd_quatf(angle: sign * (1.04 - 0.98 * open), axis: [0, 1, 0])
        let flap = 0.37 - 0.23 * open + 0.61 * drive * sin(beat)
        shoulder.simdOrientation = sweep * simd_quatf(angle: sign * flap, axis: [0, 0, 1])
        let flex = -0.36 + 0.28 * open + 0.36 * drive * sin(beat - 0.92)
        fan.simdOrientation = simd_quatf(angle: sign * 0.26 * (1 - open), axis: [0, 1, 0])
          * simd_quatf(angle: sign * flex, axis: [0, 0, 1])
      }
      let t = f.clock
      let lean = 0.05 * f.tuck + 0.24 * f.pitch - 0.025 * f.power * cos(f.phase)
      pilot.eulerAngles = SCNVector3(lean + 0.56 * f.crouch, 0, -0.24 * f.bank)
      face.eulerAngles = SCNVector3(
        -0.24 - 0.07 * cos(t * 1.38) - lean * 0.5,
        0.16 * sin(t * 1.62) - 0.39 * f.bank, 0.06 * sin(t * 1.17))
      scarf.eulerAngles = SCNVector3(
        -0.57 + 0.74 * f.tuck + 0.13 * f.power * sin(f.phase), -0.64 * f.bank, 0)
      let blink = abs(t.truncatingRemainder(dividingBy: 3.23) - 1.52)
      let openness = Float(min(1, max(0, (blink - 0.043) / 0.12)))
      for (eye, lash, rest) in eyes {
        eye.isHidden = openness < 0.20
        lash.isHidden = openness >= 0.25
        eye.scale.y = max(0.02, openness)
        eye.simdPosition = rest - SIMD3(0, 0.008, 0.011) * (1 - openness)
      }
    }
  }

  private let mounted: MountedFlight?
  private let fire: FireBreath?
  private let wings: [Wing]
  private let root, shadow, chest, head, tail: SCNNode
  private let legs: [(node: SCNNode, rest: SIMD3<Float>)]
  private let eyes: [SCNNode]

  init(_ root: SCNNode, shadow: SCNNode) {
    func joint(_ name: String) -> SCNNode {
      guard let node = root.childNode(withName: name, recursively: true) else {
        preconditionFailure("Missing Skyfin joint \(name)")
      }
      return node
    }
    fire = root.childNode(withName: "Breath", recursively: true).map {
      FireBreath($0, joint("Chin"))
    }
    self.root = root
    self.shadow = shadow
    chest = joint("Breast")
    head = joint("Crown")
    tail = joint("Rudder")
    legs = ["FrontL", "RearR", "FrontR", "RearL"].map {
      let leg = joint($0)
      return (leg, leg.simdPosition)
    }
    eyes = [joint("BlinkL"), joint("BlinkR")]
    mounted = root.childNode(withName: "Pilot", recursively: true) == nil
      ? nil : MountedFlight(joint)
    wings = mounted != nil ? [] : [Wing(joint("SailL"), -1), Wing(joint("SailR"), 1)]
  }

  func draw(_ f: MeadowWalk.Flight) {
    let q = f.body
    let air = f.tuck
    let beat = 0.048 * f.power * air * cos(f.phase)
    let floor = q.ground * (1 - min(1, f.height))
    root.position = SCNVector3(q.x, floor + f.height + beat, q.z)
    root.simdScale = SIMD3(repeating: Float(q.scale))
    root.eulerAngles = SCNVector3(-f.pitch * air, q.yaw, f.bank)
    shadow.position = SCNVector3(q.x, q.ground + 0.009, q.z)
    shadow.simdScale = SIMD3(repeating: Float(0.88 + 0.14 * f.height))
    shadow.opacity = CGFloat((1 - 0.32 * f.height) * min(1, max(0, (abs(q.x) - 0.98) * 4)))
    chest.position.y = 0.365 + Float((1 - air) * q.lift * 0.018 - f.crouch)
    head.eulerAngles = SCNVector3(
      -0.11 + 0.05 * sin(f.clock * 3.4) + f.pitch * 0.51, 0.15 * sin(f.clock * 2.2) - f.bank * 0.55,
      0)
    tail.eulerAngles = SCNVector3(
      0.08 * sin(f.phase - 1.3) * air, 0.18 * sin(4 * f.clock) + f.bank * 0.64, 0)
    if let fire {
      let draw = Float(f.inhale)
      chest.simdScale = SIMD3(1 + draw * 0.08, 1 + draw * 0.046, 1 + draw * 0.034)
      head.eulerAngles.x -= Float(f.breath * 0.18 - f.inhale * 0.12)
      head.eulerAngles.y *= 1 - Float(f.breath)
      fire.draw(f)
    }
    mounted?.draw(f)
    for wing in wings { wing.beat(f) }
    let blink = max(0, 1 - abs(f.clock.truncatingRemainder(dividingBy: 3.71) - 2.1) / 0.09)
    for eye in eyes { eye.scale.y = Float(1 - 0.93 * blink) }
    for (i, leg) in legs.enumerated() {
      let foot = q.feet[i]
      let angle =
        max(-0.59, min(0.59, -foot.z * 4.7)) * (1 - air) + air * (i % 2 == 0 ? 1.13 : 0.92)
      leg.node.eulerAngles.x = Float(angle)
      let z = (foot.z + 0.168 * sin(angle) + 0.129 * (1 - cos(angle))) * (1 - air)
      let y = (foot.lift - 0.168 * (1 - cos(angle)) + 0.129 * sin(angle)) * (1 - air) + 0.045 * air
      leg.node.simdPosition = leg.rest + SIMD3(Float(foot.x * (1 - air)), Float(y), Float(z))
    }
  }
}
