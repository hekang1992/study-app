import SwiftUI

struct AssemblyBench: View {
  let model: KitModel
  @Binding var book: WorkshopBook
  @Binding var challenge: KitChallenge?
  let back: () -> Void
  let shelf: () -> Void
  @Environment(Play.self) var play
  @Environment(\.scenePhase) var phase
  @Environment(\.accessibilityReduceMotion) var reduced
  @GestureState private var drag: (index: Int, point: CGPoint)?
  @State private var history: [[Int?]] = []
  @State private var started: Date?
  @State private var flash: Int?
  @State private var repeatPulse = 0
  var running: Bool { started != nil }
  var slots: [Int?] { challenge?.slots ?? book.slots(model.id) }
  var solved: Bool { challenge?.solved == true }
  var targets: [Int] { challenge.map { model.targets($0.tier) } ?? [] }
  var seen: Set<Int> { book.tried(model.id) }
  var repair: Bool { challenge?.tier == 3 }
  var recall: Bool { challenge?.tier == 4 }
  @State private var revealed = false
  var body: some View {
    GeometryReader { g in
      ZStack {
        KitStage(
          model: model, slots: slots, running: false, solved: solved, phase: 0,
          highlight: drag.map { $0.index / 2 } ?? flash, remove: toggle
        )
        .position(x: 380, y: 119)
        HStack(alignment: .top) {
          VStack(spacing: 13) {
            Button(action: back) {
              Label("作品库", systemImage: "square.grid.2x2.fill").frame(width: 126, height: 48).toy()
            }
            .accessibilityLabel("作品库")
            if let trial = challenge {
              if solved {
                Button {
                  started = nil
                  play.advance()
                } label: {
                  Label(play.nextTitle("下一关"), systemImage: "forward.fill").frame(
                    width: 126, height: 48
                  ).toy(true)
                }
              } else {
                Label("第\(trial.stage+1)关", systemImage: "flag.fill")
                  .frame(width: 126, height: 48).toy(true)
              }
            } else {
              Button(action: shelf) {
                Label("\(seen.count) / 16", systemImage: "book.closed.fill").frame(
                  width: 126, height: 48
                ).toy()
              }
              .accessibilityLabel("收藏册").accessibilityValue("已试过\(seen.count)种")
            }
            Text(model.name).font(.system(size: 23, weight: .heavy, design: .rounded))
              .foregroundStyle(Color.caramel)
            HStack(spacing: 7) {
              ForEach(0..<4, id: \.self) { i in
                Circle().fill(slots[i] == nil ? Color.white.opacity(0.85) : Color.meadow).frame(
                  width: 14, height: 14
                )
                .overlay {
                  if slots[i] != nil {
                    Image(systemName: "checkmark").font(.system(size: 9, weight: .black))
                      .foregroundStyle(.white)
                  }
                }
              }
            }.accessibilityHidden(true)
            if !running {
              Label("上滑试动", systemImage: "hand.draw.fill")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Color.caramel)
                .accessibilityLabel("在模型上向上滑动控制动作，左右拖动旋转")
            }
          }.frame(width: 135)
          Spacer()
          VStack(spacing: 12) {
            HStack(spacing: 12) {
              Button {
                undo()
              } label: {
                Image(systemName: "arrow.uturn.backward").frame(width: 53, height: 49).toy()
              }
              .accessibilityLabel("撤销").disabled(history.isEmpty).opacity(
                history.isEmpty ? 0.48 : 1)
              Button {
                replace([nil, nil, nil, nil])
              } label: {
                Image(systemName: "arrow.counterclockwise").frame(width: 53, height: 49).toy()
              }
              .accessibilityLabel("清空零件").disabled(slots.allSatisfy { $0 == nil })
            }.disabled(solved)
            if challenge != nil {
              let matched = targets.filter { slots[$0 / 2] == $0 % 2 }.count
              Label(
                solved ? "挑战成功" : repair ? "避开红叉" : "图纸 \(matched)/\(targets.count)",
                systemImage: solved ? "checkmark.seal.fill" : "square.grid.2x2"
              )
              .frame(width: 125, height: 44).toy(solved)
              if recall && !revealed && slots.contains(where: { $0 != nil }) && !solved {
                Button {
                  revealed = true
                } label: {
                  Label("再看图", systemImage: "eye.fill").frame(width: 121, height: 58).toy()
                }
              } else {
                LazyVGrid(columns: [GridItem(.fixed(53)), GridItem(.fixed(53))], spacing: 5) {
                  ForEach(targets, id: \.self) { index in
                    target(index)
                  }
                }.frame(width: 120)
              }
            } else {
              Label("自由搭", systemImage: "hammer.fill")
                .frame(width: 125, height: 48).toy()
              Button {
                example()
              } label: {
                Label("示范", systemImage: "wand.and.stars").frame(width: 125, height: 48).toy()
              }
              .accessibilityHint("试装一种没见过的搭配，可撤销")
            }
          }.frame(width: 137)
        }.frame(width: 752, height: 217, alignment: .top).position(x: 380, y: 114)
        HStack(spacing: 11) {
          ForEach(0..<4, id: \.self) { i in
            HStack(spacing: 3) {
              part(i * 2)
              part(i * 2 + 1)
            }.disabled(solved)
              .padding(4).background(
                flash == i ? Color.orange : Color.caramel.opacity(0.32),
                in: RoundedRectangle(cornerRadius: 17)
              )
              .overlay(alignment: .top) {
                if challenge != nil { groupBadge(i).offset(y: -5) }
              }
          }
          Button(action: test) {
            VStack(spacing: 6) {
              Image(systemName: running ? "stop.fill" : "play.fill").font(
                .system(size: 25, weight: .heavy))
              Text(running ? "停止" : "启动")
            }.frame(width: 88, height: 78).toy(!running)
          }.accessibilityLabel(running ? "停止" : "启动")
        }.position(x: 380, y: 273)
        if let drag {
          Image(model.parts[drag.index].image).resizable().scaledToFit().frame(
            width: 88, height: 79
          )
          .shadow(radius: 6, y: 4).position(drag.point).allowsHitTesting(false)
        }
      }.accessibilityHidden(running).allowsHitTesting(!running).frame(width: 760, height: 325)
        .coordinateSpace(name: "bench")
        .font(.system(size: 18, weight: .bold, design: .rounded))
        .scaleEffect(min(g.size.width / 760, g.size.height / 325))
        .position(x: g.size.width / 2, y: g.size.height / 2)
    }
    .onChange(of: phase) { _, p in if p != .active { started = nil } }
    .overlay {
      if let started {
        WorkshopRun(
          model: model, slots: slots, started: started, solved: solved,
          stop: { self.started = nil },
          advance: {
            self.started = nil
            play.advance()
          }
        )
        .id(started)
      }
    }
    .task(id: repeatPulse) {
      guard flash != nil else { return }
      try? await Task.sleep(for: .milliseconds(1250))
      if !Task.isCancelled { flash = nil }
    }
  }
  private func groupBadge(_ group: Int) -> some View {
    Text(String(group + 1))
      .font(.system(size: 13, weight: .heavy, design: .rounded))
      .foregroundStyle(.white)
      .frame(width: 20, height: 20)
      .background([Color.caramel, .blue, .meadow, .purple][group], in: Circle())
      .overlay(Circle().stroke(.white, lineWidth: 1.5))
      .accessibilityHidden(true)
      .allowsHitTesting(false)
  }

  private func target(_ index: Int) -> some View {
    let group = index / 2
    let ok = slots[group] == index % 2
    let forbidden = repair && group % 2 == model.id % 2
    let shown = forbidden ? index ^ 1 : index
    return Button {
      flash = group
      repeatPulse += 1
      IslandAudio.shared.play("tap")
    } label: {
      Image(model.parts[shown].image).resizable().scaledToFit().frame(width: 41, height: 34)
        .padding(5)
        .background(.white.opacity(0.85), in: RoundedRectangle(cornerRadius: 11))
        .overlay {
          if forbidden {
            Image(systemName: "xmark").foregroundStyle(.red).font(.system(size: 35, weight: .black))
          }
        }
        .overlay(alignment: .topLeading) { groupBadge(group).offset(x: -3, y: -3) }
        .overlay(alignment: .topTrailing) {
          if ok {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.white, Color.meadow)
              .font(.system(size: 18))
          }
        }
    }
    .accessibilityLabel(
      "第\(group + 1)组，" + (forbidden ? "不要" : "") + model.parts[shown].name + (ok ? "，已装" : "，待装")
    )
    .accessibilityHint("点一下看在哪一组")
  }

  func part(_ index: Int) -> some View {
    let piece = model.parts[index]
    let on = slots[index / 2] == index % 2
    return Button {
      install(index)
    } label: {
      VStack(spacing: 2) {
        Image(piece.image).resizable().scaledToFit().frame(width: 58, height: 42)
        Text(piece.name).font(.system(size: 15, weight: .bold)).minimumScaleFactor(0.72).lineLimit(
          1)
      }.frame(width: 73, height: 72)
        .foregroundStyle(Color.ink)
        .background(
          on ? Color(red: 0.75, green: 0.97, blue: 0.85) : Color.biscuit,
          in: RoundedRectangle(cornerRadius: 13)
        )
        .overlay(
          RoundedRectangle(cornerRadius: 13).strokeBorder(on ? Color.meadow : .clear, lineWidth: 3)
        )
        .overlay(alignment: .topTrailing) {
          if on {
            Image(systemName: "checkmark.circle.fill").font(.system(size: 18)).foregroundStyle(
              .white, Color.meadow)
          }
        }
    }
    .accessibilityLabel("零件\(index+1)，" + piece.name).accessibilityAddTraits(on ? .isSelected : [])
    .simultaneousGesture(
      DragGesture(minimumDistance: 9, coordinateSpace: .named("bench"))
        .updating($drag) { value, state, _ in state = (index, value.location) }
        .onEnded { value in
          let slot = index / 2
          let p = model.parts[slot * 2 + (slots[slot] ?? 0)]
          if hypot(value.location.x - 380 - p.x, value.location.y - 119 - p.y) < 72 {
            install(index)
          } else {
            play.tell("把零件放到亮起的位置")
          }
        })
  }
  func toggle(_ i: Int) {
    if slots[i] == nil {
      if challenge != nil {
        flash = i
        repeatPulse += 1
        play.tell("从亮起的一组里挑一个")
      } else {
        install(i * 2)
      }
    } else {
      var updated = slots
      updated[i] = nil
      replace(updated)
    }
  }
  func install(_ index: Int) {
    var updated = slots
    updated[index / 2] = index % 2
    replace(updated)
  }
  func replace(_ values: [Int?], remember: Bool = true) {
    guard !solved, values != slots else { return }
    started = nil
    revealed = false
    flash = nil
    play.message = ""
    if remember {
      history.append(slots)
      if history.count > 50 { history.removeFirst() }
    }
    withAnimation(reduced ? nil : .easeOut(duration: 0.16)) {
      if var trial = challenge {
        trial.replace(values)
        challenge = trial
      } else {
        var b = book
        for i in 0..<4 { b.fit(model.id, slot: i, option: values[i]) }
        book = b
      }
    }
    IslandAudio.shared.play("click")
  }
  func example() {
    let choices = (0..<16).filter { $0 != book.mask(model.id) }
    let mask = choices.first { !seen.contains($0) } ?? choices.randomElement() ?? 0
    replace((0..<4).map { (mask >> $0) & 1 })
  }
  func undo() { if let prior = history.popLast() { replace(prior, remember: false) } }
  func test() {
    if running {
      started = nil
      return
    }
    if let empty = slots.firstIndex(where: { $0 == nil }) {
      flash = empty
      repeatPulse += 1
      play.tell("还差\(slots.filter { $0 == nil }.count)个零件，挑一个吧")
      return
    }
    if var trial = challenge {
      if trial.solved {
        started = Date()
        return
      }
      if trial.launch(model, current: play.stage) {
        challenge = trial
        started = Date()
        play.complete()
        play.tell("挑战成功 · " + model.action, sound: "win")
      } else {
        if let missing = targets.first(where: { slots[$0 / 2] != $0 % 2 }) {
          flash = missing / 2
          repeatPulse += 1
        }
        revealed = true
        play.tell("对照右边图纸，换个零件", sound: "gear")
      }
    } else {
      started = Date()
      let fresh = book.record(model.id)
      if fresh { play.recordFreePlay() }
      play.tell((fresh ? "新搭配 · " : "") + model.action, sound: fresh ? "chime" : "gear")
    }
  }
}
