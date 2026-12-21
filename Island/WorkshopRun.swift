import SwiftUI

struct WorkshopRun: View {
  let model: KitModel
  let slots: [Int?]
  let started: Date
  let solved: Bool
  let stop: () -> Void
  let advance: () -> Void
  var paint = 0
  @Environment(Play.self) private var play
  @Environment(\.accessibilityReduceMotion) private var reduced
  @Environment(\.scenePhase) private var activity
  @State private var resumeAfterScrub = false
  @State private var held: Double?
  @State private var move: WorkshopMove?
  @State private var handsOn = false
  @State private var resumed: Date?
  @State private var offset = 0.0
  @State private var yaw = 0.0
  @GestureState private var drag: CGFloat = 0
  private var duration: Double { WorkshopAction.seconds[model.id] }
  private func time(_ date: Date) -> Double {
    if let move { return move.position(date.timeIntervalSince(move.start)) }
    if let held { return held }
    if reduced && resumed == nil { return 0 }
    return max(0, min(1, offset + date.timeIntervalSince(resumed ?? started) / duration))
  }
  var body: some View {
    GeometryReader { g in
      let s = min(1.35, max(0.87, min(g.size.width / 760, g.size.height / 330)))
      let night = [7, 19].contains(model.id)
      TimelineView(
        .animation(
          minimumInterval: 1.0 / 30,
          paused: move == nil && (held != nil || (reduced && resumed == nil)))
      ) { clock in
        let t = time(clock.date)
        let cue = WorkshopAction(model.id, 0, t).cue
        let paused = move == nil && (held != nil || reduced && resumed == nil)
        ZStack {
          LinearGradient(
            colors: model.id == 8
              ? [Color(toyHex: "7bebe5"), Color(toyHex: "0076aa")]
              : night
                ? [.indigo, Color(toyHex: "6384c5")]
                : [Color(toyHex: "68cef1"), Color(toyHex: "fff4c6")], startPoint: .top,
            endPoint: .bottom)
          RunningKit(
            id: model.id, slots: slots, angle: yaw + Double(drag) / 150, start: resumed ?? started,
            offset: offset, duration: duration, hold: paused ? t : nil, paint: paint, move: move
          )
          .allowsHitTesting(false).accessibilityHidden(true)
          Color.clear.contentShape(Rectangle()).gesture(
            DragGesture(minimumDistance: 6).updating($drag) { v, d, _ in d = v.translation.width }
              .onEnded { v in yaw += Double(v.translation.width) / 150 })
          VStack {
            HStack {
              Button(action: stop) {
                Label("装配台", systemImage: "chevron.left").frame(width: 112 * s, height: 48 * s)
                  .toy()
              }.accessibilityLabel("停止")
              Spacer()
              Button {
                let now = Date()
                let here = time(now)
                move = nil
                handsOn.toggle()
                if handsOn {
                  held = here
                } else {
                  offset = here
                  resumed = now
                  held = nil
                }
              } label: {
                Label(handsOn ? "自动" : "手动", systemImage: handsOn ? "play.fill" : "hand.tap.fill")
                  .padding(.horizontal, 12 * s).frame(height: max(44, 43 * s)).toy(handsOn)
              }.accessibilityLabel(handsOn ? "自动试运行" : "手动操作")
              Label(cue, systemImage: "gearshape.2.fill").foregroundStyle(Color.ink).padding(
                .horizontal, 15 * s
              ).frame(height: 43 * s).background(Color.biscuit, in: Capsule())
              Spacer()
              if solved {
                Button(action: advance) {
                  Label(play.nextTitle("下一关"), systemImage: "forward.fill").frame(
                    width: 116 * s, height: 48 * s
                  ).toy(true)
                }
              } else {
                Button(action: stop) {
                  Label("换零件", systemImage: "wrench.fill").frame(width: 116 * s, height: 48 * s)
                    .toy(true)
                }
              }
            }
            Spacer()
            if handsOn {
              HStack(spacing: 6 * s) {
                ForEach(0..<4, id: \.self) { index in
                  Button {
                    let now = Date()
                    let glide = WorkshopMove(
                      model: model.id, from: time(now), index: index, now: now)
                    held = glide.to
                    move = reduced ? nil : glide
                    IslandAudio.shared.play("wood")
                  } label: {
                    Text(WorkshopAction.cues[model.id][index]).lineLimit(1).minimumScaleFactor(0.7)
                      .frame(maxWidth: .infinity, minHeight: max(44, 45 * s)).toy(
                        cue == WorkshopAction.cues[model.id][index])
                  }
                }
                Slider(
                  value: Binding(
                    get: { t },
                    set: {
                      move = nil
                      held = $0
                    }), in: 0...1
                ).tint(.orange)
                  .frame(width: g.size.width * 0.22)
                  .padding(.horizontal, 12 * s).frame(height: 44).background(
                    Color.biscuit, in: Capsule()
                  )
                  .accessibilityLabel("手动动作进度")
              }
            } else {
              HStack(spacing: 16 * s) {
                Button {
                  if t >= 1 {
                    offset = 0
                    resumed = Date()
                    held = nil
                  } else if paused {
                    offset = t
                    resumed = Date()
                    held = nil
                  } else {
                    held = time(Date())
                  }
                } label: {
                  Image(
                    systemName: t >= 1
                      ? "arrow.counterclockwise" : paused ? "play.fill" : "pause.fill"
                  ).frame(width: 48 * s, height: 46 * s).toy(true)
                }
                .accessibilityLabel(t >= 1 ? "重播" : paused ? "继续试运行" : "暂停试运行")
                Slider(
                  value: Binding(
                    get: { t },
                    set: {
                      move = nil
                      held = $0
                    }), in: 0...1,
                  onEditingChanged: { editing in
                    if editing {
                      resumeAfterScrub = !paused
                      held = time(Date())
                    } else if resumeAfterScrub, let here = held, here < 1 {
                      offset = here
                      resumed = Date()
                      held = nil
                      resumeAfterScrub = false
                    }
                  }
                ).tint(.orange)
                  .padding(.horizontal, 16 * s).frame(height: 44 * s).background(
                    Color.biscuit, in: Capsule()
                  ).accessibilityLabel("动作进度")
                Button {
                  yaw = 0
                  offset = 0
                  held = nil
                  resumed = Date()
                } label: {
                  Label("再来", systemImage: "arrow.counterclockwise").frame(
                    width: 87 * s, height: 46 * s
                  ).toy()
                }.accessibilityLabel("重新试运行")
              }.frame(maxWidth: min(g.size.width * 0.78, 540 * s))
            }
          }.padding(12 * s)
        }.font(.system(size: 17 * s, weight: .heavy, design: .rounded)).clipShape(
          RoundedRectangle(cornerRadius: 27 * s)
        )
        .onChange(of: activity) { _, value in
          if value != .active {
            held = time(Date())
            move = nil
            resumeAfterScrub = false
          }
        }
        .onChange(of: move.map { clock.date.timeIntervalSince($0.start) >= $0.duration } ?? false) {
          _, ended in
          if ended { move = nil }
        }
        .onChange(of: t >= 1) { _, finished in
          if finished && !handsOn {
            held = 1
            IslandAudio.shared.play("chime")
          }
        }
      }
    }
  }
}
extension Color { fileprivate init(toyHex: String) { self.init(uiColor: UIColor(toy: toyHex)) } }

private struct RunningKit: UIViewRepresentable {
  let id: Int
  let slots: [Int?]
  let angle: Double
  let start: Date
  let offset: Double, duration: Double
  let hold: Double?
  let paint: Int
  let move: WorkshopMove?
  func makeUIView(context: Context) -> FoundryView { FoundryView(id, stage: true) }
  func updateUIView(_ v: FoundryView, context: Context) {
    v.repaint(paint)
    v.play(
      slots, from: start, offset: offset, duration: duration, angle: angle, hold: hold, move: move)
  }
  static func dismantleUIView(_ uiView: FoundryView, coordinator: ()) { uiView.endTicks() }
}
