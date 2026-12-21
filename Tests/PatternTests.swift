import Foundation

@main enum Checks {
  static func main() {
    let d = UserDefaults(suiteName: "patternTests." + UUID().uuidString)!
    defer { d.removeObject(forKey: PatternRun.key) }
    var run = PatternRun.load(d)
    precondition(run.cleared == 0 && run.current == 0 && !run.jump(1))
    var unique = Set<String>()
    precondition(PatternLevel(0).items.map(\.color) == [0, 1, 0, 1, 0, 1, 0])
    precondition(PatternLevel(1).items.map(\.shape) == [1, 0, 1, 0, 1, 0, 1])
    for n in 0...1 {
      let q = PatternLevel(n)
      precondition(q.holes == [6] && q.choices.count == 2)
      precondition(q.items.allSatisfy { n == 0 ? $0.shape == 0 : $0.color == 2 })
    }
    precondition(PatternLevel.count == 100 && PatternLevel.chapters.count == 10)
    for n in 0..<PatternLevel.count {
      let q = PatternLevel(n)
      precondition(!run.extending && !run.extend())
      precondition(
        q.items.count <= 12 && q.holes.count > 0 && q.holes.min()! >= (n < 60 ? q.period : 0))
      precondition(
        unique.insert(String(describing: q.items) + String(describing: q.holes)).inserted)
      for board in [q, PatternLevel(n, extending: true)] {
        precondition(
          Set(board.choices).count == board.choices.count && (2...5).contains(board.choices.count))
        let visible = board.items.indices.filter { !board.holes.contains($0) }
        for i in board.holes {
          let shapes = visible.filter { board.slots($0).shape == board.slots(i).shape }
          let colors = visible.filter { board.slots($0).color == board.slots(i).color }
          precondition(!shapes.isEmpty && !colors.isEmpty)
          let answers = board.choices.filter { item in
            shapes.allSatisfy { board.items[$0].shape == item.shape }
              && colors.allSatisfy { board.items[$0].color == item.color }
          }
          precondition(answers == [board.items[i]], "Each gap needs exactly one answer")
        }
      }
      for k in 1..<q.period {
        let possible = q.items.indices.filter { !q.holes.contains($0) }
        let contradiction = possible.contains { i in
          possible.contains { j in i % k == j % k && q.items[i] != q.items[j] }
        }
        precondition(contradiction, "ambiguous shorter rule \(n+1),\(k)")
      }
      for i in q.holes.reversed() {
        precondition(!run.fill(i, q.choices.first { $0 != q.items[i] }!))
        precondition(run.cleared == n)
        precondition(q.choices.contains(q.items[i]) && run.fill(i, q.items[i]))
        run.save(d)
        run = PatternRun.load(d)
        precondition(run.filled.contains(i))
        if !run.done && n > 0 {
          precondition(run.jump(0))
          run.save(d)
          run = PatternRun.load(d)
          precondition(run.jump(n) && run.filled.contains(i), "Switching levels lost a filled slot")
        }
      }
      precondition(run.cleared == n + 1 && run.done)
      var practice = run
      precondition(practice.extend() && !practice.done && !practice.extend())
      let more = practice.level
      let shown = more.items.count - 2
      precondition(shown <= 10 && shown >= q.period && more.holes == [shown, shown + 1])
      precondition(more.items.prefix(shown).elementsEqual(q.items.suffix(shown)))
      for i in more.holes.reversed() {
        let answer = q.items[(q.items.count + i - shown) % q.period]
        precondition(!practice.fill(i, more.choices.first { $0 != answer }!))
        precondition(more.choices.contains(answer) && practice.fill(i, answer))
        practice.save(d)
        practice = PatternRun.load(d)
        precondition(practice.extending && practice.filled.contains(i) && practice.cleared == n + 1)
        if n > 0 && !practice.done {
          precondition(practice.jump(0) && practice.jump(n))
          precondition(practice.extending && practice.filled.contains(i))
        }
      }
      precondition(practice.done && !practice.extend())
      precondition(practice.jump(n) && !practice.extending && !practice.done)
      precondition(run.jump(n + 1) == (n < PatternLevel.count - 1))
    }
    precondition(run.jump(0) && run.cleared == 100 && !run.done)
    precondition(run.jump(99) && !run.done && !run.jump(100))
    d.set(Data(#"{"current":59,"cleared":60,"filled":[]}"#.utf8), forKey: PatternRun.key)
    var old = PatternRun.load(d)
    precondition(old.current == 59 && old.cleared == 60 && old.jump(60) && !old.jump(61))
    print(
      "100 unique levels passed, matching, two extra slots, progressive unlock, replay and restored progress"
    )
  }
}
