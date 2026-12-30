import SceneKit
import UIKit

extension FoundryView {
  // Interactive scene. All controls are independent of the story/challenge playback clock.
  func operate(_ d: WorkshopDrive, orbit: Double, zoom: Double, reduced: Bool) {
    guard previous.count == 4, !bounds.isEmpty else { return }
    SCNTransaction.begin()
    SCNTransaction.disableActions = true
    defer {
      SCNTransaction.commit()
      setNeedsDisplay()
    }
    func slot(_ i: Int) -> SCNNode? { fitted[i] }
    func alternate(_ i: Int) -> Bool { previous[i] == 1 }
    func z(_ i: Int, _ v: Double) { slot(i)?.eulerAngles.z = Float(v) }
    func x(_ i: Int, _ v: Double) { slot(i)?.eulerAngles.x = Float(v) }
    func y(_ i: Int, _ v: Double) { slot(i)?.eulerAngles.y = Float(v) }
    let u = d.tool
    let t = d.clock
    let r = d.rotor
    let a = d.turn
    let pos = d.ride ? 0 : d.x
    let move = d.velocity / 140
    let bob = reduced ? 0 : sin(t * 2.7)
    var height = 0.0
    var tilt = 0.0
    var yaw = 0.0
    var pitch = 0.21
    var span = 344.0
    cameraX = pos * 0.67
    cameraY = 101
    if id < 5 || (20...24).contains(id) {
      for i in 0...1 {
        z(i, -(pos - d.road.lowerBound) / (id < 5 ? 33 : id == 20 && i == 1 ? 44 : 30))
      }
      if id < 5 { slot(2)?.opacity = d.cabMoving ? CGFloat(0.89 + 0.11 * cos(t * 7)) : 1 }
    }
    if id >= 20 { yaw = -0.27 }
    switch id {
    case 0:
      // Approach, curl, then lift. Hold the bucket high all the way over the bin.
      let pose = WorkshopAction(0, alternate(3) ? 8 : 0, d.armPose)
      let arm = pose.excavator
      one("Boom")?.eulerAngles.z = Float(arm.boom)
      one("Stick")?.eulerAngles.z = Float(arm.stick)
      z(3, arm.curl)
      for finger in joints["Finger"] ?? [] {
        finger.eulerAngles.z = (finger.position.x > 0 ? 1 : -1) * Float(pose.jaw)
      }
      cameraX = -31
      span = 386
    case 1:
      for cable in joints["Cable"] ?? [] { cable.scale.y = Float(1 - 77 * u / 96) }
      for cargo in joints["Cargo"] ?? [] { cargo.position.y = Float(-92 + 77 * u) }
      cameraX = -15
      span = 375
    case 2: z(3, 1.02 * u)
    case 3:
      z(3, 0.43 * (1 - u))
      cameraX += 44
    case 4: x(3, (alternate(3) ? -1 : 1) * a * 3.7)
    case 5:
      height = d.airplaneLift
      tilt = d.airplanePitch
      x(0, r * (alternate(0) ? 13 : 17))
      for name in ["RunwayWheel", "TailWheel"] {
        for wheel in joints[name] ?? [] {
          wheel.eulerAngles.z = Float(-d.wheels / (name == "TailWheel" ? 11 : 17))
        }
      }
      yaw = -0.29
    case 6:
      y(0, r * 13)
      z(1, -r * 19)
      height = (alternate(2) ? 3 : -3.5) + u * (154 + 3 * bob)
      tilt = -0.09 * u * move
      yaw = -0.25
    case 7:
      height = 10 + 790 * u
      yaw = a * 0.42
      span = 396
      cameraX = pos * 0.25
    case 8:
      height = -57 * u
      slot(0)?.position.y = Float(151 - 16 * u)
      x(1, -pos / 7)
      z(2, 0.2 * sin(pos / 25))
      cameraY = 55
      tilt = -0.05 * move
    case 9:
      z(0, -pos / 40)
      z(2, bob * 0.09)
      height = 2 * bob
      tilt = 0.025 * bob
    case 10:
      one("Head")?.eulerAngles.y = Float(0.34 * sin(a * 3))
      for i in 0...1 {
        let sign = i == 0 ? -1.0 : 1.0
        z(i, sign * (-0.76 + u * (0.33 + 0.14 * sin(6 * a + sign))))
      }
      for leg in joints["Boot"] ?? [] {
        let side = leg.position.x < 0 ? 1.0 : -1.0
        leg.eulerAngles.z = Float(0.14 * sin(pos / 15) * side * abs(move))
        leg.position.y = Float(46 + 8 * max(0, side * cos(pos / 15)) * abs(move))
      }
      z(3, alternate(3) ? a * 5 : 0.3 * sin(a * 4))
    case 11, 13:
      for i in 0...1 {
        let side = i == 0 ? -1.0 : 1.0
        z(i, alternate(i) ? -pos / 31 : side * 0.25 * sin(pos / 15))
        let bounce = max(0, side * cos(pos / 15)) * abs(move)
        slot(i)?.position.y = Float(52 + (alternate(i) ? 0 : bounce * 11))
      }
      z(2, alternate(2) ? a * 6 : sin(7 * a) * 0.31)
      z(3, id == 11 ? sin(5 * r) * 0.23 : 0)
      one("Head")?.eulerAngles.z = Float(id == 11 ? u * 0.16 : -0.62 * u)
      height = id == 11 ? d.jump : 0
    case 12:
      let flap = (0.86 + 0.51 * sin(12 * a)) * u
      x(0, flap)
      x(1, -flap)
      z(2, 0.27 * sin(a * 3))
      for foot in joints["Bug foot"] ?? [] { foot.eulerAngles.z = Float(0.6 * u) }
      height = u * (132 + 4 * bob)
      yaw = 0.35
    case 14:
      z(0, -0.47 * u)
      z(1, -0.54 * u)
      for i in 2...3 { z(i, alternate(i) ? -pos / 30 : 0.08 * sin(pos / 10) * (i == 2 ? 1 : -1)) }
      for jaw in joints["Pincer"] ?? [] {
        jaw.eulerAngles.z = Float(0.31 * (1 - 2 * u)) * (jaw.position.x < 0 ? 1 : -1)
      }
    case 15:
      height = -4
      z(0, -d.x)
      z(1, d.x * 2)
      z(2, -d.x * 2)
      z(3, 0.12 * sin(3 * d.x))
    case 16:
      one("Rim")?.eulerAngles.z = Float(-d.x)
      for i in 0...3 { z(i, d.x + sin(3 * d.x) * 0.044) }
      yaw = 0.21
    case 17, 18:
      let radius = id == 17 ? 86.0 : 92.0
      for i in 0...2 {
        let phi = Double(i - 1) * 2 * Double.pi / 3 + d.x
        slot(i)?.position.x = Float(radius * sin(phi))
        slot(i)?.position.z = Float(radius * cos(phi))
        y(i, id == 17 ? d.x : d.x - a * (alternate(i) ? 3.5 : 2.6))
        if id == 17 {
          let pony = slot(i)?.childNodes.first { $0.name?.hasPrefix("Pony") == true }
          pony?.position.y = Float(9 * u * sin(4 * a + Double(i) * 2))
        }
      }
      z(3, id == 18 ? -4 * a : 0.11 * sin(a * 5))
      pitch = id == 18 ? 0.38 : 0.26
    case 19:
      y(0, d.x)
      z(3, 0.1 * bob)
      for i in 1...2 { slot(i)?.position.y = Float(36 + 4 * sin(3 * t + Double(i))) }
    case 20:
      slot(1)?.position.y = Float(44 + (reduced ? 0 : u * 0.7 * abs(sin(22 * t))))
    case 21:
      slot(2)?.position.y = Float(9 + 104 * u)
      slot(3)?.position.y = Float(16 + 104 * u)
      cameraY = 113
    case 22:
      for brush in joints["Broom"] ?? [] {
        brush.eulerAngles.y = Float(9 * a) * (brush.position.z > 0 ? 1 : -1)
      }
    case 23:
      for ram in joints["Ram"] ?? [] { ram.scale.y = Float(1 + 9 * u) }
      slot(3)?.position.y = Float(165 + 90 * u)
      cameraY = 108 + 45 * u
      span = 367 + 106 * u
    case 24:
      for shaft in joints["Slide"] ?? [] {
        shaft.scale.x = Float(1 + 4.8 * u)
        shaft.position.x = Float(-24 * 4.8 * u)
      }
      slot(3)?.position.x = Float(121 + 48 * u)
      x(3, a * 4.6)
      yaw = -0.68
      cameraX += 21
      span = 369
    case 25:
      one("Fire")?.scale.y = Float(0.14 + u * (0.69 + 0.1 * sin(16 * t)))
      y(3, 0.18 * sin(6 * r))
      height = 168 * u
      tilt = u * 0.034 * bob
      cameraY = 114
      span = 369
    case 26:
      x(0, -r * 12)
      height = 14 + u * (128 + 5 * bob)
      tilt = u * move * 0.072
      yaw = 0.35
    case 27:
      for i in 0..<4 { y(i, (i == 0 || i == 3 ? 1 : -1) * r * 17) }
      height = (148 + 4 * bob) * u
      tilt = -0.09 * u * move
      pitch = 0.43
      span = 404
    case 28:
      y(1, 0.47 * u)
      y(2, -0.29 * u)
      y(3, 0.12 * sin(5 * r))
      height = bob * 3
      tilt = bob * 0.023
      cameraY = 108
    case 29:
      x(0, -a * 10)
      height = 13 * u
      tilt = 0.022 * bob * u
      yaw = 0.64
    default: break
    }
    if !contacts.isEmpty {
      var low = Float.infinity
      for (node, shape) in contacts where !node.isHidden { low = min(low, shape.bottom(node)) }
      if low.isFinite { height += 0.32 - Double(low) }
    }
    model.position = SCNVector3(pos, height, 0)
    model.eulerAngles = SCNVector3(0, yaw, tilt)
    liveEffects(d)
    if [5, 6, 7, 11, 12, 25, 26, 27].contains(id) { cameraY += height * (id == 7 ? 1 : 0.88) }
    let framing = max(span, (id < 2 ? 635 : 500) * Double(bounds.height / bounds.width))
    lens.camera?.orthographicScale = framing / (2 * zoom)
    lens.position = SCNVector3(
      cameraX + 1300 * cos(pitch) * sin(orbit), cameraY + 1300 * sin(pitch),
      1300 * cos(pitch) * cos(orbit))
    lens.simdOrientation =
      simd_quatf(angle: Float(orbit), axis: [0, 1, 0])
      * simd_quatf(angle: Float(-pitch), axis: [1, 0, 0])
  }

  private func liveEffects(_ d: WorkshopDrive) {
    let u = d.tool
    let t = d.clock
    let pos = d.x
    let speed = min(1, abs(d.velocity) / 110)
    if id == 0 {
      let picked = Float(d.scoop)
      extras[0].simdScale = SIMD3(40 - 24 * picked, 36 - 24 * picked, 36 - 18 * picked)
    }
    if id == 8 {
      for (i, fish) in extras.enumerated() {
        let n = Double(i)
        fish.position = SCNVector3(193 * cos(0.45 * t + n), 17 + 24 * sin(t + n), -130 - 12 * n)
        fishTails[i]?.eulerAngles.y = Float(
          0.5 * sin(5 * t + n))
      }
    }
    if id == 10 {
      for (i, tile) in extras.enumerated() {
        tile.geometry?.firstMaterial?.emission.contents = UIColor(
          toy: abs(pos - Double(i) * 88 + 178) < 48 ? "88db59" : "000000")
      }
    }
    if id == 11 { extras[0].position = SCNVector3(133, 17 + 0.8 * d.jump, 12) }
    if id == 13 { extras[0].isHidden = d.delivered }
    if id == 14 {
      let tip = model.convertPosition(SCNVector3(141, 130, 0), to: world)
      extras[0].position = d.collected ? tip : SCNVector3((d.dropX ?? 99) + 141, 11, 4)
    }
    if id == 19 {
      extras[0].position = SCNVector3(-158 + 115 * sin(t * 0.5), 39 + 4 * sin(t * 2.4), 103)
      let beam = extras[1]
      beam.position = SCNVector3(148 * sin(pos), 147, 148 * cos(pos))
      beam.eulerAngles = SCNVector3(-1.476, pos, 0)
      beam.opacity = CGFloat(u)
    }
    switch id {
    case 0, 2, 3, 4, 7, 9, 15, 20, 22, 24, 28, 29: break
    default:
      if bits.first?.isHidden == false { for particle in bits { particle.isHidden = true } }
      return
    }
    let bucket = id == 0 ? fitted[3] : nil
    let releasedArm =
      id == 0 && d.delivered
      ? WorkshopAction(0, previous[3] == 1 ? 8 : 0, d.scoopPose).excavator : nil
    for (i, b) in bits.enumerated() {
      let j = Double(i)
      let dx = sin(j * 9.31)
      let dz = cos(j * 17.62)
      let f = (t * 0.93 + j * 0.618).truncatingRemainder(dividingBy: 1)
      var scale = 0.0
      var p = SCNVector3Zero
      switch id {
      case 0:
        scale = 3 + Double(i % 3)
        let ox = dx * 7
        let oy = -42 + dz * 5
        let oz = dz * 10
        let start = SIMD3<Float>(
          Float(53 + dx * 23), Float(16 + dz * 7 + Double(i % 12)), Float(9 + 16 * dz))
        if let arm = releasedArm {
          let from = SIMD3<Float>(
            Float(d.scoopX + arm.x + ox * cos(arm.tilt) - oy * sin(arm.tilt)),
            Float(arm.y + ox * sin(arm.tilt) + oy * cos(arm.tilt)), Float(oz))
          let end = SIMD3<Float>(
            Float(177 + dx * 32), Float(14 + dz * 5 + Double(i % 20)), Float(-9 + dz * 23))
          let q = Float(max(0, min(1, d.release * 1.28 - Double(i % 7) * 0.045)))
          p = SCNVector3(from + (end - from) * SIMD3(q, q * q, q))
        } else if d.collected, let bucket {
          let carried = bucket.simdConvertPosition(
            SIMD3(Float(ox), Float(oy), Float(oz)), to: world)
          let q = Float(d.scoop)
          p = SCNVector3(start + (carried - start) * (q * q * (3 - 2 * q)))
        } else {
          p = SCNVector3(start)
        }
      case 2:
        let slide = d.cargoSlide
        let angle = d.dropX == nil ? 1.02 * u : d.dumpAngle
        let X = (65 + dx * 45) * (1 - slide) - 17 * slide
        let Y = 32 + dz * 7
        let from = (d.dropX ?? pos) - 109
        let f = max(0, min(1, d.fall * 1.27 - Double(i % 9) * 0.03))
        let departX = X * cos(angle) - Y * sin(angle)
        let departY = 94 + X * sin(angle) + Y * cos(angle)
        p = SCNVector3(
          from + departX * (1 - f) - (72 + dx * 29) * f,
          departY * (1 - f * f) + (7 + Double(i % 15)) * f * f, dz * (29 + 8 * f))
        scale = 5
      case 3:
        let tip = previous[3] == 1 ? 224.0 : 192.0
        let q = max(87 + dx * 23, d.pushed + tip + 14 + dx * 8)
        p = SCNVector3(q, 10 + abs(dz) * 12, dz * 42)
        scale = 5
      case 4:
        p = SCNVector3(pos - 150 - 59 * f + dx * 5, 72 - 67 * f * f, dz * 24)
        scale = u * 5
      case 7:
        p = SCNVector3(pos + dx * 17, Double(model.position.y) - f * 79, dz * 14)
        scale = u * 14 * (1 - f)
      case 9:
        p = SCNVector3(pos - 22 - 48 * f, 178 + f * 76, dz * 12)
        scale = 13 * u * (1 - f)
      case 15:
        p = SCNVector3(-332 + 664 * f, 103 + dx * 74, dz * 108)
        scale = 4 * u
      case 20, 24:
        p = SCNVector3(pos + (id == 20 ? 92 : 153 + 48 * u) + dx * 29, 5 + 23 * f, dz * 42)
        scale = u * 4 * (1 - f)
      case 22:
        p = SCNVector3(WorkshopDrive.leaf(i), 3, (i % 2 == 0 ? 1.0 : -1.0) * (42 + 14 * dz))
        scale = d.swept.contains(i) ? 0 : 4
      case 28, 29:
        p = SCNVector3(
          pos - 144 - 87 * f, (id == 28 ? 26.0 : 14.0) + 9 * sin(f * Double.pi), dz * 52)
        scale = 5 * speed * (1 - f)
      default: break
      }
      if b.isHidden != (scale < 0.01) { b.isHidden = scale < 0.01 }
      if !b.isHidden {
        b.position = p
        b.simdScale = SIMD3(repeating: Float(scale))
      }
    }
  }
}
