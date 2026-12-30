import Foundation

/// One distance coordinate for the track, wheels, cars and couplers. X points
/// east and Z south. Opposite halves are related by a half turn.
enum IslandCircuit {
  static let halfWidth = 10.19
  static let halfDepth = AtlasLayout.railHalfDepth
  static let centerZ = 0.11
  static let radius = 1.84
  static let scale = 1.38
  static let railOffset = 0.197 * scale
  static let offsets = [0.0, 1.44, 2.64]
  private static let a = halfWidth - radius
  private static let b = halfDepth - radius
  private static let arc = Double.pi * radius / 2
  static let length = 4 * (a + b + arc)
  static let speed = length / 25.0

  struct Pose {
    let x, z, heading: Double
    func point(_ along: Double, _ side: Double = 0) -> SIMD2<Double> {
      let c = cos(heading)
      let s = sin(heading)
      return [x + along * c - side * s, z + along * s + side * c]
    }
  }

  static func at(_ distance: Double) -> Pose {
    var s = distance.truncatingRemainder(dividingBy: length)
    if s < 0 { s += length }
    let back = s >= length / 2
    if back { s -= length / 2 }
    let x: Double
    let z: Double
    let angle: Double
    if s < 2 * a {
      x = s - a
      z = -halfDepth
      angle = 0
    } else if s < 2 * a + arc {
      angle = (s - 2 * a) / radius
      x = a + radius * sin(angle)
      z = -b - radius * cos(angle)
    } else if s < 2 * a + arc + 2 * b {
      x = halfWidth
      z = s - 2 * a - arc - b
      angle = .pi / 2
    } else {
      angle = .pi / 2 + (s - 2 * a - arc - 2 * b) / radius
      x = a + radius * sin(angle)
      z = b - radius * cos(angle)
    }
    return Pose(x: back ? -x : x, z: centerZ + (back ? -z : z), heading: angle + (back ? .pi : 0))
  }

  // Span the axle contact points instead of swivelling a whole train about its nose.
  static func car(_ index: Int, distance: Double) -> Pose {
    let s = distance - offsets[index]
    let front = (index == 0 ? 0.265 : 0.189) * scale
    let rear = (index == 0 ? 0.303 : 0.189) * scale
    let p = at(s - rear)
    let q = at(s + front)
    let angle = atan2(q.z - p.z, q.x - p.x)
    let delta = (rear - front) / 2
    return Pose(
      x: (p.x + q.x) / 2 + delta * cos(angle), z: (p.z + q.z) / 2 + delta * sin(angle),
      heading: angle)
  }
}
