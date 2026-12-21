import Foundation

struct IslandProgress: Codable {
  private var selected: [Int: Int] = [:]
  private var clears: [Int: Set<Int>] = [:]
  // The sequential pattern game manages its own progress.
  private static let games: Set<Int> = [0, 2, 4, 5, 6, 7, 9]
  private static let key = "island.journeys.v1"
  func current(_ game: Int) -> Int { min(99, max(0, selected[game] ?? 0)) }
  func has(_ game: Int, _ i: Int) -> Bool { clears[game]?.contains(i) == true }
  func total(_ game: Int) -> Int { clears[game]?.filter { (0..<100).contains($0) }.count ?? 0 }
  mutating func choose(_ game: Int, _ level: Int) {
    guard Self.games.contains(game), (0..<100).contains(level) else { return }
    selected[game] = level
  }
  mutating func clear(_ game: Int, _ level: Int) -> Bool {
    guard Self.games.contains(game), (0..<100).contains(level) else { return false }
    return clears[game, default: []].insert(level).inserted
  }
  func save(_ d: UserDefaults = .standard) {
    if let data = try? JSONEncoder().encode(self) { d.set(data, forKey: Self.key) }
  }
  static func load(_ d: UserDefaults = .standard) -> Self {
    guard let data = d.data(forKey: key),
      let value = try? JSONDecoder().decode(Self.self, from: data)
    else { return .init() }
    var active = value
    active.selected = value.selected.filter { games.contains($0.key) }
    active.clears = value.clears.filter { games.contains($0.key) }
    return active
  }
}
