import Foundation

enum IslandTale: Int, CaseIterable, Identifiable {
  case bridge, harvest, rescue
  var id: Int { rawValue }
  var title: String { ["雨后修桥", "农场送餐", "深海救援"][id] }
  var subtitle: String { ["帮校车开过小桥", "把新鲜蔬菜做成披萨", "带迷路的小鱼回家"][id] }
  var picture: String { ["poster1", "tomato", "poster8"][id] }
  var steps: [IslandJob] {
    switch self {
    case .bridge: return [.dig, .lift, .lights, .school]
    case .harvest: return [.water, .pack, .deliver, .cook]
    case .rescue: return [.weigh, .dive, .discover]
    }
  }
}
enum IslandJob: Int, Codable {
  case dig, lift, lights, school, water, pack, deliver, cook, weigh, dive, discover
  var title: String {
    ["清走泥沙", "吊起建材", "排好桥灯", "接同学过桥", "给菜地浇水", "采摘分箱", "开车送菜", "烤蔬菜披萨", "平衡补给", "潜艇救援", "认识海洋伙伴"][
      rawValue]
  }
  var prompt: String {
    [
      "大雨冲来泥沙，挖开通道吧", "把木箱吊上桥头的货台", "找规律，点亮桥上的灯", "接齐同学，开到车站", "接通水渠，浇灌两块菜地", "点蔬菜，把两箱装得一样多",
      "连起两箱菜，送到餐厅", "用送来的两种菜做披萨", "称一称，让两边一样重", "排方向，接小鱼回红旗港", "找一找，哪种动物用鳃呼吸？",
    ][rawValue]
  }
  var location: Int { [6, 6, 8, 0, 2, 9, 0, 5, 4, 7, 4][rawValue] }
  var machine: Int? {
    switch self {
    case .dig: return 0
    case .lift: return 1
    case .deliver: return 2
    case .dive: return 8
    default: return nil
    }
  }
}

struct IslandJournal: Codable, Equatable {
  private(set) var lots = Array(repeating: 0, count: 6)
  private(set) var rewards = 0
  private var pages = [0, 0, 0]
  var recent = 0
  var produce: [Int] = []
  var load: [Int] = []
  var pantry: [Int] = []
  var lights: [Int] = []
  var paint: [Int: Int] = [:]
  static let key = "island.atlas.v1"
  func next(_ tale: IslandTale) -> IslandJob? {
    let i = pages[tale.id]
    return tale.steps.indices.contains(i) ? tale.steps[i] : nil
  }
  func page(_ tale: IslandTale) -> Int { pages[tale.id] }
  @discardableResult mutating func finish(_ job: IslandJob, in tale: IslandTale) -> Bool {
    guard job == next(tale) else { return false }
    switch job {
    case .water: produce = [3, 0]
    case .pack: load = produce
    case .deliver:
      pantry = load
      load = []
    case .cook:
      pantry = []
      produce = []
    default: break
    }
    pages[tale.id] += 1
    if next(tale) == nil { rewards |= 1 << tale.id }
    recent = tale.id
    return true
  }
  mutating func replay(_ tale: IslandTale) {
    pages[tale.id] = 0
    if tale == .harvest {
      produce = []
      load = []
      pantry = []
    }
  }
  @discardableResult mutating func decorate(_ index: Int, with value: Int) -> Bool {
    guard lots.indices.contains(index), (0...6).contains(value), lots[index] != value else {
      return false
    }
    lots[index] = value
    return true
  }
  func save(_ store: UserDefaults = .standard) {
    if let data = try? JSONEncoder().encode(self) { store.set(data, forKey: Self.key) }
  }
  static func load(_ store: UserDefaults = .standard) -> Self {
    guard let data = store.data(forKey: key),
      let v = try? JSONDecoder().decode(Self.self, from: data),
      v.lots.count == 6, v.lots.allSatisfy({ (0...6).contains($0) }), v.pages.count == 3,
      IslandTale.allCases.allSatisfy({ (0...$0.steps.count).contains(v.page($0)) }),
      v.lights.allSatisfy({ (0...2).contains($0) })
    else { return Self() }
    return v
  }
}

// Jobs use a value copy of a saved build. Repairs cannot overwrite a child's original.
struct DispatchModel: Equatable {
  let kit: Int
  var draft: ModuleBuild
  var paint: Int
  var essential: [ModulePart] {
    let names: [String]
    switch kit {
    case 0: names = ["底盘", "驾驶室", "后轮外侧", "前轮外侧", "后轮内侧", "前轮内侧", "臂座", "大臂", "小臂", "铲斗"]
    case 1: names = ["底盘", "驾驶室", "后轮外侧", "前轮外侧", "后轮内侧", "前轮内侧", "吊臂", "木箱"]
    case 2: names = ["底盘", "驾驶室", "后轮外侧", "前轮外侧", "后轮内侧", "前轮内侧", "车斗支座", "货斗"]
    default: names = ["艇身", "尾轴", "静音桨", "顶舱", "短鳍"]
    }
    return names.compactMap { name in AssemblyGuide.sequences[kit].first { $0.title == name } }
  }
  var missing: [ModulePart] {
    essential.filter { seat in
      !draft.pieces.contains { item in
        item.seated && item.part.socketID == seat.id && (seat.title != "木箱" || item.part.original)
      }
    }
  }
  var ready: Bool { missing.isEmpty }
  var boosted: Bool {
    draft.pieces.contains {
      guard $0.seated && $0.part.kit == kit else { return false }
      switch kit {
      case 0: return $0.part.title == "抓斗"
      case 2: return ["前越野轮外侧", "后越野轮外侧"].contains($0.part.title)
      case 8: return $0.part.title == "快速桨"
      default: return false
      }
    }
  }
  var slots: [Int?] {
    let keys =
      kit == 8
      ? ["潜望镜", "静音桨", "短鳍", "探照灯"]
      : ["后轮外侧", "前轮外侧", "警示灯", kit == 2 ? "货斗" : kit == 1 ? "木箱" : "铲斗"]
    return keys.map { name in
      draft.pieces.first {
        $0.seated && $0.part.kit == kit && ModulePart.catalog[$0.part.socketID].title == name
      }.map { $0.part.original ? 0 : 1 }
    }
  }
  @discardableResult mutating func repair(_ part: ModulePart) -> Bool {
    guard part.kit == kit else { return false }
    var copy = draft
    for item in copy.pieces where item.part.socketID == part.socketID { copy.remove(item.id) }
    let proposal = copy.proposal(for: part, anchor: nil)
    guard proposal.block.source == part.id, proposal.block.seated, proposal.action != .blocked
    else { return false }
    draft = proposal.result
    return true
  }
}
