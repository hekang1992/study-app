import Foundation

/// Blender origins are authored in map units. Keep the same transforms for
/// the rendered landmarks and the mesh clearance tests.
struct AtlasProp: Encodable {
  let name: String
  let x, z, scale, yaw, level: Float

  init(
    _ name: String, _ x: Float, _ z: Float, _ scale: Float = 1, _ yaw: Float = 0, _ level: Float = 0
  ) {
    self.name = name
    self.x = x
    self.z = z
    self.scale = scale
    self.yaw = yaw
    self.level = level
  }
}

enum AtlasLayout {
  // Both rows of islands, the railway and the walking bounds share this depth.
  static let railHalfDepth = 3.58
  static let northRow = -railHalfDepth - 2.69
  static let southRow = railHalfDepth + 2.53
  static let gardenZ = -railHalfDepth + 1.77
  static let treeZ = gardenZ - 0.08
  static let flowerZ = 0.59
  // Keep the saved index of the first plot when making room for the lodge.
  static let lodge = CGPoint(x: -8.22, y: gardenZ + 0.22)
  static let keeperScale: Float = 0.33
  static let lodgeScale = 0.78
  static let roofHeight = 1.50 * lodgeScale
  // The porch extends farther than the two side walls.
  static func distanceToLodge(x: Double, z: Double) -> Double {
    hypot(
      max(0, abs(x - lodge.x) - 1.17 * lodgeScale), max(0, abs(z - lodge.y) - 0.91 * lodgeScale))
  }
  static let gardens: [CGPoint] = [-8.22, -5.2, -2.18, 2.18, 5.2, 8.22].map {
    CGPoint(x: $0, y: $0 == lodge.x ? 0.34 : gardenZ)
  }
  static let mill = AtlasProp("gardenMill", 0, -0.14)
  static let sails = AtlasProp("gardenSails", 0, mill.z + 0.564, 1, 0, 0.94)
  static let beacon = AtlasProp("gardenBeacon", 0, 0, 1, 0.23)
  static let pond = AtlasProp("gardenPond", 0, 0)
  static let koi = AtlasProp("fish", 0, 0, 0.31, 0, 0.25)
  static let littleHouse = AtlasProp("blueCottage", 0, 0, 0.63, 0.15)
  static let grove = [
    AtlasProp("orchard", -0.43, -0.1, 1.21, 0, 0.052),
    AtlasProp("blueSpruce", 0.46, 0.14, 1.07, 0, 0.046),
  ]
  static let flowerBed = (-1...1).map { i in
    AtlasProp("daisyPatch", Float(i) * 0.49, Float(i * i) * 0.46 - 0.20, 0.89, Float(i) * 0.20)
  }

  static let home = [
    AtlasProp("blueCottage", -0.61, 0.02, 0.88, -0.21),
    AtlasProp("pennantTower", 1.04, -0.05, 0.91, 0.15),
  ]
  static let apples = [
    AtlasProp("orchardApple", -1.24, 0.1, 1.12, 0.2, 0.007),
    AtlasProp("orchardApple", 0.87, 0.37, 1.08, -0.14, 0.007),
    AtlasProp("orchardApple", 1.46, -0.02, 1.04, 0.21, 0.007),
  ]
  static let farm = [
    AtlasProp("orchardBarn", -0.72, -0.38, 0.91, 0.18),
    AtlasProp("orchard", 1.13, -0.52, 1.88, 0, 0.079),
  ]
  static let trees = [
    AtlasProp("blueSpruce", -1.23, -0.34, 1.88, 0, 0.079),
    AtlasProp("orchard", 1.24, -0.38, 1.79, 0, 0.076),
  ]
  static let chick = AtlasProp("chick", 0, -0.46, 1.10, 0, 0.011)
  static let bunny = AtlasProp("bunny", 0, 0.41, 0.78, 0.13, 0.004)
  static let sub = AtlasProp("sub", -0.03, -0.77, 1.02, 0.09, 0.71)
  static let fish = [
    AtlasProp("fish", 0, 0, 0.51, 0, 0.23),
    AtlasProp("fish", 0, 0, 0.43, 0, 0.20),
  ]
  static let station = [
    AtlasProp("bayStation", -0.94, -0.54, 1.61, 0.14),
    AtlasProp("schoolBus", 0.83, -0.52, 1.34, -0.67),
  ]
}
