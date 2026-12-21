import Foundation

@main enum RailTests {
  // Independent BFS over flat tiles. Never accept a wrap between the two ends of a row.
  static func shortestPaths(_ board: RailBoard) -> [[Int]] {
    var paths = [[board.route[0]]]
    var solutions = [[Int]]()
    var cursor = 0
    let w = board.columns
    while cursor < paths.count {
      let path = paths[cursor]
      cursor += 1
      if let best = solutions.first, path.count > best.count { break }
      let tip = path.last!
      if tip == board.station {
        if board.passengers.allSatisfy(path.contains) { solutions.append(path) }
        continue
      }
      for next in [tip + 1, tip - w, tip + w, tip - 1] {
        guard board.tiles.indices.contains(next), board.tiles[next] != "#",
          abs(tip % w - next % w) <= 1, !path.contains(next)
        else { continue }
        paths.append(path + [next])
      }
    }
    return solutions
  }

  // Mirroring a board or swapping the passenger artwork does not make a new puzzle.
  static func signature(_ board: RailBoard) -> String {
    let w = board.columns
    let h = board.rows
    return (0..<4).map { flip in
      let icons = board.tiles.indices.map { i -> Character in
        let row = flip & 1 == 0 ? i / w : h - 1 - i / w
        let col = flip & 2 == 0 ? i % w : w - 1 - i % w
        let icon = board.tiles[row * w + col]
        return icon == "C" || icon == "D" ? "B" : icon
      }
      return String(icons)
    }.min()!
  }

  static func main() {
    for n in 0..<RailBoard.levelCount {
      let board = RailBoard(level: n, advanced: false)
      for low in [true, false] {
        let layout = TownProjection(columns: board.columns, rows: board.rows, overhead: low)
        precondition(layout.cell(at: CGPoint(x: -10, y: 0)) == nil)
        for i in board.tiles.indices {
          for viewport in [CGSize(width: 640, height: 305), CGSize(width: 894, height: 580)] {
            let center = layout.center(i)
            let unit = min(viewport.width / layout.across, viewport.height / layout.span) * 1.8
            let pan = layout.pan(center, unit: unit, viewport: viewport)
            for j in [i, i + 1, i - 1, i + 12, i - 12]
            where board.tiles.indices.contains(j) && abs(j % 12 - i % 12) <= 1 {
              let position = layout.center(j)
              let touch = CGPoint(
                x: position.x * unit - pan.x + viewport.width / 2,
                y: position.y * unit - pan.y + viewport.height / 2)
              precondition(
                touch.x >= 15 && touch.y >= 15 && touch.x <= viewport.width - 15
                  && touch.y <= viewport.height - 15)
              let world = CGPoint(
                x: (touch.x - viewport.width / 2 + pan.x) / unit,
                y: (touch.y - viewport.height / 2 + pan.y) / unit)
              precondition(layout.cell(at: world) == j)
            }
          }
          for x in [-0.42, 0, 0.42] {
            for y in [-0.42, 0, 0.42] {
              let p = layout.project(
                x: Double(i % board.columns) + 0.5 - Double(board.columns) / 2 + x,
                z: (Double(i / board.columns) + 0.5 - Double(board.rows) / 2 + y) * layout.depth)
              precondition(layout.cell(at: p) == i)
              precondition(abs(p.x) < layout.across / 2 && abs(p.y) < layout.span / 2)
            }
          }
        }
        for a in stride(from: -Double.pi, through: Double.pi, by: 0.025) {
          let angle = layout.yaw(a)
          precondition(abs(sin(angle) * cos(a) + cos(angle) * sin(a) * layout.depth) < 0.00001)
        }
      }
    }

    precondition(RailBoard.levelCount == 100)
    for advanced in [false, true] {
      var distinct = Set<String>()
      var wallMasks = [UInt64]()
      var orders = Set<String>()
      var lastDistance = 0
      for index in 0..<RailBoard.levelCount {
        var map = RailBoard(level: index, advanced: advanced)
        precondition(distinct.insert(signature(map)).inserted)
        precondition(map.tiles == RailBoard(level: index, advanced: !advanced).tiles)
        precondition(
          map.columns == 12 && map.rows == 5 && map.passengers.count == (index < 30 ? 2 : 3))
        precondition(
          map.tiles.filter { $0 == "S" }.count == 1 && map.tiles.filter { $0 == "E" }.count == 1)
        let solutions = shortestPaths(map)
        guard let path = solutions.first else {
          fatalError("Unsolvable advanced=\(advanced) level=\(index)")
        }
        let distance = path.count - 1
        precondition(distance >= 12 && distance >= lastDistance)
        let walls = map.tiles.indices.filter { map.tiles[$0] == "#" }
        let mask = walls.reduce(UInt64(0)) { $0 | (1 << $1) }
        if index >= 60 {
          precondition(distance >= 31 && solutions.count == 1)
          orders.insert(String(path.filter(map.passengers.contains).map { map.tiles[$0] }))
          // Reject near-identical streets even if endpoints or passengers change.
          precondition(wallMasks.allSatisfy { ($0 ^ mask).nonzeroBitCount >= 14 })
        }
        for flip in 0..<4 {
          var reflected: UInt64 = 0
          for i in walls {
            let row = flip & 1 == 0 ? i / 12 : 4 - i / 12
            let col = flip & 2 == 0 ? i % 12 : 11 - i % 12
            reflected |= 1 << (row * 12 + col)
          }
          wallMasks.append(reflected)
        }
        lastDistance = distance
        var guided = map
        for _ in map.tiles.indices where !guided.success {
          guard let next = guided.hint else { fatalError("Hint led into a dead end") }
          precondition(guided.extend(to: next))
        }
        precondition(guided.success && guided.route.count == path.count)
        for i in 1..<guided.route.count {
          let pose = guided.pose(at: Double(i) - 0.5)
          let d = guided.route[i] - guided.route[i - 1]
          precondition(abs(cos(pose.heading) - Double(d % guided.columns)) < 1e-6)
          precondition(abs(sin(pose.heading) - Double(d / guided.columns)) < 1e-6)
        }
        // Conservative horizontal envelopes of the exported engine, open car and bus.
        // Sample the complete guided route, including each new car leaving the depot.
        for tick in 0...((guided.route.count - 1) * 40) {
          let progress = Double(tick) / 40
          var bodies: [(Double, Double, Double)] = []
          for j in 0...guided.passengers.count {
            let offset = progress - RailBoard.carGap * Double(j)
            let scale = j == 0 ? RailBoard.trainScale : RailBoard.coachScale(offset + RailBoard.carGap)
            if scale == 0 { continue }
            let pos = guided.pose(at: offset).point
            let x = pos.x, z = pos.y * 1.14
            let r = (j == 0 ? 0.58 : 0.425) * scale
            for (a, b, other) in bodies {
              precondition(hypot(x - a, z - b) > r + other, "coach overlap at \(progress)")
            }
            bodies.append((x, z, r))
            if j == 0 {
              for wall in walls {
                let dx = x - Double(wall % 12) - 0.5
                let dz = z - (Double(wall / 12) + 0.5) * 1.14
                precondition(hypot(dx, dz) > 0.75 * RailBoard.busScale + 0.32, "tree overlap")
              }
            }
          }
        }
        let shuttle = guided.stops(bus: true)
        precondition(shuttle.compactMap(\.passenger) == guided.arrivalOrder)
        precondition(shuttle.last?.position == Double(guided.route.count - 1))
        for stop in shuttle.dropLast() {
          precondition(guided.route[Int(stop.position)] == stop.passenger)
        }
        let stops = guided.stops
        precondition(stops.count == guided.passengers.count + 1)
        precondition(
          stops.last?.passenger == nil && stops.last?.position == Double(guided.route.count - 1))
        for (j, stop) in stops.dropLast().enumerated() {
          precondition(
            guided.route[Int((stop.position - RailBoard.carGap * Double(j + 1)).rounded())]
              == stop.passenger)
        }
        for cell in path.dropFirst() {
          precondition(!map.success)
          precondition(map.extend(to: cell))
        }
        precondition(map.success && map.arrived && map.missing.isEmpty)
        precondition(!map.extend(to: path[path.count - 2]))
        map.undo()
        precondition(!map.success && map.route == Array(path.dropLast()))
      }
      precondition(lastDistance == 40 && distinct.count == RailBoard.levelCount)
      precondition(orders.count == 6)
    }
    var map = RailBoard(level: 0, advanced: false)
    precondition(!map.extend(to: -1) && !map.extend(to: 60) && !map.extend(to: 14))
    precondition(map.extend(to: 13))
    map.undo()
    precondition(map.route == [12])
    precondition(map.extend(to: 24))
    map.reset()
    precondition(map.route == [12] && map.missing.count == 2)
    for cell in [13, 14, 15, 16, 17, 18, 30, 31, 32, 33, 34, 35] {
      precondition(map.extend(to: cell))
    }
    precondition(map.success && map.stops.compactMap(\.passenger) == [15, 32])
    print("PASS 100 distinct 5 x 12 boards, all six pickup orders, both views and both ages")
  }
}
