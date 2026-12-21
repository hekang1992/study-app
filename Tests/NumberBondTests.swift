import Foundation

@main enum NumberBondTests {
  static func main() {
    let all = (2...10).flatMap { NumberBond.splits(of: $0) }
    precondition(Set(all).count == 45 && all.count == 45)
    precondition(NumberBond.splits(of: 1).isEmpty && NumberBond.splits(of: 11).isEmpty)
    let tasks = NumberBond.stages
    precondition(tasks.count == 100 && Set(tasks) == Set(all))
    precondition(Set(tasks.prefix(45)) == Set(all))
    precondition(Set(tasks.dropFirst(45).prefix(45)) == Set(all))
    precondition(zip(tasks, tasks.dropFirst()).allSatisfy { $0 != $1 })
    precondition(tasks.first?.whole == 2 && tasks.last?.whole == 10)
    for total in 2...10 {
      let rows = NumberBond.splits(of: total)
      precondition(rows.map(\.left) == Array(1..<total))
      for item in rows {
        precondition(item.whole == total && item.right == total - item.left && item.right >= 1)
        for advanced in [false, true] {
          var quiz = BondQuiz(item)
          for field in [BondField.right, .whole, .left] {
            quiz.select(field)
            let choices = quiz.choices(advanced: advanced)
            precondition(choices.count == (advanced ? 4 : 3) && Set(choices).count == choices.count)
            precondition(choices.allSatisfy { (1...10).contains($0) })
            precondition(choices.contains(item[field]))
            precondition(!quiz.answer(choices.first { $0 != item[field] }!) && quiz.focus == field)
            precondition(quiz.answer(item[field]))
            precondition(quiz.filled.contains(field))
          }
          precondition(quiz.solved && !quiz.answer(1))
        }
      }
    }
    print("PASS 45 ordered splits, 100 levels, 2 difficulty settings, all fields and retries")
  }
}
