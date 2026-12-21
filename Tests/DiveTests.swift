import Foundation

// swiftc Island/DiveBoard.swift Tests/DiveTests.swift -o work/DiveTests && work/DiveTests
@main
enum DiveTests {
  static func main() {
    checkPilot()
    let start = Date()
    for incoming in [false, true] {
      for outgoing in [false, true] {
        let leg = SailLeg(start: start, entering: incoming, leaving: outgoing)
        var last = 0.0
        for i in 0...330 {
          let v = leg.progress(start.addingTimeInterval(Double(i) / 1000))
          precondition(v >= last && v <= 1)
          last = v
        }
        precondition(abs(last - 1) < 0.00001)
      }
    }
    print("PASS four continuous sailing transitions")
    let pearlDefaults = UserDefaults(suiteName: "treasure.tests." + UUID().uuidString)!
    for index in 0..<100 {
      var trip = DiveBoard(level: index)
      let chart = trip.chart
      precondition(
        trip.pearl >= 0 && !chart.rocks.contains(trip.pearl) && !chart.targets.contains(trip.pearl))
      while !trip.hasPearl {
        guard let d = trip.nextCommand(includingPearl: true) else {
          fatalError("pearl unreachable")
        }
        precondition(trip.steer(d) == .added)
        while trip.advance() {}
      }
      trip.finish(in: pearlDefaults)
      precondition(!pearlDefaults.bool(forKey: trip.pearlKey))
      trip.save(to: pearlDefaults)
      trip = DiveBoard.load(level: index, from: pearlDefaults)
      precondition(trip.hasPearl)
      while !trip.won {
        guard let next = trip.nextCommand() else { fatalError("trapped") }
        precondition(trip.steer(next) == .added)
        while trip.advance() {}
      }
      trip.finish(in: pearlDefaults)
      precondition(pearlDefaults.bool(forKey: trip.pearlKey))
      precondition(pearlDefaults.integer(forKey: trip.bestKey) == trip.cursor)
    }
    print("PASS 100 optional pearls, resume, delivery and personal records")
    let suite = "DiveTests.\(UUID())"
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }
    var board = DiveBoard(level: 0)
    precondition(board.goals == [12] && board.visit.cell == 5)
    precondition(!board.put(4) && !board.put(1, replacing: 0))
    precondition(!board.advance() && !board.clear() && !board.undo())
    for step in [1, 1, 1, 1, 1, 0] { precondition(board.put(step)) }
    precondition(board.conflict == 1 && board.reef == 7 && board.cursor == 0)
    precondition(board.advance() && !board.advance())
    precondition(board.cursor == 1 && board.visit.cell == 6)
    precondition(board.put(2, replacing: 1) && board.cursor == 1)
    precondition(board.steps == [1, 2, 1, 1, 1, 0] && board.conflict == nil)
    precondition(board.trail(for: 12, progress: 1) == nil)
    precondition(board.advance() && board.advance())
    precondition(board.visit.rescued == [12] && board.goals == [9])
    board.save(to: defaults)
    board = DiveBoard.load(level: 0, from: defaults)
    precondition(board.cursor == 3 && board.visit.rescued == [12])
    precondition(DiveBoard.load(level: 1, from: defaults).steps.isEmpty)
    precondition(board.put(0, replacing: 0))
    precondition(board.cursor == 0 && board.visit.rescued.isEmpty)
    precondition(board.undo() && board.cursor == 3 && board.visit.rescued == [12])
    precondition(board.clear() && board.steps.isEmpty && board.undo())
    precondition(board.cursor == 3 && board.steps.count == 6)
    precondition(board.advance() && board.advance())
    let approach = board.trail(for: 12, progress: 0.5)
    precondition(approach?.from == 13 && approach?.to == 14)
    let corner = board.trail(for: 12, progress: 1)
    precondition(corner?.from == 14 && corner?.to == 9)
    while board.advance() {}
    precondition(board.trail(for: 12, progress: 0) == corner)
    precondition(board.won && !board.put(0) && !board.advance())
    board.save(to: defaults)
    board = DiveBoard.load(level: 0, from: defaults)
    precondition(!board.won && board.steps.isEmpty, "A finished stage should be replayable")
    print("PASS reef, single repair, resume, tracking, undo, clear and persistence")

    board = DiveBoard(level: 0)
    precondition(board.put(3) && board.conflict == 0 && board.reef == nil)
    precondition(!board.advance() && board.undo())
    for d in [1, 2, 1] {
      precondition(board.put(d) && board.advance())
    }
    precondition(!board.advance() && board.goals == [9])
    for d in [1, 1, 0] { precondition(board.put(d)) }
    while board.advance() {}
    precondition(board.won)
    print("PASS boundary and append after partial trial")

    board = DiveBoard(level: 0)
    for d in [1, 2, 1, 1, 1, 1] { precondition(board.put(d)) }
    while board.advance() {}
    precondition(board.cursor == 5 && board.conflict == 5 && board.reef == nil)
    precondition(board.undo() && board.cursor == 5 && board.visit.rescued == [12])
    board.save(to: defaults)
    board = DiveBoard.load(level: 0, from: defaults)
    precondition(board.canUndo && board.undo() && board.cursor == 4)
    precondition(board.visit.cell == 13 && board.visit.rescued == [12])
    print("PASS undo retains sailed prefix before and after reopening")

    var drawing = DiveBoard(level: 0)
    for d in [2, 1, 1] { precondition(drawing.steer(d) == .added) }
    while drawing.advance() {}
    let meeting = drawing.trail(for: 12, progress: 0, joining: 0)
    precondition(meeting?.to == 12 && meeting?.fraction == 1)
    let swimming = drawing.trail(for: 12, progress: 0, joining: 0.5)
    precondition(swimming?.from == 11 && abs((swimming?.fraction ?? 0) - 0.63) < 1e-6)
    precondition(
      drawing.steer(1) == .added && drawing.steer(1) == .added && drawing.steer(0) == .added)
    precondition(drawing.ready && drawing.canSail && drawing.nextCommand() == nil)
    precondition(drawing.steer(3) == .unchanged)
    while drawing.advance() {}
    precondition(drawing.won && !drawing.canSail)
    var legacy = DiveBoard(level: 0)
    for d in [1, 1, 0] { precondition(legacy.put(d)) }
    precondition(legacy.advance())
    legacy.save(to: defaults)
    legacy = DiveBoard.load(level: 0, from: defaults)
    precondition(legacy.steer(2) == .added && legacy.steps == [1, 2] && legacy.cursor == 1)
    precondition(legacy.undo() && legacy.steps == [1, 1, 0] && legacy.conflict == 1)
    var full = DiveBoard(level: 0)
    for i in 0..<64 { precondition(full.steer(i % 2 == 0 ? 1 : 3) == .added) }
    precondition(full.steer(1) == .full && full.steps.count == 64)
    print("PASS direct commands, blocked directions, undo, old arrow draft repair and plan limit")

    precondition(Dive.count == 100)
    var shapes = Set<[Int]>()
    var shortestPlans = Set<[Int]>()
    var lengths: [Int] = []
    var drafts: [DiveBoard] = []
    for level in 0..<Dive.count {
      var trial = DiveBoard(level: level)
      let map = trial.chart
      let stage = "stage \(level + 1)"
      precondition(trial.level == level && trial.steps.isEmpty, stage)
      precondition(map.start != map.port && !map.targets.isEmpty, stage)
      precondition(!map.targets.contains(map.start) && !map.targets.contains(map.port), stage)
      precondition(!map.rocks.contains(map.start) && !map.rocks.contains(map.port), stage)
      precondition(map.rocks.isDisjoint(with: map.targets), stage)
      if level >= 60 {
        precondition(map.targets.count == (level < 80 ? 4 : 5), stage)
      }
      // Reef layout alone must be distinct even under horizontal and vertical reflections.
      for mirrored in [false, true] {
        for flipped in [false, true] {
          let rocks = map.rocks.map { cell in
            let x = cell % map.cols
            let y = cell / map.cols
            return (flipped ? map.rows - 1 - y : y) * map.cols + (mirrored ? map.cols - 1 - x : x)
          }
          precondition(!shapes.contains([map.cols, map.rows] + rocks.sorted()), stage)
          if level >= 60 {
            for shape in shapes where shape[0] == map.cols && shape[1] == map.rows {
              precondition(Set(rocks).symmetricDifference(shape.dropFirst(2)).count >= 10, stage)
            }
          }
        }
      }
      shapes.insert([map.cols, map.rows] + map.rocks.sorted())
      let routes = shortestRoutes(map)
      guard let route = routes.first else { preconditionFailure("unreachable " + stage) }
      precondition(!route.isEmpty && route.count <= 64, "too long " + stage)
      precondition(shortestPlans.isDisjoint(with: routes), "same solution " + stage)
      shortestPlans.formUnion(routes)
      precondition(route.count >= (lengths.last ?? 0), "easier " + stage)
      lengths.append(route.count)
      var traced = DiveBoard(level: level)
      while !traced.ready {
        guard let next = traced.nextCommand() else { preconditionFailure("missing hint " + stage) }
        precondition(traced.steer(next) == .added, stage)
      }
      precondition(traced.ready && traced.commandIndices.count <= route.count, stage)
      while traced.advance() {}
      precondition(traced.won, stage)
      for d in route { precondition(trial.put(d), stage) }
      precondition(!trial.put(5) && trial.conflict == nil, stage)
      while trial.advance() {
        if trial.cursor == route.count / 2 {
          trial.save(to: defaults)
          drafts.append(trial)
        }
        for fish in trial.visit.rescued {
          for t in [0.0, 0.5, 1.0] {
            guard let trail = trial.trail(for: fish, progress: t) else {
              preconditionFailure("missing fish on " + stage)
            }
            precondition((0...1).contains(trail.fraction), stage)
            let from = Visit(cell: trail.from, rescued: [])
            precondition(map.step(from, trail.direction)?.cell == trail.to, stage)
          }
        }
        let missing = map.targets.subtracting(trial.visit.rescued)
        precondition(trial.goals == (missing.isEmpty ? [map.port] : missing), stage)
      }
      precondition(trial.won && trial.cursor == route.count, stage)
    }
    precondition(lengths.first == 6 && lengths.last == 36)
    precondition(drafts.count == Dive.count)
    for draft in drafts {
      var restored = DiveBoard.load(level: draft.level, from: defaults)
      precondition(restored.level == draft.level && restored.steps == draft.steps)
      precondition(restored.cursor == draft.cursor && restored.visit == draft.visit)
      while restored.advance() {}
      precondition(restored.won)
      restored.save(to: defaults)
      precondition(DiveBoard.load(level: draft.level, from: defaults).steps.isEmpty)
    }
    print("PASS 100 distinct reef layouts, independent drafts, replay and rescue guide")
    print("No shared shortest route across \(shortestPlans.count) optimal solutions")
    print("Shortest solution lengths", lengths)
  }

  // Keep ties at each depth to compare every optimal program, not only the first one.
  private static func shortestRoutes(_ map: Dive) -> [[Int]] {
    let start = Visit(cell: map.start, rescued: [])
    var queue: [(Visit, [Int])] = [(start, [])]
    var depth = [start: 0]
    var solutions: [[Int]] = []
    var index = 0
    while index < queue.count {
      let (v, route) = queue[index]
      index += 1
      if let shortest = solutions.first, route.count > shortest.count { break }
      if map.done(v) {
        solutions.append(route)
        continue
      }
      for d in 0..<4 {
        guard let next = map.step(v, d) else { continue }
        if let earlier = depth[next], earlier < route.count + 1 { continue }
        depth[next] = route.count + 1
        queue.append((next, route + [d]))
      }
    }
    return solutions
  }
}

extension DiveTests {
  static func checkPilot() {
    var pilot = DiveBoard(level: 0)
    precondition(pilot.steer(3) == .edge && pilot.steps.isEmpty)
    precondition(pilot.steer(1) == .added && pilot.tip.cell == 6 && pilot.visit.cell == 5)
    precondition(pilot.steer(1) == .blocked(7) && pilot.steps == [1])
    precondition(pilot.undo() && pilot.steps.isEmpty)
    var flow = DiveBoard(level: 5)
    for d in [2, 2, 1, 1, 1] { precondition(flow.steer(d) == .added) }
    precondition(flow.steps == [2, 2, 1, 1, 1, 0] && flow.commandIndices == [0, 1, 2, 3, 4])
    precondition(flow.tip.cell == 8 && flow.visit.cell == 0 && !flow.won)
    let store = UserDefaults(suiteName: "pilot." + UUID().uuidString)!
    flow.save(to: store)
    var reopened = DiveBoard.load(level: 5, from: store)
    precondition(reopened.undo() && reopened.steps == [2, 2, 1, 1])
    precondition(flow.undo() && flow.steps == reopened.steps)
    precondition(flow.steer(1) == .added)
    let downstream = flow.steps
    precondition(flow.steer(2) == .upstream && flow.steps == downstream)
    var total = 0
    for level in 0..<100 {
      var board = DiveBoard(level: level)
      let map = board.chart
      precondition((level < 5) == board.currents.isEmpty)
      for (cell, d) in board.currents {
        precondition(
          !map.rocks.contains(cell) && !map.targets.contains(cell) && cell != board.pearl)
        precondition(cell != map.start && cell != map.port)
        let dest = map.adjacent(to: cell, direction: d)!
        precondition(!map.rocks.contains(dest) && board.currents[dest] == nil)
        total += 1
      }
      while !board.ready {
        guard let d = board.nextCommand(includingPearl: true) else {
          fatalError("stranded \(level)")
        }
        precondition(board.steer(d) == .added && board.steps.count <= 64, "limit \(level)")
      }
      precondition(board.visit.cell == map.start && !board.hasPearl && !board.won)
      while board.advance() {}
      precondition(board.won && board.hasPearl)
    }
    print("PASS 100 pilot puzzles including pearls,", total, "current tiles and atomic undo")
  }
}
