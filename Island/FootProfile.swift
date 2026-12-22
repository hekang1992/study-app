import SceneKit

/// Exact support in the plane of a swinging leg. Only the convex outline
/// can touch the floor, so discard interior vertices once at model load.
struct FootProfile {
  let outline: [SIMD2<Float>]

  init(_ joint: SCNNode) {
    var points = Set<SIMD2<Float>>()
    for child in joint.childNodes {
      guard let source = child.geometry?.sources(for: .vertex).first,
        source.usesFloatComponents, source.bytesPerComponent == 4
      else { continue }
      let m = child.simdTransform
      source.data.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
        for i in 0..<source.vectorCount {
          let start = source.dataOffset + i * source.dataStride
          let x = bytes.loadUnaligned(fromByteOffset: start, as: Float.self)
          let y = bytes.loadUnaligned(fromByteOffset: start + 4, as: Float.self)
          let z = bytes.loadUnaligned(fromByteOffset: start + 8, as: Float.self)
          let p = m * SIMD4(x, y, z, 1)
          points.insert([p.x, p.y])
        }
      }
    }
    let sorted = points.sorted { $0.x == $1.x ? $0.y < $1.y : $0.x < $1.x }
    func side(_ sequence: [SIMD2<Float>]) -> [SIMD2<Float>] {
      var hull: [SIMD2<Float>] = []
      for pt in sequence {
        while hull.count > 1 {
          let first = hull[hull.count - 2]
          let a = hull[hull.count - 1] - first
          let b = pt - first
          if a.x * b.y > a.y * b.x { break }
          hull.removeLast()
        }
        hull.append(pt)
      }
      return Array(hull.dropLast())
    }
    outline = side(sorted) + side(sorted.reversed())
  }

  func bottom(_ joint: SCNNode) -> Float {
    let angle = joint.eulerAngles.z
    let up = SIMD2<Float>(sin(angle), cos(angle))
    return joint.position.y + outline.reduce(Float.infinity) { min($0, simd_dot($1, up)) }
  }
}
