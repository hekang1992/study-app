import SceneKit
import SwiftUI

// Touch the visible mesh. The two variants share a socket even when a part has nested joints.
private struct WorkbenchModel: UIViewRepresentable {
  let id: Int
  let slots: [Int?]
  let paint: Int
  let reduced: Bool
  let remove: (Int) -> Void
  func makeCoordinator() -> GestureHandler { GestureHandler() }
  func makeUIView(context: Context) -> FoundryView {
    let view = FoundryView(id, stage: false)
    view.hideVacancies = true
    view.isUserInteractionEnabled = true
    let tap = UITapGestureRecognizer(
      target: context.coordinator, action: #selector(GestureHandler.tap(_:)))
    let pan = UIPanGestureRecognizer(
      target: context.coordinator, action: #selector(GestureHandler.rotate(_:)))
    tap.require(toFail: pan)
    view.addGestureRecognizer(tap)
    view.addGestureRecognizer(pan)
    return view
  }
  func updateUIView(_ v: FoundryView, context: Context) {
    let handler = context.coordinator
    handler.remove = remove
    let old = v.previous
    v.drawKit(slots, phase: 0, yaw: handler.yaw)
    v.repaint(paint)
    if !reduced && old.count == 4 {
      for i in 0..<4 where old[i] != slots[i] {
        guard let option = slots[i], let node = v.one("S\(i)\(option)") else { continue }
        // Fade in at the actual joint. Do not move pieces through the chassis.
        let reveal = CABasicAnimation(keyPath: "opacity")
        reveal.fromValue = 0
        reveal.toValue = node.opacity
        reveal.duration = 0.23
        node.addAnimation(reveal, forKey: "fit")
      }
    }
  }
  @MainActor final class GestureHandler: NSObject {
    var yaw = 0.0, start = 0.0
    var remove: ((Int) -> Void)?
    @objc func rotate(_ g: UIPanGestureRecognizer) {
      guard let v = g.view as? FoundryView else { return }
      if g.state == .began { start = yaw }
      yaw = start + Double(g.translation(in: v).x) / 135
      v.drawKit(v.previous, phase: 0, yaw: yaw)
    }
    @objc func tap(_ g: UITapGestureRecognizer) {
      guard let v = g.view as? FoundryView else { return }
      var node = v.hitTest(g.location(in: v), options: [.ignoreHiddenNodes: true]).first?.node
      while let n = node, n !== v.model {
        for i in 0..<4 {
          if let variant = v.previous[i], n === v.one("S\(i)\(variant)") {
            remove?(i)
            return
          }
        }
        node = n.parent
      }
    }
  }
}

struct FreeBench: View {
  let model: KitModel
  @Binding var book: WorkshopBook
  let back: () -> Void
  let shelf: () -> Void
  @Environment(Play.self) private var play
  @Environment(\.scenePhase) private var phase
  @Environment(\.accessibilityReduceMotion) private var reduced
  @State private var history: [([Int?], Int)] = []
  @State private var started: Date?
  @State private var dragging: Int?
  @State private var location = CGPoint.zero
  private var slots: [Int?] { book.slots(model.id) }
  private var paint: Int { book.finish(model.id) }
  private var count: Int { slots.compactMap { $0 }.count }
  private let teal = Color(red: 0.025, green: 0.46, blue: 0.46)
  private var missing: Int? { slots.firstIndex(where: { $0 == nil }) }
  var body: some View {
    GeometryReader { g in
      let w = g.size.width
      let h = g.size.height
      let s = min(1.58, min(w / 744, h / 330))
      let width = w * 0.635
      let gap = max(8, 12 * s)
      let row = (h - 5 * gap) / 4
      ZStack(alignment: .topLeading) {
        HStack(spacing: gap) {
          VStack(spacing: 7 * s) {
            HStack(spacing: 8 * s) {
              Button(action: back) {
                Image(systemName: "square.grid.2x2.fill").frame(
                  width: max(44, 48 * s), height: max(44, 44 * s)
                ).toy()
              }.accessibilityLabel("作品库")
              Text(model.name).font(.system(size: 22 * s, weight: .heavy, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.65)
              Spacer(minLength: 0)
              Button(action: shelf) {
                Image(systemName: "books.vertical.fill").frame(
                  width: max(44, 46 * s), height: max(44, 44 * s)
                ).toy()
              }.accessibilityLabel("收藏册")
              Button {
                undo()
              } label: {
                Image(systemName: "arrow.uturn.backward").frame(
                  width: max(44, 46 * s), height: max(44, 44 * s)
                ).toy()
              }.disabled(history.isEmpty).opacity(history.isEmpty ? 0.5 : 1).accessibilityLabel(
                "撤销")
              Button {
                dismantle()
              } label: {
                Label(
                  count == 0 ? "装回" : "拆解",
                  systemImage: count == 0 ? "square.stack.3d.up.fill" : "square.stack.3d.down.right"
                )
                .padding(.horizontal, 11 * s).frame(height: max(44, 44 * s)).toy()
              }.accessibilityLabel(count == 0 ? "装回零件" : "清空零件，全部拆解")
            }
            ZStack {
              RoundedRectangle(cornerRadius: 26 * s).fill(
                LinearGradient(
                  colors: [Color.white.opacity(0.93), Color.biscuit.opacity(0.75)],
                  startPoint: .top, endPoint: .bottom))
              Canvas { ctx, size in
                let step = 22 * s
                for x in stride(from: step, to: size.width - 5, by: step) {
                  for y in stride(from: step, to: size.height - 5, by: step) {
                    ctx.fill(
                      Path(ellipseIn: CGRect(x: x, y: y, width: 2.6 * s, height: 2.6 * s)),
                      with: .color(teal.opacity(0.13)))
                  }
                }
              }
              Ellipse().fill(Color.caramel.opacity(0.12)).frame(width: width * 0.59, height: 18 * s)
                .blur(radius: 6).offset(y: h * 0.219)
              WorkbenchModel(
                id: model.id, slots: slots, paint: paint, reduced: reduced, remove: detach
              )
              .accessibilityHidden(true)
              VStack {
                HStack {
                  Label("\(count)/4", systemImage: "puzzlepiece.extension.fill").foregroundStyle(
                    teal
                  ).padding(8 * s)
                  Spacer()
                  Image(systemName: "arrow.left.and.right").foregroundStyle(.secondary).padding(
                    9 * s)
                }
                Spacer()
              }.allowsHitTesting(false)
            }.clipShape(RoundedRectangle(cornerRadius: 26 * s))
              .overlay(
                RoundedRectangle(cornerRadius: 26 * s).strokeBorder(
                  dragging != nil ? teal : .white, lineWidth: 3 * s
                ).allowsHitTesting(false))
            HStack(spacing: 8 * s) {
              Button {
                change(slots, paint: (paint + 1) % 6)
              } label: {
                Label("换色", systemImage: "paintpalette.fill").frame(
                  maxWidth: .infinity, minHeight: max(44, 49 * s)
                ).toy()
              }.accessibilityLabel("换色").accessibilityValue("配色\(paint+1)")
              Button {
                let choices = (0..<16).filter { $0 != book.mask(model.id) }
                let mask =
                  choices.filter { !book.tried(model.id).contains($0) }.randomElement()
                  ?? choices.randomElement() ?? 0
                change((0..<4).map { (mask >> $0) & 1 })
              } label: {
                Label("混搭", systemImage: "shuffle").frame(
                  maxWidth: .infinity, minHeight: max(44, 49 * s)
                ).toy()
              }.accessibilityLabel("随机混搭")
              Button {
                launch()
              } label: {
                Label(
                  missing == nil ? "启动" : "补齐",
                  systemImage: missing == nil ? "play.fill" : "plus.circle.fill"
                )
                .frame(maxWidth: .infinity, minHeight: max(44, 49 * s)).toy(true)
              }.accessibilityLabel(missing == nil ? "启动" : "补齐零件")
            }
          }.frame(width: width, height: h)
          VStack(spacing: gap) {
            ForEach(0..<4, id: \.self) { i in
              HStack(spacing: 6 * s) {
                part(2 * i, row, s, width, h)
                part(2 * i + 1, row, s, width, h)
              }.frame(height: row)
            }
          }.padding(gap).background(
            Color.ink.opacity(0.16), in: RoundedRectangle(cornerRadius: 24 * s))
        }
        if let dragging {
          Image(model.parts[dragging].image).resizable().scaledToFit()
            .frame(width: 90 * s, height: 76 * s).shadow(radius: 5).position(location)
            .allowsHitTesting(false)
        }
      }.frame(width: w, height: h).coordinateSpace(name: "openBench")
        .foregroundStyle(Color.ink).font(
          .system(size: max(14, 17 * s), weight: .bold, design: .rounded)
        )
        .allowsHitTesting(started == nil).accessibilityHidden(started != nil)
        .overlay {
          if let started {
            WorkshopRun(
              model: model, slots: slots, started: started, solved: false,
              stop: { self.started = nil }, advance: {}, paint: paint)
          }
        }
    }.onChange(of: phase) { _, p in if p != .active { started = nil } }
      .onAppear { play.tell("点零件拆装，拖动旋转") }
  }
  private func part(_ index: Int, _ h: CGFloat, _ s: CGFloat, _ width: CGFloat, _ height: CGFloat)
    -> some View
  {
    let p = model.parts[index]
    let isOn = slots[index / 2] == index % 2
    let box = RoundedRectangle(cornerRadius: 15 * s)
    return VStack(spacing: 1) {
      Image(p.image).resizable().scaledToFit().frame(height: h * 0.57)
      Text(p.name).font(.system(size: max(12, 15 * s), weight: .bold)).lineLimit(1)
        .minimumScaleFactor(0.69)
    }.frame(maxWidth: .infinity, minHeight: h, maxHeight: h)
      .background(isOn ? Color(red: 0.82, green: 0.99, blue: 0.88) : Color.biscuit, in: box)
      .overlay(box.strokeBorder(isOn ? teal : .white, lineWidth: 2.5 * s))
      .overlay(alignment: .topTrailing) {
        if isOn {
          Image(systemName: "checkmark.circle.fill").foregroundStyle(.white, teal).padding(4 * s)
        }
      }.contentShape(Rectangle())
      .gesture(
        DragGesture(minimumDistance: 0, coordinateSpace: .named("openBench"))
          .onChanged { v in
            if hypot(v.translation.width, v.translation.height) > 8 {
              dragging = index
              location = v.location
            }
          }.onEnded { v in
            defer { dragging = nil }
            if dragging == nil {
              toggle(index)
            } else if CGRect(x: 0, y: 0, width: width, height: height).contains(v.location) {
              install(index)
            }
          }
      )
      .accessibilityElement(children: .ignore).accessibilityAddTraits(.isButton)
      .accessibilityAddTraits(isOn ? .isSelected : [])
      .accessibilityLabel("零件\(index+1)，" + p.name + (isOn ? "，拆下" : "，装上"))
      .accessibilityAction { toggle(index) }
  }
  private func change(_ parts: [Int?], paint next: Int? = nil, remember: Bool = true) {
    guard slots != parts || (next ?? paint) != paint else { return }
    if remember {
      history.append((slots, paint))
      if history.count > 50 { history.removeFirst() }
    }
    var updated = book
    if count > 0 && parts.allSatisfy({ $0 == nil }) { updated.rememberParts(model.id) }
    for i in 0..<4 { updated.fit(model.id, slot: i, option: parts[i]) }
    if let next { updated.paint(model.id, next) }
    play.message = ""
    book = updated
    IslandAudio.shared.play("click")
  }
  private func detach(_ slot: Int) {
    var copy = slots
    copy[slot] = nil
    change(copy)
    play.tell("已拆下，选一件装回去", sound: "wood")
  }
  private func install(_ index: Int) {
    var copy = slots
    copy[index / 2] = index % 2
    change(copy)
  }
  private func toggle(_ i: Int) {
    if slots[i / 2] == i % 2 { detach(i / 2) } else { install(i) }
  }
  private func dismantle() {
    if count == 0 {
      change(book.reassembly(model.id))
    } else {
      change([nil, nil, nil, nil])
      play.tell("拖一件到模型上", sound: "gear")
    }
  }
  private func undo() {
    if let last = history.popLast() { change(last.0, paint: last.1, remember: false) }
  }
  private func launch() {
    if missing != nil {
      change(slots.map { $0 ?? 0 })
      return
    }
    let fresh = book.record(model.id)
    if fresh { play.recordFreePlay() }
    started = Date()
    play.tell(model.action, sound: fresh ? "chime" : "gear")
  }
}
