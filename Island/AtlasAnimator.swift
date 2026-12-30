import SceneKit
import simd
import UIKit

/// A single display link for the whole map. Bind the articulated parts once,
/// then update only their transforms, without invalidating the SwiftUI overlay.
@MainActor final class AtlasAnimator: NSObject {
  private(set) var meadow = MeadowWalk()
  private let railway = AtlasRailway()
  private var poses = [(Double) -> Void]()
  private var gardens = [(Double) -> Void]()
  private var elapsed = 0.0
  private var trainTime = 0.0
  private(set) var parked = false
  private var active = false
  func trainPositions() -> [SIMD2<Double>] {
    IslandCircuit.offsets.indices.map { i in
      let car = IslandCircuit.car(i, distance: 3.9 + trainTime * IslandCircuit.speed)
      return SIMD2(car.x, car.z)
    }
  }
  func toggleTrain() {
    parked.toggle()
    railway.setRunning(active && !parked)
    view?.setNeedsDisplay()
    IslandAudio.shared.play(parked ? "click" : "rail")
  }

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
    active = running
    railway.setRunning(running && !parked)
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
    let delta = min(0.08, max(0, link.timestamp - previous))
    elapsed += delta
    meadow.advance(by: delta)
    if !parked { trainTime += delta }
    draw()
    view.setNeedsDisplay()
  }

  private func draw() {
    SCNTransaction.begin()
    SCNTransaction.disableActions = true
    if !parked { railway.draw(at: trainTime) }
    for pose in poses { pose(elapsed) }
    for pose in gardens { pose(elapsed) }
    SCNTransaction.commit()
  }

  // The garden subtree is replaced on edit and undo. Release the old joints
  // together, leaving the train and all permanent characters on the same clock.
  func replaceGardens(selection: MeadowSelection, _ build: () -> Void) {
    gardens.removeAll(keepingCapacity: true)
    // Recreate the simulation only when membership changes. This also clears
    // old bridge reservations, landing sites and any chase in progress.
    if meadow.selection != selection { meadow = MeadowWalk(selection: selection) }
    build()
    for pose in gardens { pose(elapsed) }
  }

  func flyingDragon(_ node: SCNNode, shadow: SCNNode, pose: KeyPath<MeadowWalk, MeadowWalk.Flight>)
  {
    let rig = SkyfinRig(node, shadow: shadow)
    gardens.append { [meadow] _ in rig.draw(meadow[keyPath: pose]) }
  }

  func guide(_ keeper: SCNNode, shadow: SCNNode) {
    let head = joints(keeper, "Look")[0]
    let butterfly = joints(keeper, "Butterfly")[0]
    let eyes = ["EyeL", "EyeR"].map { joints(keeper, $0)[0] }
    let arms = ["SleeveL", "SleeveR"].map { joints(keeper, $0)[0] }
    let lashes = ["LashL", "LashR"].map { joints(keeper, $0)[0] }
    let eyeRest = eyes.map(\.simdPosition)
    let knees = ["KneeL", "KneeR"].map { joints(keeper, $0)[0] }
    let legs = ["LegL", "LegR"].map { joints(keeper, $0)[0] }
    let boots = ["BootL", "BootR"].map { joints(keeper, $0)[0] }
    let wings = ["WingL", "WingR"].map { joints(keeper, $0)[0] }
    // The mesh ships with the child, but flies in meadow coordinates.
    butterfly.removeFromParentNode()
    if meadow.selection[.butterfly] { keeper.parent?.addChildNode(butterfly) }
    butterfly.simdScale = SIMD3(repeating: AtlasLayout.keeperScale * 0.68)
    let rest = boots.map(\.simdPosition)
    let scale = Double(AtlasLayout.keeperScale)
    var gaze = 0.0
    var hand = 0.0
    var last = 0.0
    gardens.append { [meadow] time in
      let q = meadow.keeper
      let interest = meadow.curiosity
      let lift = max(q.feet[0].lift, q.feet[1].lift)
      let bounce = lift * 0.43 - 0.021 * q.speed + 0.004 * sin(time * 3.2)
      keeper.position = SCNVector3(q.x, q.ground + bounce, q.z)
      keeper.eulerAngles.y = Float(q.yaw)
      shadow.position = SCNVector3(q.x, q.ground + 0.009, q.z)
      shadow.eulerAngles = SCNVector3(-Double.pi / 2, q.yaw, 0)

      // Solve a two-link leg in the forward plane, down to the boot cuff.
      // The foot keeps its world heading on the stance side through turns.
      for i in 0...1 {
        let foot = q.feet[i]
        let offset = SIMD3<Float>(Float(foot.x), Float(foot.lift - bounce), Float(foot.z))
        let boot = boots[i]
        let roll = Float(foot.lift) * 2.9
        boot.eulerAngles = SCNVector3(roll, Float(foot.yaw - q.yaw), 0)
        let sole: SIMD3<Float> = [0, -1.05, 0]
        boot.simdPosition = rest[i] + offset / Float(scale) + sole - boot.simdOrientation.act(sole)
        let ankle = boot.simdConvertPosition([0, -0.72, -0.11], to: keeper)
        let hip = legs[i].simdPosition
        let axis = ankle - hip
        let forward = simd_normalize(simd_cross(axis, SIMD3<Float>(1, 0, 0)))
        let bend = sqrt(max(0, 0.445 * 0.445 - simd_length_squared(axis) * 0.25))
        let knee = hip + axis * 0.5 + forward * bend
        knees[i].simdPosition = knee
        legs[i].simdOrientation = simd_quatf(from: [0, -1, 0], to: simd_normalize(knee - hip))
        knees[i].simdOrientation = simd_quatf(from: [0, -1, 0], to: simd_normalize(ankle - knee))
      }
      let swing = min(0.48, max(-0.48, (q.feet[0].z - q.feet[1].z) * 1.88))
      // Keep swinging naturally. Only a child already at rest lifts a hand
      // when the butterfly happens to pass in front, on the appropriate side.
      let response = interest * max(0, 1 - q.speed * 5)
      let aim = response * max(-1, min(1, 2.5 * meadow.glance))
      hand += (aim - hand) * (1 - exp(-5 * max(0, time - last)))
      let left = max(0, -hand)
      let right = max(0, hand)
      arms[0].eulerAngles = SCNVector3(swing - 0.73 * left, 0, -0.08 - 0.24 * left)
      arms[1].eulerAngles = SCNVector3(-swing - 0.73 * right, 0, 0.08 + 0.24 * right)

      if meadow.selection[.butterfly] {
        let visitor = meadow.butterfly
        butterfly.position = SCNVector3(visitor.x, visitor.height, visitor.z)
        butterfly.eulerAngles.y = Float(visitor.yaw)
        wings[0].eulerAngles.z = -Float(visitor.flap)
        wings[1].eulerAngles.z = Float(visitor.flap)
      }

      var turn = 0.52 * q.look
      var nearest = 2.2
      func notice(_ animal: MeadowWalk.Pose) {
        let dx = animal.x - q.x, dz = animal.z - q.z
        let distance = hypot(dx, dz)
        let angle = atan2(dx, dz) - q.yaw
        guard cos(angle) > 0, distance < nearest else { return }
        nearest = distance
        turn = sin(angle) * 0.53
      }
      for index in meadow.activePets { notice(meadow.pets[index]) }
      if meadow.selection[.dinosaur] { notice(meadow.dinosaur) }
      if meadow.selection[.skyfin], !meadow.dragon.airborne { notice(meadow.dragon.body) }
      if meadow.selection[.moonwing], !meadow.moonwing.airborne { notice(meadow.moonwing.body) }
      if meadow.selection[.starflare], !meadow.starflare.airborne { notice(meadow.starflare.body) }
      turn += (0.57 * meadow.glance - turn) * interest
      gaze += (turn - gaze) * (1 - exp(-6 * max(0, time - last)))
      last = time
      for i in 0...1 {
        // Retract the iris under the curved lash as the upper lid comes down.
        let open = Float(q.blink)
        let close = 1 - open
        eyes[i].simdScale = [1, max(0.025, open), 1]
        eyes[i].simdPosition = eyeRest[i] - SIMD3(0, 0.036 * close, 0.069 * close * close)
        eyes[i].isHidden = open < 0.18
        lashes[i].isHidden = open > 0.36
      }
      let tilt = -0.23 - 0.15 * cos(q.yaw) - 0.022 * sin(time * 2.4)
      head.eulerAngles = SCNVector3(tilt + 0.14 * interest, gaze, 0.07 * swing - 0.05 * gaze)
    }
  }

  func chase(_ animal: SCNNode, shadow: SCNNode) {
    let head = joints(animal, "Nod")[0]
    let tail = joints(animal, "Tail root")[0]
    let torso = joints(animal, "Torso")[0]
    let eyes = joints(animal, "Eyes")
    let feet = ["HindL", "FrontR", "HindR", "FrontL"].map { key in
      let node = joints(animal, key)[0]
      return (node, node.simdPosition)
    }
    let base = torso.position.y
    gardens.append { [meadow] time in
      let d = meadow.dinosaur
      let step = sin(d.stride) * d.speed
      animal.position = SCNVector3(d.x, d.ground, d.z)
      animal.eulerAngles.y = Float(d.yaw + .pi / 2)
      shadow.position = SCNVector3(d.x, d.ground + 0.008, d.z)
      shadow.eulerAngles = SCNVector3(-Double.pi / 2, d.yaw, 0)
      torso.position.y = base + Float(0.049 * abs(step))
      head.eulerAngles = SCNVector3(
        -0.19 - 0.08 * step, d.look + 0.085 * sin(time * 3), -0.045 * step)
      tail.eulerAngles.y = Float(0.19 * sin(time * 4) + 0.08 * step - d.look * 0.5)
      let blink = Float(1 - 0.91 * AtlasMotion.Dino(time).blink)
      for eye in eyes { eye.scale.y = blink }
      for (j, pair) in feet.enumerated() {
        let (foot, rest) = pair
        let sign: Double = j < 2 ? 1 : -1
        foot.position.z = rest.z + Float(0.088 * sign * step)
        foot.position.y = rest.y + Float(0.059 * max(0, sign * cos(d.stride)) * d.speed)
      }
    }
  }

  func wander(_ animal: SCNNode, shadow: SCNNode, index: Int) {
    let head = joints(animal, "Sniff")[0]
    let torso = joints(animal, "Breathe")[0]
    let tail = joints(animal, "Wag")[0]
    let eyes = ["BlinkL", "BlinkR"].map { joints(animal, $0)[0] }
    let ears = ["EarL", "EarR"].map { joints(animal, $0)[0] }
    let feet = ["FrontL", "RearR", "FrontR", "RearL"].map {
      let leg = joints(animal, $0)[0]
      return (leg, leg.simdPosition)
    }
    let height = head.position.y
    gardens.append { [meadow] _ in
      let q = meadow.pets[index]
      animal.simdScale = SIMD3(repeating: Float(q.scale))
      shadow.simdScale = SIMD3(repeating: Float(q.scale))
      animal.position = SCNVector3(q.x, q.ground, q.z)
      animal.eulerAngles.y = Float(q.yaw)
      shadow.position = SCNVector3(q.x + 0.02, q.ground + 0.009, q.z)
      let bounce = Float(q.lift) * Float(0.012 + q.running * 0.018)
      torso.position.y = 0.245 + bounce
      head.position.y = height + bounce - Float(q.sniff) * 0.046
      head.eulerAngles = SCNVector3(
        -0.37 + 0.65 * q.sniff - 0.12 * q.running, q.look, 0.044 * q.step - 0.09 * q.look)
      tail.eulerAngles.y = Float(q.wag)
      // Rotate each leg about its hip, then compensate for the rotated
      // paw centre so the planted foot stays on its measured contact.
      for (j, pair) in feet.enumerated() {
        let (leg, rest) = pair
        let foot = q.feet[j]
        let angle = Float(max(-0.58, min(0.58, -foot.z * 5.4)))
        let vertical = 0.118 * (1 - cos(angle)) - 0.015 * sin(angle)
        let reach = -0.118 * sin(angle) + 0.015 * (cos(angle) - 1)
        leg.eulerAngles.x = angle
        leg.simdPosition =
          rest + SIMD3(Float(foot.x), Float(foot.lift) - vertical, Float(foot.z) - reach)
      }
      for j in 0...1 {
        eyes[j].scale.y = Float(q.blink)
        ears[j].eulerAngles.z = (j == 0 ? -1 : 1) * Float(0.11 * q.lift + 0.18 * q.sniff)
      }
    }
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
