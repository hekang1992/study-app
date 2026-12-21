import Foundation

struct WorkshopBook: Codable, Equatable {
  private static let key = "island.workshop.v1"
  private static let models = 0..<20
  private static let empty: [Int?] = [nil, nil, nil, nil]

  // Opening an untouched kit shows a working example. An intentionally empty kit stays empty.
  private var opened: Set<Int> = []
  private var removed: [Int: [Int?]] = [:]
  func reassembly(_ id: Int) -> [Int?] { removed[id] ?? [0, 0, 0, 0] }
  mutating func rememberParts(_ id: Int) {
    guard Self.models.contains(id), slots(id) != Self.empty else { return }
    removed[id] = slots(id)
  }
  private var finishes: [Int: Int] = [:]
  mutating func open(_ id: Int) {
    guard Self.models.contains(id) else { return }
    current = id
    if opened.insert(id).inserted && designs[id] == nil {
      designs[id] = [0, 0, 0, 0]
    }
  }
  func finish(_ id: Int) -> Int { finishes[id] ?? 0 }
  mutating func paint(_ id: Int, _ index: Int) {
    guard Self.models.contains(id), (0...5).contains(index) else { return }
    finishes[id] = index == 0 ? nil : index
  }
  private var designs: [Int: [Int?]] = [:]
  private var discoveries: [Int: Set<Int>] = [:]
  var current: Int? {
    didSet {
      if let id = current, !Self.models.contains(id) { current = oldValue }
    }
  }

  init() {}

  func slots(_ id: Int) -> [Int?] { designs[id] ?? Self.empty }

  func mask(_ id: Int) -> Int? {
    guard let choices = designs[id] else { return nil }
    var result = 0
    for (slot, choice) in choices.enumerated() {
      guard let choice else { return nil }
      result |= choice << slot
    }
    return result
  }

  @discardableResult
  mutating func fit(_ id: Int, slot: Int, option: Int?) -> Bool {
    guard Self.models.contains(id), Self.empty.indices.contains(slot),
      option == nil || option == 0 || option == 1
    else { return false }
    var parts = slots(id)
    guard parts[slot] != option else { return false }
    parts[slot] = option
    designs[id] = parts == Self.empty ? nil : parts
    return true
  }

  @discardableResult
  mutating func reset(_ id: Int) -> Bool {
    designs.removeValue(forKey: id) != nil
  }

  @discardableResult
  mutating func record(_ id: Int) -> Bool {
    guard let mask = mask(id) else { return false }
    return discoveries[id, default: []].insert(mask).inserted
  }

  func tried(_ id: Int) -> Set<Int> { discoveries[id] ?? [] }
  var total: Int { discoveries.values.reduce(0) { $0 + $1.count } }
  var finished: Int { discoveries.count }

  func save(to defaults: UserDefaults = .standard) {
    guard let data = try? JSONEncoder().encode(self) else { return }
    defaults.set(data, forKey: Self.key)
  }

  static func load(from defaults: UserDefaults = .standard) -> Self {
    guard let data = defaults.data(forKey: key),
      let book = try? JSONDecoder().decode(Self.self, from: data)
    else { return Self() }
    return book
  }

  // Recover valid models and discoveries even when a different design is damaged.
  init(from decoder: Decoder) throws {
    let values = try decoder.container(keyedBy: CodingKeys.self)
    if let id = try? values.decode(Int.self, forKey: .current), Self.models.contains(id) {
      current = id
    }
    opened =
      (try? values.decode(Set<Int>.self, forKey: .opened))?.filter { Self.models.contains($0) }
      ?? []
    finishes = ((try? values.decode([Int: Int].self, forKey: .finishes)) ?? [:]).filter {
      Self.models.contains($0.key) && (1...5).contains($0.value)
    }
    let stacks = try? values.decode([Int: [Int?]].self, forKey: .removed)
    removed = (stacks ?? [:]).filter { id, parts in
      Self.models.contains(id) && parts.count == 4 && parts != Self.empty
        && parts.allSatisfy { $0 == nil || $0 == 0 || $0 == 1 }
    }
    let saved = try? values.decode([Int: [Int?]].self, forKey: .designs)
    let tried = try? values.decode([Int: Set<Int>].self, forKey: .discoveries)
    for id in Self.models {
      if let parts = saved?[id], parts.count == Self.empty.count, parts != Self.empty,
        parts.allSatisfy({ $0 == nil || $0 == 0 || $0 == 1 })
      {
        designs[id] = parts
      }
      if let valid = tried?[id]?.filter({ (0..<16).contains($0) }), !valid.isEmpty {
        discoveries[id] = valid
      }
    }
  }
}
