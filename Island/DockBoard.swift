import Foundation

struct DockMove: Equatable {
  let from, to: Int
}

struct DockBoard: Codable, Equatable {
  typealias Piles = [[Int]]
  private struct Chapter: Decodable {
    let height: Int
    let starts: [Piles]
    // Six bytes per state: little-endian board, remaining distance, next move.
    let routes: Data
    func route(_ piles: Piles) -> (Int, DockMove)? {
      var key = 0
      for (i, pile) in piles.enumerated() {
        for (j, box) in pile.enumerated() {
          key |= (box + 1) << ((piles.count <= 4 ? 2 : 3) * (height * i + j))
        }
      }
      return routes.withUnsafeBytes { (buffer: UnsafeRawBufferPointer) in
        var low = 0
        var high = buffer.count / 6
        while low < high {
          let mid = (low + high) / 2
          let p = mid * 6
          let state = Int(
            UInt32(littleEndian: buffer.loadUnaligned(fromByteOffset: p, as: UInt32.self)))
          if state == key {
            let code = Int(buffer[p + 5])
            return (Int(buffer[p + 4]), DockMove(from: code / 8, to: code % 8))
          }
          if state < key { low = mid + 1 } else { high = mid }
        }
        return nil
      }
    }
  }
  private static let book: [Chapter] = {
    let data: Data
    if let file = Bundle.main.url(forResource: "DockRoutes", withExtension: "json") {
      data = try! Data(contentsOf: file)
    } else {
      data = try! Data(contentsOf: URL(fileURLWithPath: "Island/DockRoutes.json"))
    }
    return try! JSONDecoder().decode([Chapter].self, from: data)
  }()
  private static let levels = book.enumerated().flatMap { i, chapter in
    chapter.starts.map { (chapter: i, piles: $0) }
  }
  static var count: Int { levels.count }
  let level: Int
  private(set) var piles: Piles
  private(set) var steps = 0
  private var history: [Piles] = []
  private var chapter: Chapter { Self.book[Self.levels[level].chapter] }
  var capacity: Int { chapter.height }
  var buffer: Int { piles.count - 1 }
  var canUndo: Bool { !history.isEmpty }
  var distance: Int { chapter.route(piles)?.0 ?? -1 }
  var hint: DockMove? { won ? nil : chapter.route(piles)?.1 }
  func complete(_ i: Int) -> Bool {
    i != buffer && piles[i].count == capacity && piles[i].allSatisfy { $0 == i }
  }
  var won: Bool { (0..<buffer).allSatisfy(complete) && piles[buffer].isEmpty }
  init(_ level: Int) {
    self.level = min(max(0, level), Self.count - 1)
    piles = Self.levels[self.level].piles
  }
  func accepts(_ m: DockMove) -> Bool {
    piles.indices.contains(m.from) && piles.indices.contains(m.to) && m.from != m.to
      && !piles[m.from].isEmpty && piles[m.to].count < capacity && !won
  }
  @discardableResult mutating func perform(_ move: DockMove) -> Bool {
    guard accepts(move) else { return false }
    history.append(piles)
    if history.count > 64 { history.removeFirst() }
    let item = piles[move.from].removeLast()
    piles[move.to].append(item)
    steps += 1
    return true
  }
  mutating func undo() {
    guard let state = history.popLast() else { return }
    piles = state
    steps -= 1
  }
  private static let key = "island.dock.board.v1"
  static func cleared(_ store: UserDefaults = .standard) -> Set<Int> {
    Set(
      (store.array(forKey: key + ".cleared") as? [Int] ?? []).filter { levels.indices.contains($0) }
    )
  }
  func save(_ store: UserDefaults = .standard) {
    if let data = try? JSONEncoder().encode(self) {
      store.set(data, forKey: Self.key)
      store.set(data, forKey: Self.key + ".level." + String(level))
      if won { store.set(Array(Self.cleared(store).union([level])), forKey: Self.key + ".cleared") }
    }
  }
  static func load(_ store: UserDefaults = .standard, level: Int? = nil) -> DockBoard {
    let name = level.map { key + ".level." + String($0) } ?? key
    let fallback = DockBoard(level ?? 0)
    guard let data = store.data(forKey: name),
      let board = try? JSONDecoder().decode(Self.self, from: data),
      levels.indices.contains(board.level), level == nil || level == board.level,
      board.history.count <= 64,
      board.steps >= board.history.count, board.steps < Int.max
    else { return fallback }
    let start = levels[board.level].piles
    let inventory = start.flatMap { $0 }.sorted()
    for piles in board.history + [board.piles] {
      guard piles.count == start.count, piles.allSatisfy({ $0.count <= board.capacity }),
        piles.flatMap({ $0 }).sorted() == inventory, board.chapter.route(piles) != nil
      else { return fallback }
    }
    return board
  }
}

/// Crane motion is parameterized by the real stack heights, including undo.
struct DockLift {
  let move: DockMove
  let startX, fromX, toX, pick, drop, clear: Double
  static let box = 0.91
  static func lane(_ index: Int, count: Int) -> Double {
    (Double(index) - Double(count - 1) / 2) * min(3.15, 9.45 / Double(count))
  }
  init(_ board: DockBoard, _ move: DockMove, startX: Double) {
    self.move = move
    self.startX = startX
    fromX = Self.lane(move.from, count: board.piles.count)
    toX = Self.lane(move.to, count: board.piles.count)
    pick = Double(board.piles[move.from].count) * Self.box
    drop = Double(board.piles[move.to].count + 1) * Self.box
    clear = Double(board.capacity + 1) * Self.box + 0.16
  }
  func position(_ t: Double) -> (x: Double, y: Double, attached: Bool) {
    func blend(_ a: Double, _ b: Double, _ start: Double, _ end: Double) -> Double {
      let u = min(1, max(0, (t - start) / (end - start)))
      return a + (b - a) * u * u * (3 - 2 * u)
    }
    let x = blend(startX, fromX, 0, 0.15) + blend(0, toX - fromX, 0.41, 0.68)
    let y =
      blend(clear, pick, 0.15, 0.27) + blend(0, clear - pick, 0.27, 0.41)
      + blend(0, drop - clear, 0.68, 0.85) + blend(0, clear - drop, 0.85, 1)
    return (x, y, t >= 0.27 && t < 0.85)
  }
}
