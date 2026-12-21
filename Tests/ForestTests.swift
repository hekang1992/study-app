import Foundation

// swiftc Island/ForestLogic.swift Tests/ForestTests.swift -o work/ForestTests && work/ForestTests
@main enum ForestTests {
  static func main() {
    var board = ForestBoard()
    precondition(board.tilt < 0 && !board.solved)
    board.add(.carrot, to: .left)
    precondition(board.left == [.tomato], "Puzzle remains intact")
    board.remove(at: 0, from: .left)
    precondition(board.left == [.tomato])
    board.add(.corn, to: .right)
    precondition(board.tilt > 0 && !board.solved)
    board.remove(at: 0, from: .right)
    board.add(.carrot, to: .right)
    precondition(board.tilt < 0 && !board.award())
    board.add(.carrot, to: .right)
    precondition(board.solved && board.tilt == 0 && board.award())
    board.reset()
    board.add(.tomato, to: .right)
    precondition(
      !board.solved && !board.award(), "Copying the locked side must not solve the puzzle")
    board.reset()
    board.add(.carrot, to: .right)
    board.toggleLab()
    board.add(.tomato, to: .left)
    board.toggleLab()
    precondition(board.right == [.carrot], "A trip to free play must not erase work")
    board.add(.carrot, to: .right)
    precondition(board.solved && !board.award(), "One award per puzzle")

    var free = ForestBoard()
    free.toggleLab()
    precondition(free.choices.count == 5)
    precondition(free.left.isEmpty && free.tilt == 0 && !free.solved)
    for _ in 0..<9 { free.add(.carrot, to: .left) }
    precondition(free.left.count == 4)
    free.add(.tomato, to: .right)
    free.add(.tomato, to: .right)
    precondition(free.tilt == 0 && !free.award())
    free.remove(at: 9, from: .right)
    free.remove(at: 0, from: .left)
    precondition(free.tilt > 0)
    free.toggleLab()
    precondition(free.left == [.tomato] && free.right.isEmpty)
    print("PASS Forest scale, alternate solutions, free experiment, award and reset")

    let pantry = ForestCrop.allCases
    var signatures = Set<Set<[Int]>>()
    var loads = Set<[Int]>()
    for stage in 0..<100 {
      let game = ForestBoard(level: stage)
      precondition(game.total == 100 && !game.solved && game.level == stage)
      let goal = game.left.map(\.weight).reduce(0, +)
      let original = game.left.map(\.weight).sorted()
      precondition(loads.insert(original).inserted && (1...4).contains(original.count))
      precondition((stage >= 60) == (game.quota != nil))
      if let quota = game.quota {
        precondition((1...2).contains(quota.amount) && game.remaining(quota.crop) >= quota.amount)
        var free = game
        free.toggleLab()
        precondition(free.quota == nil && free.quotaMet && !free.solved)
      }
      var winners = Set<[Int]>()
      var quotaMatters = false
      var prefixes = [ForestBoard]()
      func search(_ board: ForestBoard, _ start: Int) {
        let order = board.right.map(\.weight)
        if stage >= 60 { prefixes.append(board) }
        let balanced =
          order.reduce(0, +) == goal
          && (game.requiredCount ?? order.count) == order.count
          && (game.requiredKinds ?? Set(order).count) == Set(order).count
        let matches =
          game.quota.map { q in order.filter { $0 == q.crop.weight }.count == q.amount } ?? true
        if balanced && !matches { quotaMatters = true }
        let correct = balanced && matches
        precondition(matches == board.quotaMet && correct == board.solved)
        if correct {
          var won = board
          precondition(won.award() && !won.award() && order.count >= 2)
          precondition(order != original, "Copying wins stage \(stage+1)")
          winners.insert(order)
        }
        for i in start..<pantry.count {
          let item = pantry[i]
          let used = board.right.filter { $0 == item }.count
          let limit = game.remaining(item)
          var attempt = board
          attempt.add(item, to: .right)
          if limit > used && order.count < 4 {
            precondition(attempt.right.count == order.count + 1)
            precondition(attempt.remaining(item) == limit - used - 1)
            search(attempt, i)
            attempt.remove(at: order.count, from: .right)
            precondition(attempt.right == board.right && attempt.remaining(item) == limit - used)
          } else {
            precondition(attempt.right == board.right)
          }
        }
      }
      search(game, 0)
      precondition(!winners.isEmpty, "No solution in stage \(stage+1)")
      precondition(
        signatures.insert(winners).inserted, "Duplicate solution set in stage \(stage+1)")
      precondition(stage < 60 || quotaMatters)
      for prefix in prefixes where !prefix.solved {
        let possible = winners.filter { winner in
          prefix.choices.allSatisfy { crop in
            winner.filter { $0 == crop.weight }.count >= prefix.right.filter { $0 == crop }.count
          }
        }
        var step = prefix
        for _ in 0..<4 {
          if let next = step.hint { step.add(next, to: .right) }
        }
        precondition(step.solved == !possible.isEmpty)
      }
      var guided = game
      for _ in 0..<4 {
        if let next = guided.hint { guided.add(next, to: .right) }
      }
      precondition(guided.solved)
    }
    print("PASS 100 unique Forest solutions, supplies, hints, count and variety constraints")
    for width in [570.0, 815, 1200] {
      for tilt in [-1.0, -0.35, 0, 0.35, 1] {
        let beam = ForestBeam(width: width, height: 0.47 * width, tilt: tilt)
        let left = beam.anchor(.left)
        let right = beam.anchor(.right)
        precondition(abs(left.x + right.x - width) < 0.001)
        precondition(abs(left.y + right.y - 2 * beam.hingeY) < 0.001)
        precondition(abs(hypot(left.x - right.x, left.y - right.y) - width * 0.52) < 0.001)
        precondition(tilt == 0 || (right.y - left.y) * tilt > 0)
      }
    }
    print("PASS Forest exhaustive puzzle solutions and progression")
  }
}
