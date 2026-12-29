import Foundation

@main enum CircuitCheck {
  static func main() {
    typealias Track = IslandCircuit
    let length = Track.length
    var error = 0.0
    for i in 0...6000 {
      let distance = length * Double(i) / 6000
      let a = Track.at(distance)
      let b = Track.at(distance + 0.001)
      precondition(abs(hypot(b.x - a.x, b.z - a.z) - 0.001) < 0.000001)
      let c = Track.at(distance - length)
      precondition(hypot(c.x - a.x, c.z - a.z) < 1e-9)
      precondition(abs(sin(b.heading - a.heading)) < 0.001)
      for car in 0...2 {
        let pose = Track.car(car, distance: distance)
        let axles = car == 0 ? [-0.303, -0.025, 0.265] : [-0.189, 0.189]
        for x in axles {
          let p = pose.point(x * Track.scale)
          let dx = max(0, abs(p.x) - (Track.halfWidth - Track.radius))
          let dz = max(0, abs(p.y - Track.centerZ) - (Track.halfDepth - Track.radius))
          error = max(error, abs(hypot(dx, dz) - Track.radius))
        }
        if car > 0 {
          let lead = Track.car(car - 1, distance: distance)
          let front = pose.point(0.335 * Track.scale)
          let rear = lead.point(-(car == 1 ? 0.48 : 0.335) * Track.scale)
          precondition((0.16...0.38).contains(hypot(front.x - rear.x, front.y - rear.y)))
        }
      }
    }
    precondition(error < 0.045)
    print(
      "PASS 6001 samples on the island railway, constant speed, closed loop, wheel alignment and coach spacing"
    )
  }
}
