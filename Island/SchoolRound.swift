import Foundation

enum SchoolGame: String, CaseIterable {
  case listen, hide, pairs

  var title: String {
    switch self {
    case .listen: "听听找找"
    case .hide: "谁不见了"
    case .pairs: "翻翻配对"
    }
  }
}

struct SchoolRound {
  let game: SchoolGame
  let level: Int
  let friends: [MeadowAnimal]
  let targets: [MeadowAnimal]
  let options: [MeadowAnimal]
  let cards: [MeadowAnimal]
  private(set) var studying: Bool
  private(set) var done: [MeadowAnimal] = []
  private(set) var open: [Int] = []
  private(set) var matched = Set<Int>()
  private(set) var errors = 0
  private(set) var assisted = false
  private(set) var guided = Set<Int>()

  init(_ game: SchoolGame, level: Int, roster: [MeadowAnimal] = MeadowAnimal.allCases.shuffled()) {
    self.game = game
    self.level = level
    studying = game == .hide
    let group = Array(roster.prefix(3 + level))
    friends = group.shuffled()
    targets = Array(group.prefix(game == .listen ? level + 1 : 1))
    options = ([roster[0]] + roster.dropFirst(group.count).prefix(2 + level)).shuffled()
    let faces = Array(group.prefix(2 + level))
    cards = (faces + faces).shuffled()
  }

  var visibleFriends: [MeadowAnimal] {
    studying || won ? friends : friends.filter { !targets.contains($0) }
  }
  var mismatch: Bool { open.count == 2 }
  var won: Bool { game == .pairs ? matched.count == cards.count : done == targets }
  var nextLevel: Int {
    if assisted || (game != .pairs && errors >= 2) { return max(0, level - 1) }
    return errors <= (game == .pairs ? level + 1 : 0) ? min(2, level + 1) : level
  }

  mutating func remembered() { studying = false }

  mutating func choose(_ animal: MeadowAnimal) -> Bool {
    guard !won, !studying, game != .pairs, !done.contains(animal) else { return false }
    guard animal == targets[done.count] else {
      errors += 1
      if errors >= 2 && game == .listen { hint() }
      return false
    }
    done.append(animal)
    guided = []
    return true
  }

  mutating func flip(_ index: Int) -> Bool {
    guard game == .pairs, cards.indices.contains(index), !mismatch, !open.contains(index),
      !matched.contains(index) else { return false }
    guided = []
    open.append(index)
    if open.count == 2 {
      if cards[open[0]] == cards[index] {
        matched.formUnion(open)
        open = []
      } else { errors += 1 }
    }
    return true
  }

  mutating func cover() {
    if mismatch { open = [] }
  }

  mutating func hint() {
    guard !won, !studying, !mismatch else { return }
    assisted = true
    switch game {
    case .listen:
      guided = [targets[done.count].rawValue]
    case .hide:
      studying = true
    case .pairs:
      let remaining = cards.indices.filter { !matched.contains($0) && !open.contains($0) }
      guard let start = open.first ?? remaining.first else { return }
      guided = Set(remaining.filter { cards[$0] == cards[start] })
    }
  }
}

struct SchoolRecord: Codable {
  static let key = "animalSchool.record.v1"
  private var completed: [String: Int] = [:]
  private var helped: [String: Int] = [:]

  init(data: Data) {
    if let value = try? JSONDecoder().decode(Self.self, from: data) { self = value }
  }
  var data: Data { (try? JSONEncoder().encode(self)) ?? Data() }
  func total(_ game: SchoolGame) -> Int { completed[game.rawValue, default: 0] }
  func withHelp(_ game: SchoolGame) -> Int { helped[game.rawValue, default: 0] }
  mutating func add(_ round: SchoolRound) {
    guard round.won else { return }
    completed[round.game.rawValue, default: 0] += 1
    if round.assisted { helped[round.game.rawValue, default: 0] += 1 }
  }
}
