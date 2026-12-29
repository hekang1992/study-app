import SwiftUI

struct CargoHarbor: View {
  let back: () -> Void
  @Environment(Play.self) private var play
  @Environment(\.scenePhase) private var phase
  @Environment(\.accessibilityReduceMotion) private var reduced
  @State private var board = DockBoard.load()
  @State private var picking = false
  @State private var source: Int?
  @State private var flight: DockMove?
  @State private var suggestion: DockMove?
  @State private var warning: Int?
  @GestureState private var drag: DragGesture.Value?
  private let names = ["爱心", "星星", "圆形", "菱形"]
  private let cargoColors = ["e84944", "ee9511", "098d9f", "8354d3"]
  private let icons = ["heart.fill", "star.fill", "circle.fill", "diamond.fill"]
  private let ink = Color(uiColor: UIColor(toy: "154560"))
  private var text: String {
    if board.won { return "货箱都到家了！" }
    if flight != nil { return "吊稳了，慢慢放" }
    if let warning { return board.piles[warning].isEmpty ? "这里没有货箱，换一堆吧" : "这里满了，先腾个空位" }
    if let source, let top = board.piles[source].last {
      return "选好" + names[top] + "箱了，点空位放下"
    }
    if board.level == 0 && board.steps == 0 { return "把星星箱送到星星码头" }
    if board.level == 1 { return "一次只能吊走最上面一箱" }
    return "按图案归位，条纹台可以暂放"
  }

  var body: some View {
    GeometryReader { area in
      let s = min(1.53, max(0.86, area.size.width / 860))
      VStack(spacing: 0) {
        HStack(spacing: 10 * s) {
          Button(action: back) {
            Label("作品库", systemImage: "chevron.left").padding(.horizontal, 14 * s).frame(
              height: 44 * s
            ).toy()
          }
          Button {
            picking = true
          } label: {
            Label("第\(board.level+1)关", systemImage: "square.grid.2x2.fill").monospacedDigit()
              .padding(.horizontal, 13 * s).frame(height: 44 * s).toy(true)
          }.disabled(flight != nil).accessibilityLabel("码头选关")
          Spacer(minLength: 1)
          Button {
            if !play.muted { IslandAudio.shared.say(text) }
          } label: {
            HStack(spacing: 6 * s) {
              Image(systemName: board.won ? "checkmark.seal.fill" : "shippingbox.fill")
              Text(text).lineLimit(1).minimumScaleFactor(0.66)
            }.foregroundStyle(ink)
          }
          Spacer(minLength: 1)
          Button {
            source = nil
            warning = nil
            suggestion = nil
            board.undo()
            board.save()
            IslandAudio.shared.play("wood")
          } label: {
            Image(systemName: "arrow.uturn.backward").frame(width: 46 * s, height: 44 * s).toy()
          }.accessibilityLabel("撤销吊运").disabled(!board.canUndo || flight != nil || board.won)
          Button {
            source = nil
            warning = nil
            suggestion = nil
            board = DockBoard(board.level)
            board.save()
          } label: {
            Image(systemName: "arrow.counterclockwise").frame(width: 46 * s, height: 44 * s).toy()
          }.accessibilityLabel("本关重来").disabled(flight != nil)
          Button {
            source = nil
            warning = nil
            suggestion = board.hint
            IslandAudio.shared.play("tap")
            if !play.muted { IslandAudio.shared.say("点小手指的货箱，再点箭头指的空位。") }
          } label: {
            Label("提示", systemImage: "lightbulb.fill").padding(.horizontal, 13 * s).frame(
              height: 44 * s
            ).toy()
          }.disabled(flight != nil || board.won)
        }
        .font(.system(size: 16 * s, weight: .heavy, design: .rounded))
        .padding(.horizontal, 14 * s).padding(.vertical, 10 * s)
        GeometryReader { geo in
          let view = DockCamera(size: geo.size)
          let u = view.unit
          let count = board.piles.count
          let start = drag.flatMap { lane($0.startLocation, view) } ?? source
          let hover = drag.flatMap { lane($0.location, view) }
          ZStack {
            LinearGradient(
              colors: [
                Color(uiColor: UIColor(toy: "67d4f1")), Color(uiColor: UIColor(toy: "ccf5ee")),
                Color(uiColor: UIColor(toy: "41c5d4")), Color(uiColor: UIColor(toy: "1083ae")),
              ],
              startPoint: .top, endPoint: .bottom)
            Canvas { c, b in
              for i in 0..<84 {
                let x = CGFloat(i * 113 % 151) / 151 * b.width
                let y = b.height * (0.655 + 0.34 * CGFloat(i * i * 3 % 179) / 179)
                c.fill(
                  Path(
                    roundedRect: CGRect(
                      x: x, y: y, width: CGFloat(i % 7 + 3) * u * 0.044, height: 2.5),
                    cornerRadius: 2), with: .color(.white.opacity(0.31)))
              }
            }
            DockScene(
              board: board, flight: flight, active: phase == .active, reduced: reduced,
              finish: landed
            )
            .allowsHitTesting(false).accessibilityHidden(true)
            ForEach(board.piles.indices, id: \.self) { i in
              let x = view.x(i, count)
              let n = board.piles[i].count
              let top = Double(n) * DockLift.box
              let chosen = start == i || (source == nil && suggestion?.from == i && drag == nil)
              let valid =
                n < board.capacity && start != i && start.map { !board.piles[$0].isEmpty } == true
              if flight == nil && !board.won {
                if chosen && n > 0 {
                  RoundedRectangle(cornerRadius: u * 0.12)
                    .strokeBorder(.white, lineWidth: max(3, u * 0.047))
                    .shadow(color: ink.opacity(0.46), radius: 3)
                    .frame(width: u * 1.58, height: u * 0.98)
                    .position(x: x, y: view.y(top - 0.45, front: 0.49))
                }
                if valid || suggestion?.to == i {
                  RoundedRectangle(cornerRadius: u * 0.115)
                    .fill(.white.opacity(hover == i ? 0.56 : 0.24))
                    .overlay(
                      RoundedRectangle(cornerRadius: u * 0.115)
                        .strokeBorder(
                          ink.opacity(0.72),
                          style: StrokeStyle(lineWidth: max(2, u * 0.033), dash: [8, 5]))
                    )
                    .overlay {
                      Image(systemName: suggestion?.to == i ? "arrow.down.circle.fill" : "plus")
                        .font(.system(size: max(19, u * 0.37), weight: .heavy)).foregroundStyle(ink)
                    }
                    .frame(width: u * 1.48, height: u * 0.83)
                    .position(x: x, y: view.y(top + 0.47))
                }
                if (suggestion?.from == i
                  || (board.level == 0 && board.steps == 0 && i == board.buffer))
                  && source == nil && drag == nil && warning == nil
                {
                  Image(systemName: "hand.point.down.fill").font(
                    .system(size: u * 0.43, weight: .bold)
                  )
                  .foregroundStyle(.white).padding(u * 0.085).background(ink, in: Circle())
                  .position(x: x, y: view.y(top + 0.57))
                }
                if warning == i {
                  Image(systemName: "exclamationmark.circle.fill").font(.system(size: u * 0.47))
                    .foregroundStyle(.white, .orange).position(x: x, y: view.y(top + 0.52))
                }
              }
              if board.complete(i) && flight == nil {
                Image(systemName: "checkmark.circle.fill").font(
                  .system(size: u * 0.33, weight: .bold)
                )
                .foregroundStyle(.white, Color.meadow)
                .position(x: x + 0.7 * u, y: view.y(-0.36, front: 0.8))
              }
              if i == board.buffer {
                Text("暂放").foregroundStyle(.white).font(
                  .system(size: max(13, 0.20 * u), weight: .heavy)
                )
                .padding(.horizontal, u * 0.12).padding(.vertical, 3).background(ink, in: Capsule())
                .position(x: x, y: view.y(-1.12, front: 1.2))
              }
            }
            if let drag, let start, let item = board.piles[start].last,
              hypot(drag.translation.width, drag.translation.height) > 12
            {
              Image(systemName: icons[item])
                .font(.system(size: max(21, u * 0.37), weight: .bold))
                .foregroundStyle(.white)
                .frame(width: max(66, u * 1.19), height: max(42, u * 0.72))
                .background(
                  Color(uiColor: UIColor(toy: cargoColors[item])),
                  in: RoundedRectangle(cornerRadius: 10)
                )
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.white, lineWidth: 3))
                .shadow(color: ink.opacity(0.26), radius: 6, y: 4)
                .position(x: drag.location.x, y: drag.location.y - max(40, 0.64 * u))
                .allowsHitTesting(false)
            }
            ForEach(board.piles.indices, id: \.self) { i in
              let column = view.x(i, count)
              let high = view.y(Double(board.capacity) * DockLift.box + 0.55)
              let low = view.y(-1.69)
              Color.clear.frame(width: min(2.88, 9.45 / CGFloat(count)) * u, height: low - high)
                .contentShape(Rectangle())
                .gesture(
                  DragGesture(minimumDistance: 0, coordinateSpace: .named("crane"))
                    .updating($drag) { value, state, _ in state = value }
                    .onEnded { value in
                      guard let dest = lane(value.location, view) else { return }
                      if i == dest { choose(i) } else { send(i, dest) }
                    }
                )
                .accessibilityElement().accessibilityAddTraits(.isButton)
                .accessibilityLabel(label(i)).accessibilityIdentifier("dock-\(i)")
                .accessibilityAction { choose(i) }
                .position(x: column, y: (high + low) / 2)
            }.disabled(flight != nil || board.won)
            if board.won {
              Button {
                let level = board.level + 1
                board = level == DockBoard.count ? DockBoard(0) : DockBoard.load(level: level)
                board.save()
                source = nil
                suggestion = nil
                warning = nil
              } label: {
                Label(
                  board.level + 1 == DockBoard.count ? "从头再玩" : "下一关",
                  systemImage: "arrow.right.circle.fill"
                )
                .font(.system(size: 22 * s, weight: .heavy, design: .rounded))
                .padding(.horizontal, 26 * s).frame(height: 54 * s).toy(true)
              }.position(x: geo.size.width / 2, y: view.y(board.capacity == 2 ? 2.61 : 3.43))
            }
          }
          .frame(width: geo.size.width, height: geo.size.height)
          .coordinateSpace(name: "crane").clipped()
        }
      }.background(Color(uiColor: UIColor(toy: "c4edee"))).clipShape(
        RoundedRectangle(cornerRadius: 26))
    }
    .overlay {
      if picking {
        DockPicker(
          current: board.level,
          pick: { level in
            board = DockBoard.load(level: level)
            source = nil
            warning = nil
            suggestion = nil
            board.save()
            picking = false
            if !play.muted { IslandAudio.shared.say(text) }
          }, close: { picking = false })
      }
    }
    .onAppear {
      play.inHarbor = true
      play.message = ""
      if !play.muted { IslandAudio.shared.say(text) }
    }
    .onDisappear { play.inHarbor = false }
  }

  private func lane(_ point: CGPoint, _ camera: DockCamera) -> Int? {
    let n = board.piles.count
    guard point.y >= camera.y(Double(board.capacity) * DockLift.box + 0.8),
      point.y < camera.size.height
    else { return nil }
    return board.piles.indices.first {
      abs(camera.x($0, n) - point.x) <= camera.unit * min(3.15, 9.45 / CGFloat(n)) * 0.5
    }
  }
  private func label(_ i: Int) -> String {
    let place = i == board.buffer ? "暂放台" : names[i] + "码头"
    let box = board.piles[i].last.map { "上面是" + names[$0] + "箱" } ?? "空位"
    return place + "，" + box + "，\(board.piles[i].count)箱"
  }
  private func choose(_ i: Int) {
    guard flight == nil && !board.won else { return }
    if let source {
      if source == i {
        self.source = nil
        warning = nil
        suggestion = nil
      } else {
        send(source, i)
      }
    } else if board.piles[i].isEmpty {
      alert(i)
    } else {
      if suggestion?.from != i { suggestion = nil }
      source = i
      warning = nil
      IslandAudio.shared.play("click")
    }
  }
  private func alert(_ i: Int) {
    warning = i
    suggestion = nil
    if !play.muted { IslandAudio.shared.say(board.piles[i].isEmpty ? "这里没有货箱" : "这里装满了，换一个位置吧") }
  }
  private func send(_ from: Int, _ to: Int) {
    guard flight == nil && !board.won else { return }
    let next = DockMove(from: from, to: to)
    guard !board.piles[from].isEmpty else {
      alert(from)
      return
    }
    guard board.accepts(next) else {
      source = from
      alert(to)
      return
    }
    flight = next
    source = nil
    warning = nil
    suggestion = nil
    IslandAudio.shared.play("gear")
  }
  private func landed(_ move: DockMove) {
    guard flight == move else { return }
    flight = nil
    guard board.perform(move) else { return }
    board.save()
    if board.won {
      play.recordFreePlay()
      IslandAudio.shared.play("win")
      if !play.muted { IslandAudio.shared.say("货箱都送到了！") }
    } else {
      IslandAudio.shared.play(board.complete(move.to) ? "chime" : "wood")
    }
  }
}

private struct DockPicker: View {
  let current: Int
  let pick: (Int) -> Void
  let close: () -> Void
  @State private var page: Int
  private let cleared = DockBoard.cleared()

  init(current: Int, pick: @escaping (Int) -> Void, close: @escaping () -> Void) {
    self.current = current
    self.pick = pick
    self.close = close
    _page = State(initialValue: current / 20)
  }
  var body: some View {
    ZStack {
      Color.abyss.opacity(0.53).onTapGesture(perform: close)
      VStack(spacing: 14) {
        HStack {
          Label("选择码头", systemImage: "shippingbox.fill").font(.title2.bold())
          Spacer()
          Label("\(cleared.count) / 100", systemImage: "checkmark.seal.fill").foregroundStyle(
            Color.meadow)
          Button(action: close) {
            Image(systemName: "xmark").frame(width: 46, height: 46).toy()
          }.accessibilityLabel("关闭码头选关")
        }
        HStack(spacing: 7) {
          ForEach(0..<5, id: \.self) { n in
            Button {
              page = n
            } label: {
              Text("\(n*20+1)–\(n*20+20)").frame(maxWidth: .infinity, minHeight: 44).toy(n == page)
            }
          }
        }
        LazyVGrid(
          columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5), spacing: 10
        ) {
          ForEach((page * 20)..<(page * 20 + 20), id: \.self) { n in
            Button {
              pick(n)
            } label: {
              HStack(spacing: 5) {
                if cleared.contains(n) {
                  Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.meadow)
                }
                Text(String(n + 1)).monospacedDigit()
              }.frame(maxWidth: .infinity, minHeight: 46).toy(n == current)
            }.accessibilityLabel("码头第\(n+1)关")
          }
        }
      }.padding(23).frame(maxWidth: 640).background(
        Color.biscuit, in: RoundedRectangle(cornerRadius: 26)
      )
      .font(.system(size: 18, weight: .bold, design: .rounded)).foregroundStyle(Color.ink).padding(
        12)
    }
  }
}
