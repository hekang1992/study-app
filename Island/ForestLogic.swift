import Foundation

enum ForestCrop: String, CaseIterable {
  case carrot, tomato, corn, cheese, toast
  var weight: Int {
    switch self {
    case .carrot: 1
    case .tomato: 2
    case .corn: 3
    case .cheese: 4
    case .toast: 5
    }
  }
  var name: String {
    switch self {
    case .carrot: "胡萝卜"
    case .tomato: "番茄"
    case .corn: "玉米"
    case .cheese: "奶酪"
    case .toast: "面包"
    }
  }
}

struct ForestBoard {
  enum Side { case left, right }
  private struct Mission {
    let load: [ForestCrop]
    let supply: [ForestCrop: Int]
    let count: Int?
    let kinds: Int?
    let quota: (crop: ForestCrop, amount: Int)?
    init(
      _ load: [ForestCrop], _ supply: [ForestCrop: Int], count: Int? = nil, kinds: Int? = nil,
      quota: (ForestCrop, Int)? = nil
    ) {
      self.load = load
      self.supply = supply
      self.count = count
      self.kinds = kinds
      self.quota = quota
    }
  }
  // Four is the physical capacity of each pan. A lower quantity means a limited ingredient.
  private static let missions: [Mission] = [
    // Equal weights
    Mission([.tomato], [.carrot: 4, .corn: 4]),
    Mission([.corn], [.carrot: 4, .tomato: 4]),
    Mission([.carrot, .corn], [.tomato: 4, .corn: 4]),
    Mission([.tomato, .tomato], [.carrot: 4, .corn: 4]),
    Mission([.carrot, .carrot, .corn], [.tomato: 4, .corn: 4]),
    Mission([.tomato, .corn], [.carrot: 4, .corn: 4]),
    Mission([.tomato, .tomato, .tomato], [.carrot: 4, .corn: 4]),
    Mission([.carrot, .tomato, .tomato, .tomato], [.carrot: 4, .corn: 4]),
    Mission([.carrot, .corn, .corn], [.tomato: 4, .corn: 4]),
    Mission([.tomato, .tomato, .tomato, .tomato], [.carrot: 4, .corn: 4]),
    // Count and balance
    Mission([.cheese], [.carrot: 4, .tomato: 4, .corn: 4], count: 3),
    Mission([.carrot, .tomato, .tomato], [.carrot: 4, .corn: 4, .cheese: 4], count: 2),
    Mission([.carrot, .cheese], [.carrot: 4, .tomato: 4, .cheese: 4], count: 3),
    Mission([.tomato, .cheese], [.carrot: 4, .corn: 4, .cheese: 4], count: 2),
    Mission([.carrot, .tomato, .cheese], [.tomato: 4, .corn: 4, .cheese: 4], count: 2),
    Mission([.corn, .cheese], [.carrot: 4, .tomato: 4, .cheese: 4], count: 3),
    Mission([.tomato, .corn, .corn], [.tomato: 4, .corn: 4, .cheese: 4], count: 2),
    Mission([.carrot, .cheese, .cheese], [.carrot: 4, .tomato: 4, .corn: 4], count: 3),
    Mission([.corn, .corn, .corn], [.carrot: 4, .tomato: 4, .cheese: 4], count: 3),
    Mission([.carrot, .corn, .corn, .corn], [.carrot: 4, .tomato: 4, .cheese: 4], count: 3),
    // Different picnic foods
    Mission([.toast], [.carrot: 4, .corn: 4, .cheese: 4, .toast: 4], kinds: 2),
    Mission([.carrot, .toast], [.tomato: 4, .corn: 4, .cheese: 4, .toast: 4], kinds: 2),
    Mission([.carrot, .carrot, .toast], [.carrot: 4, .tomato: 4, .corn: 4, .cheese: 4], kinds: 3),
    Mission([.tomato, .toast], [.carrot: 4, .tomato: 4, .corn: 4], kinds: 3),
    Mission([.corn, .toast], [.carrot: 4, .tomato: 4, .cheese: 4], kinds: 2),
    Mission([.cheese, .toast], [.carrot: 4, .tomato: 4, .cheese: 4], kinds: 3),
    Mission([.carrot, .carrot, .cheese, .cheese], [.tomato: 4, .corn: 4, .toast: 4], kinds: 3),
    Mission([.toast, .toast], [.carrot: 4, .cheese: 4, .toast: 4], kinds: 2),
    Mission([.corn, .cheese, .cheese], [.carrot: 4, .cheese: 4, .toast: 4], kinds: 2),
    Mission([.cheese, .cheese, .cheese], [.tomato: 4, .corn: 4, .toast: 4], kinds: 2),
    // Limited supply
    Mission([.corn, .corn], [.carrot: 1, .corn: 1, .toast: 3]),
    Mission([.carrot, .carrot, .carrot, .cheese], [.tomato: 1, .cheese: 2, .toast: 2]),
    Mission([.carrot, .carrot, .carrot, .toast], [.tomato: 1, .corn: 2, .cheese: 1]),
    Mission([.cheese, .cheese], [.carrot: 2, .tomato: 3, .toast: 1]),
    Mission([.carrot, .carrot, .corn, .cheese], [.carrot: 1, .tomato: 2, .toast: 3]),
    Mission([.carrot, .tomato, .tomato, .toast], [.carrot: 1, .corn: 2, .cheese: 1]),
    Mission([.carrot, .toast, .toast], [.corn: 1, .cheese: 3, .toast: 2]),
    Mission([.corn, .corn, .toast], [.tomato: 1, .cheese: 1, .toast: 1]),
    Mission([.tomato, .tomato, .cheese, .cheese], [.carrot: 3, .corn: 1, .toast: 2]),
    Mission([.carrot, .cheese, .cheese, .cheese], [.carrot: 2, .tomato: 2, .corn: 2, .toast: 1]),
    // Count with limited supply
    Mission([.tomato, .tomato, .corn], [.carrot: 1, .tomato: 3, .corn: 2, .toast: 1], count: 4),
    Mission(
      [.tomato, .tomato, .cheese], [.carrot: 3, .tomato: 1, .corn: 1, .cheese: 2], count: 4),
    Mission([.tomato, .tomato, .toast], [.carrot: 1, .tomato: 1, .corn: 2, .cheese: 1], count: 4),
    Mission([.carrot, .cheese, .toast], [.tomato: 2, .corn: 3, .cheese: 2, .toast: 3], count: 4),
    Mission(
      [.carrot, .carrot, .cheese, .toast], [.tomato: 1, .corn: 3, .cheese: 1, .toast: 1], count: 4),
    Mission([.tomato, .cheese, .toast], [.carrot: 1, .tomato: 2, .corn: 2, .toast: 3], count: 4),
    Mission([.tomato, .toast, .toast], [.tomato: 2, .corn: 1, .cheese: 2, .toast: 1], count: 3),
    Mission([.corn, .toast, .toast], [.tomato: 1, .corn: 1, .cheese: 3, .toast: 1], count: 4),
    Mission(
      [.corn, .corn, .cheese, .cheese], [.carrot: 1, .tomato: 1, .cheese: 2, .toast: 2], count: 3),
    Mission(
      [.corn, .cheese, .cheese, .cheese], [.carrot: 1, .tomato: 3, .corn: 2, .toast: 3], count: 3),
    // Count and variety
    Mission(
      [.carrot, .corn, .cheese], [.carrot: 3, .tomato: 3, .corn: 1, .cheese: 3, .toast: 1],
      count: 4, kinds: 2),
    Mission(
      [.carrot, .corn, .toast], [.carrot: 2, .tomato: 3, .corn: 2, .cheese: 2, .toast: 3], count: 4,
      kinds: 2),
    Mission(
      [.tomato, .cheese, .cheese], [.carrot: 2, .corn: 1, .cheese: 2, .toast: 2], count: 4, kinds: 3
    ),
    Mission(
      [.tomato, .tomato, .tomato, .toast],
      [.carrot: 1, .tomato: 1, .corn: 2, .cheese: 1, .toast: 1], count: 4, kinds: 3),
    Mission(
      [.corn, .corn, .corn, .corn], [.carrot: 3, .tomato: 3, .corn: 1, .cheese: 1, .toast: 2],
      count: 4, kinds: 3),
    Mission(
      [.tomato, .corn, .corn, .toast], [.carrot: 2, .corn: 1, .cheese: 3, .toast: 2], count: 4,
      kinds: 2),
    Mission(
      [.carrot, .corn, .toast, .toast], [.carrot: 2, .tomato: 2, .corn: 1, .cheese: 3, .toast: 1],
      count: 4, kinds: 2),
    Mission(
      [.toast, .toast, .toast], [.carrot: 2, .tomato: 2, .corn: 1, .cheese: 3, .toast: 2], count: 4,
      kinds: 2),
    Mission(
      [.cheese, .cheese, .cheese, .cheese], [.tomato: 3, .corn: 2, .cheese: 2, .toast: 2], count: 4,
      kinds: 2),
    Mission(
      [.tomato, .toast, .toast, .toast], [.carrot: 1, .corn: 2, .cheese: 3, .toast: 2], count: 4,
      kinds: 2),
    // Exactly one of the named crop
    Mission(
      [.carrot, .carrot, .tomato, .toast], [.carrot: 4, .tomato: 4, .corn: 4, .cheese: 4],
      quota: (.corn, 1)),
    Mission(
      [.carrot, .tomato, .corn, .cheese], [.carrot: 4, .tomato: 4, .corn: 4, .toast: 4],
      quota: (.carrot, 1)),
    Mission(
      [.carrot, .corn, .corn, .toast], [.carrot: 4, .corn: 4, .cheese: 4, .toast: 4],
      quota: (.corn, 1)),
    Mission(
      [.carrot, .carrot, .carrot, .corn], [.carrot: 4, .tomato: 4, .corn: 4, .toast: 4],
      quota: (.tomato, 1)),
    Mission(
      [.tomato, .corn, .cheese, .toast], [.carrot: 4, .corn: 4, .cheese: 4, .toast: 4],
      quota: (.toast, 1)),
    Mission(
      [.cheese, .cheese, .cheese, .toast], [.corn: 4, .cheese: 4, .toast: 4],
      quota: (.corn, 1)),
    Mission(
      [.carrot, .tomato, .toast, .toast], [.tomato: 4, .corn: 4, .cheese: 4, .toast: 4],
      quota: (.toast, 1)),
    Mission(
      [.corn, .corn, .cheese, .toast], [.carrot: 4, .tomato: 4, .corn: 4, .toast: 4],
      quota: (.tomato, 1)),
    Mission(
      [.cheese, .cheese, .toast, .toast], [.carrot: 4, .corn: 4, .cheese: 4, .toast: 4],
      quota: (.corn, 1)),
    Mission(
      [.carrot, .carrot, .corn, .corn], [.carrot: 4, .tomato: 4, .corn: 4, .cheese: 4],
      quota: (.cheese, 1)),
    // Exactly two of the named crop
    Mission(
      [.carrot, .carrot, .tomato, .tomato], [.carrot: 4, .corn: 4, .cheese: 4, .toast: 4],
      quota: (.carrot, 2)),
    Mission(
      [.carrot, .cheese, .toast, .toast],
      [.carrot: 4, .tomato: 4, .corn: 4, .cheese: 4, .toast: 4],
      quota: (.cheese, 2)),
    Mission(
      [.carrot, .carrot, .tomato, .corn], [.carrot: 4, .corn: 4, .cheese: 4, .toast: 4],
      quota: (.carrot, 2)),
    Mission(
      [.tomato, .cheese, .cheese, .cheese],
      [.carrot: 4, .tomato: 4, .corn: 4, .cheese: 4, .toast: 4],
      quota: (.toast, 2)),
    Mission(
      [.tomato, .tomato, .corn, .toast], [.carrot: 4, .tomato: 4, .corn: 4, .cheese: 4, .toast: 4],
      quota: (.corn, 2)),
    Mission(
      [.carrot, .tomato, .corn, .corn], [.carrot: 4, .tomato: 4, .corn: 4, .cheese: 4, .toast: 4],
      quota: (.carrot, 2)),
    Mission(
      [.carrot, .corn, .cheese, .toast], [.carrot: 4, .tomato: 4, .corn: 4, .cheese: 4, .toast: 4],
      quota: (.toast, 2)),
    Mission(
      [.carrot, .corn, .corn, .cheese], [.carrot: 4, .tomato: 4, .corn: 4, .cheese: 4, .toast: 4],
      quota: (.tomato, 2)),
    Mission(
      [.tomato, .cheese, .toast, .toast], [.tomato: 4, .corn: 4, .cheese: 4, .toast: 4],
      quota: (.cheese, 2)),
    Mission(
      [.carrot, .tomato, .toast], [.carrot: 4, .tomato: 4, .corn: 4, .cheese: 4, .toast: 4],
      quota: (.carrot, 2)),
    // Combine the quota with total count and stock
    Mission(
      [.tomato, .tomato, .tomato, .cheese],
      [.carrot: 1, .tomato: 2, .corn: 3, .cheese: 1, .toast: 1],
      count: 4, quota: (.corn, 1)),
    Mission(
      [.corn, .corn, .corn, .toast], [.carrot: 2, .tomato: 1, .corn: 3, .cheese: 1, .toast: 3],
      count: 4, quota: (.toast, 2)),
    Mission(
      [.tomato, .tomato, .cheese, .toast],
      [.carrot: 1, .tomato: 3, .corn: 2, .cheese: 1, .toast: 3],
      count: 4, quota: (.corn, 1)),
    Mission(
      [.corn, .cheese, .toast], [.carrot: 2, .tomato: 1, .corn: 2, .cheese: 2, .toast: 3],
      count: 4, quota: (.toast, 1)),
    Mission(
      [.tomato, .corn, .corn, .corn], [.carrot: 1, .tomato: 2, .corn: 3, .cheese: 1, .toast: 3],
      count: 4, quota: (.cheese, 1)),
    Mission(
      [.corn, .corn, .cheese], [.carrot: 1, .tomato: 3, .corn: 3, .cheese: 1, .toast: 2],
      count: 4, quota: (.toast, 1)),
    Mission(
      [.tomato, .corn, .corn, .cheese], [.carrot: 3, .tomato: 3, .corn: 1, .cheese: 3, .toast: 1],
      count: 4, quota: (.cheese, 1)),
    Mission(
      [.carrot, .tomato, .cheese, .cheese],
      [.carrot: 2, .tomato: 2, .corn: 1, .cheese: 1, .toast: 1],
      count: 4, quota: (.toast, 1)),
    Mission(
      [.carrot, .tomato, .tomato, .cheese],
      [.carrot: 2, .tomato: 1, .corn: 1, .cheese: 3, .toast: 3],
      count: 4, quota: (.tomato, 1)),
    Mission(
      [.tomato, .corn, .cheese, .cheese],
      [.carrot: 1, .tomato: 3, .corn: 1, .cheese: 3, .toast: 2],
      count: 4, quota: (.toast, 1)),
    // Combine the quota with variety and stock
    Mission(
      [.cheese, .cheese, .toast], [.carrot: 2, .tomato: 3, .corn: 1, .cheese: 3, .toast: 2],
      kinds: 3, quota: (.toast, 1)),
    Mission(
      [.tomato, .tomato, .corn, .corn], [.carrot: 3, .tomato: 1, .corn: 2, .cheese: 3, .toast: 1],
      kinds: 3, quota: (.carrot, 1)),
    Mission(
      [.tomato, .tomato, .corn, .cheese],
      [.carrot: 3, .tomato: 3, .corn: 1, .cheese: 3, .toast: 1],
      kinds: 2, quota: (.toast, 1)),
    Mission(
      [.tomato, .tomato, .tomato, .corn],
      [.carrot: 1, .tomato: 3, .corn: 1, .cheese: 2, .toast: 3],
      kinds: 3, quota: (.cheese, 1)),
    Mission(
      [.carrot, .carrot, .toast, .toast],
      [.carrot: 3, .tomato: 3, .corn: 1, .cheese: 2, .toast: 1],
      kinds: 3, quota: (.toast, 1)),
    Mission(
      [.tomato, .corn, .cheese], [.carrot: 2, .tomato: 3, .corn: 1, .cheese: 3, .toast: 3],
      kinds: 3, quota: (.carrot, 1)),
    Mission(
      [.carrot, .tomato, .corn, .toast], [.carrot: 1, .tomato: 1, .corn: 2, .cheese: 2, .toast: 2],
      kinds: 2, quota: (.toast, 1)),
    Mission(
      [.carrot, .tomato, .tomato, .corn],
      [.carrot: 3, .tomato: 1, .corn: 1, .cheese: 3, .toast: 2],
      kinds: 3, quota: (.corn, 1)),
    Mission(
      [.carrot, .corn, .cheese, .cheese],
      [.carrot: 3, .tomato: 1, .corn: 2, .cheese: 1, .toast: 2],
      kinds: 3, quota: (.toast, 1)),
    Mission(
      [.tomato, .corn, .toast], [.carrot: 2, .tomato: 3, .corn: 1, .cheese: 3, .toast: 3],
      kinds: 2, quota: (.cheese, 1)),
  ]
  private var task: Mission { Self.missions[level] }
  private var awarded = false
  private var challenge: [ForestCrop] = []
  private var experiment: ([ForestCrop], [ForestCrop]) = ([], [])
  private(set) var level = 0
  private(set) var lab = false
  private(set) var left: [ForestCrop] = []
  private(set) var right: [ForestCrop] = []

  init(level: Int = 0) {
    self.level = max(0, min(Self.missions.count - 1, level))
    reset()
  }
  var total: Int { Self.missions.count }
  var requiredCount: Int? { lab ? nil : task.count }
  var requiredKinds: Int? { lab ? nil : task.kinds }
  var quota: (crop: ForestCrop, amount: Int)? { lab ? nil : task.quota }
  var quotaMet: Bool {
    guard let quota else { return true }
    return right.filter { $0 == quota.crop }.count == quota.amount
  }
  var choices: [ForestCrop] { ForestCrop.allCases.filter { lab || task.supply[$0] != nil } }
  var limited: Bool { !lab && task.supply.values.contains { $0 < 4 } }
  func remaining(_ crop: ForestCrop) -> Int {
    if lab { return 4 }
    return (task.supply[crop] ?? 0) - right.filter { $0 == crop }.count
  }
  var solved: Bool {
    !lab && quotaMet && mass(.left) == mass(.right)
      && (requiredCount == nil || right.count == requiredCount)
      && (requiredKinds == nil || Set(right).count == requiredKinds)
  }
  // Only suggest an ingredient if at least one complete recipe extends this exact position.
  var hint: ForestCrop? {
    guard !lab && !solved && mass(.right) < mass(.left) && right.count < (requiredCount ?? 4) else {
      return nil
    }
    if let quota {
      let used = right.filter { $0 == quota.crop }.count
      guard used <= quota.amount else { return nil }
      // Try the named crop first, but only if this prefix can still be completed.
      if used < quota.amount {
        guard remaining(quota.crop) > 0 else { return nil }
        var step = self
        step.add(quota.crop, to: .right)
        return step.solved || step.hint != nil ? quota.crop : nil
      }
    }
    for item in choices where remaining(item) > 0 {
      var step = self
      step.add(item, to: .right)
      if step.solved || step.hint != nil { return item }
    }
    return nil
  }
  var tilt: Double { tanh(Double(mass(.right) - mass(.left)) * 0.35) }
  func mass(_ side: Side) -> Int {
    (side == .left ? left : right).reduce(0) { $0 + $1.weight }
  }
  mutating func add(_ crop: ForestCrop, to side: Side) {
    guard remaining(crop) > 0 else { return }
    if side == .right && right.count < 4 { right.append(crop) }
    if side == .left && lab && left.count < 4 { left.append(crop) }
  }
  mutating func remove(at index: Int, from side: Side) {
    if side == .right && right.indices.contains(index) { right.remove(at: index) }
    if side == .left && lab && left.indices.contains(index) { left.remove(at: index) }
  }
  mutating func reset() {
    left = lab ? [] : task.load
    right = []
  }
  mutating func toggleLab() {
    if lab {
      experiment = (left, right)
      left = task.load
      right = challenge
    } else {
      challenge = right
      (left, right) = experiment
    }
    lab.toggle()
  }
  mutating func award() -> Bool {
    guard solved && !awarded else { return false }
    awarded = true
    return true
  }
}

struct ForestBeam {
  let width: Double
  let height: Double
  let tilt: Double
  var hingeY: Double { height * 0.54 }
  var length: Double { width * 0.52 }
  var angle: Double { asin(tilt * height * 0.076 / max(1, length / 2)) }
  func anchor(_ side: ForestBoard.Side) -> CGPoint {
    let arm = (side == .left ? -1.0 : 1.0) * length / 2
    return CGPoint(x: width / 2 + arm * cos(angle), y: hingeY + arm * sin(angle))
  }
}
