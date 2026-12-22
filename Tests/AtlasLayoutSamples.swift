import Foundation

@main enum AtlasLayoutSamples {
  static func main() throws {
    let groups = ["grove": AtlasLayout.grove, "flower bed": AtlasLayout.flowerBed,
      "garden": [AtlasLayout.mill, AtlasLayout.sails, AtlasLayout.beacon, AtlasLayout.pond, AtlasLayout.littleHouse],"house and tower": AtlasLayout.home, "apples": AtlasLayout.apples,
      "barn and tree": AtlasLayout.farm, "station and bus": AtlasLayout.station,
      "trees": AtlasLayout.trees, "actors": [AtlasLayout.chick, AtlasLayout.bunny, AtlasLayout.sub] + AtlasLayout.fish]
    print(String(decoding: try JSONEncoder().encode(groups), as: UTF8.self))
    for frame in 0...1500 {
      let t = Double(frame) / 60
      let bird = AtlasMotion.Chick(t)
      let bunny = AtlasMotion.Bunny(t)
      let a = AtlasMotion.Fish(t, trailing: false)
      let b = AtlasMotion.Fish(t, trailing: true)
      print(bird.turn, bird.lean, bird.wing, bunny.tilt, bunny.ear, a.x, a.z, a.yaw, a.tail,
        b.x, b.z, b.yaw, b.tail)
    }
  }
}
