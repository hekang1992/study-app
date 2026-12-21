import Foundation

struct Bead: Hashable {
  let shape: Int, color: Int
  var title: String {
    ["红色", "黄色", "蓝色", "绿色", "紫色", "橙色"][color] + ["圆形", "三角形", "正方形", "星形", "心形", "菱形"][shape]
  }
}
struct PatternLevel {
  static let chapters = [
    "轮流排队", "三个一组", "谁藏起来了", "四个一组", "颜色和形状", "小小推理家",
    "镜子排队", "隔格找规律", "形色双节拍", "轮换接力",
  ]
  static let count = chapters.count * 10

  // The slot numbers name positions in a motif, independent of the actual bead.
  // They also tell the hint which visible clues apply to the selected gap.
  enum Rule {
    case repeating(Int)
    case mirror(Int)
    case lanes(Int, Int)
    case rhythm(Int, Int)
    case turn(Int, Int, Int)

    var prompt: String? {
      switch self {
      case .repeating: return nil
      case .mirror(let length): return "\(length) 个一组，左右对称"
      case .lanes(let a, let b): return "隔格看，\(a) 个和 \(b) 个"
      case .rhythm(let shape, let color): return "形状每 \(shape) 格，颜色每 \(color) 格"
      case .turn(let length, let shape, let color):
        let moves = [-1: "右移", 0: "不动", 1: "左移", 2: "移两格"]
        if shape == color { return "\(length) 个一组，整组" + moves[shape]! }
        return "\(length) 个一组，形状" + moves[shape]! + "，颜色" + moves[color]!
      }
    }

    func slots(_ i: Int) -> (shape: Int, color: Int) {
      let slot: Int
      switch self {
      case .repeating(let n): slot = i % n
      case .mirror(let n): slot = min(i % n, n - 1 - i % n)
      case .lanes(let left, let right):
        slot = i.isMultiple(of: 2) ? i / 2 % left : left + i / 2 % right
      case .rhythm(let shape, let color): return (i % shape, i % color)
      case .turn(let n, let shape, let color):
        func shift(_ step: Int) -> Int { (i + (i / n) * (n + step)) % n }
        return (shift(shape), shift(color))
      }
      return (slot, slot)
    }
  }
  let rule: Rule
  private let offset: Int
  func slots(_ i: Int) -> (shape: Int, color: Int) { rule.slots(i + offset) }
  func startsGroup(_ i: Int) -> Bool {
    switch rule {
    case .mirror(let n), .turn(let n, _, _): return (i + offset).isMultiple(of: n)
    default: return false
    }
  }

  let items: [Bead], holes: [Int], choices: [Bead], period: Int
  init(_ n: Int, extending: Bool = false) {
    if n >= 60 {
      self.init(course: Self.courses[n - 60], number: n, extending: extending)
    } else {
      self.init(original: n, extending: extending)
    }
  }

  private init(original n: Int, extending: Bool) {
    let chapter = n / 10
    let k = n % 10
    let rules = [
      ["01", "01", "01", "01", "10", "10", "01", "01", "10", "01"],
      ["001", "001", "011", "011", "010", "010", "012", "012", "120", "201"],
      ["01", "10", "001", "011", "012", "120", "201", "001", "010", "012"],
      ["0011", "0011", "0111", "0001", "0121", "0120", "0102", "0112", "0123", "0312"],
      ["01", "001", "011", "012", "012", "0011", "0211", "0102", "0123", "0312"],
      ["0123", "0121", "0120", "0132", "00121", "01221", "01203", "01213", "01234", "03142"],
    ]
    let rule = rules[chapter][k].compactMap { $0.wholeNumberValue }
    let p = rule.count
    period = p
    self.rule = .repeating(p)
    let tokenCount = 1 + (rule.max() ?? 0)
    let pureColor = chapter < 4 && n % 2 == 0
    let pureShape = chapter < 4 && !pureColor
    func make(_ i: Int) -> Bead {
      if n == 1 { return Bead(shape: i == 0 ? 1 : 0, color: 2) }
      if pureColor { return Bead(shape: (n / 4) % 5, color: (i + n / 2) % 6) }
      if pureShape { return Bead(shape: (i + n / 2) % 6, color: (n / 3 + 2) % 6) }
      // Some choices share only shape or only color.
      let type = [0, 1, 0, 1, 2, 2][i]
      let hue = [0, 1, 1, 0, 1, 2][i]
      return Bead(shape: (type + n) % 6, color: (hue + n / 3) % 6)
    }
    var opts = (0..<tokenCount).map(make)
    if (chapter >= 4 || k >= 6) && tokenCount < 4 { opts.append(make(tokenCount)) }
    var rng = StableChoices(seed: UInt64(57 + n * 173))
    opts.shuffle(using: &rng)
    choices = opts
    let last = 2 * p
    let empty: [Int]
    switch chapter {
    case 0: empty = k < 3 ? [6] : k < 6 ? [7] : k < 8 ? [4 + k % 2] : [5, 6]
    case 1: empty = k < 8 ? [last + k % 3] : [last + 1, last + 2]
    case 2: empty = k < 5 ? [p + k % p] : [p + (k + 1) % p, last + 1]
    case 3: empty = k < 4 ? [last + k % 4] : [last - 2 + k % 3, last + 1 + k % 3]
    case 4: empty = k < 5 ? [last + (k + 1) % p] : [p + k % p, last + (k + 1) % p]
    default: empty = k < 4 ? [p + 1, last, last + 2] : [p + 2 + k % 3, last, last + 1]
    }
    let size = max((empty.max() ?? last) + 1, 2 * p + (chapter == 2 || chapter == 0 ? 3 : 0))
    // Keep the last two complete cycles in view even on the longest boards.
    let start = extending ? max(0, size - 10) : 0
    offset = start
    let end = extending ? size + 2 : size
    holes = extending ? [size - start, size - start + 1] : empty
    items = (start..<end).map { make(rule[$0 % p]) }
  }
  // The two strings list the shapes and colors for each slot, respectively.
  private typealias Course = (rule: Rule, shapes: String, colors: String, size: Int, gaps: [Int])
  private static let courses: [Course] = [
    (.mirror(4), "03", "22", 10, [6, 7]),
    (.mirror(5), "444", "025", 10, [6, 9]),
    (.mirror(6), "125", "313", 12, [7, 8]),
    (.mirror(5), "040", "134", 10, [3, 7, 9]),
    (.mirror(6), "323", "205", 12, [2, 6, 10]),
    (.mirror(4), "45", "04", 11, [1, 4, 7]),
    (.mirror(5), "213", "044", 11, [2, 5, 8]),
    (.mirror(6), "105", "032", 12, [1, 3, 6, 10]),
    (.mirror(5), "450", "351", 10, [1, 4, 6, 7]),
    (.mirror(6), "324", "240", 12, [0, 3, 7, 11]),

    (.lanes(1, 2), "014", "233", 10, [6, 9]),
    (.lanes(2, 1), "553", "042", 11, [7, 8]),
    (.lanes(2, 2), "0423", "0033", 12, [5, 10]),
    (.lanes(1, 3), "3014", "1222", 12, [4, 7, 11]),
    (.lanes(3, 1), "1115", "0234", 12, [2, 9, 10]),
    (.lanes(2, 2), "1055", "4413", 11, [3, 6, 8]),
    (.lanes(3, 3), "015333", "222014", 12, [4, 7, 9]),
    (.lanes(3, 3), "454012", "204333", 12, [1, 4, 6, 9]),
    (.lanes(3, 3), "112040", "145320", 12, [2, 5, 7, 10]),
    (.lanes(3, 3), "425135", "123204", 12, [1, 3, 8, 10]),

    (.rhythm(2, 3), "03", "024", 12, [7, 10]),
    (.rhythm(3, 2), "412", "13", 11, [6, 9]),
    (.rhythm(2, 4), "51", "2303", 10, [3, 8, 9]),
    (.rhythm(4, 2), "3020", "24", 11, [2, 5, 8]),
    (.rhythm(2, 3), "24", "003", 10, [1, 6, 7]),
    (.rhythm(3, 2), "550", "25", 11, [2, 4, 8]),
    (.rhythm(2, 4), "30", "4210", 12, [1, 4, 7, 10]),
    (.rhythm(4, 2), "4152", "02", 11, [2, 5, 7, 10]),
    (.rhythm(3, 2), "234", "30", 12, [1, 4, 6, 10]),
    (.rhythm(2, 3), "15", "324", 12, [0, 2, 6, 11]),

    (.turn(3, 1, 1), "014", "222", 12, [5, 7]),
    (.turn(3, -1, -1), "333", "024", 12, [4, 8]),
    (.turn(4, 2, 2), "4251", "0202", 12, [5, 6, 9]),
    (.turn(3, 1, 0), "543", "130", 12, [3, 7, 11]),
    (.turn(3, 0, -1), "132", "420", 12, [4, 6, 10]),
    (.turn(3, -1, 0), "035", "212", 12, [5, 8, 9]),
    (.turn(3, 0, 1), "141", "043", 12, [3, 6, 8, 10]),
    (.turn(3, 1, -1), "240", "205", 12, [4, 5, 7, 9]),
    (.turn(3, -1, 1), "531", "312", 12, [1, 5, 6, 11]),
    (.turn(3, 1, -1), "413", "042", 12, [2, 3, 7, 10]),
  ]

  private init(course: Course, number: Int, extending: Bool) {
    rule = course.rule
    let shapes = course.shapes.compactMap(\.wholeNumberValue)
    let colors = course.colors.compactMap(\.wholeNumberValue)
    func bead(_ i: Int) -> Bead {
      let slot = course.rule.slots(i)
      return Bead(shape: shapes[slot.shape], color: colors[slot.color])
    }
    // Keep the same phase when the two bonus cells push the start off screen.
    let start = extending ? max(0, course.size - 10) : 0
    offset = start
    let end = course.size + (extending ? 2 : 0)
    items = (start..<end).map(bead)
    holes = extending ? [end - start - 2, end - start - 1] : course.gaps
    period = (1...course.size).first { p in
      (0..<course.size).allSatisfy { bead($0) == bead($0 + p) }
    }!
    var rng = StableChoices(seed: UInt64(57 + number * 173))
    var options: [Bead] = []
    for i in holes where !options.contains(items[i]) { options.append(items[i]) }
    // Include plausible distractors matching only the color or only the shape.
    let candidates = shapes.flatMap { shape in colors.map { Bead(shape: shape, color: $0) } }
    let limit = number < 70 ? 4 : 5
    for bead in candidates.shuffled(using: &rng)
    where options.count < limit && !options.contains(bead) {
      options.append(bead)
    }
    choices = options.shuffled(using: &rng)
  }

  private struct StableChoices: RandomNumberGenerator {
    var seed: UInt64
    mutating func next() -> UInt64 {
      seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
      return seed
    }
  }
}
struct PatternRun: Codable {
  static let key = "patterns.v1"
  private(set) var current = 0, cleared = 0
  private(set) var filled = Set<Int>()
  // Original saves have no practice flag.
  private var practice: Bool?
  private struct Draft: Codable {
    let practice: Bool
    let filled: Set<Int>
  }
  private var drafts: [Int: Draft]?
  var extending: Bool { practice == true }
  var level: PatternLevel { PatternLevel(current, extending: extending) }
  var done: Bool { filled.count == level.holes.count }
  var next: Int? { level.holes.first { !filled.contains($0) } }
  mutating func jump(_ index: Int) -> Bool {
    guard (0..<PatternLevel.count).contains(index), index <= cleared else { return false }
    if !done && (!filled.isEmpty || extending) {
      if drafts == nil { drafts = [:] }
      let draft = Draft(practice: extending, filled: filled)
      drafts?[current] = draft
    }
    current = index
    let saved = drafts?.removeValue(forKey: index)
    practice = index < cleared && saved?.practice == true
    filled = []
    if let saved, saved.practice == extending, saved.filled.isSubset(of: level.holes),
      saved.filled.count < level.holes.count
    {
      filled = saved.filled
    }
    return true
  }
  mutating func extend() -> Bool {
    guard done, !extending else { return false }
    practice = true
    filled = []
    return true
  }
  mutating func fill(_ index: Int, _ answer: Bead) -> Bool {
    guard level.holes.contains(index), !filled.contains(index), level.items[index] == answer else {
      return false
    }
    filled.insert(index)
    if done && !extending { cleared = max(cleared, current + 1) }
    return true
  }
  func save(_ defaults: UserDefaults = .standard) {
    defaults.set(try? JSONEncoder().encode(self), forKey: Self.key)
  }
  static func load(_ defaults: UserDefaults = .standard) -> PatternRun {
    guard let data = defaults.data(forKey: key),
      let value = try? JSONDecoder().decode(Self.self, from: data),
      (0...PatternLevel.count).contains(value.cleared),
      (0..<PatternLevel.count).contains(value.current),
      value.current <= value.cleared,
      !value.extending || value.current < value.cleared,
      value.filled.isSubset(of: value.level.holes)
    else { return Self() }
    return value
  }
}
