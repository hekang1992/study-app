import SceneKit
import SwiftUI

@MainActor enum ExpeditionArt {
  static let paints = ["fff3cc", "10ab9e", "e95062", "426cd6", "9571d8", "69af4e"]
  static func model(_ machine: DispatchModel, centered: Bool = true) -> SCNNode {
    let root = SCNNode()
    for item in machine.draft.pieces {
      let node = Models.module(item.part)
      node.name = "part-\(item.id.uuidString)"
      node.simdPosition = SIMD3<Float>(item.center)
      node.simdScale = SIMD3(repeating: Float(item.scale))
      node.eulerAngles.z = Float(item.turns) * .pi / 2
      root.addChildNode(node)
    }
    tint(root, machine.paint)
    guard centered else { return root }
    let box = root.boundingBox
    let center = SCNVector3(
      (box.min.x + box.max.x) / 2, (box.min.y + box.max.y) / 2, (box.min.z + box.max.z) / 2)
    for child in root.childNodes {
      child.position = SCNVector3(
        child.position.x - center.x, child.position.y - center.y, child.position.z - center.z)
    }
    return root
  }
  static func tint(_ root: SCNNode, _ paint: Int) {
    if paint > 0, paints.indices.contains(paint) {
      let colors = [
        "ffb522", "ff693a", "f5a654", "9964ed", "ed4038", "ec5487", "79c732", "169960", "009595",
        "0dbaba", "ffda50", "fa8072",
      ]
      root.enumerateChildNodes { node, _ in
        if let hex = node.name?.split(separator: " ").last, colors.contains(String(hex)) {
          node.geometry?.firstMaterial?.diffuse.contents = UIColor(toy: paints[paint])
        }
      }
    }
  }

  // Keep the articulated boom, cable and tool from Blender. The body, accessories
  // and each wheel come from the actual draft, including any custom attachments.
  static func equip(_ view: FoundryView, _ machine: DispatchModel) {
    let assembly = model(machine, centered: false)
    view.hideVacancies = true
    for child in view.model.childNodes where child.geometry != nil { child.removeFromParentNode() }
    for key in ["S00", "S01", "S10", "S11", "S20", "S21"] {
      view.one(key)?.childNodes.forEach { $0.removeFromParentNode() }
    }
    for item in machine.draft.pieces {
      guard
        let node = assembly.childNode(withName: "part-\(item.id.uuidString)", recursively: false)
      else { continue }
      if item.part.kit == machine.kit && item.seated {
        let name = ModulePart.catalog[item.part.socketID].title
        if ["大臂", "小臂", "铲斗", "吊臂", "木箱"].contains(name) { continue }
        if name.contains("轮") {
          let slot = name.hasPrefix("后") ? 0 : 1
          if let joint = view.one("S\(slot)\(machine.slots[slot] ?? 0)") {
            node.position = joint.convertPosition(node.position, from: view.model)
            joint.addChildNode(node)
            continue
          }
        }
      }
      view.model.addChildNode(node)
    }
    tint(view.model, machine.paint)
  }
}

private struct TripPreview: UIViewRepresentable {
  let machine: DispatchModel
  let yaw: Double
  func makeUIView(context: Context) -> ToyView { ToyView() }
  func updateUIView(_ scene: ToyView, context: Context) {
    if scene.content.childNodes.isEmpty {
      let model = ExpeditionArt.model(machine)
      let bounds = model.boundingBox
      let edge = max(
        bounds.max.x - bounds.min.x, bounds.max.y - bounds.min.y, bounds.max.z - bounds.min.z)
      model.simdScale = SIMD3(repeating: 2.75 / max(1, edge))
      scene.content.addChildNode(model)
      scene.camera(span: 2.36, pitch: 0.22)
    }
    scene.content.eulerAngles.y = Float(yaw)
    scene.setNeedsDisplay()
  }
}

struct MissionGarage: View {
  @Environment(Play.self) var play
  let kit: Int
  @State private var machine: DispatchModel
  @State private var source = 0
  @State private var yaw = 0.25
  @State private var revision = 0
  @State private var practice = false
  @State private var colorChanged = false
  @GestureState private var turn: CGFloat = 0

  init(kit: Int, paint: Int?, previous: DispatchModel?, source: Int) {
    self.kit = kit
    _source = State(initialValue: source)
    _machine = State(initialValue: previous ?? Self.own(kit, paint: paint))
  }
  static func own(_ kit: Int, paint: Int?) -> DispatchModel {
    let book = WorkshopBook.load()
    var model = DispatchModel(
      kit: kit, draft: ModuleBuild.load(kit), paint: paint ?? book.finish(kit))
    // A saved modular build takes priority over the four-option prototype.
    if UserDefaults.standard.data(forKey: ModuleBuild.key(kit)) == nil, let mask = book.mask(kit) {
      for n in 0..<4 where mask & (1 << n) != 0 {
        let name = KitModel.all[kit].parts[n * 2 + 1].name
        for v in ModulePart.catalog
        where v.kit == kit && (v.title == name || v.title == name + "内侧" || v.title == name + "外侧")
        {
          model.repair(v)
        }
      }
    }
    return model
  }
  private func select(_ index: Int) {
    guard index != source else { return }
    source = index
    switch index {
    case 0: machine = Self.own(kit, paint: play.journal.paint[kit])
    case 1:
      machine = DispatchModel(
        kit: kit, draft: ModuleBuild.load(-1), paint: play.journal.paint[kit + 100] ?? 0)
    default: machine = DispatchModel(kit: kit, draft: ModuleBuild(kit), paint: 0)
    }
    practice = false
    colorChanged = false
    revision += 1
    play.message = ""
  }
  private var title: String { KitModel.all[kit].name }
  private var option: ModulePart? {
    let name = ["铲斗", "警示灯", "前轮外侧", "静音桨"][kit == 8 ? 3 : kit]
    guard let basic = AssemblyGuide.sequences[kit].first(where: { $0.title == name }) else {
      return nil
    }
    let has = machine.draft.pieces.contains { $0.seated && $0.source == basic.id }
    return ModulePart.catalog.first {
      $0.kit == kit && $0.socketID == basic.id && $0.original != has
    }
  }
  var body: some View {
    GeometryReader { g in
      let s = min(1.58, min(g.size.height / 298, g.size.width / 740))
      let d = max(44, 49 * s)
      HStack(spacing: 16 * s) {
        VStack(spacing: 9 * s) {
          HStack {
            ForEach(0..<3, id: \.self) { i in
              Button {
                select(i)
              } label: {
                Text(["我的" + title, "空白作品", "借一台"][i]).frame(maxWidth: .infinity, minHeight: d).toy(
                  source == i)
              }.disabled(i == 1 && !ModuleBuild.load(-1).pieces.contains { $0.part.kit == kit })
            }
          }
          ZStack {
            RoundedRectangle(cornerRadius: 24 * s).fill(.white.opacity(0.8))
            if machine.draft.pieces.isEmpty {
              Label("从第一件开始修", systemImage: "wrench.fill")
            } else {
              Ellipse().fill(Color.ink.opacity(0.14)).frame(height: 19 * s).blur(radius: 6).padding(
                .horizontal, 50 * s
              ).offset(y: 61 * s)
              TripPreview(machine: machine, yaw: yaw + Double(turn) / 142).id(revision)
                .contentShape(Rectangle()).gesture(
                  DragGesture().updating($turn) { v, t, _ in t = v.translation.width }.onEnded {
                    yaw += Double($0.translation.width) / 142
                  })
            }
            VStack {
              HStack {
                Image(systemName: "rotate.3d")
                Spacer()
                Text("\(machine.draft.pieces.count) 件")
              }
              Spacer()
            }.padding(12 * s).allowsHitTesting(false)
          }
          HStack(spacing: 9 * s) {
            ForEach(ExpeditionArt.paints.indices, id: \.self) { i in
              Button {
                colorChanged = true
                machine.paint = i
                revision += 1
              } label: {
                Circle().fill(Color(uiColor: UIColor(toy: ExpeditionArt.paints[i]))).overlay(
                  Circle().stroke(.white, lineWidth: 3)
                )
                .overlay {
                  if machine.paint == i {
                    Image(systemName: "checkmark").foregroundStyle(i == 0 ? Color.ink : .white)
                  }
                }
                .frame(width: d * 0.8, height: d * 0.8).shadow(
                  color: .black.opacity(0.15), radius: 2, y: 2
                ).frame(width: d, height: d)
              }.accessibilityLabel(["原色", "青绿", "莓红", "海蓝", "葡萄紫", "草绿"][i])
            }
          }
        }
        VStack(spacing: 8 * s) {
          Label(
            machine.ready ? "检查通过" : "维修站",
            systemImage: machine.ready ? "checkmark.seal.fill" : "wrench.and.screwdriver.fill"
          ).font(.system(size: 22 * s, weight: .heavy)).foregroundStyle(Color.meadow)
          if let need = machine.missing.first {
            Text("还缺 \(machine.missing.count) 件 · 找" + need.title)
            HStack {
              ForEach(choices(need), id: \.id) { part in
                Button {
                  if part.socketID == need.id && (need.title != "木箱" || part.original) {
                    if machine.repair(part) {
                      revision += 1
                      play.tell("装好了！", sound: "chime")
                    } else {
                      play.tell("位置被挡住了，先借一台试试")
                    }
                  } else {
                    play.tell("找一找" + need.title + "的样子", sound: "wood")
                  }
                } label: {
                  VStack {
                    Art("brick\(part.id)", 54 * s)
                    Text(part.title)
                  }.frame(maxWidth: .infinity, minHeight: 86 * s)
                    .background(.white, in: RoundedRectangle(cornerRadius: 14))
                }.accessibilityLabel("维修" + part.title)
              }
            }
          } else {
            Text(performance).foregroundStyle(Color.caramel)
            if let part = option {
              Button {
                if machine.repair(part) {
                  revision += 1
                  IslandAudio.shared.play("gear")
                } else {
                  play.tell("这里放不下，试试别的零件")
                }
              } label: {
                HStack {
                  Art("brick\(part.id)", 42 * s)
                  Text("换" + part.title)
                }.frame(maxWidth: .infinity, minHeight: d).toy()
              }
            }
            if !practice {
              Button {
                if let bad = machine.essential.last,
                  let block = machine.draft.pieces.first(where: { $0.part.socketID == bad.id })
                {
                  machine.draft.remove(block.id)
                  revision += 1
                  practice = true
                  play.tell("少了一块，选对零件修好它")
                }
              } label: {
                Label("维修挑战", systemImage: "wrench.fill").frame(maxWidth: .infinity, minHeight: d)
                  .toy()
              }
            }
          }
          Spacer(minLength: 1)
          Button {
            guard machine.ready else { return }
            if source != 2 && colorChanged {
              play.journal.paint[kit + 100 * source] = machine.paint
              play.journal.save()
            }
            play.ride = machine
            play.garageSource = source
            play.message = ""
            IslandAudio.shared.play("gear")
          } label: {
            Label("出发", systemImage: "play.fill").frame(maxWidth: .infinity, minHeight: d).toy(true)
          }
          .disabled(!machine.ready).opacity(machine.ready ? 1 : 0.4)
        }.padding(14 * s).frame(width: 260 * s).background(
          Color.biscuit, in: RoundedRectangle(cornerRadius: 23 * s))
      }.font(.system(size: 17 * s, weight: .heavy, design: .rounded)).lineLimit(1)
        .minimumScaleFactor(0.62).foregroundStyle(Color.ink)
    }
  }
  private var performance: String {
    switch kit {
    case 0: return machine.boosted ? "抓斗 · 抓起泥沙" : "铲斗 · 挖起泥沙"
    case 1: return "吊钩 · 运送木箱"
    case 2: return machine.boosted ? "越野轮 · 快速配送" : "普通轮 · 稳稳开"
    default: return machine.boosted ? "快速桨 · 加速潜行" : "静音桨 · 慢慢探索"
    }
  }
  private func choices(_ need: ModulePart) -> [ModulePart] {
    let others = AssemblyGuide.sequences[kit].filter { $0.id != need.id }
    let decoy = others[need.id % others.count]
    return need.id.isMultiple(of: 2) ? [need, decoy] : [decoy, need]
  }
}
