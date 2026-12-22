import Foundation

@main enum JourneyTests {
  static func main() {
    let key = "Voyage.tests." + UUID().uuidString
    let store = UserDefaults(suiteName: key)!
    defer { store.removePersistentDomain(forName: key) }
    var book = IslandJournal()
    precondition(book.next(.bridge) == .dig && book.next(.harvest) == .water)
    precondition(!book.finish(.deliver, in: .harvest))
    precondition(book.decorate(2, with: 4) && !book.decorate(7, with: 0))
    precondition(!book.decorate(3, with: 100))
    for tale in IslandTale.allCases {
      for step in tale.steps {
        precondition(book.next(tale) == step)
        precondition(book.finish(step, in: tale))
        precondition(!book.finish(step, in: tale))
        book.save(store)
        book = IslandJournal.load(store)
      }
      precondition(book.next(tale) == nil)
    }
    precondition(book.rewards == 7 && book.lots[2] == 4)
    book.replay(.harvest)
    precondition(book.rewards == 7 && book.next(.harvest) == .water && book.next(.bridge) == nil)
    for k in [0, 1, 2, 8] {
      let model = ModuleBuild(k)
      var machine = DispatchModel(kit: k, draft: model, paint: 3)
      precondition(machine.ready && machine.paint == 3)
      for part in machine.essential {
        var broken = model
        broken.remove(broken.pieces.first { $0.source == part.id }!.id)
        machine = DispatchModel(kit: k, draft: broken, paint: 0)
        precondition(!machine.ready && machine.missing.first?.id == part.id)
        precondition(machine.repair(part) && machine.ready)
      }
    }
    var sub = DispatchModel(kit: 8, draft: ModuleBuild(8), paint: 0)
    precondition(!sub.boosted)
    precondition(sub.repair(ModulePart.catalog[137]) && sub.boosted)
    precondition(!sub.repair(ModulePart.catalog[24]))
    print(
      "PASS three resumable stories, idempotent completion, lots, four machine checks, replacement propeller"
    )
  }
}
