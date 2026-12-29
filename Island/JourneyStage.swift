import SwiftUI

struct JourneyStage: View {
  @Environment(Play.self) private var play
  let job: IslandJob
  @ViewBuilder var body: some View {
    if let kit = job.machine, play.ride == nil {
      MissionGarage(
        kit: kit, paint: play.journal.paint[kit], previous: play.parked, source: play.garageSource)
    } else {
      switch job {
      case .dig, .lift:
        if let machine = play.ride { MachineSite(machine: machine) }
      case .lights: BridgePuzzle()
      case .school, .deliver: RailGame()
      case .water: CanalGame()
      case .pack: HarvestCrates()
      case .cook:
        SandwichGame(
          hard: play.advanced, level: 0,
          ingredients: play.journal.pantry.compactMap(Produce.init(rawValue:)))
      case .weigh: ForestGame()
      case .dive: DiveGame()
      case .discover: ReefDiscovery()
      }
    }
  }
}

private struct MachineSite: View {
  @Environment(Play.self) var play
  @Environment(\.accessibilityReduceMotion) var reduced
  let machine: DispatchModel
  @State private var step = 0
  @State private var phase = 0.0
  @Environment(\.scenePhase) private var activity
  @State private var motion: WorkshopMove?
  @State private var touching = false
  private var busy: Bool { motion != nil }
  @State private var yaw = 0.0
  @GestureState private var turn: CGFloat = 0
  var body: some View {
    GeometryReader { g in
      let s = min(1.65, min(g.size.width / 720, g.size.height / 300))
      let names = WorkshopAction.cues[machine.kit]
      let marks = WorkshopAction.marks(machine.kit)
      HStack(spacing: 12 * s) {
        VStack(spacing: 6 * s) {
          BuilderView(
            id: machine.kit, slots: machine.slots, progress: phase, yaw: yaw + Double(turn) / 300,
            stage: true, dispatch: machine, motion: motion
          )
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .background(
            LinearGradient(
              colors: [.cyan.opacity(0.44), .white], startPoint: .top, endPoint: .bottom)
          )
          .clipShape(RoundedRectangle(cornerRadius: 22))
          .contentShape(Rectangle()).gesture(
            DragGesture().updating($turn) { v, t, _ in t = v.translation.width }.onEnded {
              yaw += Double($0.translation.width) / 300
            })
          if step < 4 {
            HStack {
              Button {
                play.parked = machine
                play.ride = nil
              } label: {
                Image(systemName: "wrench.fill").frame(width: 46, height: 44).toy()
              }.accessibilityLabel("回维修站").disabled(busy)
              Text(names[step]).lineLimit(1)
              TimelineView(.animation(minimumInterval: 1.0 / 30, paused: motion == nil)) { frame in
                Slider(
                  value: Binding(
                    get: {
                      motion.map { $0.position(frame.date.timeIntervalSince($0.start)) } ?? phase
                    },
                    set: { x in
                      guard step < marks.count, !busy else { return }
                      phase = min(marks[step], max(step == 0 ? 0 : marks[step - 1], x))
                    }), in: (step == 0 ? 0 : marks[step - 1])...marks[step],
                  onEditingChanged: { editing in
                    touching = editing
                    if !editing && !busy && step < marks.count && phase >= marks[step] - 0.001 {
                      finish()
                    }
                  }
                ).id(step).tint(Color.meadow).accessibilityLabel("操作杆").disabled(busy)
              }
              Button {
                if busy { freeze() } else { start() }
              } label: {
                Image(systemName: busy ? "pause.fill" : "play.fill").frame(width: 46, height: 44)
                  .toy(true)
              }.accessibilityLabel(busy ? "暂停动作" : "播放这一步")
            }.padding(.horizontal, 9).frame(minHeight: 48).background(
              .white.opacity(0.82), in: Capsule()
            )
          }
        }
        VStack(spacing: 9 * s) {
          Text("操作台  \(min(4,step+1))/4")
          ForEach(0..<4, id: \.self) { i in
            Button {
              if i == step {
                start()
              } else {
                play.tell("先" + names[min(3, step)], sound: "wood")
              }
            } label: {
              Label(
                names[i],
                systemImage: i < step
                  ? "checkmark.circle.fill"
                  : ["arrow.right", "arrow.up", "arrow.right.circle", "arrow.down"][i]
              )
              .frame(width: 163 * s, height: max(44, 49 * s)).toy(!play.advanced && i == step)
            }.disabled(i < step || busy || touching).opacity(i < step ? 0.55 : 1)
              .accessibilityLabel(names[i])
          }
        }.padding(10 * s).background(
          .white.opacity(0.84), in: RoundedRectangle(cornerRadius: 23 * s))
      }.foregroundStyle(Color.ink).font(.system(size: 17 * s, weight: .heavy, design: .rounded))
        .task(id: motion?.start) {
          guard let active = motion else { return }
          do {
            try await Task.sleep(
              for: .seconds(max(0, active.duration - Date().timeIntervalSince(active.start))))
            guard !Task.isCancelled, motion == active else { return }
            finish()
          } catch {}
        }
        .onChange(of: activity) { _, value in if value != .active { freeze() } }
    }
  }
  private func start() {
    guard !busy, !touching, step < 4 else { return }
    IslandAudio.shared.play("gear")
    if reduced {
      finish()
    } else {
      motion = WorkshopMove(model: machine.kit, from: phase, index: step, now: Date())
    }
  }
  private func freeze() {
    guard let move = motion else { return }
    phase = move.position(Date().timeIntervalSince(move.start))
    motion = nil
  }
  private func finish() {
    guard step < 4 else { return }
    phase = WorkshopAction.marks(machine.kit)[step]
    motion = nil
    step += 1
    IslandAudio.shared.play(step == 4 ? "win" : "chime")
    if step == 4 { play.complete() }
  }
}

private struct BridgePuzzle: View {
  @Environment(Play.self) var play
  @State private var filled = 0
  let colors: [Color] = [.red, .yellow, .blue]
  let titles = ["红灯", "黄灯", "蓝灯"]
  var body: some View {
    GeometryReader { g in
      let s = min(g.size.height / 290, g.size.width / 710)
      let sequence = play.advanced ? [0, 1, 2, 0, 1, 2, 0, 1, 2] : [0, 1, 0, 1, 0, 1]
      let needed = play.advanced ? 3 : 2
      let next = sequence.count - needed + filled
      VStack(spacing: 16 * s) {
        Spacer()
        HStack(spacing: 9 * s) {
          ForEach(sequence.indices, id: \.self) { i in
            VStack(spacing: 0) {
              Circle().fill(i < next ? colors[sequence[i]] : Color.abyss.opacity(0.44))
                .overlay(Circle().stroke(.white, lineWidth: 4))
                .overlay {
                  if i == next { Image(systemName: "questionmark").foregroundStyle(.white) }
                }
                .frame(width: 59 * s, height: 59 * s)
              Capsule().fill(Color.ink).frame(width: 7 * s, height: 36 * s)
            }
          }
        }
        .padding(.horizontal, 30 * s).padding(.bottom, 18 * s)
        .background(alignment: .bottom) {
          RoundedRectangle(cornerRadius: 12 * s).fill(Color.caramel).frame(height: 20 * s)
        }
        HStack(spacing: 28 * s) {
          ForEach(0..<(play.advanced ? 3 : 2), id: \.self) { n in
            Button {
              guard next < sequence.count else { return }
              guard n == sequence[next] else {
                play.tell("看看前面，哪几盏灯在重复？", sound: "wood")
                return
              }
              filled += 1
              IslandAudio.shared.play("chime")
              if filled == needed {
                play.journal.lights = sequence
                play.complete()
              }
            } label: {
              Circle().fill(colors[n].gradient).frame(width: 59 * s, height: 59 * s).padding(9 * s)
                .toy()
            }.accessibilityLabel(titles[n])
          }
        }
        Spacer()
      }.font(.title.bold()).frame(maxWidth: .infinity).background(
        Color.abyss.opacity(0.28), in: RoundedRectangle(cornerRadius: 25))
    }
  }
}

private struct HarvestCrates: View {
  @Environment(Play.self) var play
  @State private var boxes = [[Int](), [Int]()]
  @State private var selected = 0
  var body: some View {
    GeometryReader { g in
      let s = min(1.75, min(g.size.width / 740, g.size.height / 308))
      let amount = play.advanced ? 5 : 3
      let goods = play.journal.produce
      VStack(spacing: 14 * s) {
        Text("一共 \(2*amount) 个 · 两箱一样多").padding(9 * s).background(
          .white.opacity(0.8), in: Capsule())
        HStack(spacing: 8 * s) {
          ForEach(0..<(amount * 2), id: \.self) { i in
            let used = boxes.joined().contains(i)
            Button {
              boxes[selected].append(i)
              IslandAudio.shared.play("wood")
              if boxes.joined().count == amount * 2 {
                if boxes[0].count == amount {
                  play.complete()
                  IslandAudio.shared.play("win")
                } else {
                  play.tell("两箱还不一样多，点箱里的菜拿回来")
                }
              }
            } label: {
              Art(goods.first == 3 && i.isMultiple(of: 2) ? "carrot" : "tomato", 63 * s).grounded()
            }
            .opacity(used ? 0.16 : 1).disabled(used).accessibilityLabel("采摘第\(i+1)个")
          }
        }
        HStack(spacing: 20 * s) {
          ForEach(0..<2, id: \.self) { b in
            VStack {
              Button {
                selected = b
              } label: {
                Label(
                  (b == 0 ? "左箱" : "右箱") + "  \(boxes[b].count)",
                  systemImage: selected == b ? "arrow.down.circle.fill" : "shippingbox.fill"
                )
                .frame(width: 270 * s, height: max(44, 42 * s)).toy(selected == b)
              }
              .accessibilityLabel(b == 0 ? "左箱" : "右箱")
              HStack(spacing: 0) {
                ForEach(boxes[b], id: \.self) { i in
                  Button {
                    boxes[b].removeAll { $0 == i }
                  } label: {
                    Art(
                      i.isMultiple(of: 2) ? "carrot" : "tomato",
                      min(48 * s, 260 * s / CGFloat(max(1, boxes[b].count))))
                  }
                  .accessibilityLabel("拿回第\(i+1)个")
                }
              }.frame(width: 270 * s, height: 58 * s).background(
                Color.orange.opacity(0.24), in: RoundedRectangle(cornerRadius: 14))
            }.padding(10 * s).background(
              .white.opacity(0.86), in: RoundedRectangle(cornerRadius: 22 * s))
          }
        }
      }.font(.system(size: 21 * s, weight: .heavy, design: .rounded)).foregroundStyle(Color.ink)
        .frame(width: g.size.width, height: g.size.height)
    }
  }
}

private struct ReefDiscovery: View {
  @Environment(Play.self) var play
  var body: some View {
    GeometryReader { g in
      let side = min(g.size.width * 0.245, g.size.height * 0.55)
      HStack(spacing: 22) {
        ForEach(0..<3, id: \.self) { i in
          Button {
            if i == 1 {
              play.tell("小鱼用鳃呼吸！", sound: "win")
              play.complete()
            } else {
              play.tell(i == 0 ? "小兔子用肺呼吸" : "小鸡也是用肺呼吸", sound: "wood")
            }
          } label: {
            VStack {
              Art(["bunny", "fish", "chick"][i], side)
              Text(["小兔", "小鱼", "小鸡"][i])
            }
            .padding(10).background(Color.biscuit, in: RoundedRectangle(cornerRadius: 24))
          }.accessibilityLabel(["小兔", "小鱼", "小鸡"][i])
        }
      }.font(.title2.bold()).foregroundStyle(Color.ink).frame(
        width: g.size.width, height: g.size.height)
    }
  }
}
