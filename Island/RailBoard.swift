import Foundation

struct RailBoard {
  // S = engine, E = station. B, C and D are the three children.
  private static let layouts = [
    ["..##..#..#..", "S..B...#..#.", ".#..#...C..E", "...#..#..#..", "#....#..#..#"],
    ["##.##.#...#.", "....#.##.#.#", "..##..C..##.", "E........B..", "....#####.#S"],
    [".#....#..#..", ".#.##..#....", "#.#.#.#..C##", "...#.##....E", "S.......B..."],
    ["...#.#...#..", "E#...C#.#.##", "...B#.....#.", "##.#...##..S", ".##..#.#...."],
    [".##...#.#..#", ".#.#.##..##.", "..####B..#.S", "........C...", "E...#..#..#."],
    ["###..##....#", "S....B..##..", ".##.#.....#.", "..###.C#...E", "##.........#"],
    [".###...#...#", "..C.....##..", "E..###...B#.", "...#..##..#.", "..#..##....S"],
    ["#..#...###.#", "..#B.#C....S", ".##.#.##....", "E.....#..#..", ".#..#...#.#."],
    ["#...#....#.#", ".###..##...S", "...##B...###", "E.....#...#.", "##.#C...#..."],
    ["...###.##.#.", "#....#..#.#.", "S..##..#...E", "##....###..#", ".#..B...C..#"],
    ["......#..###", ".#..##....#.", "#..#..#.##..", "#.C.##..B..#", "S........#.E"],
    ["E...#...#...", "#...B....#.S", "..#.##..C#..", "###...##....", "#..#.#...#.."],
    ["S..B#...#..#", "..#......##E", "...#C..#.#..", "##..##......", "#.#.##..#.#."],
    ["..#####.#...", ".#B........#", "#..#.....##.", "E....##.#.#.", "..#....C...S"],
    ["...#.#..C...", "#.B#......#S", "E....##....#", "...#.....#..", "#..###.#.##."],
    ["...#.#.##...", "..#..#.#.##E", "S##...#.##..", "..........B.", "..#.C#...###"],
    ["...#.#.##..E", "S.....#..#..", ".#..#..#..B.", "#.###C....##", "#.#..#.##..."],
    ["#....#....#S", "E...C.#..B..", "..#.#..#.#..", "##...#.....#", "##..#.#...##"],
    ["......C...##", "..#....##...", "E#..#B.....S", ".##.#..##.#.", ".#.##.#....."],
    ["..#.##....#.", "..#.###.....", "..##..#.....", "#.C...#B#.#.", "S.##......#E"],
    ["....#....#.S", "....#.#.#..#", "#.....#...##", "..#.C..#.#.#", "E....#..B.##"],
    [".##..#.#.C..", "##...#.B..#.", "...#....#...", "E......##.#S", ".##...#.#..#"],
    ["#..#.B.##..E", "#.#.....#.#.", "...#..#.....", "S....C.###.#", "#...#.#..#.."],
    ["#####.##..#S", "E......#....", ".....#.#..#.", "#C.##....#.#", "#....B#....#"],
    ["S..#.##.###.", "#.#.##.##...", "#..#...#....", "..#..C..#..E", ".B...##....#"],
    [".#.##....#.E", "S.#...##.#.#", "..#.........", "#..###.#.#.#", ".C..B...#..."],
    ["....#..#.##.", "###...##...E", "S...#.....#.", ".##....#B..#", "...C..#..#.."],
    ["E.#..B..###S", "....#.#...#.", "#.C..#......", "#.##.###.#.#", "...#.#.#.#.."],
    ["E......#...S", "....##..#...", "..#..##..##.", "#.#.#...B...", "...#.#.#.#C."],
    [".#...#...#B.", "##.#..####..", ".#.#.##.##..", "E......C.#.S", "..##........"],
    ["#.C.....#...", "..##..#....S", "E#.##D..#...", "#....##..#.#", ".##....B...."],
    ["##.D.#B.#..#", "...#.#...###", "S#..C.......", "#.#.##..#..E", "...###..#..."],
    [".###..##...#", "....#....C..", "..D.#..#..#.", "E...B#..###.", ".#.....#..#S"],
    ["#...#.C#.#..", "##......D##.", "....##....#.", ".#.B.#...#.#", "E.#.#......S"],
    ["#D..B...##..", "#..####...#.", "S#.#...C.#.#", ".......#..#.", ".##..##.#..E"],
    ["..#.#....#..", "S...B.#D..##", "..#....##...", ".#.#..##...E", "#.#.C....##."],
    ["..#........#", "...#B##.##..", "#D.#.#...#..", "......#...#.", "E.#..#.#C..S"],
    [".#.#........", "S.##.B.##.#E", ".####.#.#.##", "..#......#.#", "#.C...D.#..#"],
    ["..####.#.#..", "##....B..##.", "............", "E.#.#.#C#.#S", "..#D.....##."],
    ["#...B.......", ".#.#.##.#..S", "......D..#.#", "E#..##.#...#", "###..##.C..#"],
    ["E.#..#..B...", "....#.C#....", ".#..#.###.#.", "..#.D...##..", "....#.###.#S"],
    ["....D...#...", "#.##..#B###S", "...#........", "..###....###", "E..##...C..."],
    ["..C.#......S", "E#..#B#..#..", "...#...#..#.", "#..###.#...#", "##...D.###.#"],
    ["#.#.......#.", "....###C#.##", ".##B..#.#..S", "E...##D.....", "..#..#....#."],
    ["S#....##.#.#", ".#...#D..#.E", "..#.....#...", "...C##.....#", "#.#....##.B#"],
    ["....##...C#.", "E.#B##.#..##", "........#..S", ".#...#.#...#", "#..#D...#..."],
    ["..#C..D#....", ".##.#...#.#S", "..#.#.#.#..#", "#........B.#", "E..##..#...#"],
    ["...#C.#..###", "S#......B..E", "#....#....#.", "..##..#.#.#.", ".####.#D...."],
    [".##....#..#.", "#..#.#......", "..#.B#..#.D.", ".....#.C###.", "E.##.###...S"],
    ["#....#.#####", "S...D##.#..#", "#..##..#.#..", ".#......C#.E", "..##B..#...."],
    [".##.........", "#..B#.#....#", "..#.#...#D..", "S#.....#..#E", "##C..#..#.##"],
    ["#C.....##.#.", "#.#.#B.....#", "..##...##..S", "..##D..#.#..", "E....##....#"],
    ["S.#.#..##..E", "#..##.#..#..", ".C.......##.", ".#..#.#.#B..", "#..D.#....#."],
    ["S.##..D##B..", "#....#.#....", ".C.###.#...E", "##..##...#..", ".##.##.....#"],
    ["#.#.........", "..##.##....E", "S.##..##.#.#", "#.#.#.#...D#", "..B..C##..#."],
    ["....#..#.#.#", "...B##.#C...", ".#.#........", ".#..D##..##E", "S#..#...##.."],
    ["...B...##.#.", ".###........", "...#..D##.#.", "S.#C..#..#.E", "###...#....."],
    ["##C.....#.#.", "....#..#....", ".#...D.#....", "E..##.#.###S", "##B........."],
    ["S..##...#..#", ".#...D#.#.#E", ".###.#..#...", ".#.....#..#.", "....C..B..##"],
    ["E........D..", "..###.##.##.", "###......#..", "....C.....#S", "#B....###..#"],
    // 61–70 · 31–32 track segments
    ["..C..#..B...", ".###..#..#.#", ".....###....", "E#D#....#.#S", "#.........##"],
    ["#...#.....##", "..#.....#.D#", "#C###.#.B#.#", ".........E.#", "..##...S#..#"],
    ["B..#C.#..#..", ".......E...#", "#.#...#....#", "....#...##.#", "##.D###.#..S"],
    ["..........##", "#.####.##..#", "S..###.B.#.#", ".....#..##.#", ".D.E.....C.."],
    ["B....#..#.##", "...#..#.#..#", "##.........E", ".###.#C.##..", "S....###..D."],
    ["..#.....##.#", "S#.D.E.#...#", ".##......#..", "....#...###.", "#C.####.B..."],
    [".C####.##..#", ".........B..", ".#..###..##.", ".E..#.#.#.#.", "#..D#S......"],
    [".......#...S", ".#.###...#..", "##.##.#..D..", "......E#.#..", "#..C#..#..B#"],
    ["...D#...S..#", "#.#..#...#.#", "E..#...#...C", ".#B...###...", "##.......#.#"],
    [".....S#...#E", "#.......#...", "#..###.B#...", "#..#....#.#.", "#.D.#.###C.."],
    // 71–80 · 32–33 track segments
    ["#....E.#.D#.", "#.#..###....", "#....#....#.", "...#...#.##.", "B..###.C..#S"],
    ["#..C#...##D.", "##....#..#..", "#....#.#....", "#.#....##...", "...B#S...E##"],
    ["#.#.E.D.###.", "....##......", "#B###..#.#.#", "#.....##..C#", "S........#.#"],
    ["S....#.#C..#", "##.E......##", ".....###...#", ".#....#...D.", "..B##...##.."],
    ["##.##.....#.", ".C....##....", "..#.##....#S", "....##.#...#", "E#.D#..B.#.#"],
    ["###.#...S#D.", "......##.#..", ".#...#####..", ".#.B##..##E.", "C..........."],
    ["...S.....##.", "C....#.#.##.", "#..#B##....D", "##.#.##.....", "#.E.....#..#"],
    ["E.#....S...D", "#..#.#..#...", "B.....#.#.##", "....#.#....#", "..#.C.#.#.##"],
    [".........C..", ".#..#.....##", ".#.B#.###...", ".##.#D....#.", "S#...##.##.E"],
    ["....###.#..S", ".#D##..E..#.", ".....B....C#", ".#.##..#....", "......#####."],
    // 81–90 · 33–35 track segments
    ["##.#......#S", "...#B.......", "##...###..#.", "#C.E..###..#", "....#..D..##"],
    ["#.D#........", "...#..E##B#.", "#.....##...#", "#.....####..", "#C.#.S.....#"],
    ["#B....##..C.", "..###.###..#", "...##......#", ".#..D....#..", "E....#S#...."],
    ["S.#.E......#", "#....###.##.", "..#.#.......", "......#..#.C", ".D#.B###...#"],
    ["#S.##.....B.", ".#.#..##.##.", "....C.....#.", ".#.####.E...", ".D......##.."],
    ["#..##.S#.B..", "...D..#...##", ".###....#.#.", ".#......#...", "....E##...C#"],
    ["...D##....##", ".#.....#.#.#", ".C#..##.....", "...E.###....", "S###.....#B."],
    ["......#S.###", ".E.#.#.#....", "..#.D#.#.#.#", "....##...#..", "C.#....#...B"],
    ["S#.D#....##E", "......#.#...", "..#####.#.##", "..##C...#...", "B..#.......#"],
    ["..B.S.....##", "##....#.#...", "....#.#.###.", "D..#..#.....", "##.E....#.C#"],
    // 91–100 · 35–40 track segments
    ["#.B......#.#", "..####.#..C.", ".##..D..#..#", "....##.#..##", "S..........E"],
    ["............", ".##..#C#.#.D", "..##.#.....#", "#B#...#E#.##", "....#....S.#"],
    ["C.#..S..###.", ".........#..", "...E##.....#", ".#....#.##.#", "##...D#...B#"],
    ["C.....##E...", "..###.......", ".#.#..D###B.", "......#.###S", "##..#......."],
    ["..E.........", "....##..#.#S", "..##.....###", "C.#......#.#", "####.D#.B..."],
    ["#D...#S##.B.", ".....#..#...", "E##...#.....", "..#C#..###..", "#...##.....#"],
    [".#...S.B##D.", "C..##...##..", "....#...#...", ".##.#..##.#E", ".#........#."],
    ["B.###.......", "............", ".#.#E#.##D.#", "..#..#.#.###", "#.C.#......S"],
    [".......#D...", "B.#.##.E..#.", "#.##...##...", "#....#...#..", ".C.###.#...S"],
    ["C.#......#.S", "....#..D.#.#", ".###..#..#.#", "...#.##....B", "##...##E#..."],
  ]
  static var levelCount: Int { layouts.count }
  let columns: Int
  let rows: Int
  let tiles: [Character]
  let station: Int
  let passengers: [Int]
  private(set) var route: [Int]

  init(level: Int, advanced _: Bool) {
    let map = Self.layouts[level]
    let icons = Array(map.joined())
    columns = map[0].count
    rows = map.count
    tiles = icons
    passengers = icons.indices.filter { icons[$0] == "B" || icons[$0] == "C" || icons[$0] == "D" }
    station = icons.firstIndex(of: "E")!
    route = [icons.firstIndex(of: "S")!]
  }

  func childModel(_ i: Int) -> String {
    switch tiles[i] {
    case "B": return "Sunny"
    case "C": return "Poppy"
    default: return "Sky"
    }
  }
  var arrivalOrder: [Int] { route.filter(passengers.contains) }
  var arrived: Bool { route.last == station }
  var missing: [Int] { passengers.filter { !route.contains($0) } }
  var success: Bool { arrived && missing.isEmpty }

  func canExtend(to i: Int) -> Bool {
    guard !arrived, tiles.indices.contains(i), tiles[i] != "#", !route.contains(i) else {
      return false
    }
    let tip = route.last!
    return abs(i / columns - tip / columns) + abs(i % columns - tip % columns) == 1
  }

  @discardableResult
  mutating func extend(to i: Int) -> Bool {
    guard canExtend(to: i) else { return false }
    route.append(i)
    return true
  }

  mutating func undo() {
    if route.count > 1 { route.removeLast() }
  }

  mutating func reset() { route = [route[0]] }
}

extension RailBoard {
  // Search from the actual rail tip. Two paths reaching the same square can
  // still differ in which tracks are occupied and which riders are waiting.
  var hint: Int? {
    guard !arrived else { return nil }
    let occupied = route.reduce(UInt64(0)) { $0 | (1 << $1) }
    let required = passengers.reduce(UInt64(0)) { $0 | (1 << $1) }
    var frontier = [(cell: route.last!, visited: occupied, first: -1)]
    var cursor = 0
    while cursor < frontier.count {
      let node = frontier[cursor]
      cursor += 1
      let i = node.cell
      for j in [i + 1, i - columns, i + columns, i - 1] {
        guard tiles.indices.contains(j), abs(i % columns - j % columns) <= 1, tiles[j] != "#",
          node.visited & (1 << j) == 0
        else { continue }
        let first = node.first == -1 ? j : node.first
        if j == station {
          if node.visited & required == required { return first }
        } else {
          let seen = node.visited | (1 << j)
          frontier.append((j, seen, first))
        }
      }
    }
    return nil
  }

  static let carGap = 1.06
  static let trainScale = 0.77
  static let busScale = 0.89
  // The head has to clear the starting cell before a new coach appears.
  static func coachScale(_ offset: Double) -> Double {
    let u = min(1, max(0, (offset - 0.79) / 0.36))
    return trainScale * u * u * (3 - 2 * u)
  }
  struct Stop {
    let position: Double
    let passenger: Int?
  }
  var stops: [Stop] { stops(bus: false) }
  func stops(bus: Bool) -> [Stop] {
    let end = Double(route.count - 1)
    var stops = [Stop]()
    for (j, child) in arrivalOrder.enumerated() {
      guard let step = route.firstIndex(of: child), Double(step) + 1 <= end else {
        continue
      }
      stops.append(
        Stop(
          position: min(end, Double(step) + (bus ? 0.12 : Self.carGap * Double(j + 1))),
          passenger: child))
    }
    stops.append(Stop(position: end, passenger: nil))
    return stops
  }

  // The tangent of the same quadratic used for the rails steers both cars.
  static let bend = 0.475
  func pose(at progress: Double) -> (point: CGPoint, heading: Double) {
    func centre(_ index: Int) -> CGPoint {
      let cell = route[index]
      return CGPoint(x: Double(cell % columns) + 0.5, y: Double(cell / columns) + 0.5)
    }
    func mix(_ a: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint {
      CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
    }
    guard route.count > 1 else { return (centre(0), route[0] % columns > columns / 2 ? .pi : 0) }
    let p = min(Double(route.count - 1), max(0, progress))
    let i = Int(p.rounded())
    let r = Self.bend
    if i > 0 && i + 1 < route.count && abs(p - Double(i)) < r {
      let c = centre(i)
      let t = (p - Double(i) + r) / (2 * r)
      let a = mix(mix(c, centre(i - 1), r), c, t)
      let b = mix(c, mix(c, centre(i + 1), r), t)
      return (mix(a, b, t), atan2(b.y - a.y, b.x - a.x))
    }
    let j = min(Int(p), route.count - 2)
    let a = centre(j)
    let b = centre(j + 1)
    return (mix(a, b, p - Double(j)), atan2(b.y - a.y, b.x - a.x))
  }
}

/// The renderer and the touch surface share one perspective camera in tile units.
struct TownProjection {
  let columns: Int, rows: Int
  let overhead: Bool
  var azimuth: Double { overhead ? 0 : 0.157 }
  var pitch: Double { (overhead ? 66.0 : 38.5) * .pi / 180 }
  var depth: Double { 1.14 }
  var distance: Double { overhead ? 58 : 32 }
  var shift: Double { overhead ? 0.01 : 0.19 }
  func project(x: Double, z: Double, h: Double = 0) -> CGPoint {
    let u = x * cos(azimuth) - z * sin(azimuth)
    let v = x * sin(azimuth) + z * cos(azimuth)
    let k = 1 - (v * cos(pitch) + h * sin(pitch)) / distance
    return CGPoint(x: (u - shift) / k, y: (v * sin(pitch) - h * cos(pitch)) / k)
  }
  private var corners: [CGPoint] {
    let w = Double(columns) / 2
    let d = Double(rows) * depth / 2
    var pts = [CGPoint]()
    for i in [-1.0, 1] {
      for j in [-1.0, 1] {
        pts.append(project(x: i * (w + 0.16), z: j * (d + 0.16), h: -0.50))
        pts.append(project(x: i * w, z: j * d, h: 0.86))
      }
    }
    return pts
  }
  var span: Double { 2 * corners.map { abs($0.y) }.max()! + 0.06 }
  var across: Double { 2 * corners.map { abs($0.x) }.max()! + 0.08 }
  // Pan in points so the rendered image and touches use exactly the same clipping rectangle.
  func pan(_ p: CGPoint, unit: CGFloat, viewport: CGSize) -> CGPoint {
    let x = max(0, (unit * across - viewport.width) / 2)
    let y = max(0, (unit * span - viewport.height) / 2)
    return CGPoint(x: min(x, max(-x, p.x * unit)), y: min(y, max(-y, p.y * unit)))
  }
  func cell(at point: CGPoint) -> Int? {
    let v = point.y / (sin(pitch) + point.y * cos(pitch) / distance)
    let u = point.x * (1 - v * cos(pitch) / distance) + shift
    let x = u * cos(azimuth) + v * sin(azimuth) + Double(columns) / 2
    let z = (v * cos(azimuth) - u * sin(azimuth)) / depth + Double(rows) / 2
    guard x >= 0, z >= 0, x < Double(columns), z < Double(rows) else { return nil }
    return Int(z) * columns + Int(x)
  }
  func center(_ index: Int, h: Double = 0) -> CGPoint {
    project(
      x: Double(index % columns) + 0.5 - Double(columns) / 2,
      z: (Double(index / columns) + 0.5 - Double(rows) / 2) * depth, h: h)
  }
  func yaw(_ a: Double) -> Double { atan2(-sin(a) * depth, cos(a)) }
}
