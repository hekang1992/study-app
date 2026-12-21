import SceneKit
import UIKit

/// Attached to the atlas's existing world transform, including pinch and pan.
/// The display link advances only the train, never the SwiftUI map or scenery.
@MainActor final class AtlasRailway: NSObject {
  private typealias Track = IslandCircuit
  private let line = SCNNode()
  private var cars = [SCNNode]()
  private var wheels = [[SCNNode]]()
  private var rods = [SCNNode]()
  private var links = [SCNNode]()
  private var steam = [SCNNode]()
  private weak var view: ToyView?
  private var clock: CADisplayLink?
  private var previous: CFTimeInterval?
  private var distance = 3.9
  private static let railTop = 0.244

  func mount(_ scene: ToyView) {
    view = scene
    scene.preferredFramesPerSecond = 60
    scene.content.addChildNode(line)
    line.addChildNode(trackBed())
    for i in Track.offsets.indices {
      let body = Models.railway(i == 0 ? "harbourEngine" : "harbourCoach")
      var axles = [SCNNode]()
      body.enumerateChildNodes { child, _ in
        if child.name?.hasPrefix("Driving wheel") == true { axles.append(child) }
        if child.name?.hasPrefix("Piston bar") == true { self.rods.append(child) }
      }
      if i != 0 {
        let coupling = SCNBox(width: 1, height: 0.084, length: 0.106, chamferRadius: 0.017)
        coupling.materials = [Models.coat(UIColor(toy: "284250"))]
        let link = SCNNode(geometry: coupling)
        line.addChildNode(link)
        links.append(link)
        // Cargo sits in the open bed, below the top of the engine.
        for j in 0..<2 {
          let fruit = Models.make(i == 1 ? "tomato" : "corn")
          let (lo, hi) = fruit.boundingBox
          let k = 0.257 / max(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z, 0.001)
          fruit.simdScale = SIMD3(repeating: k)
          fruit.position = SCNVector3(
            (j == 0 ? -0.137 : 0.137) - k * (lo.x + hi.x) * 0.5,
            0.275 - k * lo.y, -k * (lo.z + hi.z) * 0.5)
          body.addChildNode(fruit)
        }
      }
      body.simdScale = SIMD3(repeating: Float(Track.scale))
      line.addChildNode(body)
      cars.append(body)
      wheels.append(axles)
    }
    for _ in 0..<4 {
      let puff = SceneDecor.pebble(line, "fffaf0", 0, 0, 0, 1, 1, 1)
      puff.geometry?.firstMaterial?.writesToDepthBuffer = false
      puff.castsShadow = false
      steam.append(puff)
    }
    draw()
  }

  func setRunning(_ running: Bool) {
    steam.forEach { $0.isHidden = !running }
    if !running {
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
    distance += min(0.08, max(0, link.timestamp - previous)) * Track.speed
    draw()
    view.setNeedsDisplay()
  }

  private func draw() {
    SCNTransaction.begin()
    SCNTransaction.disableActions = true
    var tail = SIMD2<Double>.zero
    for i in cars.indices {
      let pose = Track.car(i, distance: distance)
      let k = Track.scale
      cars[i].position = SCNVector3(pose.x, Self.railTop - (i == 0 ? 0.002 : 0.004) * k, pose.z)
      cars[i].eulerAngles.y = -Float(pose.heading)
      let spin = distance / (k * (i == 0 ? 0.130 : 0.087))
      for wheel in wheels[i] {
        wheel.eulerAngles.z = Float(-spin.truncatingRemainder(dividingBy: 2 * .pi))
      }
      if i == 0 {
        for rod in rods {
          rod.position.x = Float(-0.019 + 0.053 * sin(spin))
          rod.position.y = Float(0.132 + 0.053 * cos(spin))
        }
      } else {
        let nose = pose.point(0.29 * k)
        let midpoint = (nose + tail) / 2
        let delta = nose - tail
        let bar = links[i - 1]
        bar.position = SCNVector3(midpoint.x, Self.railTop + 0.166 * k, midpoint.y)
        bar.eulerAngles.y = -Float(atan2(delta.y, delta.x))
        bar.scale.x = Float(hypot(delta.x, delta.y))
      }
      tail = pose.point((i == 0 ? -0.43 : -0.29) * k)
    }
    for (i, puff) in steam.enumerated() {
      let t = (distance / 1.95 + Double(i) / Double(steam.count)).truncatingRemainder(dividingBy: 1)
      let origin = Track.car(0, distance: distance - t * 1.95).point(0.257 * Track.scale)
      puff.position = SCNVector3(origin.x, Self.railTop + 0.83 * Track.scale + t * 0.65, origin.y)
      puff.simdScale = SIMD3(repeating: Float(0.065 + 0.12 * t))
      puff.opacity = CGFloat(0.76 * (1 - t * t))
    }
    SCNTransaction.commit()
  }

  // Continuous extruded strips meet exactly at the seam. Batch the static timber
  // and rails by material so the number of ties doesn't add per-frame nodes.
  private func trackBed() -> SCNNode {
    let bed = SCNNode()
    func strip(_ middle: Double, _ width: Double, _ y: Double, _ h: Double, _ hex: String) {
      var vertices = [SCNVector3]()
      var indices = [Int32]()
      let segments = 400
      for i in 0..<segments {
        let location = Track.at(Track.length * Double(i) / Double(segments))
        for (side, rise) in [(-0.5, 0.0), (-0.5, h), (0.5, h), (0.5, 0.0)] {
          let p = location.point(0, middle + side * width)
          vertices.append(SCNVector3(p.x, y + rise, p.y))
        }
        let a = Int32(i * 4)
        let b = Int32((i + 1) % segments * 4)
        for j: Int32 in 0..<3 {
          indices += [a + j, a + j + 1, b + j, b + j, a + j + 1, b + j + 1]
        }
      }
      let geometry = SCNGeometry(
        sources: [SCNGeometrySource(vertices: vertices)],
        elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
      let material = SCNMaterial()
      material.lightingModel = .constant
      material.diffuse.contents = UIColor(toy: hex)
      material.isDoubleSided = true
      geometry.materials = [material]
      bed.addChildNode(SCNNode(geometry: geometry))
    }
    strip(0, 0.95, -0.09, 0.18, "bd7942")
    strip(0, 0.93, 0.09, 0.032, "f8d49a")
    let timber = ["a05b32", "bc7544"].map { Models.coat(UIColor(toy: $0)) }
    let count = Int((Track.length / 0.335).rounded())
    for i in 0..<count {
      let pose = Track.at(Double(i) * Track.length / Double(count))
      let tie = SCNBox(width: 0.147, height: 0.062, length: 0.81, chamferRadius: 0.014)
      tie.chamferSegmentCount = 1
      tie.materials = [timber[i % 2]]
      let node = SCNNode(geometry: tie)
      node.position = SCNVector3(pose.x, 0.153, pose.z)
      node.eulerAngles.y = -Float(pose.heading)
      bed.addChildNode(node)
    }
    for side in [-Track.railOffset, Track.railOffset] {
      strip(side, 0.092, 0.184, 0.05, "344a59")
      strip(side, 0.056, 0.234, Self.railTop - 0.234, "8ca1a4")
    }
    return bed.flattenedClone()
  }
}
