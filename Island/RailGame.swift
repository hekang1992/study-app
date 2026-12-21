import SwiftUI

// Shared terrain and controls keep the two construction games at the same scale.
struct RailField<Content: View, Controls: View>: View {
  let columns: Int
  let rows: Int
  @ViewBuilder var content: (CGFloat) -> Content
  @ViewBuilder var controls: (CGFloat) -> Controls

  var body: some View {
    GeometryReader { proxy in
      let size = proxy.size
      let s = min(1.45, max(0.88, min(size.height / 315, size.width / 760)))
      let u = min((size.width - 154 * s) / CGFloat(columns), (size.height - 22 * s) / CGFloat(rows))
      HStack(spacing: 16 * s) {
        content(u)
          .frame(width: CGFloat(columns) * u, height: CGFloat(rows) * u)
          .padding(5 * s)
          .background {
            let rim = RoundedRectangle(cornerRadius: u * 0.21)
            rim.fill(Color(red: 0.47, green: 0.29, blue: 0.13)).offset(y: 5 * s)
              .shadow(color: .black.opacity(0.23), radius: 5, y: 4)
            rim.fill(
              LinearGradient(
                colors: [
                  Color(red: 1, green: 0.91, blue: 0.56), Color(red: 0.89, green: 0.62, blue: 0.27),
                ], startPoint: .top, endPoint: .bottom))
            rim.inset(by: 4 * s).fill(Color(red: 0.39, green: 0.66, blue: 0.21))
          }
        controls(s)
          .font(.system(size: 19 * s, weight: .heavy, design: .rounded))
          .frame(width: 115 * s)
      }
      .position(x: size.width / 2, y: size.height / 2 - 2 * s)
    }
  }
}

struct RailGrass: View {
  let i: Int
  let columns: Int
  let u: CGFloat
  var body: some View {
    let light = (i / columns + i % columns).isMultiple(of: 2)
    let tile = RoundedRectangle(cornerRadius: u * 0.13)
    tile.fill(
      light ? Color(red: 0.79, green: 0.92, blue: 0.46) : Color(red: 0.72, green: 0.88, blue: 0.39)
    )
    .overlay(tile.strokeBorder(.white.opacity(0.28), lineWidth: u * 0.028))
    .frame(width: u * 0.982, height: u * 0.97)
    .overlay {
      if i.isMultiple(of: 3) {
        Image(systemName: "leaf.fill").font(.system(size: u * 0.14))
          .foregroundStyle(Color.meadow.opacity(0.2)).offset(x: -u * 0.29, y: u * 0.28)
      }
    }
    .accessibilityHidden(true)
  }
}

struct RailGame: View {
  @Environment(Play.self) private var play
  var body: some View {
    RailRound(stage: play.stage, advanced: play.advanced)
  }
}

private struct RailRound: View {
  @Environment(Play.self) private var play
  @Environment(\.accessibilityReduceMotion) private var reduced
  let stage: Int
  @State private var board: RailBoard
  @State private var driving = false
  @State private var won = false
  @State private var progress = 0.0
  @State private var suggestion: Int?
  @State private var awarded = false
  @State private var boarded = Set<Int>()
  @State private var alert = Set<Int>()
  @State private var lastHit: Int?
  @GestureState private var drawing = false

  init(stage: Int, advanced: Bool) {
    self.stage = stage
    _board = State(initialValue: RailBoard(level: stage, advanced: advanced))
  }

  @AppStorage("harbour.schoolBus") private var preferredBus = true
  private var bus: Bool { play.job != nil || preferredBus }
  private var delivery: Bool { play.job == .deliver }
  private var cargo: [Int: Produce] {
    guard delivery else { return [:] }
    let source = won ? play.journal.pantry : play.journal.load
    let foods = source.compactMap(Produce.init(rawValue:))
    return Dictionary(uniqueKeysWithValues: zip(board.passengers, foods))
  }
  @State private var overhead = false
  @State private var magnified = true
  @State private var heldPan: CGPoint?
  @State private var settingOff = false
  private var layout: TownProjection {
    .init(columns: board.columns, rows: board.rows, overhead: overhead)
  }
  var body: some View {
    GeometryReader { proxy in
      let s = min(1.45, max(0.86, min(proxy.size.height / 316, proxy.size.width / 760)))
      let viewport = CGSize(width: proxy.size.width - 135 * s, height: proxy.size.height - 4)
      let u = min(viewport.width / layout.across, viewport.height / layout.span)
      let zoom: CGFloat = magnified ? 1.8 : 1
      let focus = settingOff ? board.route[0] : board.route.last!
      let center = layout.center(focus)
      let destination = heldPan ?? layout.pan(center, unit: u * zoom, viewport: viewport)
      let guide = driving || won || play.advanced ? nil : board.hint
      HStack(spacing: 16 * s) {
        TrackingViewport(offset: destination) { offset in
          ZStack {
            RailTown(
              board: board, bus: bus, truck: delivery ? play.ride : nil, cargo: cargo,
              bridgeLights: play.job == .school ? play.journal.lights : nil,
              layout: layout, guide: guide, suggestion: suggestion,
              alert: alert,
              boarded: boarded, driving: driving, won: won, reduced: reduced, progress: progress,
              zoom: zoom, cameraOffset: offset, unit: u
            )
            .id(bus)
            .frame(width: viewport.width, height: viewport.height)
            .opacity(won && !delivery ? 0 : 1)
            .allowsHitTesting(false).accessibilityHidden(true)
            ZStack {
              ForEach(board.tiles.indices, id: \.self) { i in
                let xy = layout.center(i)
                Color.clear.frame(width: max(38, u * zoom * 0.78), height: max(36, u * zoom * 0.55))
                  .contentShape(Rectangle())
                  .accessibilityElement(children: .ignore)
                  .accessibilityLabel(cellLabel(i) + (guide == i ? "，推荐路线" : ""))
                  .accessibilityIdentifier("rail.cell.\(i)")
                  .accessibilityAddTraits(.isButton)
                  .accessibilityAction { draw(i, tapping: true) }
                  .position(
                    x: u * xy.x * zoom - offset.x + viewport.width / 2,
                    y: u * xy.y * zoom - offset.y + viewport.height / 2)
              }
            }.frame(width: viewport.width, height: viewport.height)
              .allowsHitTesting(!won && !driving)
              .accessibilityHidden(won || driving)
              .contentShape(Rectangle()).gesture(drawTrack(u * zoom, viewport, offset))
              .onChange(of: drawing) { _, active in
                if !active {
                  lastHit = nil
                  heldPan = nil
                }
              }

            if won && delivery {
              Label("两箱菜送到餐厅啦！", systemImage: "checkmark.circle.fill")
                .font(.system(size: 19 * s, weight: .heavy)).foregroundStyle(.white)
                .padding(.horizontal, 18 * s).padding(.vertical, 10 * s)
                .background(Color.meadow, in: Capsule())
                .frame(maxHeight: .infinity, alignment: .top).padding(.top, 12 * s)
                .transition(.opacity)
            } else if won {
              ArrivalStage(
                bus: bus, children: board.arrivalOrder.map(board.childModel), reduced: reduced
              )
              .frame(width: viewport.width, height: min(viewport.height, viewport.width / 1.72))
              .accessibilityLabel("到站欢呼，\(boarded.count)位小朋友")
              .transition(.opacity)
            }
          }.frame(width: viewport.width, height: viewport.height).clipped()
        }
        .animation(
          reduced || driving || heldPan != nil
            ? nil : .easeInOut(duration: settingOff ? 0.30 : 0.16), value: destination
        )
        .allowsHitTesting(!settingOff)
        VStack(spacing: 8 * s) {
          HStack(spacing: 6 * s) {
            if !won && play.job == nil {
              Button {
                preferredBus.toggle()
                IslandAudio.shared.play("wood")
                play.tell(bus ? "校车来啦，沿加号铺路" : "换成小火车，沿加号铺轨")
              } label: {
                Image(systemName: bus ? "tram.fill" : "bus.fill").frame(
                  width: 46 * s, height: 45 * s
                ).toy()
              }.accessibilityLabel(bus ? "换成火车" : "换成校车").disabled(driving)
            }
            if delivery {
              cargoMeter(s)
            } else {
              Label(
                "\(driving || won ? boarded.count:board.passengers.count-board.missing.count) / \(board.passengers.count)",
                systemImage: "person.2.fill"
              ).labelStyle(.titleOnly).font(.system(size: 17 * s, weight: .heavy)).frame(
                width: (won || play.job == .school ? 110 : 62) * s, height: 40 * s
              )
              .foregroundStyle(.white).background(Color.meadow, in: Capsule())
            }
          }
          if !won {
            HStack(spacing: 9 * s) {
              Button {
                magnified.toggle()
              } label: {
                Text(magnified ? "全图" : "放大").font(.system(size: 16 * s, weight: .heavy))
                  .frame(width: 50 * s, height: 48 * s).toy(magnified)
              }.accessibilityLabel(magnified ? "全图" : "放大地图")
              Button {
                overhead.toggle()
              } label: {
                Image(systemName: overhead ? "cube.fill" : "square.grid.3x3.fill").frame(
                  width: 50 * s, height: 48 * s
                ).toy(overhead)
              }.accessibilityLabel(overhead ? "切换立体" : "切换俯视")
            }
          }
          if !won || play.job == nil { buttons(s) }
        }.font(.system(size: 18 * s, weight: .heavy, design: .rounded)).frame(width: 115 * s)
          .disabled(settingOff)
      }.position(x: proxy.size.width / 2, y: proxy.size.height / 2)
    }
    .task(id: settingOff) {
      guard settingOff else { return }
      if !reduced && magnified {
        do { try await Task.sleep(for: .milliseconds(310)) } catch { return }
      }
      if !Task.isCancelled {
        driving = true
        settingOff = false
      }
    }
    .task(id: driving) { if driving { await ride() } }
  }
  private func cargoMeter(_ s: CGFloat) -> some View {
    let picked = driving || won ? boarded : Set(board.arrivalOrder)
    let status = won ? "已送达" : driving ? "已装车" : "已连通"
    return HStack(spacing: 7 * s) {
      ForEach(board.passengers, id: \.self) { i in
        if let food = cargo[i] {
          MarketFood(food: food, size: 32 * s)
            .padding(4 * s).background(.white, in: Circle())
            .opacity(picked.contains(i) ? 1 : 0.55)
            .overlay(alignment: .topTrailing) {
              if picked.contains(i) {
                Image(systemName: "checkmark.circle.fill")
                  .font(.system(size: 17 * s)).foregroundStyle(.white, Color.meadow)
              }
            }
        }
      }
    }.accessibilityElement(children: .ignore)
      .accessibilityLabel("\(status)\(picked.count)箱菜，共\(board.passengers.count)箱")
  }

  private func cellLabel(_ i: Int) -> String {
    if delivery {
      let name =
        cargo[i].map { $0.name + "箱" }
        ?? (i == board.station
          ? "餐厅" : board.tiles[i] == "S" ? "送菜车" : board.tiles[i] == "#" ? "树" : "")
      let state =
        i == board.station && !board.missing.isEmpty
        ? "先连通菜箱" : board.canExtend(to: i) ? "可铺路" : board.route.contains(i) ? "已有道路" : ""
      return "第\(i/board.columns+1)行，第\(i%board.columns+1)列，" + name + state
    }
    let names: [Character: String] = [
      "B": "黄帽小朋友", "C": "红衣小朋友", "D": "蓝帽小朋友", "E": "车站", "S": bus ? "校车" : "火车", "#": "树",
    ]
    let state =
      i == board.station && !board.missing.isEmpty
      ? "先接朋友" : board.canExtend(to: i) ? "可铺轨" : board.route.contains(i) ? "已有轨道" : ""
    return "第\(i/board.columns+1)行，第\(i%board.columns+1)列，" + (names[board.tiles[i]] ?? "") + state
  }

  private func target(_ p: CGPoint) -> Int? {
    let grid = layout.cell(at: p)
    if let grid, board.canExtend(to: grid) || board.route.dropLast().last == grid { return grid }
    for i in board.passengers + [board.station] where board.canExtend(to: i) {
      let head = layout.center(i, h: 0.41)
      if hypot(p.x - head.x, p.y - head.y) < 0.32 { return i }
    }
    return grid
  }
  private func drawTrack(_ unit: CGFloat, _ viewport: CGSize, _ pan: CGPoint)
    -> some Gesture
  {
    DragGesture(minimumDistance: 0)
      .updating($drawing) { _, active, _ in active = true }
      .onChanged { value in
        guard !driving, !won else { return }
        if heldPan == nil { heldPan = pan }
        let p = value.location
        let tap = CGPoint(
          x: (p.x - viewport.width / 2 + pan.x) / unit,
          y: (p.y - viewport.height / 2 + pan.y) / unit)
        guard let i = target(tap) else { return }
        guard lastHit != i else { return }
        // Ignore boundary jitter. A turn or backtrack requires entering the next tile.
        if lastHit != nil {
          let center = layout.center(i)
          if abs(tap.x - center.x) > 0.52 || abs(tap.y - center.y) > (layout.overhead ? 0.55 : 0.43)
          {
            return
          }
        }
        let previous = lastHit
        lastHit = i
        // A fast stroke can skip touch samples, including entire cells.
        if let previous, board.route.last == previous,
          previous / board.columns == i / board.columns
            || previous % board.columns == i % board.columns
        {
          let strideSize =
            (previous / board.columns == i / board.columns ? 1 : board.columns)
            * (i - previous).signum()
          for cell in stride(from: previous + strideSize, through: i, by: strideSize) {
            draw(cell, tapping: false)
            if board.route.last != cell { break }
          }
        } else {
          draw(i, tapping: previous == nil)
        }
      }
  }

  private func draw(_ i: Int, tapping: Bool) {
    guard !driving, !won else { return }
    alert = []
    suggestion = nil
    if board.route.last == i { return }
    if board.route.dropLast().last == i {
      board.undo()
      IslandAudio.shared.play("wood")
    } else if i == board.station && !board.missing.isEmpty {
      magnified = false
      alert = Set(board.missing)
      play.tell(delivery ? "先把路铺到两箱菜旁边" : "先铺到小伙伴那里")
    } else if board.extend(to: i) {
      if board.success {
        play.tell("接通了，按三角形发车", sound: "chime")
      } else if board.hint == nil {
        alert = [i]
        play.tell("这边走不通，退一格试试", sound: "wood")
      } else {
        IslandAudio.shared.play(board.passengers.contains(i) ? "chime" : "click")
      }
    } else if tapping {
      alert = [i]
      play.tell(board.arrived ? "撤回一格再改道" : "沿着加号接路")
    }
  }

  private func reset() {
    guard !driving else { return }
    board.reset()
    won = false
    progress = 0
    lastHit = nil
    boarded = []
    suggestion = nil
    alert = []
  }

  private func showHint() {
    alert = []
    if board.success {
      play.tell("路线接好了，发车吧")
    } else if let cell = board.hint {
      suggestion = cell
      play.tell("试试第\(cell/board.columns+1)行，第\(cell%board.columns+1)列")
    } else {
      alert = [board.route.last!]
      play.tell("按弯箭头，退一格")
    }
  }

  private func buttons(_ s: CGFloat) -> some View {
    VStack(spacing: 10 * s) {
      if !won {
        HStack(spacing: 9 * s) {
          Button {
            board.undo()
            suggestion = nil
            alert = []
            IslandAudio.shared.play("wood")
          } label: {
            Image(systemName: "arrow.uturn.backward").frame(width: 50 * s, height: 50 * s).toy()
          }.accessibilityLabel(delivery ? "撤回一段路" : "撤回一段轨道")
            .disabled(board.route.count == 1).opacity(board.route.count == 1 ? 0.55 : 1)
          Button {
            showHint()
          } label: {
            Image(systemName: "lightbulb.fill").frame(width: 50 * s, height: 50 * s).toy()
          }.accessibilityLabel(delivery ? "提示下一段路" : "提示下一段轨道")
        }
      }
      Button {
        reset()
        IslandAudio.shared.play("wood")
      } label: {
        Label(won ? "再玩" : "重铺", systemImage: "arrow.counterclockwise")
          .frame(width: 112 * s, height: 47 * s).toy()
      }.accessibilityLabel(won ? "再玩一次" : delivery ? "重新铺路" : "重新铺轨")
      Button {
        guard !driving else { return }
        if won {
          play.advance()
        } else if board.route.count == 1 {
          showHint()
        } else {
          alert = []
          suggestion = nil
          settingOff = true
        }
      } label: {
        HStack(spacing: 5 * s) {
          Image(systemName: won ? "arrow.right.circle.fill" : "play.fill")
          Text(won ? play.nextTitle("下一关") : driving ? "行驶中" : "发车")
        }.frame(width: 113 * s, height: 56 * s).toy(true)
      }.accessibilityLabel(won ? play.nextTitle("下一关") : driving ? "行驶中" : "发车")
    }.disabled(driving)
  }

  private func travel(to target: Double, returning: Bool = false) async throws {
    let distance = abs(target - progress)
    let rate = delivery && play.ride?.boosted == true ? 0.25 : 0.31
    let duration = reduced ? 0.17 : max(0.23, distance * (returning ? 0.14 : rate))
    if !returning { IslandAudio.shared.play(bus ? "gear" : "rail") }
    withAnimation(reduced ? nil : .timingCurve(0.31, 0.06, 0.65, 0.98, duration: duration)) {
      progress = target
    }
    try await Task.sleep(for: .seconds(duration))
  }

  private func ride() async {
    do {
      let stops = board.stops(bus: bus)
      for stop in stops {
        try await travel(to: stop.position)
        if let rider = stop.passenger {
          IslandAudio.shared.play("chime")
          withAnimation(reduced ? nil : .easeOut(duration: 0.25)) { _ = boarded.insert(rider) }
          try await Task.sleep(for: .milliseconds(reduced ? 200 : 730))
        }
      }
      guard !Task.isCancelled, stage == play.stage else { return }
      if board.success && boarded.count == board.passengers.count {
        withAnimation(reduced ? nil : .easeOut(duration: 0.32)) { won = true }
        driving = false
        if !awarded {
          awarded = true
          play.complete()
        }
        if play.job == nil {
          play.tell("小朋友们都到站啦！", sound: "win")
        } else {
          IslandAudio.shared.play("win")
        }
      } else {
        alert = [board.route.last!]
        suggestion = board.hint
        play.tell(suggestion == nil ? "退一格，换条路吧" : "路线到头啦，接着铺吧")
        try await Task.sleep(for: .milliseconds(530))
        for stop in stops.dropLast().reversed() {
          try await travel(to: stop.position, returning: true)
          if let rider = stop.passenger { boarded.remove(rider) }
        }
        try await travel(to: 0, returning: true)
        driving = false
      }
    } catch { return }
  }
}

// The renderer, accessibility frames and gesture conversion receive the same
// interpolated camera position, including taps while the camera is following.
private struct TrackingViewport<Content: View>: View, Animatable {
  var offset: CGPoint
  let content: (CGPoint) -> Content
  var animatableData: AnimatablePair<CGFloat, CGFloat> {
    get { .init(offset.x, offset.y) }
    set { offset = CGPoint(x: newValue.first, y: newValue.second) }
  }
  var body: some View { content(offset) }
}
