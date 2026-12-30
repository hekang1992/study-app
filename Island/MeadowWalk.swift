import Foundation

/// Bit positions are persistent. The first six IDs also index the pet models.
enum MeadowAnimal: Int, CaseIterable {
  case fox = 0, sheep, fawn, panda, pig, corgi, dinosaur, skyfin, starflare, moonwing, butterfly
}

struct MeadowSelection: RawRepresentable, Equatable {
  static let key = "meadowHiddenAnimals"
  static let all = MeadowSelection(rawValue: 0)
  static let none = MeadowSelection(rawValue: (1 << MeadowAnimal.allCases.count) - 1)

  // Store exclusions so first launch and newly added residents default to visible.
  private(set) var rawValue: Int
  init(rawValue: Int) { self.rawValue = rawValue & ((1 << MeadowAnimal.allCases.count) - 1) }
  var count: Int { MeadowAnimal.allCases.count - rawValue.nonzeroBitCount }

  subscript(_ animal: MeadowAnimal) -> Bool {
    get { rawValue & (1 << animal.rawValue) == 0 }
    set {
      let bit = 1 << animal.rawValue
      if newValue { rawValue &= ~bit } else { rawValue |= bit }
    }
  }
}

/// Each narrow bridge carries one resident at a time. The other bridge
/// stays open, and a river crossing never starts a chase by itself.
final class MeadowWalk {
  static let models = [
    "MeadowFox", "MeadowSheep", "MeadowFawn", "MeadowPanda", "MeadowPig", "MeadowCorgi",
  ]
  static let frontEdge = AtlasLayout.railHalfDepth - 0.99
  static let lane = frontEdge - 0.65
  static let bridges = [AtlasLayout.gardenZ + 1.10, lane]
  static let backEdge = -AtlasLayout.railHalfDepth + 0.84
  private static func smooth(_ t: Double) -> Double {
    let f = min(1, max(0, t))
    return f * f * (3 - 2 * f)
  }

  struct Pose {
    var x = 0.0, z = lane, yaw = 0.0, stride = 0.0, speed = 0.0
    var scale = 1.0, running = 0.0, sniff = 0.0, look = 0.0, blink = 1.0, wag = 0.0
    var feet = Array(repeating: Foot(), count: 4)
    var planted = false, swing = 0.0, diagonal = 0
    var step: Double { sin(stride) * speed }
    var lift: Double { feet.reduce(0) { max($0, $1.lift) } / 0.064 }
    var ground: Double {
      let path = smooth((0.45 - abs(z - lane)) / 0.34)
      let ramp = smooth((1.45 - abs(x)) / 0.42)
      let bank = -0.017 + 0.068 * path
      return bank + (0.081 - bank) * ramp
    }
  }

  private typealias Point = SIMD2<Double>

  private var seed: UInt64
  private func random(_ low: Double, _ high: Double) -> Double {
    seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
    return low + (high - low) * Double(seed >> 11) / 9_007_199_254_740_992
  }

  private static let rex = models.count
  private static let child = rex + 1
  private struct Walker {
    var heading = 0.0
    var curve = 0.0
    var until = 0.0
    var rest = 0.0
    var cruise = 0.0
    var velocity = 0.0
    var turn = 0.0
    var visit = 0.0
    var last = Point.zero
    var blockedSince = 0.0
    var attention = 0.0
    var mood = 0.0
  }
  private struct Crossing {
    let walker: Int
    let z: Double
    let sign: Double
    var onDeck = false
    var started = 0.0
  }
  let selection: MeadowSelection
  let activePets: [Int]
  private let activeWalkers: [Int]
  private var walkers = Array(repeating: Walker(), count: child + 1)
  private var crossings = [Crossing]()

  private func nearestBridge(to z: Double) -> Double? {
    Self.bridges.filter { row in !crossings.contains { $0.z == row } }
      .min { abs($0 - z) < abs($1 - z) }
  }

  private var interested: Int?
  private var interestUntil = 0.0
  private var nextVisit = 0.0
  private var time = 0.0
  private var nearby = Set<Int>()
  private var cooldown = 3.0
  private var playUntil = 0.0
  private(set) var dinosaur = Pose()
  private(set) var keeper = Pose(x: -1.62, z: 0.61, yaw: -0.48, feet: [Foot(), Foot()])
  private var blinkStart = 0.92
  private var blinkIndex = 0
  // The butterfly has its own route and clock. A visit to a flower never
  // changes a walker's destination, speed or turn on the bridge.
  struct Butterfly {
    private static let flowers = [-6.84, -3.76, 3.76, 6.84]
    private var seed: UInt64
    private var bed: Int
    private var startX: Double
    private var elapsed = 0.0
    private var rest = 0.0
    private var duration = 0.0
    private var bend = 0.0
    private var phase = 0.0
    private(set) var x: Double
    private(set) var z = AtlasLayout.flowerZ
    private(set) var height = 0.24
    private(set) var yaw = 0.0
    private(set) var flap = 0.41
    private(set) var airborne = 0.0

    init(seed: UInt64) {
      self.seed = seed
      bed = Int(seed % 4)
      startX = Self.flowers[bed]
      x = startX
      nextFlower()
    }

    private mutating func sample() -> Double {
      seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
      return Double(seed >> 11) / 9_007_199_254_740_992
    }

    private mutating func nextFlower() {
      startX = x
      // Usually visit the other patch on this bank, sometimes cross the stream.
      bed = sample() < 0.72 ? bed ^ 1 : 2 * (1 - bed / 2) + Int(sample() * 2)
      rest = 4 + sample() * 10
      duration = 1.9 + abs(Self.flowers[bed] - x) / (1.35 + sample() * 0.55)
      bend = (sample() < 0.5 ? -1.0 : 1.0) * (0.48 + 0.63 * sample())
      elapsed = 0
    }

    mutating func step(_ dt: Double, time: Double) {
      elapsed += dt
      let t = min(1, max(0, (elapsed - rest) / duration))
      let u = MeadowWalk.smooth(t)
      airborne = MeadowWalk.smooth((elapsed - rest) / 0.8)
        * MeadowWalk.smooth((rest + duration - elapsed) / 0.95)
      let arc = sin(.pi * u)
      let dx = Self.flowers[bed] - startX
      x = startX + dx * u + 0.09 * airborne * sin(4.2 * time)
      z = AtlasLayout.flowerZ + bend * arc + 0.15 * airborne * cos(2.8 * time)
      height = 0.24 + airborne * (0.50 + 0.34 * arc + 0.12 * sin(time * 3.7))
      let heading = atan2(dx, .pi * bend * cos(.pi * u))
      yaw += atan2(sin(heading - yaw), cos(heading - yaw)) * min(1, dt * 5 * airborne)
      phase += dt * (2.2 + 31 * airborne)
      flap = 0.41 + (0.12 + 0.47 * airborne) * sin(phase)
      if t >= 1 { nextFlower() }
    }
  }
  private(set) var butterfly: Butterfly
  private(set) var curiosity = 0.0
  private(set) var glance = 0.0
  private var noticedAt = -20.0

  private func noticeButterfly(_ dt: Double) {
    let dx = butterfly.x - keeper.x, dz = butterfly.z - keeper.z
    let distance = hypot(dx, dz)
    let angle = difference(atan2(dx, dz), keeper.yaw)
    let visible = distance < 1.55 && abs(angle) < 1.05 && butterfly.airborne > 0.45
    if visible && time - noticedAt > 18 {
      noticedAt = time
      glance = angle
    }
    // A passing glance fades even if the butterfly lingers in view.
    let age = time - noticedAt
    let interest = visible ? 1 - Self.smooth((age - 0.45) / 0.75) : 0
    curiosity += (interest - curiosity) * min(1, dt * 6)
    if interest > 0 { glance += (angle - glance) * min(1, dt * 5) }
  }

  private(set) var pets = models.map { _ in Pose() }
  private(set) var chasing: Int?
  var lots = [Int]() {
    didSet {
      if oldValue != lots {
        makeRoom()
        for flyer in flyers { flyer.refresh(in: self) }
      }
    }
  }

  // Every character uses the same ground plane. The dinosaur mesh faces
  // +X, so convert its facing only at the boundary with the renderer.
  private func pose(_ i: Int) -> Pose {
    if i == Self.child { return keeper }
    return i == Self.rex ? dinosaur : pets[i]
  }
  private func position(_ i: Int) -> Point {
    let q = pose(i)
    return Point(q.x, q.z)
  }
  private func facing(_ i: Int) -> Double {
    pose(i).yaw + (i == Self.rex ? .pi / 2 : 0)
  }
  private func unit(_ angle: Double) -> Point { Point(sin(angle), cos(angle)) }
  private func length(_ v: Point) -> Double { hypot(v.x, v.y) }
  private func difference(_ a: Double, _ b: Double) -> Double { atan2(sin(a - b), cos(a - b)) }

  init(seed: UInt64 = .random(in: .min ... .max), selection: MeadowSelection = .all) {
    self.selection = selection
    activePets = Self.models.indices.filter { selection[MeadowAnimal(rawValue: $0)!] }
    activeWalkers = activePets + (selection[.dinosaur] ? [Self.rex] : []) + [Self.child]
    self.seed = seed
    butterfly = Butterfly(seed: seed ^ 0xC725_43DA)
    cast = [
      Flyer(seed: seed ^ 0x9542_1085, kind: .sky),
      Flyer(seed: seed ^ 0x2D87_04DA, kind: .ember),
      Flyer(seed: seed ^ 0x6ED9_287B, kind: .moon),
    ]
    flyers = cast.filter { selection[$0.kind.animal] }
    for i in activeWalkers {
      let sign = i < 3 ? -1.0 : 1.0
      let x = sign * [7.91, 5.23, 2.28][i % 3]
      if i == Self.child {
        walkers[i].rest = 0.65
        walkers[i].visit = 12
        walkers[i].last = position(i)
        walkers[i].heading = keeper.yaw
        continue
      }
      if i == Self.rex {
        dinosaur.x = random(0, 1) < 0.5 ? -3.82 : 3.82
        dinosaur.yaw = random(0, 1) < 0.5 ? .pi : 0
      } else {
        pets[i].x = x + random(-0.26, 0.26)
        pets[i].z = random(AtlasLayout.gardenZ + 1.04, Self.frontEdge - 0.4)
        pets[i].yaw = random(-1.4, 1.4)
        pets[i].scale = [0.92, 0.94, 0.96, 0.94, 0.92, 0.90][i]
      }
      walkers[i].mood = random(0, 31)
      walkers[i].visit = time + random(5, 36)
      walkers[i].rest = random(0, 1.9)
      walkers[i].last = position(i)
      walkers[i].heading = facing(i)
    }
    makeRoom()
    sky.dragon.body.x = sky.sample(0, 1) < 0.5 ? -5.7 : 5.7
    if selection[.skyfin] { sky.placeDragon(in: self) }
    ember.dragon.body.x = -sky.dragon.body.x
    if selection[.starflare] { ember.placeDragon(in: self) }
    moon.dragon.body.x = 3.6
    if selection[.moonwing] { moon.placeDragon(in: self) }
  }

  private func lawn(_ p: Point, _ i: Int, reserve: Double = 0) -> Bool {
    let x = abs(p.x)
    guard x >= 1.49 + reserve, x <= (i == Self.rex ? 8.77 : 8.46) - reserve,
      p.y >= Self.backEdge + reserve, p.y <= Self.frontEdge + (i == Self.rex ? 0.20 : 0) - reserve
    else { return false }
    let tree = min(abs(x - 3.76), abs(x - 6.84))
    let dzTree = p.y - AtlasLayout.treeZ
    let dzFlowers = p.y - AtlasLayout.flowerZ
    if tree * tree + dzTree * dzTree < 0.42 + reserve * 1.4
      || tree * tree + dzFlowers * dzFlowers < 0.094 + reserve * 0.72
    {
      return false
    }
    let clearance: Double = i == Self.rex ? 1.03 : 0.66
    if AtlasLayout.distanceToLodge(x: p.x, z: p.y) < clearance + reserve { return false }
    let slot = x < 3.69 ? 0 : x < 6.71 ? 1 : 2
    let garden = p.x < 0 ? 2 - slot : 3 + slot
    let dz = p.y - AtlasLayout.gardens[garden].y
    if dz < 1.17 {
      if lots.indices.contains(garden) && lots[garden] != 0 {
        let dx = x - (2.18 + Double(slot) * 3.02)
        if dz < 0.59 + reserve || dx * dx + dz * dz < 0.83 + reserve * 2 {
          return false
        }
      }
    }
    return true
  }

  private func clear(_ p: Point, _ i: Int, margin: Double = 0) -> Bool {
    if i > Self.child && AtlasLayout.distanceToLodge(x: p.x, z: p.y) < 1.48 + margin { return false }
    for flyer in flyers where flyer.id != i {
      if let site = flyer.perch, length(p - site) < 0.91 + margin { return false }
    }
    for j in activeWalkers where j != i {
      let v = p - position(j)
      let keeperNear = i == Self.child || j == Self.child
      let gap = (keeperNear ? 0.98 : (i == Self.rex || j == Self.rex ? 0.84 : 0.90)) + margin
      if v.x * v.x + v.y * v.y < gap * gap { return false }
    }
    // Reserve the landing on the opposite bank until its visitor steps off.
    for bridge in crossings where bridge.walker != i {
      if p.x * bridge.sign > 0 {
        let exit = Point(1.72 * bridge.sign, bridge.z)
        if length(p - exit) < 0.95 + margin { return false }
      }
    }
    return true
  }

  private func makeRoom() {
    for i in activeWalkers {
      let start = position(i)
      guard abs(start.x) > 1.48 else { continue }
      // The random spawn on the left bank can coincide with the keeper.
      if lawn(start, i) && (i == Self.child || length(start - position(Self.child)) >= 0.98) {
        continue
      }
      var best = Double.infinity
      var destination = start
      for j in 0...68 {
        let x = (start.x < 0 ? -1.0 : 1.0) * (1.54 + Double(j) * 0.10)
        for z in stride(from: AtlasLayout.gardenZ + 0.92, through: Self.frontEdge, by: 0.25) {
          let p = Point(x, z)
          let distance = length(start - p)
          if distance < best && lawn(p, i) && clear(p, i) {
            best = distance
            destination = p
          }
        }
      }
      if i == Self.child {
        keeper.x = destination.x
        keeper.z = destination.y
        keeper.planted = false
        keeper.swing = 0
      } else if i == Self.rex {
        dinosaur.x = destination.x
        dinosaur.z = destination.y
      } else {
        pets[i].x = destination.x
        pets[i].z = destination.y
        pets[i].planted = false
      }
      walkers[i].until = 0
    }
  }

  func advance(by delta: Double) {
    var left = delta
    while left > 1e-10 {
      let dt = min(1.0 / 60, left)
      left -= dt
      time += dt
      if selection[.dinosaur] { encounters() }
      if crossings.count < Self.bridges.count && time >= nextVisit { chooseVisitor() }
      for i in activeWalkers { walk(i, dt) }
      if selection[.butterfly] {
        butterfly.step(dt, time: time)
        noticeButterfly(dt)
      }
      // Reserve the flight path for the longest-waiting dragon. On approach
      // the landing site is already reserved, so the next pair can open up.
      let busy = flyers.contains { $0.onRoute }
      let next = busy ? nil : flyers.max { $0.wait < $1.wait }
      for flyer in flyers { flyer.step(dt, in: self, mayLaunch: next === flyer) }
    }
  }

  // A close encounter is evaluated once. A chase lasts only while both
  // animals remain interested, independently of any trips across the river.
  private func encounters() {
    if let i = chasing {
      if time > playUntil || length(position(i) - position(Self.rex)) > 3.7 {
        chasing = nil
        cooldown = time + random(6, 13)
        walkers[i].until = 0
        walkers[Self.rex].until = 0
        walkers[Self.rex].rest = time + random(0.7, 1.7)
      }
      return
    }
    for i in activePets {
      let gap = length(position(i) - position(Self.rex))
      if gap > 2.35 { nearby.remove(i) }
      guard gap < 1.73, nearby.insert(i).inserted, time >= cooldown,
        !crossings.contains(where: { $0.walker == i || $0.walker == Self.rex }), random(0, 1) < 0.41
      else { continue }
      chasing = i
      playUntil = time + random(1.9, 4.5)
      walkers[i].rest = 0
      walkers[i].until = 0
      walkers[Self.rex].rest = time + random(0.18, 0.38)
      walkers[Self.rex].until = 0
      return
    }
  }

  private func chooseVisitor() {
    nextVisit = time + 0.45
    guard chasing == nil else { return }
    // Count travellers on their destination bank, even during the approach.
    let left = activeWalkers.filter { i in
      if let pass = crossings.first(where: { $0.walker == i }) { return pass.sign < 0 }
      return position(i).x < 0
    }.count
    let minimumBankSize = min(3, (activeWalkers.count + 1) / 2)
    let eligible = activeWalkers.filter { i in
      time > walkers[i].visit && !crossings.contains { $0.walker == i }
        && (position(i).x < 0 ? left : activeWalkers.count - left) >= minimumBankSize
    }
    if time >= interestUntil || interested == nil {
      interested = eligible.min { walkers[$0].visit < walkers[$1].visit }
      interestUntil = time + 14
    }
    var winner: Crossing?
    var best = -Double.infinity
    for i in eligible {
      let p = position(i)
      guard (1.57...3.9).contains(abs(p.x)), let z = nearestBridge(to: p.y),
        abs(p.y - z) <= 1.16
      else { continue }
      let sign = p.x < 0 ? 1.0 : -1.0
      let exit = Point(sign * 1.72, z)
      let aim = Point(-sign * 1.50, z) - p
      if abs(difference(atan2(aim.x, aim.y), facing(i))) > 1.2 { continue }
      if !clear(exit, i, margin: 0.19) { continue }
      if activeWalkers.contains(where: { j in
        let q = position(j)
        return i != j && q.x * sign < 0 && abs(q.x) < abs(p.x) && abs(q.y - z) < 0.89
      }) {
        continue
      }
      let score = time - walkers[i].visit + random(0, 4)
      if score > best {
        best = score
        winner = Crossing(walker: i, z: z, sign: sign, started: time)
      }
    }
    if let winner {
      let i = winner.walker
      if interested == i { interested = nil }
      crossings.append(winner)
      walkers[i].rest = 0
      walkers[i].until = 0
    }
  }

  // Probe curved paths through the actual open space, not fixed grazing
  // slots. Nearby companions and the direction of travel affect each choice.
  private func plan(_ i: Int, _ w: inout Walker) {
    let p = position(i)
    let yaw = facing(i)
    let fleeing = chasing == i
    let pursuing = i == Self.rex && chasing != nil
    let playful = fleeing || pursuing
    let reach = playful ? 2.6 : random(1.25, 3.3)
    var best = -Double.infinity
    var span = 0.0
    let squeezed = w.blockedSince > 0 && time - w.blockedSince > 1.5
    let freeBridge = nearestBridge(to: p.y)
    let waiting = interested == i && freeBridge != nil && !playful
    let ramp = Point(p.x < 0 ? -1.65 : 1.65, freeBridge ?? p.y)
    let destination: Point
    if pursuing, let target = chasing {
      destination = position(target)
    } else {
      destination = fleeing ? position(Self.rex) : ramp
    }
    let yielding = interested != nil && !waiting && !playful && freeBridge != nil
    let attraction =
      pursuing ? 3.6 : fleeing ? -3.4 : waiting ? 3.4 : yielding && abs(p.x) < 3.2 ? -1.5 : 0
    let rampExit = abs(p.x) < 2.6 && !waiting && !playful
    let offset = random(-0.12, 0.12)
    for j in 0..<24 {
      let angle = yaw + Double(j) * .pi / 12 + offset
      let k = j.isMultiple(of: 3) ? 0 : random(-0.93, 0.93)
      var end = p
      var distance = 0.0
      while distance < reach {
        let point = end + unit(angle + k * (distance + 0.08)) * 0.16
        if !lawn(point, i, reserve: squeezed ? 0.015 : 0.06)
          || !clear(point, i, margin: squeezed ? 0.015 : 0.08)
        {
          break
        }
        end = point
        distance += 0.16
      }
      if distance < 0.15 { continue }
      let progress = length(destination - p) - length(destination - end)
      let interest = min(1.6, length(end - w.last))
      let score =
        0.52 * min(2, distance) + 0.34 * interest + 0.94 * cos(angle - yaw)
        + attraction * progress + random(0, 0.82) + (rampExit ? 1.6 * (abs(end.x) - abs(p.x)) : 0)
      if score > best {
        best = score
        w.heading = angle
        w.curve = k
        span = distance
      }
    }
    w.last = p
    let species = [0.82, 0.52, 0.78, 0.49, 0.61, 0.92, 0.96, 0.91][i]
    w.cruise = playful ? (fleeing ? 2.18 : 1.95) : species * random(0.79, 1.24)
    w.until = time + (playful ? min(0.38, span / w.cruise) : span / w.cruise)
    if span == 0 {
      w.rest = time + random(0.32, 0.74)
      w.cruise = 0
      if w.blockedSince == 0 { w.blockedSince = time }
    }
  }

  private func walk(_ i: Int, _ dt: Double) {
    var w = walkers[i]
    let old = pose(i)
    var q = old
    let p = position(i)
    let yaw = facing(i)
    let playful = chasing == i || (chasing != nil && i == Self.rex)
    var gate: Point?
    var visiting = false
    var deck = false
    if let index = crossings.firstIndex(where: { $0.walker == i }) {
      let pass = crossings[index]
      let sign = pass.sign
      if sign * p.x >= 1.70 || (!pass.onDeck && time - pass.started > 4.5) {
        crossings.remove(at: index)
        w.visit = time + (pass.onDeck ? random(22, 46) : 2)
        w.until = 0
      } else {
        visiting = true
        deck = pass.onDeck || length(Point(-1.5 * sign, pass.z) - p) < 0.00001
        if deck { crossings[index].onDeck = true }
        let goal = Point(sign * (deck ? 1.72 : -1.5), pass.z)
        gate = goal
        let v = goal - p
        w.heading = atan2(v.x, v.y)
        w.curve = 0
        w.cruise = 1.06
      }
    }
    if !visiting && time >= w.until && time >= w.rest {
      if !playful && w.rest < w.until && random(0, 1) < 0.59 {
        w.rest = time + random(1.0, 4.1)
      } else {
        plan(i, &w)
      }
    }
    let delta = difference(w.heading, yaw)
    let maxTurn = playful ? 5.2 : 3.15
    let desired = min(maxTurn, sqrt(19 * abs(delta)))
    w.turn += min(12 * dt, max(-12 * dt, desired - w.turn))
    let turning =
      time < w.rest && !visiting ? 0 : min(abs(delta), w.turn * dt) * (delta < 0 ? -1.0 : 1.0)
    let heading = yaw + turning
    let aligned = Self.smooth((cos(delta) - 0.5) / 0.50)
    let resting = time < w.rest && !visiting
    let target = resting ? 0 : min(w.cruise, 0.12 + aligned * w.cruise)
    let acceleration = playful ? 4.6 : 2.35
    w.velocity += min(acceleration * dt, max(-acceleration * dt, target - w.velocity))
    if abs(delta) > 0.5 { w.velocity = min(w.velocity, 0.14) }
    var next = p + unit(heading) * (w.velocity * dt)
    if let target = gate {
      let v = target - p
      let distance = length(v)
      if cos(w.heading - heading) > 0.985 && distance > 0.000001 {
        next = p + v * min(1, w.velocity * dt / distance)
        if deck { next.y = target.y }
      } else {
        w.velocity = 0
        next = p
      }
    }
    let lead = next + unit(heading) * 0.19
    if !visiting
      && (!lawn(lead, i, reserve: 0.06) || !clear(lead, i, margin: 0.1)
        || !clear(next, i, margin: 0.06))
    {
      if abs(delta) < 0.4 && !resting && (w.blockedSince == 0 || length(p - w.last) > 0.10) {
        if w.blockedSince == 0 && length(p - w.last) < 0.12 { w.blockedSince = time }
        w.until = 0
        if !playful && random(0, 1) < 0.22 { w.rest = time + random(0.55, 2.2) }
      }
      // Save the last step for a tight turn. Stop while looking ahead
      // rather than continuing into the obstacle during a rest.
      let room = p + unit(heading) * 0.09
      let tight = !lawn(room, i, reserve: 0.045) || !clear(room, i, margin: 0.065)
      let turnStep = abs(turning) * (p.y > Self.lane - 0.08 ? 0.012 : 0.026)
      let stride = tight ? turnStep : min(w.velocity * dt, 0.14 * dt)
      w.velocity = stride / dt
      next = p + unit(heading) * stride
    }
    let safe = (deck || lawn(next, i)) && clear(next, i, margin: visiting && !deck ? 0.06 : 0)
    if !safe {
      // A tight turn pivots around the planted inside paw. Keep a little
      // clearance in reserve for that final weight transfer at a boundary.
      let shift = p + unit(heading) * (0.006 * abs(turning))
      let room =
        abs(shift.x) <= 8.49 && shift.y <= Self.frontEdge
        && lawn(shift, i, reserve: -0.022) && clear(shift, i, margin: -0.022)
      next = !visiting && room ? shift : p
      w.velocity = 0
      if visiting && !deck {
        crossings.removeAll { $0.walker == i }
        nextVisit = time + 0.5
      }
      if !resting && abs(delta) < 0.25 {
        w.until = 0
        w.rest = time + 0.3
      }
    }
    let distance = length(next - p)
    if distance > 0 && length(next - w.last) > 0.18 { w.blockedSince = 0 }
    w.heading += distance * w.curve
    if abs(delta) > 0.25 && !resting && w.until > time { w.until += dt }
    q.x = next.x
    q.z = next.y
    q.yaw = heading - (i == Self.rex ? .pi / 2 : 0)
    let effort = (distance + abs(turning) * 0.15) / dt
    q.stride += (distance + abs(turning) * 0.15) * (i == Self.rex ? 7.2 : 11.7)
    q.speed += (min(1, effort / 1.14) - q.speed) * min(1, dt * 13)
    q.running = playful ? min(1, w.velocity / 1.8) : 0
    let glance = min(0.43, max(-0.43, delta * 0.57))
    w.attention += (glance - w.attention) * min(1, dt * 7)
    w.mood += dt
    walkers[i] = w
    if i == Self.child {
      q.look = w.attention
      // Closed for several frames even at 30 Hz. The upward stroke is slower.
      let phase = time - blinkStart
      q.blink = 1 - Self.smooth(phase / 0.115) * (1 - Self.smooth((phase - 0.213) / 0.17))
      if phase >= 0.39 {
        let intervals = [3.06, 2.44, 4.1, 0.62, 3.72, 2.8, 3.5]
        blinkStart += intervals[blinkIndex]
        blinkIndex = (blinkIndex + 1) % intervals.count
      }
      stepFeet(&q, from: old, dt: dt, biped: true)
      keeper = q
      return
    }
    if i == Self.rex {
      q.look = w.attention
      dinosaur = q
      return
    }
    let t = w.mood
    let v = selection[.dinosaur] ? position(Self.rex) - next : Point(0, 3)
    let look = difference(atan2(v.x, v.y), heading)
    q.look =
      w.attention + (1 - q.speed) * (0.21 * sin(t * 1.87) + 0.12 * cos(t * 3.67)) + 0.28 * sin(look)
      * Self.smooth((2.5 - length(v)) / 1.4)
    q.blink =
      1 - 0.91 * max(0, 1 - abs((t / 3.83).truncatingRemainder(dividingBy: 1) - 0.59) / 0.029)
    q.sniff = max(0, cos(t * 1.32)) * (1 - q.speed) * (1 - q.running)
    q.wag = (0.18 + 0.38 * q.speed) * sin(t * (i == 5 ? 8 : 4.5))
    stepFeet(&q, from: old, dt: dt)
    pets[i] = q
  }
  // The paw centres are 0.015 units in front of the four leg pivots in
  // Meadow.blend. Keep the supporting diagonal on the ground in map space.
  struct Foot {
    var x = 0.0, z = 0.0, lift = 0.0
    var yaw = 0.0, startYaw = 0.0
    var position = SIMD2<Double>.zero
    var origin = SIMD2<Double>.zero
  }

  private func stepFeet(_ q: inout Pose, from old: Pose, dt: Double, biped: Bool = false) {
    let s = sin(q.yaw)
    let c = cos(q.yaw)
    let right = Point(c, -s)
    let forward = Point(s, c)
    let delta = Point(q.x - old.x, q.z - old.z)
    let angle = q.yaw - old.yaw
    let moving = hypot(delta.x, delta.y) + abs(angle) * 0.28
    // A quicker trot shortens the support time. Finish the last step on
    // stopping instead of leaving a foot suspended above the grass.
    let stepLength = biped ? 0.202 : 0.165 * q.scale
    let duration = min(biped ? 0.295 : 0.23, stepLength * dt / max(moving, 0.00001))
    if q.swing == 0 && moving > 0.000001 {
      for j in q.feet.indices {
        q.feet[j].origin = q.feet[j].position
        q.feet[j].startYaw = q.feet[j].yaw
      }
      q.swing = 0.00001
    }
    if q.swing > 0 {
      q.swing += dt / duration
      if q.swing >= 1 - 1e-6 { q.swing = 1 }
    }
    let blend = Self.smooth(q.swing)
    for j in q.feet.indices {
      let shoe = Double(AtlasLayout.keeperScale)
      let width = biped ? 0.39 * shoe : 0.117
      let lateral = (j == 0 || j == 3) ? -width : width
      let longitudinal = biped ? 0.15 * shoe : (j.isMultiple(of: 2) ? 0.081 : -0.185)
      let rest = Point(q.x, q.z) + (right * lateral + forward * longitudinal) * q.scale
      var foot = q.feet[j]
      if !old.planted {
        foot.position = rest
        foot.yaw = q.yaw
        foot.startYaw = q.yaw
        foot.origin = rest
      }
      if (biped ? j : j / 2) == q.diagonal && q.swing > 0 {
        let rotation = (right * longitudinal - forward * lateral) * (angle * q.scale)
        let lead = (delta + rotation) * (0.5 * duration / dt)
        foot.position = foot.origin + (rest + lead - foot.origin) * blend
        if biped { foot.yaw = foot.startYaw + (q.yaw - foot.startYaw) * blend }
        foot.lift = sin(.pi * q.swing) * (0.03 + 0.034 * q.speed)
      } else {
        foot.lift = 0
      }
      let offset = (foot.position - rest) / q.scale
      foot.x = offset.x * c - offset.y * s
      foot.z = offset.x * s + offset.y * c
      q.feet[j] = foot
    }
    q.planted = true
    if q.swing >= 1 {
      q.diagonal = 1 - q.diagonal
      q.swing = 0
    }
  }

  // Each dragon shares the meadow's ground clearance. In flight only the
  // launch or landing site is occupied, never the path of its shadow.
  struct Flight {
    var body = Pose()
    var height = 0.0, spread = 0.0, power = 0.0, phase = 0.0
    var tuck = 0.0, pitch = 0.0, bank = 0.0, crouch = 0.0
    var breath = 0.0, inhale = 0.0
    var clock = 0.0
    var airborne: Bool { height > 0.001 }
  }
  var dragon: Flight { sky.dragon }
  var starflare: Flight { ember.dragon }
  var moonwing: Flight { moon.dragon }
  private enum Kind: Int {
    case sky, ember, moon
    var animal: MeadowAnimal {
      switch self {
      case .sky: .skyfin
      case .ember: .starflare
      case .moon: .moonwing
      }
    }
  }
  private let cast: [Flyer]
  private let flyers: [Flyer]
  private var sky: Flyer { cast[Kind.sky.rawValue] }
  private var ember: Flyer { cast[Kind.ember.rawValue] }
  private var moon: Flyer { cast[Kind.moon.rawValue] }

  private final class Flyer {
    var dragon = Flight()
    let kind: Kind
    var fiery: Bool { kind == .ember }
    var id: Int { MeadowWalk.child + 1 + kind.rawValue }
    var onRoute: Bool { activity == .opening || activity == .flying }
    var wait: Double { activity == .strolling ? elapsed - duration : -.infinity }
    private var fireHeading: Double?
    init(seed: UInt64, kind: Kind) {
      self.kind = kind
      flightSeed = seed
    }

    func refresh(in map: MeadowWalk) {
      guard let site = perch, !map.lawn(site, MeadowWalk.rex) else { return }
      fireHeading = nil
      if dragon.airborne {
        perch = nil
        beginFlight(in: map)
      } else {
        placeDragon(in: map)
      }
    }

    private func safeCone(_ angle: Double, in map: MeadowWalk) -> Bool {
      let p = Point(dragon.body.x, dragon.body.z)
      let dir = map.unit(angle)
      let end = p + dir * 2.25
      guard abs(end.x) < 9.05, end.y < MeadowWalk.frontEdge + 0.34, end.y > MeadowWalk.backEdge
      else { return false }
      func inCone(_ point: Point) -> Bool {
        let d = point - p
        let forward = d.x * dir.x + d.y * dir.y
        return forward > 0 && forward < 2.68 && abs(d.x * dir.y - d.y * dir.x) < 0.75
      }
      for j in map.activeWalkers where inCone(map.position(j)) { return false }
      for other in map.flyers where other !== self {
        if let site = other.perch, inCone(site) || map.length(end - site) < 1.25 {
          return false
        }
      }
      return true
    }

    private func directionForBreath(in map: MeadowWalk) -> Double? {
      var best: Double?
      var score = -Double.infinity
      for j in 0..<24 {
        let a = Double(j) * Double.pi / 12
        guard safeCone(a, in: map) else { continue }
        let rank = abs(sin(a)) + 0.52 * cos(a - dragon.body.yaw)
        if rank > score {
          score = rank
          best = a
        }
      }
      return best
    }

    private enum Activity { case strolling, opening, flying, landing, folding }
    private var activity = Activity.strolling
    private var elapsed = 0.0, duration = 0.0
    var perch: Point?
    private var from = Point.zero, controlA = Point.zero, controlB = Point.zero, to = Point.zero
    private var glideStart = 0.0, glideEnd = 0.0, launchHeight = 0.0
    private var groundCourse = 0.0, groundSpeed = 0.0, reconsider = 0.0
    private var flightSeed: UInt64 = 0
    func sample(_ a: Double, _ b: Double) -> Double {
      flightSeed = flightSeed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
      return a + (b - a) * Double(flightSeed >> 11) / 9_007_199_254_740_992
    }

    private func landingSite(near p: Point, in map: MeadowWalk) -> Point? {
      var best = Double.infinity
      var site: Point?
      for _ in 0..<90 {
        let v = Point(
          sample(3.05, 8.27) * (p.x < 0 ? -1 : 1),
          sample(MeadowWalk.backEdge + 0.34, MeadowWalk.frontEdge - 0.1))
        guard map.lawn(v, MeadowWalk.rex, reserve: 0.10), map.clear(v, id, margin: 0.23) else {
          continue
        }
        let score = map.length(v - p) + sample(0, 0.57)
        if score < best {
          site = v
          best = score
        }
      }
      return site
    }

    func placeDragon(in map: MeadowWalk) {
      let start = Point(dragon.body.x, dragon.body.z)
      guard let site = landingSite(near: start, in: map) ?? landingSite(near: -start, in: map)
      else {
        perch = nil
        dragon.height = 1.9
        dragon.spread = 1
        dragon.tuck = 1
        beginFlight(in: map)
        return
      }
      perch = site
      dragon.body.x = site.x
      dragon.body.z = site.y
      dragon.body.planted = false
      dragon.body.scale = 0.94
      dragon.body.yaw = site.x < 0 ? 1.1 : -1.1
      groundCourse = dragon.body.yaw
      activity = .strolling
      switch kind {
      case .sky: duration = sample(3.3, 5.4)
      case .ember: duration = sample(6.3, 7.6)
      case .moon: duration = sample(2.2, 3.1)
      }
      elapsed = 0
    }

    private func beginFlight(in map: MeadowWalk) {
      launchHeight = dragon.height
      from = Point(dragon.body.x, dragon.body.z)
      let sign = (from.x < 0 ? 1.0 : -1.0) * (sample(0, 1) < 0.83 ? 1 : -1)
      to = Point(
        sign * sample(3.6, 7.9), sample(MeadowWalk.backEdge + 1.2, MeadowWalk.frontEdge - 0.6))
      // The control polygon stays inside the same strip of land as the pets.
      let bend = sample(0, 1) > 0.5 ? MeadowWalk.frontEdge - 0.1 : MeadowWalk.backEdge + 0.1
      controlA = Point(from.x * 0.63 + to.x * 0.37, bend)
      controlB = Point(from.x * 0.19 + to.x * 0.81, -bend)
      if from.x * to.x > 0 {
        controlA.x = sign * (abs(from.x) > 5 ? 1.9 : 8.4)
        controlB.x = controlA.x
      }
      duration = max(3.8, map.length(to - from) / 2.42 + 1.25)
      glideStart = duration * sample(0.29, 0.42)
      glideEnd = duration * sample(0.58, 0.74)
      elapsed = 0
      activity = .flying
    }

    func step(_ dt: Double, in map: MeadowWalk, mayLaunch: Bool) {
      let time = map.time
      elapsed += dt
      dragon.clock += dt
      var q = dragon.body
      let before = q
      let p = Point(q.x, q.z)
      let u = min(1, elapsed / duration)
      var power = 0.0
      var tilt = 0.0
      var aim = q.yaw
      var altitude = dragon.height
      var jet = 0.0
      var draw = 0.0
      func charge(_ t: Double) {
        draw = MeadowWalk.smooth((t - 0.24) / 0.45) * (1 - MeadowWalk.smooth((t - 0.73) / 0.25))
        jet = MeadowWalk.smooth((t - 0.80) / 0.27) * (1 - MeadowWalk.smooth((t - 2.02) / 0.42))
      }
      switch activity {
      case .strolling:
        // Face a clear patch before lighting up. Exhale while standing still.
        if fiery && elapsed >= 0.85 && elapsed < 3.85 {
          if fireHeading == nil { fireHeading = directionForBreath(in: map) }
          if let angle = fireHeading {
            aim = angle
            groundSpeed = 0
            altitude = 0
            let t = elapsed - 1.13
            if abs(map.difference(angle, q.yaw)) < 0.30 && safeCone(angle, in: map) {
              charge(t)
            }
            break
          }
        }
        if time >= reconsider {
          var best = -Double.infinity
          for k in 0..<16 {
            let direction = q.yaw + Double(k) * (.pi / 8)
            var room = 0.0
            for j in 1...12 {
              let v = p + map.unit(direction) * (Double(j) * 0.13)
              if !map.lawn(v, MeadowWalk.rex, reserve: 0.08) || !map.clear(v, id, margin: 0.13) {
                break
              }
              room += 0.13
            }
            let score = room + 0.41 * cos(direction - q.yaw) + sample(0, 0.37)
            if score > best {
              best = score
              groundCourse = direction
            }
          }
          reconsider = time + sample(0.63, 1.83)
        }
        aim = groundCourse
        let turn = map.difference(aim, q.yaw)
        let speed = (1 - MeadowWalk.smooth((u - 0.86) / 0.14)) * (0.08 + 0.65 * max(0, cos(turn)))
        groundSpeed += min(dt * 2, max(-dt * 2, speed - groundSpeed))
        let next = p + map.unit(q.yaw) * (dt * groundSpeed)
        if map.lawn(next, MeadowWalk.rex, reserve: 0.04) && map.clear(next, id, margin: 0.23) {
          q.x = next.x
          q.z = next.y
          perch = next
        } else {
          groundSpeed = 0
          reconsider = min(reconsider, time + 0.13)
        }
        altitude = 0
        if u >= 1 && mayLaunch {
          activity = .opening
          elapsed = 0
          duration = 0.83
          groundSpeed = 0
        }
      case .opening:
        dragon.spread = MeadowWalk.smooth(u)
        dragon.crouch = 0.078 * sin(.pi * u)
        power = 0.52 * dragon.spread
        tilt = 0.19 * dragon.spread
        aim = p.x < 0 ? 1.35 : -1.35
        if u >= 1 {
          dragon.body = q
          beginFlight(in: map)
        }
      case .flying:
        let rise = MeadowWalk.smooth(elapsed / 1.28)
        let glide =
          MeadowWalk.smooth((elapsed - glideStart) / 0.43)
          * MeadowWalk.smooth((glideEnd - elapsed) / 0.53)
        power = (0.52 + 0.48 * rise) * (1 - 0.94 * glide)
        tilt = 0.19 * (1 - rise) - 0.075 * glide
        dragon.tuck = MeadowWalk.smooth((altitude + rise * 0.18) / 1.10)
        // Gain clearance vertically before accelerating above the treetops.
        let t = MeadowWalk.smooth((elapsed - 0.55) / (duration - 0.55))
        let a = 1 - t
        let v =
          from * (a * a * a) + controlA * (3 * t * a * a) + controlB * (3 * t * t * a) + to
          * (t * t * t)
        let tangent =
          (controlA - from) * (a * a) + (controlB - controlA) * (2 * t * a) + (to - controlB)
          * (t * t)
        q.x = v.x
        q.z = v.y
        aim = atan2(tangent.x, tangent.y)
        altitude = launchHeight * (1 - rise) + rise * (2.08 + 0.07 * sin(t * 2 * Double.pi))
        if rise > 0.5 { perch = nil }
        if fiery && rise > 0.90 { charge(elapsed - max(1.1, duration * 0.45 - 1.04)) }
        if u >= 1 {
          if let target = landingSite(near: to, in: map) {
            perch = target
            from = to
            to = target
            duration = 2.18 + map.length(to - from) / 2.25
            elapsed = 0
            activity = .landing
          } else {
            // Hover until a landing space opens up.
            elapsed = duration - 0.12
          }
        }
      case .landing:
        let settle = MeadowWalk.smooth((elapsed - duration + 1.38) / 1.38)
        let v = from + (to - from) * MeadowWalk.smooth((elapsed - 0.35) / (duration - 1.30))
        q.x = v.x
        q.z = v.y
        if map.length(to - from) > 0.21 { aim = atan2(to.x - from.x, to.y - from.y) }
        altitude = 2.08 * (1 - settle)
        dragon.tuck = 1 - MeadowWalk.smooth((settle - 0.19) / 0.67)
        power = 1 - 0.48 * settle
        tilt = 0.24 * sin(.pi * settle)
        if u >= 1 {
          activity = .folding
          elapsed = 0
          duration = 0.81
          q.planted = false
        }
      case .folding:
        dragon.spread = 1 - MeadowWalk.smooth(u)
        dragon.crouch = 0.058 * sin(.pi * MeadowWalk.smooth(min(1, u * 2.2)))
        power = 0.52 * dragon.spread
        altitude = 0
        if u >= 1 {
          fireHeading = nil
          activity = .strolling
          duration = sample(5.5, 10.5)
          elapsed = 0
          reconsider = 0
        }
      }
      let ease = 1 - exp(-dt * 19)
      dragon.breath += (jet - dragon.breath) * ease
      dragon.inhale += (draw - dragon.inhale) * ease
      let delta = map.difference(aim, q.yaw)
      q.yaw += min(dt * 3.15, max(-dt * 3.15, delta * (1 - exp(-dt * 8.5))))
      let travel = hypot(q.x - before.x, q.z - before.z)
      let stride = travel + 0.21 * abs(q.yaw - before.yaw)
      if altitude < 0.001 {
        q.stride += stride * 12
        q.speed += (min(1, stride / dt) - q.speed) * min(1, dt * 12)
        map.stepFeet(&q, from: before, dt: dt)
      } else {
        q.planted = false
        q.swing = 0
        q.speed = 0
      }
      dragon.body = q
      // Include the full swept wing radius and the lowest point of a downstroke.
      let gap = AtlasLayout.distanceToLodge(x: q.x, z: q.z)
      let overhead = (AtlasLayout.roofHeight + 0.78) * MeadowWalk.smooth((1.62 - gap) / 0.58)
      dragon.height = max(altitude, overhead)
      if activity == .strolling {
        // Folded wings don't need a moving phase. Time the first downstroke
        // to coincide with the feet leaving the ground.
        dragon.phase = Double.pi / 2 - 0.83 * 2 * Double.pi * (1.53 + 0.86 * 0.26)
      } else {
        dragon.phase += 2 * Double.pi * dt * (1.53 + 0.86 * power)
      }
      dragon.power += (power - dragon.power) * (1 - exp(-dt * 15))
      if activity == .strolling { dragon.power = 0 }
      dragon.pitch += (tilt - dragon.pitch) * (1 - exp(-dt * 8))
      let bank = max(-0.36, min(0.36, -delta)) * min(1, altitude) * min(1, travel / dt)
      dragon.bank += (bank - dragon.bank) * (1 - exp(-dt * 6))
    }
  }
}
