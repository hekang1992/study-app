import Foundation

// Classic owns saved template 20, but does not have a Workshop.json entry.
enum TemplateID {
  static let classic = 20
  static func fromModel(_ id: Int) -> Int { id < classic ? id : id + 1 }
  static func model(_ kit: Int) -> Int {
    precondition(kit != classic)
    return kit < classic ? kit : kit - 1
  }
}

struct ModulePart: Codable, Identifiable {
  let id, kit: Int
  let title: String
  let original: Bool
  let origin, size: [Double]
  let legacyOrigin: [Double]?
  let priorOrigin: [Double]?
  var center: SIMD3<Double> { SIMD3(origin[0], origin[1], origin[2]) }
  var isLoad: Bool { kit == 1 && (title == "木箱" || title == "铁球") }
  var isBoom: Bool { kit == 1 && title == "吊臂" }
  var isRig: Bool { isLoad || isBoom }
  // Pivots from Art/workshop_blender.py. The centre of a bent boom can be in empty air.
  var installationPoint: SIMD3<Double> {
    switch (kit, title) {
    case (1, "吊臂"): return SIMD3(27, 80, 22)
    case (1, "木箱"), (1, "铁球"): return SIMD3(179, 171, 0)
    case (0, "大臂"): return SIMD3(86, 87, 20)
    case (0, "小臂"): return SIMD3(151, 164, 23)
    case (0, "铲斗"), (0, "抓斗"): return SIMD3(223, 96, 26)
    default: return center
    }
  }
  // Workshop lists a standard part and its alternative in adjacent pairs.
  // Truck axles have separate sockets on the near and far sides.
  var socketID: Int { Self.sockets[id] ?? id }
  private static let sockets: [Int: Int] = {
    struct Options: Decodable {
      struct Item: Decodable { let name: String }
      let id: Int
      let parts: [Item]
    }
    guard let url = Bundle.main.url(forResource: "Workshop", withExtension: "json"),
      let data = try? Data(contentsOf: url),
      let kits = try? JSONDecoder().decode([Options].self, from: data)
    else { return [:] }
    var result = [Int: Int]()
    func pair(_ kit: Int, _ base: String, _ alternate: String) {
      guard let a = catalog.first(where: { $0.kit == kit && $0.title == base }),
        let b = catalog.first(where: { $0.kit == kit && $0.title == alternate })
      else { return }
      result[b.id] = a.id
    }
    for kit in kits {
      for i in stride(from: 0, to: kit.parts.count - 1, by: 2) {
        for side in kit.id < 5 && i < 4 ? ["内侧", "外侧"] : [""] {
          pair(TemplateID.fromModel(kit.id), kit.parts[i].name + side, kit.parts[i + 1].name + side)
        }
      }
    }
    for end in ["前", "后"] {
      for kind in ["风扇", "轮胎"] { pair(20, end + "车轮", end + kind) }
    }
    pair(20, "皮带", "齿轮")
    return result
  }()
  static let catalog: [ModulePart] = {
    guard let url = Bundle.main.url(forResource: "ModuleList", withExtension: "json"),
      let data = try? Data(contentsOf: url),
      let all = try? JSONDecoder().decode([Self].self, from: data)
    else { return [] }
    return all
  }()
}

struct PlacedPart: Identifiable, Codable, Equatable {
  var id = UUID()
  let source: Int
  var center: SIMD3<Double>
  var turns = 0
  var scale = 1.0
  func duplicate() -> Self {
    var result = self
    result.id = UUID()
    return result
  }

  var part: ModulePart { ModulePart.catalog[source] }
  var radius: SIMD3<Double> {
    let s = part.size
    return (turns.isMultiple(of: 2) ? SIMD3(s[0], s[1], s[2]) : SIMD3(s[1], s[0], s[2]))
      * (scale / 2)
  }
  var seated: Bool { center == part.center && turns == 0 && scale == 1 }
  var native: Bool { seated && part.original }
  func intersects(_ other: Self) -> Bool {
    if seated && other.seated && part.kit == other.part.kit && part.socketID != other.part.socketID
    {
      return false
    }
    let d = center - other.center
    let r = radius + other.radius
    return abs(d.x) < r.x - 0.01 && abs(d.y) < r.y - 0.01 && abs(d.z) < r.z - 0.01
  }
}

/// A draft per starting model, plus a separate blank canvas. Units match the Blender export.
struct ModuleBuild: Codable, Equatable {
  let kit: Int
  private(set) var pieces: [PlacedPart]
  init(_ kit: Int) {
    self.kit = kit
    pieces = ModulePart.catalog.filter { $0.kit == kit && $0.original }.map {
      PlacedPart(source: $0.id, center: $0.center)
    }
  }
  func fits(_ p: PlacedPart) -> Bool { !pieces.contains { $0.id != p.id && p.intersects($0) } }
  mutating func remove(_ id: UUID) { pieces.removeAll { $0.id == id } }
  mutating func clear() { pieces = [] }
  // Reuse the same piece when correcting an older free-form save. A blocked socket
  // must not silently fall back to a different position or create a duplicate.
  func socket(_ part: ModulePart) -> PlacedPart? {
    guard part.original, !pieces.contains(where: { $0.source == part.id && $0.native }) else {
      return nil
    }
    var block = PlacedPart(source: part.id, center: part.center)
    if let old = pieces.first(where: { $0.source == part.id }) { block.id = old.id }
    return fits(block) ? block : nil
  }
  // Old blank builds stacked pieces vertically, sometimes across the first socket.
  // Only preview a repair for unambiguous original sets. Never rearrange a mix or copies.
  func alignmentPreview(for part: ModulePart) -> Self? {
    guard part.original, !pieces.isEmpty, !pieces.contains(where: { $0.source == part.id }),
      AssemblyGuide(library: part.kit, draft: self).next?.id == part.id,
      pieces.allSatisfy({ $0.part.kit == part.kit && $0.part.original }),
      Set(pieces.map(\.source)).count == pieces.count, socket(part) == nil
    else { return nil }
    var preview = self
    for i in pieces.indices where !pieces[i].native {
      let old = pieces[i]
      preview.pieces[i] = PlacedPart(id: old.id, source: old.source, center: old.part.center)
    }
    return preview
  }
  @discardableResult mutating func install(_ part: ModulePart) -> UUID? {
    let preview = alignmentPreview(for: part)
    guard let block = (preview ?? self).socket(part) else { return nil }
    if let preview { self = preview }
    if let index = pieces.firstIndex(where: { $0.id == block.id }) {
      pieces[index] = block
    } else {
      pieces.append(block)
    }
    return block.id
  }
  // Snap to adjacent faces while leaving all other parts in place. The original joint
  // coordinates are also valid when restoring a native part of a factory assembly.
  @discardableResult mutating func place(
    _ block: PlacedPart, near target: SIMD3<Double>, preferOriginal: Bool = false,
    allowLoose: Bool = false
  ) -> UUID {
    var result = block
    let others = pieces.filter { $0.id != block.id }
    var nearest = Double.infinity
    func tryPoint(_ p: SIMD3<Double>, prioritize: Bool = false) {
      var sample = block
      sample.center = p
      let delta = p - target
      let score = prioritize ? -1 : delta.x * delta.x + delta.y * delta.y + delta.z * delta.z
      guard score < nearest, !others.contains(where: { sample.intersects($0) }) else { return }
      nearest = score
      result = sample
    }
    if (block.part.kit == kit || (kit == -1 && preferOriginal)) && block.part.original
      && block.scale == 1 && block.turns == 0
    {
      tryPoint(block.part.center, prioritize: preferOriginal)
    }
    if others.isEmpty { tryPoint(target) }
    for neighbor in others {
      for axis in 0...2 {
        for sign in [-1.0, 1] {
          var point = neighbor.center
          point[axis] += sign * (neighbor.radius[axis] + block.radius[axis])
          tryPoint(point)
          for j in 0...2 where j != axis {
            let span = max(0, neighbor.radius[j] - 0.25 * block.radius[j])
            point[j] += min(span, max(-span, target[j] - point[j]))
          }
          tryPoint(point)
        }
      }
    }
    if allowLoose && nearest > 26 * 26 { tryPoint(target) }
    if nearest == .infinity {
      var top = target
      top.y = (others.map { $0.center.y + $0.radius.y }.max() ?? 0) + block.radius.y
      tryPoint(top)
    }
    if let i = pieces.firstIndex(where: { $0.id == result.id }) {
      pieces[i] = result
    } else {
      pieces.append(result)
    }
    return result.id
  }
  static func key(_ kit: Int) -> String { "island.modules.v1.\(kit)" }
  func save(_ defaults: UserDefaults = .standard) {
    if let data = try? JSONEncoder().encode(self) { defaults.set(data, forKey: Self.key(kit)) }
  }
  static func load(_ kit: Int, _ defaults: UserDefaults = .standard) -> Self {
    guard let data = defaults.data(forKey: key(kit)),
      let build = try? JSONDecoder().decode(Self.self, from: data),
      build.kit == kit, Set(build.pieces.map(\.id)).count == build.pieces.count,
      build.pieces.allSatisfy({
        ModulePart.catalog.indices.contains($0.source) && (0.5...2).contains($0.scale)
          && (0...3).contains($0.turns)
      })
    else { return Self(kit) }
    // Move only unchanged stock placements. Leave all free edits and the
    // stored data untouched until a child next chooses to save an edit.
    var restored = build
    for i in restored.pieces.indices {
      let piece = restored.pieces[i]
      if piece.scale == 1 && piece.turns == 0 && [piece.part.legacyOrigin, piece.part.priorOrigin]
        .compactMap({ $0 }).contains(where: { $0.count == 3 && piece.center == SIMD3($0[0], $0[1], $0[2]) }) {
        restored.pieces[i].center = piece.part.center
      }
    }
    return restored
  }
}

// Teach in construction order, independently of the order in which Blender exported meshes.
struct AssemblyGuide {
  private static let truck = ["底盘", "驾驶室", "车顶", "后轮外侧", "前轮外侧", "后轮内侧", "前轮内侧", "后保险杠", "前保险杠"]
  private static let orders: [[String]] = [
    truck + ["臂座", "大臂", "小臂", "铲斗", "警示灯"],
    truck + ["吊臂", "木箱", "警示灯"],
    truck + ["车斗支座", "货斗", "警示灯"],
    truck + ["发动机", "推铲", "警示灯"],
    truck + ["筒座", "三叶筒", "出料架", "警示灯"],
    ["机身", "驾驶舱", "舷窗", "机头", "尾舱", "燕尾", "轻翼", "前起落架", "尾轮", "三叶桨", "红航灯"],
    ["机身", "驾驶舱", "尾梁", "滑橇", "主轴", "短旋翼", "红尾桨", "信号灯"],
    ["火箭舱", "尖头", "舷窗", "连接环", "左助推", "右助推", "单喷口"],
    ["艇身", "舷窗", "顶舱", "潜望镜", "尾轴", "静音桨", "短鳍", "探照灯"],
    ["船身", "甲板", "船舱", "顶棚", "单窗", "六叶轮", "短烟囱", "小旗"],
    ["躯干", "头部", "左脚", "右脚", "左钳", "右钳", "马达", "尾巴"],
    ["躯干", "头部", "前腿", "后腿", "长耳", "绒尾"],
    ["虫身", "头部", "左足", "右足", "左蓝翼", "右蓝翼", "弯角", "马达"],
    ["躯干", "头部", "前腿", "后腿", "背甲", "单角", "骨尾"],
    ["蟹身", "左眼", "右眼", "左蟹脚", "右蟹脚", "左大钳", "右大钳"],
    ["塔身", "塔帽", "彩带", "左齿轮", "右齿轮", "四叶片", "小旗"],
    ["底座", "支柱", "轮架", "下小鸡", "左小鸡", "上小鸡", "右小鸡"],
    ["转盘", "中心柱", "彩棚", "左木马", "中木马", "右木马", "小旗"],
    ["转盘", "中心柱", "左红杯", "中红杯", "右红杯", "糖风车"],
    ["底盘", "塔身", "平台", "金灯", "塔尖", "左浮标", "右浮标", "旗帜"],
    ["底盘", "驾驶室", "前车轮", "后车轮", "马达", "皮带"],
  ]
  // New templates are exported in build order. Keep the hand-tuned legacy instructions.
  static let sequences: [[ModulePart]] = (0...(ModulePart.catalog.last?.kit ?? 0)).map { k in
    if k >= orders.count { return ModulePart.catalog.filter { $0.kit == k && $0.original } }
    let names = orders[k]
    return ModulePart.catalog.filter { $0.kit == k && $0.original }.sorted {
      (names.firstIndex(of: $0.title) ?? names.count)
        < (names.firstIndex(of: $1.title) ?? names.count)
    }
  }
  let all: [ModulePart]
  let missing: [ModulePart]
  let installed: Int
  let next: ModulePart?
  var complete: Bool { missing.isEmpty }
  init(library: Int, draft: ModuleBuild) {
    let parts = Self.sequences[library]
    let placed = Set(draft.pieces.filter(\.seated).map { $0.part.socketID })
    all = parts
    let remaining = parts.filter { !placed.contains($0.id) }
    missing = remaining
    installed = parts.count - remaining.count
    next = remaining.first
  }
  func supports(_ p: ModulePart, in draft: ModuleBuild) -> Bool {
    (!p.isLoad || draft.hasBoom) && missing.contains { $0.id == p.id }
      && (draft.socket(p) != nil || draft.alignmentPreview(for: p) != nil)
  }
}

// One immutable placement is shared by the highlighted mesh and the commit action.
// A cancelled preview never changes history, selection or the saved build.
struct TrayProposal {
  enum Action { case add, move, replace, installed, nearby, blocked, repair }
  let block: PlacedPart
  let result: ModuleBuild
  let action: Action
  var alignedLoad: String? = nil
  var requestedLoad: Int? = nil
  var scene: ModuleBuild {
    var scene = result
    if action != .blocked { scene.remove(block.id) }
    return scene
  }
}

extension ModuleBuild {
  var hasBoom: Bool { pieces.contains { $0.part.isBoom && $0.seated } }

  mutating func detach(_ part: PlacedPart) {
    remove(part.id)
    if part.part.isBoom && !hasBoom { pieces.removeAll { $0.part.isLoad } }
  }

  // This kit has one pulley. Resolve the boom and its rope as one assembly so
  // neither a failed fit nor an old duplicate can turn into a loose stack.
  private func rigProposal(_ part: ModulePart) -> TrayProposal {
    let loads = pieces.filter { $0.part.isLoad }
    let arms = pieces.filter { $0.part.isBoom }
    let prior = loads.first(where: { $0.seated }) ?? loads.first
    let needsBoom = part.isLoad && !hasBoom
    let boom = ModulePart.catalog.first { $0.isBoom }!
    let target = needsBoom ? boom : part
    let oldArm = arms.first(where: { $0.seated }) ?? arms.first
    var arm = PlacedPart(source: boom.id, center: boom.center)
    if let oldArm { arm.id = oldArm.id }
    var plan = self
    plan.pieces.removeAll { $0.part.isLoad || ($0.part.isBoom && $0.id != arm.id) }
    let failed = TrayProposal(block: arm, result: self, action: .blocked)
    guard plan.fits(arm) else { return failed }
    if let i = plan.pieces.firstIndex(where: { $0.id == arm.id }) {
      plan.pieces[i] = arm
    } else {
      plan.pieces.append(arm)
    }
    var block = arm
    if let cargo = target.isLoad ? target : prior?.part {
      var load = PlacedPart(source: cargo.id, center: cargo.center)
      if let same = loads.first(where: { $0.source == cargo.id }) { load.id = same.id }
      guard plan.fits(load) else {
        return TrayProposal(block: target.isLoad ? load : arm, result: self, action: .blocked)
      }
      plan.pieces.append(load)
      if target.isLoad { block = load }
    }
    let old = target.isLoad ? prior : oldArm
    let action: TrayProposal.Action
    if loads.count > 1 || arms.count > 1 {
      action = .repair
    } else if Set(pieces.map(\.id)) == Set(plan.pieces.map(\.id))
      && pieces.allSatisfy({ plan.pieces.contains($0) })
    {
      action = .installed
      plan = self
    } else if let old {
      action = old.source == target.id ? .move : .replace
    } else {
      action = .add
    }
    return TrayProposal(
      block: block, result: plan, action: action,
      alignedLoad: target.isBoom && prior?.seated == false ? prior?.part.title : nil,
      requestedLoad: needsBoom ? part.id : nil)
  }

  func trayParts(library: Int) -> [ModulePart] {
    let parts = ModulePart.catalog.filter { $0.kit == library }
    guard library == 1, hookRepair != nil else { return parts }
    return parts.filter { $0.isLoad } + parts.filter { !$0.isLoad }
  }

  var hookRepair: TrayProposal? {
    let loads = pieces.filter { $0.part.isLoad }
    guard let first = loads.first, hasBoom, loads.count > 1 || !first.seated else { return nil }
    return rigProposal((loads.first { $0.seated } ?? first).part)
  }

  func proposal(for part: ModulePart, anchor: PlacedPart?) -> TrayProposal {
    if part.isRig && (kit == 1 || pieces.isEmpty || pieces.contains { $0.part.kit == 1 }) {
      return rigProposal(part)
    }
    let original = pieces.first { $0.source == part.id && $0.seated }
    if let original { return TrayProposal(block: original, result: self, action: .installed) }
    if pieces.isEmpty || pieces.contains(where: { $0.part.kit == part.kit }) {
      var plan = self
      var block = PlacedPart(source: part.id, center: part.center)
      var action = TrayProposal.Action.add
      let occupants = pieces.filter { $0.part.socketID == part.socketID }
      if occupants.count == 1, let old = occupants.first {
        if old.source == part.id {
          block.id = old.id
          plan.remove(old.id)
          action = .move
        } else if old.seated {
          plan.remove(old.id)
          action = .replace
        }
      }
      if plan.fits(block) {
        plan.pieces.append(block)
        return TrayProposal(block: block, result: plan, action: action)
      }
    }
    // A custom build may have no compatible socket. Resolve a free neighbouring face once.
    var plan = self
    let block = PlacedPart(source: part.id, center: part.center)
    let base = anchor ?? pieces.last
    var target = base?.center ?? part.center
    if let base { target.y += base.radius.y + block.radius.y }
    plan.place(block, near: target)
    return TrayProposal(block: plan.pieces.last!, result: plan, action: .nearby)
  }
}
