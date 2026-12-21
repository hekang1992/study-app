import Foundation

@main enum CanalTests {
  // Compare channels after solving, ignoring scramble angles and spring location.
  static func reflectedEdges(_ map: CanalBoard) -> [Set<Int>] {
    let w = map.columns
    let h = map.rows
    return (0..<4).map { flip in
      func mirrored(_ i: Int) -> Int {
        let row = flip & 1 == 0 ? i / w : h - 1 - i / w
        let col = flip & 2 == 0 ? i % w : w - 1 - i % w
        return row * w + col
      }
      var edges = Set<Int>()
      for i in map.cells {
        for d in map.openings(i) {
          let j = map.neighbor(i, direction: d)!
          if mirrored(i) < mirrored(j) { edges.insert(mirrored(i) * 100 + mirrored(j)) }
        }
      }
      return edges
    }
  }

  // Independently solve from the visible openings, without consulting the
  // original paths, turns, hints or flow engine. With k crops and k - 1 tees,
  // a connected supply has no spare branches for a leak or a cycle.
  static func solutionCosts(_ map: CanalBoard) -> [Int] {
    struct Choice {
      let taps: Int
      let links: Set<Int>
    }
    let tiles = Set(map.cells)
    let w = map.columns
    var options = [Int: [Choice]]()
    precondition(map.cells.filter { map.openings($0).count == 3 }.count == map.crops.count - 1)
    for cell in map.cells {
      let current = map.openings(cell)
      var seen = Set<Set<Int>>()
      options[cell] = []
      for turn in 0..<(map.canTurn(cell) ? 4 : 1) {
        let links = Set(current.map { cell + [-w, 1, w, -1][($0 + turn) % 4] })
        guard links.isSubset(of: tiles), links.allSatisfy({ abs(cell % w - $0 % w) <= 1 }),
          seen.insert(links).inserted
        else { continue }
        options[cell]?.append(Choice(taps: turn, links: links))
      }
    }
    var costs = [Int]()
    var network = [Int: Set<Int>]()
    func visit(_ pending: Set<Int>, _ cost: Int) {
      guard let i = pending.min() else {
        if map.crops.allSatisfy({ network[$0] != nil }) { costs.append(cost) }
        return
      }
      for choice in options[i]!
      where network.allSatisfy({ cell, links in
        links.contains(i) == choice.links.contains(cell)
      }) {
        network[i] = choice.links
        visit(pending.union(choice.links).subtracting(network.keys), cost + choice.taps)
        network[i] = nil
      }
    }
    visit([map.source], 0)
    return costs
  }

  static func main() {
    precondition(CanalBoard.levelCount == 100)
    for advanced in [false, true] {
      var networks = [Int: [Set<Int>]]()
      var previousCost = 0
      for index in 0..<CanalBoard.levelCount {
        var map = CanalBoard(level: index, advanced: advanced)
        let initial = map.turns
        let other = CanalBoard(level: index, advanced: !advanced)
        let cropCount = index < 30 ? 2 : index < 60 ? 3 : index < 80 ? 4 : 5
        precondition(map.crops.count == cropCount)
        precondition(other.crops == map.crops && other.cells == map.cells && other.turns == initial)
        precondition(Set(map.crops).count == map.crops.count && !map.crops.contains(map.source))
        var guided = map
        var taps = 0
        while !guided.solved && taps < 60 {
          guard let next = guided.hint else { fatalError("No useful hint for stage \(index+1)") }
          precondition(guided.turn(next))
          taps += 1
        }
        precondition(guided.solved && guided.hint == nil)
        precondition(
          solutionCosts(map) == [taps], "Ambiguous or nonoptimal guidance at stage \(index+1)")
        precondition(taps >= previousCost && taps >= 6)
        previousCost = taps
        precondition(!map.solved && !map.turn(map.source))
        for i in map.crops { precondition(!map.turn(i)) }
        precondition(!map.turn(-1) && !map.turn(80))
        var misaligned = 0
        for i in map.cells where map.canTurn(i) {
          let old = map.openings(i)
          for _ in 0..<4 { precondition(map.turn(i)) }
          precondition(map.openings(i) == old)
          while map.turns[i] % 4 != 0 { precondition(map.turn(i)) }
          if Set(map.openings(i)) != Set(old) { misaligned += 1 }
        }
        precondition(misaligned >= 4 + index / 6)
        let edges = reflectedEdges(map)
        let size = map.columns * 100 + map.rows
        for previous in networks[size, default: []] {
          let difference = previous.symmetricDifference(edges[0]).count
          precondition(difference >= (index < 60 ? 1 : 16), "Repeated canals at stage \(index+1)")
        }
        networks[size, default: []].append(contentsOf: edges)
        precondition(reflectedEdges(guided) == edges)
        precondition(map.solved && map.distances.count == map.cells.count)
        let stream = map.stream
        precondition(stream.leaks.isEmpty && stream.inlets[map.source] == nil)
        for cell in map.cells where cell != map.source {
          let inlet = stream.inlets[cell]!
          let parent = map.neighbor(cell, direction: inlet)!
          precondition(stream.depth[parent]! + 1 == stream.depth[cell]!)
          precondition(map.openings(parent).contains((inlet + 2) % 4))
        }
        map.reset()
        precondition(map.turns == initial && !map.solved)
      }
      precondition(previousCost == 32)
    }
    var map = CanalBoard(level: 0, advanced: false)
    precondition(Set(map.stream.leaks[8] ?? []) == [0, 1])
    for i in [2, 4, 14, 8, 8, 8] { precondition(map.turn(i)) }
    precondition(map.solved && map.stream.inlets[8] == 3)
    map.reset()
    for i in map.cells where map.canTurn(i) {
      while map.turns[i] % 4 != 0 { precondition(map.turn(i)) }
    }
    precondition(map.distances[map.source] == 0)
    precondition(map.distances[5] == 6 && map.distances[17] == 6)
    let watered = Set(map.distances.keys)
    precondition(map.retained(watered, turning: 8) == [6, 7])
    precondition(map.retained(watered, turning: 4) == watered.subtracting([4, 5]))
    precondition(map.turn(4))
    precondition(map.distances[5] == nil && map.distances[17] == 6 && !map.solved)
    precondition(map.turn(7))
    precondition(map.distances.count == 1 && map.stream.leaks[6] == [1])
    print(
      "PASS 100 distinct graded canal networks in both age settings, 2–5 crops, independent branch flow and blocked inlet"
    )
  }
}
