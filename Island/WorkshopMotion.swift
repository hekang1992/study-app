import Foundation

struct KitPiece: Decodable {
  let name, image, anim: String
  let x, y, w, h, px, py: Double
  let depth: Int
}

struct KitModel: Identifiable, Decodable {
  let id: Int
  static func category(_ id: Int) -> Int { id < 20 ? id / 5 : (id - 20) / 5 }
  let name, action: String
  let parts: [KitPiece]
  static let all: [KitModel] = {
    guard let url = Bundle.main.url(forResource: "Workshop", withExtension: "json"),
      let data = try? Data(contentsOf: url),
      let kits = try? JSONDecoder().decode([KitModel].self, from: data),
      kits.count == 30,
      kits.enumerated().allSatisfy({ $0.offset == $0.element.id && $0.element.parts.count == 8 })
    else { return [] }
    return kits
  }()
  // Rotate the constrained slots by model. Each tier requires a different pairing
  // of the first two constraints, so a single build cannot solve two tiers.
  func targets(_ task: Int) -> [Int] {
    let order = (0..<4).map { ((id + $0) % 4) * 2 }
    let bit = (id / 4) % 2
    let choices: [Int]
    switch task {
    case 0: choices = [1 - bit, bit]
    case 1: choices = [bit, 1 - bit, (id / 8) % 2]
    case 2: choices = [bit, bit, 1 - bit, id % 2]
    case 3: choices = [bit, bit, bit, 1 - bit]
    case 4: choices = [1 - bit, 1 - bit, bit, 1 - bit]
    default: return []
    }
    return zip(order, choices).map(+).sorted()
  }

  func matches(_ mask: Int, _ task: Int) -> Bool {
    guard (0..<16).contains(mask), (0..<5).contains(task) else { return false }
    return targets(task).allSatisfy { ((mask >> ($0 / 2)) & 1) == ($0 % 2) }
  }
}

/// A fresh trial owns its parts. Saved designs, examples and the album never populate it.
struct KitChallenge {
  let stage: Int
  var modelID: Int { stage % 20 }
  var tier: Int { stage / 20 }
  private(set) var slots: [Int?] = [nil, nil, nil, nil]
  private(set) var solved = false

  init?(stage: Int) {
    guard (0..<100).contains(stage) else { return nil }
    self.stage = stage
  }

  mutating func replace(_ parts: [Int?]) {
    guard !solved, parts.count == 4, parts.allSatisfy({ $0 == nil || $0 == 0 || $0 == 1 })
    else { return }
    slots = parts
  }

  mutating func launch(_ model: KitModel, current: Int) -> Bool {
    guard !solved, stage == current, model.id == modelID else { return false }
    var mask = 0
    for (index, choice) in slots.enumerated() {
      guard let choice else { return false }
      mask |= choice << index
    }
    solved = model.matches(mask, tier)
    return solved
  }
}
