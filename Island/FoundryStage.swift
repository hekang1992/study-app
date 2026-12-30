import SceneKit
import UIKit

extension FoundryView {
  @discardableResult func block(
    _ c: String, _ x: Double, _ y: Double, _ z: Double, _ w: Double, _ h: Double, _ d: Double,
    _ bevel: Double = 4
  ) -> SCNNode {
    let geo = SCNBox(
      width: w, height: h, length: d, chamferRadius: min(bevel, min(w, min(h, d)) * 0.45))
    geo.chamferSegmentCount = max(w,h,d) >= 32 ? 4 : 2
    geo.materials = [Models.coat(UIColor(toy: c))]
    let n = SCNNode(geometry: geo)
    n.position = SCNVector3(x, y, z)
    world.addChildNode(n)
    return n
  }
  @discardableResult func pebble(
    _ c: String, _ x: Double, _ y: Double, _ z: Double, _ w: Double, _ h: Double, _ d: Double
  ) -> SCNNode {
    SceneDecor.pebble(world, c, Float(x), Float(y), Float(z), Float(w), Float(h), Float(d))
  }
  // Static scenery shares materials and is batched once. Keep joints, cargo and particles live.
  func optimizeStage() {
    for n in bits { n.castsShadow = false }
    // Keep animated scenery and stage effects outside the static batch.
    let scenery = SCNNode()
    var colors = [UIColor: SCNMaterial]()
    for node in world.childNodes
    where node !== model && !bits.contains(node) && !extras.contains(node) {
      node.removeFromParentNode()
      scenery.addChildNode(node)
    }
    scenery.enumerateChildNodes { node, _ in
      guard let g = node.geometry, let mat = g.firstMaterial,
        let c = mat.diffuse.contents as? UIColor
      else { return }
      if let existing = colors[c] { g.firstMaterial = existing } else { colors[c] = mat }
    }
    let batch = scenery.flattenedClone()
    batch.castsShadow = false
    batch.enumerateChildNodes { n, _ in n.castsShadow = false }
    world.addChildNode(batch)
  }
  func designStage() {
    let wet = [8, 9, 19, 28, 29].contains(id)
    let dusk = id == 19 || id == 7
    let meadow = (10...18).contains(id) && id != 14
    let ground = wet ? "31b6d4" : meadow ? "a4d769" : "f4c785"
    let groundY: Double = id == 28 ? 24 : id == 29 ? 12 : id == 8 ? -123 : wet ? 38 : 0
    let road = id < 5 || (20...24).contains(id)
    let top = road || id == 5 ? -3.0 : groundY
    // Separate the subgrade, road surface, shoulders and paint in depth.
    block(id == 5 ? "88c773" : ground, 420, top - 18, 40, 2350, 36, 680)

    for i in 0..<12 {
      let x = Double(i) * 170 - 440
      pebble(
        dusk ? "47699a" : i % 2 == 0 ? "5ab995" : "71c7ac", x, -20, -366, 163, 82 + 46 * sin(x), 122
      )
      if !wet && id != 7 && (id == 5 || i < 6) {
        let pine = Models.railway(i % 3 == 0 ? "orchard" : "blueSpruce")
        pine.position = SCNVector3(x + 43, 0, id == 5 ? -276 : -202)
        pine.simdScale = SIMD3(repeating: Float(98 + 34 * sin(5 * x)))
        world.addChildNode(pine)
      }
    }
    for i in 0..<(id == 5 || id == 7 ? 25 : 8) {
      let x = Double(i % 8) * 229 - 435
      let y = Double(i / 8) * 204 + 169 + sin(Double(i) * 17) * 48
      if !dusk && id != 8 {
        for j in -1...1 { pebble("fff9e8", x + Double(j) * 30, y, -307, 35, j == 0 ? 28 : 14, 16) }
      } else {
        for j in 0..<4 {
          pebble("fffad2", x + Double(j) * 47, y + cos(Double(i + j)) * 75, -229, 2, 2, 2)
        }
      }
    }
    if road {
      block("a26741", 0, -7, 0, 1060, 10, 211)
      block("d69752", 0, -4, 0, 1050, 8, 190)
      for side in [-1.0, 1] { block("ffdc8b", 0, 0.45, side * 90, 1040, 0.8, 5, 0) }
      for i in 0..<28 {
        let x = Double(i) * 34 - 469
        for s in [-1.0, 1] {
          block("ce8b47", x, 0.18, 54 * s, 6, 0.32, 21, 0).eulerAngles.y = Float(s) * 0.30
        }
      }
      for i in -5...5 {
        let x = Double(i) * 85
        block("b07147", x, 31, -133, 8, 62, 7)
        block("fff1bf", x, 48, -132, 87, 16, 8)
        block("fc7830", x, 48, -126, 28, 16, 4).eulerAngles.z = 0.31
        block("fff8e4", x, 1, 82, 46, 2, 6)
      }
      for x in [-412.0, 385] {
        block("703922", x, 4, 118, 34, 8, 36)
        let cone = SCNCone(topRadius: 4, bottomRadius: 15, height: 43)
        cone.materials = [Models.coat(UIColor(toy: "ff631c"))]
        let n = SCNNode(geometry: cone)
        n.position = SCNVector3(x, 28, 118)
        world.addChildNode(n)
        block("fff4d4", x, 29, 118, 19, 6, 19)
      }
    }
    if id == 0 {
      // Open bin and a spoil bank that is progressively excavated.
      for i in [-1.0, 1] {
        block("ea6142", WorkshopAction.binX + 51 * i, 27, -9, 8, 54, 103)
        block("feae31", WorkshopAction.binX, 18, -9 + 47 * i, 108, 36, 8)
        block("fff0a0", WorkshopAction.binX, 36, -9 + 47 * i, 111, 6, 9)
      }
      extras.append(pebble("d99645", 53, 0, 10, 40, 36, 36))
    }
    if id == 1 { block("178c8d", 180, 2.5, 0, 80, 5, 87) }
    if id == 5 {
      block("3c536d", 437, -5, 0, 2080, 10, 222)
      block("536b83", 437, -3, 0, 2076, 8, 177)
      for s in [-1.0, 1] {
        block("fff8d4", 437, 1.45, s * 80, 2072, 0.6, 4, 0)
        for k in 0...5 {
          block("fff8d4", Double(k) * 10 + 161, 1.45, s * 47, 5, 0.64, 34, 0)
        }
      }
      for i in -5...16 {
        let x = Double(i) * 77
        block("fffbe1", x, 1.45, 0, 41, 0.64, 7, 0)
        for s in [-1.0, 1] {
          pebble("ffa20e", x, 4, s * 101, 4, 4, 4)
        }
      }
      for s in [-1.0, 1] {
        block("fff7dd", s * 162, 68, WorkshopAction.windZ, 9, 137, 9)
        for k in 0..<4 {
          block(
            k % 2 == 0 ? "f24d2c" : "fff2cc", s * 162 - 7 - 14 * Double(k), 126 - Double(k) * 1.5,
            WorkshopAction.windZ - 1, 15, 21 - Double(k) * 3, 17)
        }
      }
    }
    if id == 6 {
      for x in [-108.0, 108] {
        block("52748f", x, -1, 0, 202, 5, 159)
        for j in [-1.0, 1] { block("fffbe0", x + 24 * j, 2, 0, 11, 2, 85) }
        block("fffbe0", x, 2, 0, 56, 2, 12)
      }
    }
    if id == 7 {
      block("3e5975", 0, 5, 0, 238, 10, 144)
      for i in 0..<5 { block("889bb1", -145, 16 + Double(i) * 42, -69, 61, 7, 39) }
      for x in [-174.0, -117] { block("425779", x, 103, -77, 8, 208, 14) }
      pebble("ffc569", 132, 887, -188, 73, 73, 73)
      pebble("f8a659", 109, 910, -130, 19, 19, 19)
    }
    if id == 8 {
      for i in 0..<6 {
        let fish = Models.make("fish")
        fish.simdScale = SIMD3(repeating: 21 + Float(i % 3) * 4)
        extras.append(fish)
        world.addChildNode(fish)
      }
      for i in 0..<11 {
        let x = Double(i) * 75 - 370
        for k in -1...1 {
          let reef = pebble(
            i % 2 == 0 ? "4b968c" : "8952a9", x + Double(k) * 10, -94, -77, 9, 37 + 10 * cos(x), 7)
          reef.eulerAngles.z = Float(k) * 0.39
        }
      }
      let cone = SCNCone(topRadius: 3, bottomRadius: 42, height: 164)
      let glow = SCNNode(geometry: cone)
      let mat = Models.coat(.yellow)
      mat.lightingModel = .constant
      mat.transparency = 0.26
      mat.writesToDepthBuffer = false
      cone.materials = [mat]
      glow.position = SCNVector3(221, 90, 0)
      glow.eulerAngles.z = .pi / 2
      model.addChildNode(glow)
    }
    if wet {
      for i in 0..<34 {
        let x = Double(i * 137 % 890) - 450
        block("a9f3ed", x, groundY + 1, Double(i * 121 % 382) - 190, 27 + Double(i % 4) * 7, 2, 6)
      }
      if id == 9 {
        for x in [-260.0, 60, 251] {
          pebble("ff5738", x, 43, -109, 16, 21, 16)
          block("fffbe1", x, 48, -109, 26, 7, 27)
        }
        block("a95f39", 312, 39, -106, 220, 16, 109)
      }
      if id == 19 {
        let boat = Models.railway("shoreBoat")
        boat.simdScale = SIMD3(repeating: 157)
        world.addChildNode(boat)
        extras.append(boat)
        let cone = SCNCone(topRadius: 4, bottomRadius: 51, height: 292)
        let beam = SCNNode(geometry: cone)
        world.addChildNode(beam)
        extras.append(beam)
        let m = Models.coat(.yellow)
        m.lightingModel = .constant
        m.transparency = 0.21
        m.writesToDepthBuffer = false
        cone.materials = [m]
      }
    }
    if id == 8 || meadow || id == 14 {
      for i in 0..<17 {
        let x = Double(i) * 51 - 409
        let y = groundY
        let border = (16...18).contains(id) ? 172.0 : 104.0
        let z = i.isMultiple(of: 2) ? -border : border
        if id == 8 || id == 14 {
          pebble(i % 2 == 0 ? "ff8667" : "f6bd62", x, y, z, 20, 25, 14)
          if id == 8 { pebble("ef706a", x + 10, y + 28, z, 6, 39, 7).eulerAngles.z = 0.34 }
        } else {
          block("318958", x, 12, z, 3, 24, 4)
          for k in 0..<5 {
            let a = Double(k) * 1.257
            pebble(i % 2 == 0 ? "fff9e8" : "ff8686", x + 7 * cos(a), 24 + 7 * sin(a), z, 5, 5, 4)
          }
          pebble("ffb820", x, 24, z + 3, 5, 5, 4)
        }
      }
    }
    if id == 10 {
      for i in 0..<5 { extras.append(block("5c9899", Double(i) * 88 - 178, -0.68, 0, 77, 2, 107)) }
    }
    if id == 11 { extras.append(pebble("ef4933", 140, 16, 0, 17, 17, 17)) }
    if id == 13 {
      pebble("bb936f", -68, 0, 0, 21, 29, 31)
      extras.append(pebble("35884c", 184, 75, -32, 26, 11, 15))
    }
    if id == 14 { extras.append(pebble("fff2d9", 240, 10, 4, 21, 13, 14)) }
    for i in 0..<36 {
      let c: String
      switch id {
      case 0...3: c = ["f7b451", "bd6831", "e79344", "915934"][i % 4]
      case 4: c = "a6acaf"
      case 5, 6, 12: c = "eed2a5"
      case 7: c = i % 2 == 0 ? "ff6e18" : "ffe666"
      case 22: c = ["db5a22", "e69119", "65862a"][i % 3]
      case 8, 9, 19, 28, 29: c = "edfffd"
      default: c = ["fff1c6", "ff7282", "ffb221", "68cfca"][i % 4]
      }
      bits.append(pebble(c, 0, 0, 0, 1, 1, 1))
    }
  }
  func act(_ a: WorkshopAction) {
    let t = a.t
    if id == 8 {
      for (k, fish) in extras.enumerated() {
        let u = Double(k)
        fish.position = SCNVector3(
          269 + 77 * cos(u * 7) + u * 21 - 319 * t, 28 + u * 20 + sin(11 * t + u) * 18, -118 - 12 * u)
        fish.eulerAngles.y = Float.pi + Float(0.31 * cos(18 * t + u))
        fish.childNode(withName: "Tail pivot", recursively: true)?.eulerAngles.y = Float(
          0.6 * sin(28 * t + u))
      }
    }
    if id == 0 {
      let taken = Float(a.ramp(0.29, 0.46))
      extras[0].simdScale = SIMD3(40 - 27 * taken, 36 - 27 * taken, 36 - 16 * taken)
    }
    if id == 10 {
      for (i, tile) in extras.enumerated() {
        tile.geometry?.firstMaterial?.emission.contents = UIColor(
          toy: a.travel > Double(i) * 88 - 198 ? "88db59" : "000000")
      }
    }
    if id == 11 {
      let ball = extras[0]
      let mouth = model.convertPosition(SCNVector3(137, 102, 0), to: world)
      let q = Float(a.ramp(0.40, 0.558))
      let y = Float(18 + 46 * a.arc(0, 0.3) + 78 * a.arc(0.3, 0.60))
      ball.position = SCNVector3(
        181 + (mouth.x - 181) * q, y + (mouth.y - y) * q, -23 + (mouth.z + 23) * q)
    }
    if id == 13 { extras[0].simdScale = SIMD3(26, 11, 15) * Float(1 - a.ramp(0.79, 0.87)) }
    if id == 14 {
      let pos = model.convertPosition(SCNVector3(141, 130, 0), to: world)
      let k = Float(a.ramp(0.46, 0.59) - a.ramp(0.91, 1))
      extras[0].position = SCNVector3(
        238 + pos.x * k - 238 * k - Float(187 * a.ramp(0.91, 1)), 11 + (pos.y - 11) * k, pos.z * k)
    }
    if id == 19 {
      extras[0].position = SCNVector3(-305 + 359 * a.ramp(0.1, 1), 39 + 6 * sin(t * 17), 103)
      let beam = extras[1]
      let angle = a.cycle * 2
      beam.position = SCNVector3(148 * sin(angle), 147, 148 * cos(angle))
      beam.eulerAngles = SCNVector3(-1.476, angle, 0)
      beam.opacity = CGFloat(a.ramp(0.13, 0.29))
      beam.geometry?.firstMaterial?.diffuse.contents = a.alt(0) ? UIColor.cyan : UIColor.yellow
    }
    let bucket = one(a.alt(3) ? "S31" : "S30")
    let bucketTransform = bucket?.simdWorldTransform
    for (i, b) in bits.enumerated() {
      let j = Double(i)
      let u = (t * 2.86 + j * 0.618).truncatingRemainder(dividingBy: 1)
      let dx = sin(j * 9.31)
      let dy = cos(j * 17.62)
      let r = 5 + Double(i % 5)
      var v = SCNVector3Zero
      var size = r
      switch id {
      case 0:
        size = 3 + Double(i % 3)
        let source = SCNVector3(53 + dx * 23, 15 + 7 * dy + Double(i % 12), 9 + 16 * dy)
        let offset = SIMD3<Float>(a.grit(i, grab: a.alt(3)))
        guard let transform = bucketTransform else { continue }
        let pt =
          transform * SIMD4<Float>(offset, 1)
        let carried = SCNVector3(pt.x, pt.y, pt.z)
        let load = Float(a.ramp(0.29 + 0.034 * dx, 0.426 + 0.031 * dy))
        let release = 0.74 + Double(i % 9) * 0.009
        if t < release {
          v = SCNVector3(
            source.x + (carried.x - source.x) * load, source.y + (carried.y - source.y) * load,
            source.z + (carried.z - source.z) * load)
        } else {
          let f = Float(min(1, (t - release) / 0.123))
          let start = releasePoints[a.alt(3) ? 1 : 0][i]
          let end = SIMD3<Float>(
            Float(WorkshopAction.binX + dx * 32), Float(14 + dy * 6 + Double(i % 24)),
            Float(-9 + dy * 23))
          let q = start + (end - start) * SIMD3<Float>(f, f * f, f)
          v = SCNVector3(q.x, q.y, q.z)
        }
      case 1:
        v = SCNVector3(140 + dx * 55, 20 + u * 31, -36 + dy * 44)
        size = 3 * a.arc(0.85, 1) * (1 - u)
      case 2:
        let q = a.loadPoint(i)
        v = SCNVector3(q.x, q.y, q.z)
      case 3:
        let tip = a.alt(3) ? 224.0 : 192.0
        let q = max(90 + dx * 24, a.travel + tip + 14 + dx * 8)
        v = SCNVector3(q, 11 + abs(sin(q * 0.07 + dy)) * 12, dy * 42)
      case 4:
        let pour = 0.48 + j * 0.01
        let q = a.concrete(i)
        v = SCNVector3(q.x, q.y, q.z)
        let settle = Float(a.ramp(pour + 0.102, pour + 0.133))
        let radius = Float(5 * a.ramp(pour, pour + 0.012))
        b.simdScale = SIMD3(radius + 8 * settle, radius - settle, radius + 7 * settle)
        b.position = v
        continue
      case 5, 6, 12:
        let drift = a.travel - (id == 5 ? 208 : 138) - u * 91
        v = SCNVector3(drift, 6 + u * 28, dy * 48)
        size = 7 * (1 - u) * (id == 5 ? a.arc(0.08, 0.54) : a.arc(0.13, 0.49))
      case 7:
        let x = [-74.0, 0, 74][i % 3]
        size = 17 * (1 - u) * a.ramp(0.02, 0.19)
        if i % 3 != 1 { size *= 1 - a.ramp(0.54, 0.62) }
        v = model.convertPosition(SCNVector3(x + dx * u * 26, 20 - u * 148, dy * 14), to: world)
      case 8:
        v = SCNVector3(a.travel - 148 - 49 * u, a.lift + 91 + 117 * u, dy * 47)
        size *= 1 - u
      case 9:
        v = SCNVector3(a.travel - 57 - 136 * u, 38 + 19 * sin(u * .pi), 77 * dy)
        if i % 3 == 0 { v = SCNVector3(a.travel - 19 - 66 * u, 192 + u * 70, dy * 15) }
        size *= 1 - u
      case 22:
        let leaf = 67 + dx * 152
        let swept = max(0, min(1, (a.travel + 130 - leaf) / 26))
        v = SCNVector3(leaf - swept * 8, 3 + 9 * sin(swept * .pi), (i % 2 == 0 ? 1.0 : -1.0) * (42 + dy * 14) * (1 - swept))
        size = 4 * (1 - swept)
      case 25, 26, 27:
        v = SCNVector3(a.travel + 108 * dx, 4 + 14 * u, dy * 72)
        size = 3 * (1 - u) * max(0, 1 - a.lift / 64) * a.arc(0.05, 0.95)
      case 28, 29:
        let level = id == 28 ? 24.0 : 12.0
        v = SCNVector3(a.travel - 145 - 102 * u, level + 3 + 11 * sin(u * .pi), dy * (40 + 41 * u))
        size = 6 * (1 - u) * a.arc(0.16, 0.98)
      case 15:
        v = SCNVector3(-355 + 720 * u, 102 + dx * 82 + 34 * sin(t * 9), dy * 88)
        size = 3
      case 16...18:
        let angle = j * 2 * .pi / 36 + a.cycle
        v = SCNVector3(cos(angle) * 151, 14 + sin(t * 25 + j) * 4, sin(angle) * 149)
        size = 4.8
      case 19:
        v = SCNVector3(Double(extras[0].position.x) - 98 * u, 39 + 5 * dx, 106 + dy * 27)
        size = 4 * (1 - u)
      default:
        v = SCNVector3(a.travel - 76 + dx * 44, 4 + u * 14, dy * 44)
        size = 4 * (1 - u) * a.arc(0.21, 0.8)
      }
      b.position = v
      b.simdScale = SIMD3(repeating: Float(max(0.001, size)))
    }
  }
}
