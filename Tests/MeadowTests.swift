import Foundation

@main enum MeadowChecks {
  static func checkSelection() {
    let animals = MeadowAnimal.allCases
    precondition(MeadowSelection(rawValue: 0) == .all && MeadowSelection.all.count == animals.count)
    precondition(MeadowSelection.none.count == 0)
    for only in [nil] + animals.map(Optional.some) {
      var selection = MeadowSelection.none
      if let only { selection[only] = true }
      let restored = MeadowSelection(rawValue: selection.rawValue)
      precondition(animals.allSatisfy { restored[$0] == ($0 == only) })
      let world = MeadowWalk(seed: 961, selection: restored)
      let expected = MeadowWalk.models.indices.filter { $0 == only?.rawValue }
      precondition(world.activePets == expected)
      let origin = world.butterfly.x
      var passedFlowers = false
      for _ in 0..<100 {
        world.advance(by: 0.5)
        if world.butterfly.x != origin { passedFlowers = true }
        precondition(world.chasing == nil)
        for i in world.pets.indices where !expected.contains(i) {
          precondition(world.pets[i].stride == 0)
        }
      }
      precondition(world.keeper.stride > 0)
      precondition((world.dinosaur.stride > 0) == (only == .dinosaur))
      precondition((world.dragon.clock > 0) == (only == .skyfin))
      precondition((world.starflare.clock > 0) == (only == .starflare))
      precondition((world.moonwing.clock > 0) == (only == .moonwing))
      precondition(passedFlowers == (only == .butterfly))
      for i in expected { precondition(world.pets[i].stride > 0) }
    }
    print("PASS meadow selection")
  }

  static func main() {
    checkSelection()
    for mask in [0, 63, 21, 42] {
      let world = MeadowWalk(seed: UInt64(300 + mask))
      world.lots = (0..<6).map { mask & (1 << $0) != 0 ? $0 + 1 : 0 }
      world.advance(by: 1.0 / 60)
      var keeperDistance = 0.0
      var blinks = 0
      var looks = 0
      var lookingFrames = 0
      var independentTravel = 0.0
      var flowerVisits = Set<Int>()
      var keeperCrossings = 0
      var front = Set<Int>()
      var back = Set<Int>()
      var simultaneous = 0
      var explored = world.pets.map { _ in Set<Int>() }
      var depthByColumn = [Int: Set<Int>]()
      var stationaryTurn = Array(repeating: 0.0, count: world.pets.count)
      var restFrames = Array(repeating: 0, count: world.pets.count)
      var grassDistance = 0.0
      var laneDistance = 0.0
      var crossed = Set<Int>()
      var used = Set<Double>()
      var parallel = false
      var solo = 0
      var play = 0
      var passes = 0
      var pauses = 0
      var turns = 0
      var minPet = 10.0
      var minDino = 10.0
      var airFlames = 0
      var grassFlames = 0
      var peak = 0.0
      var rides = 0, landings = 0, soaring = 0
      var launches = 0
      var touchdowns = 0
      var glides = 0
      var river = 0
      var walking = 0.0
      var closest = 10.0
      for _ in 1...360 * 60 {
        let child = world.keeper
        let visitor = world.butterfly
        let attention = world.curiosity
        let previousFire = world.starflare
        let previousRide = world.moonwing
        let oldFlight = world.dragon
        let previous = world.pets
        let before = world.dinosaur
        let game = world.chasing
        world.advance(by: 1.0 / 60)
        let keeper = SIMD2(world.keeper.x, world.keeper.z)
        let travel = hypot(keeper.x - child.x, keeper.y - child.z)
        precondition(travel < 0.03 && abs(keeper.x) < 8.5)
        precondition(keeper.y >= MeadowWalk.backEdge - 0.023 && keeper.y <= MeadowWalk.frontEdge + 0.023)
        precondition(AtlasLayout.distanceToLodge(x: keeper.x, z: keeper.y) > 0.63)
        keeperDistance += travel
        if child.x * keeper.x < 0 { keeperCrossings += 1 }
        let butterfly = world.butterfly
        let gap = hypot(butterfly.x - keeper.x, butterfly.z - keeper.y)
        let flight = hypot(butterfly.x - visitor.x, butterfly.z - visitor.z)
        precondition(flight < 0.06 && abs(butterfly.height - visitor.height) < 0.04)
        if butterfly.airborne == 0 {
          flowerVisits.insert(Int(butterfly.x.rounded()))
          precondition(abs(butterfly.z - AtlasLayout.flowerZ) < 0.001)
        }
        if gap > 2.0 { independentTravel += travel }
        if world.curiosity > 0.1 { lookingFrames += 1 }
        if attention < 0.01 && world.curiosity >= 0.01 {
          looks += 1
          let bearing = atan2(butterfly.x - keeper.x, butterfly.z - keeper.y)
          precondition(gap < 1.55 && cos(bearing - world.keeper.yaw) > 0.49)
        }
        let updated = world.keeper
        if child.blink > 0 && updated.blink == 0 { blinks += 1 }
        precondition(abs(updated.blink - child.blink) < 0.23)
        for i in 0...1 where child.planted {
          let old = child.feet[i], new = updated.feet[i]
          if old.lift < 1e-8 && new.lift < 1e-8 {
            precondition(old.position == new.position && old.yaw == new.yaw, "shoe slid")
          }
        }
        precondition(world.keeper.feet.contains { $0.lift == 0 })
        let fire = world.starflare
        let red = fire.body
        precondition(
          abs(red.x) < 8.80 && red.z >= MeadowWalk.backEdge && red.z <= MeadowWalk.frontEdge + 0.2)
        precondition(abs(fire.breath - previousFire.breath) < 0.29 && (0...1).contains(fire.breath))
        if fire.breath > 0.6 {
          if fire.airborne {
            precondition(fire.height > 1.5 && fire.spread > 0.98)
            airFlames += 1
          } else {
            precondition(fire.spread < 0.01)
            precondition(hypot(red.x - previousFire.body.x, red.z - previousFire.body.z) < 0.001)
            grassFlames += 1
          }
        }
        let ride = world.moonwing
        let mount = ride.body
        precondition(ride.breath == 0 && abs(mount.x) < 8.80)
        precondition(abs(previousRide.height - ride.height) < 0.05)
        precondition(abs(previousRide.spread - ride.spread) < 0.04)
        if ride.airborne && !previousRide.airborne {
          precondition(ride.spread > 0.98)
          rides += 1
        }
        if previousRide.airborne && !ride.airborne { landings += 1 }
        if abs(mount.x) < 1.2 { precondition(ride.height > 1.68) }
        if ride.height > 1.7 && ride.power < 0.22 { soaring += 1 }
        let f = world.dragon
        if ride.height < 0.45 {
          for other in world.pets + [world.dinosaur, world.keeper] {
            precondition(hypot(mount.x - other.x, mount.z - other.z) > 0.75)
          }
          for other in [fire, f] where other.height < 0.45 {
            precondition(hypot(mount.x - other.body.x, mount.z - other.body.z) > 0.88)
          }
        }
        precondition(f.breath == 0)
        if fire.height < 0.45 {
          for other in world.pets + [world.dinosaur] {
            precondition(hypot(red.x - other.x, red.z - other.z) > 0.75)
          }
          if f.height < 0.45 { precondition(hypot(f.body.x - red.x, f.body.z - red.z) > 0.88) }
        }
        let b = f.body
        let prev = oldFlight.body
        let delta = hypot(b.x - prev.x, b.z - prev.z)
        precondition(
          abs(b.x) < 8.80 && b.z >= MeadowWalk.backEdge && b.z <= MeadowWalk.frontEdge + 0.2
            && (0...2.2).contains(f.height))
        precondition(
          delta < 0.095 && abs(f.height - oldFlight.height) < 0.05 && abs(b.yaw - prev.yaw) < 0.06)
        precondition(abs(f.spread - oldFlight.spread) < 0.04 && abs(f.tuck - oldFlight.tuck) < 0.09)
        if f.airborne && !oldFlight.airborne { launches += 1 }
        if !f.airborne && oldFlight.airborne { touchdowns += 1 }
        if f.height > 1.7 && f.power < 0.22 { glides += 1 }
        if abs(b.x) < 1.2 {
          precondition(f.height > 1.68)
          river += 1
        }
        if f.height < 0.45 {
          for a in world.pets + [world.dinosaur] {
            closest = min(closest, hypot(a.x - b.x, a.z - b.z))
          }
        }
        if f.spread == 0 && oldFlight.spread == 0 {
          walking += delta
          if delta > 0.00001 {
            let forward = (b.x - prev.x) * sin(b.yaw) + (b.z - prev.z) * cos(b.yaw)
            precondition(forward > delta * 0.98)
          }
        }
        let d = world.dinosaur
        if abs(d.x) > 1.5 && world.chasing == nil {
          let column = Int((d.x * 4).rounded())
          depthByColumn[column, default: []].insert(Int((d.z * 3).rounded()))
        }
        if d.z < 0.55 { turns += 1 }
        if d.speed < 0.04 { pauses += 1 }
        for resident in world.pets + [d] {
          let gap = AtlasLayout.distanceToLodge(x:resident.x,z:resident.z)
          precondition(gap >= 0.63, "walking into lodge")
          precondition(hypot(resident.x - keeper.x, resident.z - keeper.y) > 0.90, "walking into keeper")
        }
        for flight in [f, fire, ride] {
          let gap = AtlasLayout.distanceToLodge(x: flight.body.x,z: flight.body.z)
          if gap < 1.04 {
            precondition(flight.height > AtlasLayout.roofHeight + 0.64, "wing below roof")
          }
          if flight.height < 0.4 {
            precondition(gap > 1.38, "landing on lodge")
            let offset = keeper - SIMD2(flight.body.x, flight.body.z)
            precondition(hypot(offset.x, offset.y) > 0.90, "landing on keeper")
            if flight.breath > 0.6 {
              let s = sin(flight.body.yaw), c = cos(flight.body.yaw)
              let forward = offset.x * s + offset.y * c
              if forward > 0 && forward < 2.5 {
                precondition(abs(offset.x * c - offset.y * s) > 0.5, "fire aimed at keeper")
              }
            }
          }
        }
        var occupied = Set<Double>()
        for animal in world.pets + [d, world.keeper] where abs(animal.x) < 1.35 {
          precondition(MeadowWalk.bridges.contains(animal.z), "off the bridge")
          precondition(occupied.insert(animal.z).inserted, "two animals on one bridge")
          if abs(animal.x) < 1.02 { precondition(animal.ground > 0.075) }
        }
        if occupied.count > 1 { parallel = true }
        precondition(abs(d.x) <= 8.86 && abs(d.yaw - before.yaw) < 0.1)
        var walking = 0
        for (i, q) in world.pets.enumerated() {
          let old = previous[i]
          let speed = hypot(q.x - old.x, q.z - old.z) * 60
          if abs(q.x) > 1.55 && q.running == 0 {
            if speed > 0.5 { walking += 1 }
            explored[i].insert(Int(floor(q.x * 2)) * 100 + Int(floor(q.z * 2)))
          }
          // Local +Z rotated around Y is (sin(yaw), cos(yaw)).
          // Check every step including exits, tight turns and grazing.
          if speed > 0.0001 {
            let forward = (q.x - old.x) * sin(q.yaw) + (q.z - old.z) * cos(q.yaw)
            precondition(forward * 60 >= 0.98 * speed, "backwards or sliding: \(i)")
            precondition(q.stride > old.stride, "frozen feet: \(i)")
          }
          precondition(speed < 2.71 && q.scale == old.scale, "size changed while walking")
          stationaryTurn[i] = speed < 0.001 ? stationaryTurn[i] + abs(q.yaw - old.yaw) : 0
          if mask == 0 {
            restFrames[i] = speed < 0.001 ? restFrames[i] + 1 : 0
            precondition(restFrames[i] < 60 * 24, "stuck at edge of grass")
          }
          precondition(stationaryTurn[i] < .pi / 2, "spinning in place")
          if mask == 0 && abs(q.x) > 1.55 {
            grassDistance += speed / 60
            if abs(q.z - MeadowWalk.lane) < 0.12 { laneDistance += speed / 60 }
          }
          if old.planted {
            for j in q.feet.indices {
              let a = old.feet[j]
              let b = q.feet[j]
              if a.lift < 1e-8 && b.lift < 1e-8 {
                // Reconstruct the toe using the model's hip positions.
                let x = ((j == 0 || j == 3 ? -0.117 : 0.117) + b.x) * q.scale
                let z = ((j.isMultiple(of: 2) ? 0.081 : -0.185) + b.z) * q.scale
                let px = q.x + x * cos(q.yaw) + z * sin(q.yaw)
                let pz = q.z - x * sin(q.yaw) + z * cos(q.yaw)
                precondition(
                  hypot(px - a.position.x, pz - a.position.y) < 1e-6, "planted foot slid")
              }
            }
          }
          peak = max(peak, speed)
          precondition(q.z >= MeadowWalk.backEdge - 0.022 && q.z <= MeadowWalk.frontEdge + 0.001)
          precondition(abs(q.x) < 8.5 && abs(q.yaw - old.yaw) < 0.18)
          if abs(q.x) > 1.55 {
            if q.z > MeadowWalk.lane + 0.28 { front.insert(i) }
            if q.z < -1.8 { back.insert(i) }
          }
          if abs(q.x) < 1.18 {
            if q.x * old.x <= 0 {
              crossed.insert(i)
              used.insert(q.z)
              if abs(d.x) > 2.6 && world.chasing == nil { solo += 1 }
            }
          }
          let gap = hypot(q.x - d.x, q.z - d.z)
          if game == nil && world.chasing == i {
            precondition(gap <= 2.04 && old.running == 0)
            play += 1
          }
          if (old.x - before.x) * (q.x - d.x) < 0 && gap < 1.9 && q.running == 0
            && world.chasing == nil
          {
            passes += 1
          }
          minDino = min(minDino, gap)
          for other in world.pets.prefix(i) {
            let spacing = hypot(q.x - other.x, q.z - other.z)
            minPet = min(minPet, spacing / (q.scale + other.scale))
          }
        }
        if walking >= 2 { simultaneous += 1 }
      }
      precondition(
        launches > 1 && touchdowns > 1 && glides > 0 && river > 0 && walking > 1 && closest > 0.75)
      precondition(airFlames > 60 && grassFlames > 60)
      print("Keeper", mask, keeperDistance, keeperCrossings, looks, lookingFrames, blinks)
      precondition(blinks > 80)
      precondition(keeperDistance > 45 && keeperCrossings > 0)
      precondition(flowerVisits.count >= 2 && independentTravel > keeperDistance * 0.70)
      precondition(lookingFrames < 360 * 60 / 20, "butterfly monopolized the walk")
      print("Fire frames", mask, grassFlames, airFlames)
      print("Moonwing", mask, rides, landings, soaring)
      precondition(rides > 1 && landings > 1 && soaring > 0)
      print("Skyfin", mask, launches, touchdowns, glides, walking, closest)
      precondition(used.count == 2 && used == Set(MeadowWalk.bridges), "unused bridge")
      precondition(parallel, "independent crossings were blocked")
      precondition(crossed.count == 6 && solo > 0 && play > 0 && passes > 0 && pauses > 0)
      precondition(front.count == world.pets.count, "new grass near the path went unused")
      if mask == 0 { precondition(back.count == world.pets.count, "rear lawn went unused") }
      // Revisit the same x coordinates at different depths across the lawn.
      if mask == 0 {
        precondition(simultaneous > 60 * 30, "only one animal could explore at a time")
        precondition(explored.allSatisfy { $0.count > 18 }, "staying in a fixed grazing slot")
        precondition(laneDistance < grassDistance * 0.35, "all visitors took the same lane")
        precondition(depthByColumn.values.filter { $0.count >= 5 }.count >= 6)
      }
      precondition(turns > 0)
      precondition(minPet > 0.46 && minDino > 0.70)
      print(
        mask, "crossed", crossed.sorted(), "solo", solo, "games", play, "passes", passes, "pauses",
        pauses, "turns", turns, "spacing", minPet, minDino, "peak", peak)
    }
  }
}
