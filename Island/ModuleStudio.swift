import SwiftUI

struct ModuleStudio: View {
  let kit: Int
  let back: () -> Void
  let classic: () -> Void
  @Environment(Play.self) private var play
  @State private var draft: ModuleBuild
  @State private var selection: UUID?
  private struct Revision {
    let draft: ModuleBuild
    let guided: Bool
    let library: Int
  }
  @State private var history: [Revision] = []
  @State private var guided = true
  @State private var projection = BenchProjection()
  @State private var preview: TrayProposal?
  @State private var trayDrag: Int?
  @State private var pointer = TrayPointer()
  @State private var signal = DropSignal()
  @State private var aiming = false
  @State private var origin = CGPoint.zero
  @State private var replay = 0
  @State private var stageFrame: CGRect = .zero
  @GestureState private var pulling = false
  @State private var library: Int
  @State private var picker = false
  @State private var mounted = false
  @State private var display = false
  init(kit: Int, back: @escaping () -> Void, classic: @escaping () -> Void) {
    self.kit = kit
    self.back = back
    self.classic = classic
    let saved = ModuleBuild.load(kit)
    let seed = saved.pieces.first?.part.kit ?? 0
    _library = State(initialValue: kit < 0 ? seed : kit)
    _guided = State(
      initialValue: saved.pieces.allSatisfy {
        $0.part.original && $0.part.kit == (kit < 0 ? seed : kit)
      })
    _draft = State(initialValue: saved)
    _preview = State(initialValue: saved.hookRepair)
  }
  private func title(_ i: Int) -> String {
    i < 0 ? "空白作品" : i == 20 ? "经典小车" : KitModel.all[TemplateID.model(i)].name
  }
  private var current: PlacedPart? { draft.pieces.first { $0.id == selection } }
  private var guide: AssemblyGuide { AssemblyGuide(library: library, draft: draft) }
  private var showingGuide: Bool { guided && !display && !mounted }
  private var goal: ModulePart? {
    if let preview { return preview.action == .blocked ? nil : preview.block.part }
    guard showingGuide else { return nil }
    let lesson = guide
    guard let p = trayDrag.map({ ModulePart.catalog[$0] }) ?? lesson.next,
      lesson.supports(p, in: draft)
    else { return nil }
    return p
  }
  private var alignment: ModuleBuild? {
    guard preview == nil, let goal else { return nil }
    return draft.alignmentPreview(for: goal)
  }
  private func canRelease(at point: CGPoint, dragUnit: CGFloat) -> Bool {
    guard stageFrame.contains(point) else { return false }
    guard let pin = projection.point else { return false }
    let distance = hypot(point.x - stageFrame.minX - pin.x, point.y - stageFrame.minY - pin.y)
    // The dragged thumbnail sits above the finger. Accept either centre.
    let visualCenter = hypot(
      point.x - stageFrame.minX - pin.x, point.y - stageFrame.minY - pin.y - 34 * dragUnit)
    let radius = max(42, min(74, stageFrame.height * 0.19))
    if min(distance, visualCenter) <= radius { return true }
    return projection.canvas?.touchesHint(
      CGPoint(x: point.x - stageFrame.minX, y: point.y - stageFrame.minY)) == true
  }
  private var parts: [ModulePart] {
    var items = draft.trayParts(library: library)
    if showingGuide, let first = guide.next, let i = items.firstIndex(where: { $0.id == first.id })
    {
      items.remove(at: i)
      items.insert(first, at: 0)
    }
    return items
  }
  private func propose(_ part: ModulePart) {
    if !part.isRig && showingGuide && guide.supports(part, in: draft) {
      var plan = draft
      if let id = plan.install(part), let block = plan.pieces.first(where: { $0.id == id }) {
        preview = TrayProposal(
          block: block, result: plan, action: draft.pieces.contains { $0.id == id } ? .move : .add)
        return
      }
    }
    preview = draft.proposal(for: part, anchor: current)
  }

  private func confirmPreview() {
    guard let plan = preview, plan.action != .blocked else { return }
    let continues = showingGuide && plan.block.native && plan.action != .nearby
    preview = nil
    edit { $0 = plan.result }
    selection = plan.block.id
    guided = continues
    if let pending = plan.requestedLoad { propose(ModulePart.catalog[pending]) }
    if plan.action != .installed {
      IslandAudio.shared.play(continues && guide.complete ? "win" : "chime")
    }
  }

  private func edit(_ body: (inout ModuleBuild) -> Void) {
    preview = nil
    let was = draft
    var next = draft
    body(&next)
    if next == was { return }
    history.append(Revision(draft: was, guided: guided, library: library))
    if history.count > 48 { history.removeFirst() }
    draft = next
    next.save()
    play.message = ""
    IslandAudio.shared.play("click")
  }
  private func insert(_ part: ModulePart, copying source: PlacedPart? = nil, drop: CGPoint? = nil) {
    if part.isRig && source == nil {
      propose(part)
      if preview?.requestedLoad == nil { confirmPreview() }
      return
    }
    if showingGuide && source == nil && guide.missing.contains(where: { $0.id == part.id }) {
      guard guide.supports(part, in: draft) else {
        play.tell("这里被挡住了，点一下挡住的零件，再点拆下")
        return
      }
      edit { $0.install(part) }
      selection = draft.pieces.first { $0.source == part.id && $0.native }?.id
      IslandAudio.shared.play(guide.complete ? "win" : "chime")
      return
    }
    if showingGuide && source == nil && part.original && !guide.complete {
      play.tell("这件装好啦，接着装" + (guide.next?.title ?? "下一件"))
      return
    }
    let b = source?.duplicate() ?? PlacedPart(source: part.id, center: part.center)
    let anchor = current ?? draft.pieces.last
    var target = anchor?.center ?? SIMD3(0, 90, 0)
    if let anchor { target.y += anchor.radius.y + b.radius.y }
    if let drop {
      let point = CGPoint(x: drop.x - stageFrame.minX, y: drop.y - stageFrame.minY)
      target = projection.canvas?.unprojectDrop(point) ?? target
    }
    let home = source == nil && part.original && kit == part.kit && drop == nil
    edit { $0.place(b, near: target, preferOriginal: home, allowLoose: drop != nil) }
    guided = false
    selection = b.id
  }
  private func adjust(_ body: (inout PlacedPart) -> Void) {
    guard var block = current else { return }
    body(&block)
    edit { _ = $0.place(block, near: block.center) }
    guided = false
  }
  private func control(_ name: String, _ icon: String, _ s: CGFloat, _ action: @escaping () -> Void)
    -> some View
  {
    Button(action: action) {
      Image(systemName: icon).frame(width: max(44, 46 * s), height: max(44, 44 * s)).toy()
    }.accessibilityLabel(name)
  }
  var body: some View {
    GeometryReader { g in
      let s = min(1.5, min(g.size.width / 750, g.size.height / 330))
      HStack(spacing: 12 * s) {
        VStack(spacing: 9 * s) {
          HStack(spacing: 7 * s) {
            control("作品库", "square.grid.2x2.fill", s, back)
            Text(title(kit)).font(.system(size: 20 * s, weight: .heavy)).lineLimit(1)
              .minimumScaleFactor(0.65)
            Spacer()
            if !display {
              control("撤销", "arrow.uturn.backward", s) {
                preview = nil
                if let old = history.popLast() {
                  draft = old.draft
                  guided = old.guided
                  library = old.library
                  mounted = false
                  draft.save()
                  selection = nil
                }
              }.disabled(history.isEmpty).opacity(history.isEmpty ? 0.5 : 1)
              control("恢复原样", "arrow.counterclockwise", s) {
                edit { $0 = ModuleBuild(kit) }
                if kit >= 0 { library = kit }
                guided = true
                mounted = false
                selection = nil
              }
              Button {
                edit { $0.clear() }
                guided = true
                selection = nil
                mounted = false
              } label: {
                Label("全拆", systemImage: "square.stack.3d.down.right").padding(.horizontal, 10 * s)
                  .frame(height: max(44, 44 * s)).toy()
              }
              .accessibilityLabel("全部拆下")
            }
            Button {
              preview = nil
              display.toggle()
            } label: {
              Label(display ? "继续搭" : "展示", systemImage: display ? "hammer.fill" : "rotate.3d")
                .padding(.horizontal, 10 * s).frame(height: max(44, 44 * s)).toy(true)
            }.disabled(draft.pieces.isEmpty)
          }
          ZStack {
            RoundedRectangle(cornerRadius: 22 * s).fill(
              LinearGradient(colors: [.white, .biscuit], startPoint: .top, endPoint: .bottom))
            Canvas { ctx, size in
              for x in stride(from: 14 * s, to: size.width, by: 20 * s) {
                for y in stride(from: 14 * s, to: size.height, by: 20 * s) {
                  ctx.fill(
                    Path(ellipseIn: CGRect(x: x, y: y, width: 2 * s, height: 2 * s)),
                    with: .color(Color.meadow.opacity(0.15)))
                }
              }
            }
            VStack(spacing: 0) {
              if !display {
                guideHeader(s)
              }
              ZStack {
                if draft.pieces.isEmpty && !showingGuide && preview == nil {
                  VStack(spacing: 8) {
                    Image(systemName: "shippingbox.fill").font(.system(size: 37 * s))
                      .foregroundStyle(.orange)
                    Text("点选或拖入右边的零件")
                  }
                }
                ModuleStage(
                  freeMovement: !guided,
                  blueprint: showingGuide ? library : nil,
                  target: goal?.id, suggestion: preview?.action == .blocked ? nil : preview?.block,
                  projection: projection,
                  install: {
                    if let goal { if preview != nil { confirmPreview() } else { insert(goal) } }
                  },
                  draft: preview?.scene ?? alignment ?? draft,
                  selected: preview == nil ? selection : nil, display: display,
                  pick: {
                    preview = nil
                    selection = $0
                  },
                  drop: { b, p in
                    if guided && b.part.kit == library && b.part.original {
                      if !b.native, draft.socket(b.part)?.id == b.id {
                        mounted = false
                        edit { $0.install(b.part) }
                      }
                    } else {
                      edit { $0.place(b, near: p, allowLoose: true) }
                    }
                  })
                if let goal {
                  LandingGuide(projection: projection, signal: signal, unit: s, title: goal.title) {
                    if preview != nil { confirmPreview() } else { insert(goal) }
                  }
                }
                if display {
                  VStack {
                    HStack {
                      Text("\(draft.pieces.count) 件").padding(8 * s).foregroundStyle(Color.meadow)
                      Spacer()
                    }
                    Spacer()
                  }.allowsHitTesting(false)
                }
              }.frame(maxWidth: .infinity, maxHeight: .infinity)
                .onGeometryChange(for: CGRect.self) {
                  $0.frame(in: .named("studio"))
                } action: {
                  stageFrame = $0
                }
            }
            if trayDrag != nil {
              RoundedRectangle(cornerRadius: 22 * s).strokeBorder(
                Color.orange.opacity(0.48), lineWidth: 2 * s
              ).allowsHitTesting(false)
            }
          }.clipShape(RoundedRectangle(cornerRadius: 22 * s))
          if !display {
            HStack(spacing: 8 * s) {
              Button {
                if let current {
                  edit { $0.detach(current) }
                  mounted = false
                  if current.part.kit == library && current.part.original
                    && draft.pieces.allSatisfy({ $0.part.kit == library && $0.part.original })
                  {
                    guided = true
                  }
                  selection = nil
                }
              } label: {
                Label(
                  current?.part.isBoom == true && draft.pieces.contains { $0.part.isLoad }
                    ? "拆下吊臂和吊物" : "拆下", systemImage: "minus.circle.fill"
                ).frame(
                  maxWidth: .infinity, minHeight: max(44, 45 * s)
                ).toy(current != nil)
              }.disabled(current == nil || preview != nil).opacity(
                current == nil || preview != nil ? 0.54 : 1)
              HStack(spacing: 7 * s) {
                control("旋转模块", "rotate.right.fill", s) { adjust { $0.turns = ($0.turns + 3) % 4 } }
                control("缩小模块", "minus.magnifyingglass", s) {
                  adjust { $0.scale = max(0.5, $0.scale - 0.25) }
                }
                control("放大模块", "plus.magnifyingglass", s) {
                  adjust { $0.scale = min(2, $0.scale + 0.25) }
                }
                control("复制模块", "plus.square.on.square", s) {
                  if let current { insert(current.part, copying: current) }
                }
              }.disabled(current == nil || preview != nil || current?.part.isRig == true).opacity(
                current == nil || preview != nil || current?.part.isRig == true ? 0.5 : 1)
              if kit >= 0 {
                Button(action: classic) {
                  Label(kit == 20 ? "小车实验" : "试一试", systemImage: "play.fill").lineLimit(1)
                    .minimumScaleFactor(0.7).frame(
                      maxWidth: .infinity, minHeight: max(44, 45 * s)
                    ).toy()
                }
                .accessibilityLabel("原型试车")
              }
            }
          }
        }
        if !display {
          VStack(spacing: 8 * s) {
            HStack(spacing: 5 * s) {
              Button {
                mounted = false
                preview = nil
                picker = true
              } label: {
                HStack(spacing: 4 * s) {
                  Text(title(library)).lineLimit(1).minimumScaleFactor(0.68)
                  Image(systemName: "chevron.down.circle.fill")
                }.frame(maxWidth: .infinity, minHeight: max(44, 44 * s)).toy(!mounted)
              }.accessibilityLabel("更换零件库")
              Button {
                preview = nil
                mounted.toggle()
              } label: {
                Text(mounted ? "零件" : "已装").padding(.horizontal, 13 * s).frame(
                  height: max(44, 44 * s)
                ).toy(mounted)
              }.disabled(draft.pieces.isEmpty && !mounted).accessibilityLabel(
                mounted ? "返回零件库" : "已装模块")
            }
            if kit == -1 {
              SampleToy(kit: library, name: title(library))
                .id(library)
                .frame(height: min(g.size.height * 0.37, g.size.width * 0.19))
            }
            ScrollView {
              LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 7 * s), count: 2),
                spacing: 8 * s
              ) {
                if mounted {
                  ForEach(draft.pieces) { block in
                    Button {
                      selection = block.id
                    } label: {
                      card(block.part, block.id == selection, s)
                    }
                    .accessibilityLabel("选中" + block.part.title)
                  }
                } else {
                  ForEach(parts) { part in
                    trayItem(part, s)
                  }
                }
              }.padding(7 * s)
            }.id(mounted ? "mounted" : "\(library).\(showingGuide ? guide.next?.id ?? -1 : -1)")
              .background(Color.ink.opacity(0.14), in: RoundedRectangle(cornerRadius: 18 * s))
          }.frame(width: g.size.width * (kit == -1 ? 0.345 : 0.31))
        }
      }.font(.system(size: max(14, 17 * s), weight: .bold, design: .rounded)).foregroundStyle(
        Color.ink
      )
      .coordinateSpace(name: "studio")
      .overlay(alignment: .topLeading) {
        if let index = trayDrag {
          FloatingBrick(pointer: pointer, index: index, unit: s)
        } else if let goal, origin != .zero, !picker {
          GuideRoute(projection: projection, stage: stageFrame, start: origin, part: goal, unit: s)
            .id("\(goal.id).\(replay)").allowsHitTesting(false).accessibilityHidden(true)
        }
      }
      .onChange(of: pulling) { _, moving in
        if !moving {
          trayDrag = nil
          signal.ready = false
        }
      }
      .sheet(isPresented: $picker) {
        VStack {
          HStack {
            Text("从哪台玩具拿零件？").font(.title3.bold())
            Spacer()
            control("关闭", "xmark", 1) { picker = false }
          }
          ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4)) {
              ForEach(AssemblyGuide.sequences.indices, id: \.self) { k in
                Button {
                  library = k
                  picker = false
                  guided = draft.pieces.allSatisfy { $0.part.kit == k && $0.part.original }
                } label: {
                  VStack {
                    if k == 20 {
                      Image(systemName: "car.fill").font(.title).frame(height: 58)
                    } else {
                      Image("poster" + String(TemplateID.model(k))).resizable().scaledToFit().frame(
                        height: 58)
                    }
                    Text(title(k)).font(.headline)
                  }.frame(maxWidth: .infinity).padding(5).background(
                    k == library ? .yellow.opacity(0.4) : .white,
                    in: RoundedRectangle(cornerRadius: 14))
                }.accessibilityLabel("取用" + title(k))
              }
            }
          }
        }.padding().foregroundStyle(Color.ink).presentationBackground(Color.biscuit).buttonStyle(
          Pop())
      }
    }
    .onChange(of: draft.pieces.isEmpty) { _, empty in
      if empty { mounted = false }
    }
    .onAppear { play.message = "" }
  }
  private func guideHeader(_ s: CGFloat) -> some View {
    HStack(spacing: 5 * s) {
      if let preview {
        TrayPrompt(preview: preview, dragging: trayDrag != nil, signal: signal, unit: s) {
          self.preview = nil
        }
      } else if showingGuide, let next = guide.next {
        if let active = goal {
          BuildPrompt(
            part: active, step: guide.installed + 1, total: guide.all.count,
            dragging: trayDrag != nil, signal: signal, unit: s,
            aligning: alignment == nil ? 0 : draft.pieces.filter { !$0.native }.count,
            correcting: draft.pieces.contains { $0.source == active.id },
            replay: { replay += 1 })
        } else {
          Text(
            trayDrag == nil
              ? "先拆下挡住" + next.title + "的零件"
              : (ModulePart.catalog[trayDrag ?? next.id].original ? "请拿亮起来的零件" : "松手，开始自由搭")
          ).lineLimit(1)
            .minimumScaleFactor(0.65)
        }
      } else if showingGuide && guide.complete {
        Button {
          display = true
        } label: {
          Label("搭好了", systemImage: "checkmark.seal.fill").foregroundStyle(Color.meadow)
            .lineLimit(1).minimumScaleFactor(0.66)
        }.accessibilityLabel(title(library) + "搭好了")
      } else {
        Text(mounted ? "选一件，再点拆下" : "点右边的零件，看它装在哪儿").lineLimit(1).minimumScaleFactor(0.7)
      }
      Spacer(minLength: 0)
      Button {
        if mounted {
          mounted = false
          guided = true
        } else {
          preview = nil
          guided.toggle()
        }
        play.message = ""
        IslandAudio.shared.play("wood")
      } label: {
        Label(
          showingGuide ? "自由搭" : "跟着搭",
          systemImage: showingGuide ? "square.grid.2x2.fill" : "lightbulb.fill"
        )
        .font(.system(size: 15 * s, weight: .heavy)).padding(.horizontal, 9 * s)
        .frame(height: max(40, 40 * s)).toy(!showingGuide)
      }.accessibilityLabel(showingGuide ? "自由搭" : "跟着搭")
    }.padding(.horizontal, 9 * s).padding(.top, 5 * s)
  }

  private func trayItem(_ part: ModulePart, _ s: CGFloat) -> some View {
    let lit =
      preview.map { $0.block.source == part.id } ?? (showingGuide && guide.next?.id == part.id)
    return card(part, lit, s)
      .overlay {
        if lit {
          RoundedRectangle(cornerRadius: 14 * s).strokeBorder(Color.orange, lineWidth: 3 * s)
        }
      }
      .overlay(alignment: .topTrailing) {
        if lit {
          Image(systemName: "hand.tap.fill").font(.system(size: 16 * s, weight: .heavy))
            .foregroundStyle(.white).frame(width: 26 * s, height: 26 * s).background(
              Color.caramel, in: Circle()
            ).padding(3 * s)
        }
      }
      .onGeometryChange(for: CGPoint.self) { geo in
        let f = geo.frame(in: .named("studio"))
        return lit ? CGPoint(x: f.midX, y: f.midY) : .zero
      } action: { p in
        if p != .zero { origin = p }
      }
      .contentShape(Rectangle())
      .onTapGesture { propose(part) }
      .simultaneousGesture(
        DragGesture(minimumDistance: 10, coordinateSpace: .named("studio"))
          .updating($pulling) { _, v, _ in v = true }
          .onChanged { v in
            if trayDrag == nil {
              guard v.translation.width < -7,
                abs(v.translation.width) > abs(v.translation.height) * 0.65
              else { return }
              aiming = !part.isRig && showingGuide && guide.supports(part, in: draft)
              if aiming { preview = nil } else if preview?.block.source != part.id { propose(part) }
              trayDrag = part.id
            }
            guard trayDrag == part.id else { return }
            pointer.location = v.location
            let ready = canRelease(at: v.location, dragUnit: s)
            if ready != signal.ready {
              signal.ready = ready
              if ready && aiming && !play.muted { IslandAudio.shared.play("wood") }
            }
          }
          .onEnded { v in
            defer {
              trayDrag = nil
              signal.ready = false
            }
            guard trayDrag == part.id else { return }
            if preview?.action == .blocked || preview?.requestedLoad != nil { return }
            if canRelease(at: v.location, dragUnit: s) {
              if preview != nil { confirmPreview() } else { insert(part) }
            } else if !aiming && !showingGuide && !part.isRig && preview?.action == .nearby
              && stageFrame.contains(v.location)
            {
              preview = nil
              insert(part, drop: v.location)
            } else {
              if preview == nil { propose(part) }
              play.tell("拖进橙圈再松手，也可以点橙圈", sound: "wood")
            }
          }
      )
      .accessibilityElement(children: .ignore).accessibilityAddTraits(.isButton)
      .accessibilityLabel("添加" + part.title)
      .accessibilityValue(lit ? (preview == nil ? "这一步需要" : "正在预览") : "")
      .accessibilityAction { propose(part) }
  }
  private func card(_ part: ModulePart, _ on: Bool, _ s: CGFloat) -> some View {
    VStack(spacing: 2 * s) {
      Image("brick" + String(part.id)).resizable().scaledToFit().frame(height: 49 * s)
      Text(part.title).font(.system(size: max(12, 14 * s), weight: .bold)).lineLimit(1)
        .minimumScaleFactor(0.67)
    }.padding(6 * s).frame(maxWidth: .infinity)
      .background(
        on ? Color(red: 1, green: 0.92, blue: 0.66) : .white,
        in: RoundedRectangle(cornerRadius: 14 * s))
  }
}
