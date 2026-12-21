import Foundation

struct Visit: Hashable {
  var cell: Int
  var rescued: Set<Int>
}

struct Dive {
  let cols: Int, rows: Int, start: Int, port: Int
  let rocks: Set<Int>, targets: Set<Int>
  static var count: Int { maps.count }

  init(_ level: Int) {
    let map = Self.maps[level]
    let cells = Array(map.joined())
    cols = map[0].count
    rows = map.count
    start = cells.firstIndex(of: "S")!
    port = cells.firstIndex(of: "P")!
    rocks = Set(cells.indices.filter { cells[$0] == "#" })
    targets = Set(cells.indices.filter { cells[$0] == "F" })
  }

  func adjacent(to cell: Int, direction: Int) -> Int? {
    guard (0..<4).contains(direction), (0..<(cols * rows)).contains(cell) else { return nil }
    let x = cell % cols + [0, 1, 0, -1][direction]
    let y = cell / cols + [-1, 0, 1, 0][direction]
    guard (0..<cols).contains(x), (0..<rows).contains(y) else { return nil }
    return y * cols + x
  }

  func step(_ v: Visit, _ direction: Int) -> Visit? {
    guard let n = adjacent(to: v.cell, direction: direction), !rocks.contains(n) else { return nil }
    var next = v
    next.cell = n
    if targets.contains(n) { next.rescued.insert(n) }
    return next
  }

  func done(_ v: Visit) -> Bool { v.cell == port && v.rescued == targets }

  // S launch, F fish, P port, # reef. Shortest rescues increase from 6 to 36 moves.
  private static let maps: [[String]] = [
    // 1–10 · 5 × 3
    ["..#..", "S.#.P", "..F.."],
    ["S..#.", "..F..", "..#.P"],
    [".F..#", "S...P", "#..#."],
    ["S....", ".F.#.", "....P"],
    ["S.F..", "...#.", ".#..P"],
    ["S.#.#", ".#F.P", "....."],
    [".#..F", "S....", "....P"],
    ["..F..", "S...#", ".#..P"],
    ["S.##.", "...#P", "..F.."],
    ["..F.#", "....P", "S...."],
    // 11–20 · 6 × 3
    [".##..#", ".....P", "S#..F."],
    ["#.F...", "...#.P", "S#.##."],
    ["#.....", "S.#F..", "....#P"],
    ["...#.P", "S#.#..", "...F.#"],
    [".#....", "S..#F.", "##.#.P"],
    ["S..#..", "......", ".#F#.P"],
    ["S.#.#P", "......", ".#.F.#"],
    ["S#...P", "...#.#", "F.#..#"],
    ["S..#.P", ".....#", "...#F."],
    ["F.#.#.", "......", "S##..P"],
    // 21–30 · 6 × 4
    ["S..###", ".###.F", "....F.", "...#.P"],
    ["#F.F.P", "##....", "......", "S.#.#."],
    ["##....", "#F.##P", "S.....", "..#..F"],
    ["..F...", "...#.F", "S#.##.", "##.#.P"],
    ["F..##.", "..#.#.", ".F#...", "S....P"],
    ["#F.F..", "##..#P", "...#..", "S.#..."],
    ["#.#...", "S...#.", ".##.#.", "F#.F.P"],
    ["S#..F#", ".....#", "F#....", ".#...P"],
    ["S.###.", ".....P", "F#....", ".F#.#."],
    ["##F.#.", "..#...", ".#..#P", "S..F.#"],
    // 31–40 · 7 × 4
    ["#.....P", "S...##.", "#.#..F.", "F....##"],
    ["..##F#P", "S###...", ".....F.", ".#...#."],
    ["#..F###", ".#..##.", "S.#.F#.", "......P"],
    [".F...#.", "..#..#P", "S..#...", "##...F#"],
    [".#F.#.#", "...#..P", "##.#.#.", "S.F...."],
    [".F##.#.", "S#....P", ".....#.", ".##F.##"],
    ["..#...P", ".F..#..", "S..##..", "..##.F#"],
    ["S#..##.", "......F", "##..###", "....F.P"],
    [".F....#", "#...#..", "#.#F#.P", "S.#.#.#"],
    [".....##", "....#F.", "S#....#", ".F#.#.P"],
    // 41–50 · 8 × 4
    ["F.F#.#.P", "..#..#..", ".F.....#", "S#.###.."],
    ["S......F", "#.#..#.#", "#F.F#..#", "#.#.#..P"],
    [".#...#F.", "S...F...", "#.#.#.#P", "F...#..#"],
    [".###...F", "S#..##..", ".##F.#.P", "....F..."],
    ["###F...#", "##.#.F#P", "......#.", "S.F.#..."],
    ["S...##.P", "..#F.#.#", "F...#...", "##.....F"],
    ["S#......", "...#F...", "#..#.#.P", "##F#.F.#"],
    ["....F.F#", "..#..##.", "#.#....P", "S.F#.###"],
    ["S....#.F", "..##....", "....F#.#", "##..#F.P"],
    [".F#..##.", ".#.F###.", ".......P", "S.F...##"],
    // 51–60 · 8 × 5
    ["...##F.#", "S.#F.#..", "#.......", "..#F##.P", "..####.."],
    [".#..F.F#", "S....###", "#..#.#..", "..F#...P", ".....#.#"],
    ["#.###..P", "..#....#", "......##", "S..F#...", "..F###.F"],
    [".F##...#", "#.F#.##.", ".F.#.##.", ".##..#.P", "S......."],
    [".F#.#..P", ".#F...##", ".#.#..#.", "...F###.", "S......."],
    ["S...F#.F", "....##..", "F##.#..P", "..#...#.", "..#.###."],
    ["#...##.F", "S....F.#", "..#.###.", "#.F.##..", "##.....P"],
    ["F#..#.##", ".#F....P", "S..#....", ".####...", ".#.F...."],
    ["##..F#F.", "#...#..#", "#..#...P", "....F..#", "S#.#...#"],
    ["S.##...F", ".....###", ".F.F#.##", "..#...##", "##.....P"],
    // 61–70 · 8 × 5 · 4 fish
    ["#F..#P..", "S.#...##", ".#.....#", "..F#.#.F", ".#...F##"],
    ["####.###", "..P..F##", "#....#.F", "F..F.#.#", "#S#....."],
    [".F#..##S", "#..#.##.", ".#.P....", ".F.#.##.", ".#.F.#.F"],
    [".F#...F.", ".#.S###.", ".......F", ".F####..", "...P.#.."],
    ["#.F....#", "#####.#.", "#F##....", "P...F#.S", "#..##F.."],
    ["F.....P.", ".#.F...#", "#...##.F", "..#.S.##", ".F#.#..."],
    ["F#.....F", ".#..#..#", ".#.#...F", "...###.#", "F.P...S#"],
    ["##.F#..#", "...#F#..", "#.#.....", "S..F..#F", "...#.P#."],
    ["#..#F.#P", "F#......", "...#.#F#", "S###...#", "#F.....#"],
    [".......S", ".F#....#", ".##...P.", "....#...", "##F##F#F"],
    // 71–80 · 9 × 5 · 4 fish
    ["S...###.F", ".###.#...", "F......##", ".#F##..#F", ".#..#P..."],
    [".#F..#F.#", "S.#P..#.#", "#..##....", "F....F#..", ".#....#.."],
    ["P..##...#", "##..##F.S", "..#.#F.##", ".....#...", "F#.#...F#"],
    [".#.P.##F.", "....#.S..", "F##F....#", "..#.###..", "#..#F...#"],
    ["P....#F..", "..F#.##..", "#.#####..", "F.......#", "...#S...F"],
    ["#.#...F..", "F...###.#", ".#.#.P...", "#....#.#S", ".F.#..F.#"],
    ["....#.#..", "F....F#.F", ".##.#...#", "#...S....", "F.##...#P"],
    ["F..#F##.F", ".F.#..#.#", ".#.#.....", "S..#...#.", "#.....P.."],
    ["F#F..F.#S", "..##.....", "#.....##.", "....#..#.", ".P#..#.F."],
    ["F.......#", "##.P.#F##", "S..#.....", "##.#..#..", "F..##F..."],
    // 81–90 · 9 × 5 · 5 fish
    ["#S...#..F", "...#..F..", ".#F.#....", "F###..##.", ".##..P.#F"],
    [".F..#.F.S", "##.#.##..", "F.....F.#", "..##.#...", "..F....#P"],
    ["#.#P...F.", "....F...#", ".###..#..", "F#....F#S", ".#.F##..."],
    [".#P......", "F.###..#F", "#.F..S..#", ".....#...", "#F##..F##"],
    ["#...S.##.", "..#F#.F#F", "F##.#.##.", ".##F#....", ".P....##."],
    ["P.#..#..F", "..F#S..##", "F.....#..", "#F#.#....", "#.####.#F"],
    ["#F.#F..#F", "....##...", ".#.....#.", "F.##.#F#.", "#...P..#S"],
    [".F#...F..", ".#F#.#.#.", "...#...P.", "S..##.##.", "#...F.#F."],
    ["...#F#...", "F#...#..S", "#..F....#", "..#.#....", ".P#.F.##F"],
    ["S.#F.#..F", "#......##", ".P...#.##", "#...F#.#.", "F.##....F"],
    // 91–100 · 10 × 5 · 5 fish
    ["...F.#...#", "##..F..###", "F..###...S", "#.#F##..##", "P.#......F"],
    ["..F.P...#.", "S....F#...", "##.#..#.#F", "......##.#", ".##F#..F.."],
    [".F.#F#..F.", "..##....#.", "#..#...#F.", "S#...#....", ".....#P#F#"],
    ["F#..F##.F.", "..#S.F..#.", "#.#.#.#...", "#.......#F", "..##P.##.."],
    [".F.....#.F", ".#####....", "#F......P.", "....##F##.", "S#...#.##F"],
    [".#...##...", ".F#.F#F#S#", ".##F...#..", ".....#....", "...#...P#F"],
    [".....#..F#", "..F#.#.##.", ".###.....F", "S.....#F#.", "##P.#...F#"],
    ["....F###P#", "F###.##...", "...S....#.", ".##...###.", ".F##F.#..F"],
    ["F...P.##.F", ".#.###.#.#", "##...#F#.#", "...#......", "#S....F..F"],
    ["#......P.#", "..#..##...", "F#F.#F.###", "#.........", "F.#F.##.#S"],
  ]
}

/// The plotted path includes the launch cell. Only steps before cursor have actually been sailed.
struct DiveBoard {
  let chart: Dive
  private(set) var path: [Visit]
  private var state = Plan()
  private var history: [Plan] = []

  private struct Plan: Codable {
    var level = 0
    var steps: [Int] = []
    var cursor = 0
    // Earlier plans contain ordinary steps only. Preserve them when resuming.
    var drift: Set<Int>? = []
  }

  // A pearl is a side trip. Only consider cells reachable before completing the rescue.
  let pearl: Int
  var hasPearl: Bool { path.prefix(cursor + 1).contains { $0.cell == pearl } }
  var pearlKey: String { "island.pearls.\(level)" }
  var bestKey: String { "island.sea.best.\(level)" }
  func finish(in d: UserDefaults = .standard) {
    guard won else { return }
    if hasPearl { d.set(true, forKey: pearlKey) }
    let old = d.integer(forKey: bestKey)
    if old == 0 || cursor < old { d.set(cursor, forKey: bestKey) }
  }
  private static func treasure(_ map: Dive) -> Int {
    var queue = [map.start]
    var seen = Set(queue)
    var index = 0
    while index < queue.count {
      let current = queue[index]
      index += 1
      for d in 0..<4 {
        guard let n = map.adjacent(to: current, direction: d), n != map.port,
          !map.rocks.contains(n), seen.insert(n).inserted
        else { continue }
        queue.append(n)
      }
    }
    // Return to the launch square before setting out on the regular rescue.
    let options = queue.dropFirst().filter { !map.targets.contains($0) }
    return options.first(where: { cell in
      (0..<4).compactMap { map.adjacent(to: cell, direction: $0) }.filter {
        !map.rocks.contains($0)
      }.count == 1
    }) ?? options.first ?? -1
  }
  init(level: Int) {
    let map = Dive(level)
    pearl = Self.treasure(map)
    state.level = level
    chart = map
    path = [Visit(cell: map.start, rescued: [])]
  }

  var level: Int { state.level }
  var steps: [Int] { state.steps }
  var cursor: Int { state.cursor }
  var visit: Visit { path[cursor] }
  var won: Bool { chart.done(visit) }
  var canUndo: Bool { (!history.isEmpty || !steps.isEmpty) && !won }
  var goals: Set<Int> {
    let missing = chart.targets.subtracting(visit.rescued)
    return missing.isEmpty ? [chart.port] : missing
  }

  struct Trail: Equatable {
    let from, to, previous, direction: Int
    let fraction: Double
  }

  // Sample each fish's position along the path rather than cutting across a reef at corners.
  func trail(for fish: Int, progress: Double, joining: Double = 1) -> Trail? {
    guard visit.rescued.contains(fish), let arrival = path.firstIndex(where: { $0.cell == fish })
    else { return nil }
    let rank = path[arrival].rescued.count - 1
    // A newly rescued fish swims from its own bubble into line along the
    // route. Older companions keep their places while the hull waits.
    let fraction = arrival == cursor ? min(1, max(0, joining)) : 1
    let lag = (0.74 + Double(rank) * 0.87) * fraction
    let distance = min(Double(path.count - 1), Double(cursor) + progress)
    let position = max(0, distance - lag)
    let i = min(path.count - 2, Int(position))
    return Trail(
      from: path[i].cell, to: path[i + 1].cell,
      previous: steps[max(0, i - 1)], direction: steps[i], fraction: position - Double(i))
  }

  var conflict: Int? { path.count <= steps.count ? path.count - 1 : nil }
  var tip: Visit { path.last! }
  var ready: Bool { chart.done(tip) }
  var canSail: Bool { cursor + 1 < path.count && !won }

  // Each marked cell has one safe exit. No exit leads to another current.
  private static let flowCharts: [[Int: Int]] = [
    [:],
    [:],
    [:],
    [:],
    [:],
    [13: 0],
    [8: 1],
    [6: 1],
    [5: 1],
    [0: 1],
    [15: 1],
    [10: 1],
    [2: 1],
    [12: 1],
    [16: 1],
    [7: 1],
    [16: 0],
    [13: 0],
    [7: 1],
    [1: 2],
    [10: 1, 17: 2],
    [4: 1, 12: 1],
    [14: 1, 21: 1],
    [1: 1, 5: 2],
    [6: 0, 7: 2],
    [16: 1, 19: 0],
    [15: 2, 22: 1],
    [2: 1, 17: 2],
    [9: 1, 16: 3],
    [14: 1],
    [17: 1, 23: 1],
    [12: 1, 17: 1],
    [9: 1, 21: 1],
    [8: 0, 18: 2],
    [20: 0, 26: 1],
    [17: 2, 25: 0],
    [13: 0, 15: 0],
    [2: 1, 17: 2],
    [2: 1, 13: 2],
    [1: 2, 9: 1],
    [6: 1, 8: 0, 9: 2],
    [9: 2, 11: 0, 18: 1],
    [11: 1, 17: 2, 27: 0],
    [15: 2, 20: 2, 22: 0],
    [12: 0, 25: 1, 27: 0],
    [8: 2, 17: 1, 30: 1],
    [17: 1, 28: 1, 30: 0],
    [8: 0, 11: 0, 12: 2],
    [9: 2, 15: 3, 18: 1],
    [17: 2, 18: 0, 19: 1],
    [0: 2, 12: 2, 15: 2],
    [3: 1, 12: 2, 17: 1],
    [14: 0, 25: 2, 26: 1],
    [18: 3, 30: 1, 39: 3],
    [21: 0, 25: 1, 34: 3],
    [2: 1, 9: 0, 14: 1],
    [9: 1, 19: 2, 34: 1],
    [20: 1, 22: 0, 38: 0],
    [17: 0, 18: 2, 20: 1],
    [16: 1, 18: 1, 28: 1],
    [2: 1, 18: 2, 28: 0, 35: 1],
    [11: 3, 26: 1, 28: 0, 35: 1],
    [34: 0, 36: 3],
    [4: 1, 7: 2, 19: 3, 22: 3],
    [30: 0, 33: 1, 39: 3],
    [3: 2, 10: 0, 13: 1, 24: 2],
    [3: 2, 5: 3, 18: 2, 30: 0],
    [28: 0, 29: 2, 32: 0, 33: 1],
    [13: 0, 20: 2, 29: 1, 37: 3],
    [3: 3, 23: 3, 24: 1, 27: 0],
    [7: 2, 17: 0, 32: 0, 33: 2],
    [4: 3, 26: 3, 31: 1, 44: 0],
    [7: 2, 18: 1],
    [2: 1, 8: 3, 17: 3, 24: 3],
    [1: 3, 17: 0, 32: 3, 41: 1],
    [24: 3, 28: 1, 38: 3, 40: 1],
    [13: 1, 21: 0, 24: 1, 40: 1],
    [23: 1, 29: 2, 31: 0, 33: 2],
    [13: 2, 14: 0, 26: 2, 32: 0],
    [4: 1, 13: 3, 24: 3, 31: 0],
    [7: 1, 16: 2, 17: 2, 24: 3, 31: 2],
    [19: 3, 23: 3, 27: 1, 40: 1, 42: 0],
    [5: 2, 16: 0, 22: 0, 23: 2, 26: 3],
    [15: 0, 21: 3, 30: 1, 33: 0, 40: 1],
    [9: 2, 21: 0, 23: 2, 36: 1, 41: 3],
    [9: 0, 10: 2, 25: 2, 26: 2],
    [9: 2, 12: 3, 22: 3, 28: 2, 39: 1],
    [8: 2, 15: 0, 19: 1, 22: 0, 29: 2],
    [6: 2, 12: 3, 25: 2, 32: 2, 39: 0],
    [12: 0, 14: 1, 24: 2, 30: 3, 40: 0],
    [4: 2, 13: 0, 36: 0, 37: 2],
    [0: 1, 14: 2, 22: 2, 25: 0, 34: 1],
    [9: 2, 16: 1, 29: 3, 33: 1, 37: 3],
    [7: 1, 9: 2, 16: 1, 28: 3, 35: 3],
    [8: 1, 17: 1, 19: 2, 22: 1, 33: 2],
    [13: 2, 24: 0, 29: 2, 34: 2, 45: 1],
    [2: 1, 4: 2, 11: 1, 25: 1, 43: 3],
    [0: 1, 3: 1, 22: 3, 24: 2, 35: 0],
    [35: 3, 39: 3, 42: 1, 44: 1, 48: 1],
    [8: 3, 14: 3, 17: 1, 26: 3, 44: 3],
  ]
  var currents: [Int: Int] { Self.flowCharts[level] }
  func isDrift(_ index: Int) -> Bool { state.drift?.contains(index) == true }
  var commandIndices: [Int] { steps.indices.filter { !isDrift($0) } }
  enum Trace: Equatable {
    case edge, upstream
    case added, unchanged
    case blocked(Int)
    case full
  }

  var throughNextCell: Bool {
    guard cursor + 2 < path.count, steps[cursor + 1] == steps[cursor] else { return false }
    let next = path[cursor + 1]
    return visit.rescued == next.rescued && !chart.done(next)
  }

  // Only the player picks turns. A blue stream contributes one additional,
  // visible leg; rescue, animation and undo all use the same expanded route.
  private func leg(from point: Visit, direction: Int) -> (Visit, Int?)? {
    guard let first = chart.step(point, direction) else { return nil }
    guard let drift = currents[first.cell] else { return (first, nil) }
    guard let end = chart.step(first, drift), end.cell != point.cell else { return nil }
    return (end, drift)
  }

  mutating func steer(_ direction: Int) -> Trace {
    guard !won, !ready, (0..<4).contains(direction) else { return .unchanged }
    guard let n = chart.adjacent(to: tip.cell, direction: direction) else { return .edge }
    if chart.rocks.contains(n) { return .blocked(n) }
    guard let (_, drift) = leg(from: tip, direction: direction) else { return .upstream }
    let end = path.count - 1
    guard end + (drift == nil ? 1 : 2) <= 64 else { return .full }
    remember()
    state.steps = Array(steps.prefix(end))
    state.drift = (state.drift ?? []).filter { $0 < end }
    state.steps.append(direction)
    if let drift {
      state.drift?.insert(state.steps.count)
      state.steps.append(drift)
    }
    plot()
    return .added
  }

  // Search only when sonar is requested. The user still has to choose a direction.
  func nextCommand(includingPearl: Bool = false) -> Int? {
    guard !ready else { return nil }
    struct Node: Hashable {
      let visit: Visit
      let treasure: Bool
    }
    let root = Node(visit: tip, treasure: !includingPearl || path.contains { $0.cell == pearl })
    var seen = Set([root])
    var queue = [(root, -1)]
    var i = 0
    while i < queue.count {
      let (node, first) = queue[i]
      i += 1
      for d in 0..<4 {
        guard let (visit, _) = leg(from: node.visit, direction: d) else { continue }
        let next = Node(visit: visit, treasure: node.treasure || visit.cell == pearl)
        guard seen.insert(next).inserted else { continue }
        let command = first < 0 ? d : first
        if chart.done(visit) {
          if next.treasure { return command }
          continue
        }
        queue.append((next, command))
      }
    }
    return nil
  }

  // An out-of-bounds move must not appear on the opposite edge as a reef.
  var reef: Int? {
    guard let conflict else { return nil }
    return chart.adjacent(to: path[conflict].cell, direction: steps[conflict])
  }

  private mutating func plot() {
    var point = Visit(cell: chart.start, rescued: [])
    path = [point]
    for direction in steps {
      guard let next = chart.step(point, direction) else { break }
      path.append(next)
      point = next
    }
  }

  private mutating func remember() {
    history.append(state)
    if history.count > 80 { history.removeFirst() }
  }

  @discardableResult
  mutating func put(_ direction: Int, replacing index: Int? = nil) -> Bool {
    guard !won, (0..<4).contains(direction) else { return false }
    if let index {
      guard steps.indices.contains(index), steps[index] != direction else { return false }
      remember()
      state.steps[index] = direction
      state.cursor = min(index, cursor)
    } else {
      guard steps.count < 64 else { return false }
      remember()
      state.steps.append(direction)
    }
    plot()
    return true
  }

  @discardableResult
  mutating func clear() -> Bool {
    guard !won, !steps.isEmpty else { return false }
    remember()
    state = Plan(level: level)
    plot()
    return true
  }

  @discardableResult
  mutating func undo() -> Bool {
    guard canUndo else { return false }
    if let previous = history.popLast() {
      // A later trial may have sailed part of the old route since this edit.
      let shared = zip(steps.prefix(cursor), previous.steps).prefix(while: { $0 == $1 }).count
      state = previous
      state.cursor = max(shared, previous.cursor)
    } else {
      // Only the current plan is persisted. Reopened plans can still be shortened.
      let last = steps.count - 1
      if isDrift(last) {
        state.drift?.remove(last)
        state.steps.removeLast()
      }
      state.steps.removeLast()
      state.cursor = min(cursor, steps.count)
    }
    plot()
    return true
  }

  @discardableResult
  mutating func advance() -> Bool {
    guard !won, cursor + 1 < path.count else { return false }
    state.cursor += 1
    return true
  }

  private static func key(_ level: Int) -> String { "island.dive.plan.v2.\(level)" }

  func save(to defaults: UserDefaults = .standard) {
    // The host keeps completion records, so a finished chart is ready for another run.
    if won || steps.isEmpty {
      defaults.removeObject(forKey: Self.key(level))
    } else if let data = try? JSONEncoder().encode(state) {
      defaults.set(data, forKey: Self.key(level))
    }
  }

  static func load(level: Int, from defaults: UserDefaults = .standard) -> Self {
    var board = Self(level: level)
    guard let data = defaults.data(forKey: key(level)),
      let plan = try? JSONDecoder().decode(Plan.self, from: data),
      plan.level == level, plan.steps.count <= 64,
      plan.steps.allSatisfy({ (0..<4).contains($0) })
    else { return board }
    board.state = plan
    board.plot()
    board.state.drift = (plan.drift ?? []).filter { i in
      i > 0 && i < board.steps.count && i < board.path.count
        && board.currents[board.path[i].cell] == board.steps[i]
    }
    if !board.path.indices.contains(plan.cursor) || board.won { board.state.cursor = 0 }
    return board
  }
}

/// Cubic interpolation with matched speed at adjacent straight segments.
struct SailLeg {
  let start: Date
  let entering: Bool
  let leaving: Bool
  static let seconds = 0.33
  func progress(_ time: Date) -> Double {
    let u = max(0, min(1, time.timeIntervalSince(start) / Self.seconds))
    let v = 1 - u
    return u * u * (3 - 2 * u) + (entering ? u * v * v : 0) - (leaving ? u * u * v : 0)
  }
}
