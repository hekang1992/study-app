enum BondField: Int, CaseIterable {
  case whole, left, right
  var name: String { ["一共", "左边", "右边"][rawValue] }
}

struct NumberBond: Hashable {
  static let totals = 2...10

  let whole: Int
  let left: Int
  var right: Int { whole - left }
  subscript(field: BondField) -> Int { [whole, left, right][field.rawValue] }

  static func splits(of n: Int) -> [Self] {
    guard totals.contains(n) else { return [] }
    return (1..<n).map { Self(whole: n, left: $0) }
  }

  // Keep the 100 saved stage slots: 45 by total, 45 by left part, then 10 comparing 9 and 10.
  static let stages: [Self] = {
    let byTotal = totals.flatMap { splits(of: $0) }
    let byLeft = byTotal.sorted { ($0.left, $0.whole) < ($1.left, $1.whole) }
    let review = (1...5).flatMap { left in
      [Self(whole: 9, left: left), Self(whole: 10, left: left)]
    }
    return byTotal + byLeft + review
  }()
}

struct BondQuiz {
  let bond: NumberBond
  private(set) var focus = BondField.whole
  private(set) var filled = Set<BondField>()
  var solved: Bool { filled.count == BondField.allCases.count }
  init(_ bond: NumberBond) { self.bond = bond }

  mutating func select(_ field: BondField) {
    if !filled.contains(field) { focus = field }
  }

  mutating func answer(_ value: Int) -> Bool {
    guard !solved, value == bond[focus] else { return false }
    filled.insert(focus)
    if let next = BondField.allCases.first(where: { !filled.contains($0) }) { focus = next }
    return true
  }

  func choices(advanced: Bool) -> [Int] {
    let answer = bond[focus]
    let size = advanced ? 4 : 3
    let offset = (bond.left + bond.whole + focus.rawValue) % size
    let start = max(1, min(NumberBond.totals.upperBound - size + 1, answer - offset))
    return Array(start..<(start + size))
  }
}
