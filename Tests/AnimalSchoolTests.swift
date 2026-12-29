import Foundation

@main
struct AnimalSchoolTests {
  static func main() {
    let animals = MeadowAnimal.allCases
    var order = SchoolRound(.listen, level: 1, roster: animals)
    precondition(order.targets == [.fox, .sheep])
    precondition(!order.choose(.sheep) && order.done.isEmpty)
    precondition(order.choose(.fox) && !order.won)
    precondition(!order.choose(.fox) && order.errors == 1)
    precondition(order.choose(.sheep) && order.won)
    precondition(!order.choose(.sheep))

    var hide = SchoolRound(.hide, level: 0, roster: animals)
    precondition(!hide.choose(.fox))
    hide.remembered()
    precondition(hide.visibleFriends.count == 2 && !hide.visibleFriends.contains(hide.targets[0]))
    precondition(hide.options.contains(hide.targets[0]))
    precondition(!hide.choose(hide.options.first { $0 != hide.targets[0] }!))
    hide.hint()
    precondition(hide.assisted && hide.studying)
    hide.remembered()
    precondition(hide.choose(hide.targets[0]) && hide.won)
    hide.hint()
    precondition(!hide.studying)

    var pairs = SchoolRound(.pairs, level: 1, roster: animals)
    let a = pairs.cards[0]
    let other = pairs.cards.firstIndex { $0 != a }!
    let same = pairs.cards.lastIndex(of: a)!
    precondition(!pairs.flip(-1) && pairs.flip(0) && !pairs.flip(0))
    precondition(pairs.flip(other) && pairs.mismatch && !pairs.flip(same))
    pairs.cover()
    precondition(pairs.open.isEmpty && pairs.flip(0))
    pairs.hint()
    precondition(pairs.guided == [same])
    precondition(pairs.flip(same) && !pairs.flip(0) && !pairs.won)
    for animal in Set(pairs.cards).subtracting([a]) {
      for i in pairs.cards.indices where pairs.cards[i] == animal { precondition(pairs.flip(i)) }
    }
    precondition(pairs.won && pairs.matched.count == 6)
    for level in 0...2 {
      for _ in 0..<100 {
        let round = SchoolRound(.hide, level: level)
        precondition(round.options.count == Set(round.options).count)
        precondition(Set(round.options).intersection(round.friends) == Set(round.targets))
        let listen = SchoolRound(.listen, level: level)
        precondition(listen.targets.count == level + 1)
        precondition(Set(listen.targets).isSubset(of: listen.friends))
        let deck = SchoolRound(.pairs, level: level).cards
        precondition(Set(deck).count == 2 + level)
        for animal in Set(deck) { precondition(deck.filter { $0 == animal }.count == 2) }
      }
    }
    var easy = SchoolRound(.listen, level: 0, roster: animals)
    precondition(easy.choose(.fox) && easy.nextLevel == 1)
    var hard = SchoolRound(.listen, level: 2, roster: animals)
    precondition(!hard.choose(.panda) && !hard.choose(.panda))
    precondition(hard.assisted && hard.guided == [MeadowAnimal.fox.rawValue])
    precondition(hard.choose(.fox) && hard.choose(.sheep) && hard.choose(.fawn))
    precondition(hard.won && hard.nextLevel == 1)
    var stats = SchoolRecord(data: Data([0xff]))
    stats.add(order)
    stats.add(hide)
    stats.add(pairs)
    stats.add(SchoolRound(.listen, level: 0))
    let saved = SchoolRecord(data: stats.data)
    precondition(saved.total(.listen) == 1 && saved.withHelp(.listen) == 0)
    precondition(saved.withHelp(.hide) == 1 && saved.withHelp(.pairs) == 1)
    print("PASS animal school: sequence, recall, pair locking, hints, decks, local record")
  }
}
