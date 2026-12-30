import SwiftUI

struct DiveGame: View {
  @Environment(Play.self) private var play

  var body: some View {
    let stage = min(max(0, play.stage), Dive.count - 1)
    DiveSession(level: stage, rescue: play.job == .dive, submarine: play.ride).id(stage)
  }
}

private struct DiveSession: View {
  @Environment(Play.self) private var play
  @Environment(\.accessibilityReduceMotion) private var reduced
  @Environment(\.scenePhase) private var phase
  @State private var board: DiveBoard
  @State private var running = false
  @State private var suggestedDirection: Int?
  @State private var lastHint: Visit?
  @State private var hintedFish: Set<Int>?
  @State private var best = 0
  private var reefName: String {
    ["贝壳浅湾", "蓝洞水道", "海草森林", "紫珊瑚湾", "泡泡礁", "月光海沟", "珍珠群岛", "翡翠海峡", "星光深海", "极光港"][board.level / 10]
  }
  @State private var pausing = false
  @State private var departed: SailLeg?
  @State private var turn = ReefTurn()
  @State private var guide: Int?
  @State private var blocked: Int?
  @State private var pickup: Date?
  private let names = ["上", "右", "下", "左"]
  private let icons = ["arrow.up", "arrow.right", "arrow.down", "arrow.left"]

  let rescue: Bool
  let submarine: DispatchModel?
  let speed: Double

  init(level: Int, rescue: Bool, submarine: DispatchModel?) {
    self.rescue = rescue
    self.submarine = rescue ? submarine : nil
    speed = self.submarine?.boosted == true ? 1.35 : 1
    let saved = rescue ? DiveBoard(level: level) : DiveBoard.load(level: level)
    _board = State(initialValue: saved)
    if !rescue { _best = State(initialValue: UserDefaults.standard.integer(forKey: saved.bestKey)) }
  }

  private var map: Dive { board.chart }

  var body: some View {
    GeometryReader { area in
      let w = area.size.width
      let h = area.size.height
      let panel = min(296, max(158, w * 0.238))
      let gap = min(22, max(9, w * 0.016))
      let seaWidth = w - panel - gap
      let railHeight = min(78, max(46, h * 0.119))
      let chartHeight = h - railHeight - gap * 0.65
      let u = min((seaWidth - 8) / CGFloat(map.cols), (chartHeight - 8) / CGFloat(map.rows))
      HStack(spacing: gap) {
        VStack(spacing: gap * 0.65) {
          ReefBoardView(
            board: board, u: u, reduced: reduced, turn: turn, departed: departed,
            guide: guide, blocked: blocked ?? board.reef, pickup: pickup,
            submarine: submarine, speed: speed
          )
          .overlay { controls(u) }
          .frame(width: seaWidth, height: chartHeight)
          .background { ReefBackdrop(level: board.level) }
          .clipShape(RoundedRectangle(cornerRadius: min(36, h * 0.095)))
          .overlay {
            RoundedRectangle(cornerRadius: min(36, h * 0.095)).strokeBorder(
              .white.opacity(0.8), lineWidth: 3
            )
            .allowsHitTesting(false)
          }.shadow(color: Color.abyss.opacity(0.24), radius: 6, y: 4)
          rail(seaWidth, railHeight)
        }
        dock(panel, h)
      }.position(x: w / 2, y: h / 2)
    }
    .onAppear { align() }
    .onChange(of: phase) { _, new in if new != .active { stop() } }
    .onDisappear { stop() }
    .task(id: running) { if running { await sail() } }
  }

  private func label(_ cell: Int) -> String {
    var text = "第\(cell / map.cols + 1)行第\(cell % map.cols + 1)列"
    if map.rocks.contains(cell) { return text + "，礁石" }
    if let direction = board.currents[cell] { text += "，向\(names[direction])的洋流" }
    if cell == board.pearl && !board.hasPearl { text += "，珍珠" }
    if cell == board.visit.cell { text += "，潜艇" }
    if cell == map.port { text += "，红旗港口" }
    if map.targets.contains(cell) && !board.visit.rescued.contains(cell) { text += "，小鱼" }
    if cell == board.tip.cell { text += "，航线终点" }
    if cell == guide { text += "，推荐下一步" }
    return text
  }

  private func controls(_ u: CGFloat) -> some View {
    ZStack {
      ForEach(0..<(map.rows * map.cols), id: \.self) { cell in
        Color.clear.frame(width: u, height: u)
          .contentShape(Rectangle())
          .accessibilityElement(children: .ignore)
          .accessibilityLabel(label(cell))
          .accessibilityIdentifier("reef.cell.\(cell)")
          .accessibilityAddTraits(.isButton)
          .accessibilityAction { inspect(cell) }
          .position(
            x: (CGFloat(cell % map.cols) + 0.5) * u, y: (CGFloat(cell / map.cols) + 0.5) * u)
      }
    }
    .frame(width: CGFloat(map.cols) * u, height: CGFloat(map.rows) * u)
    .contentShape(Rectangle())
    .gesture(
      DragGesture(minimumDistance: 0).onEnded { g in
        guard !running && !board.won else { return }
        let dx = g.translation.width
        let dy = g.translation.height
        if max(abs(dx), abs(dy)) > min(28, u * 0.35) {
          steer(abs(dx) > abs(dy) ? (dx > 0 ? 1 : 3) : (dy > 0 ? 2 : 0))
        } else {
          let x = Int(floor(g.startLocation.x / u))
          let y = Int(floor(g.startLocation.y / u))
          if (0..<map.cols).contains(x) && (0..<map.rows).contains(y) { inspect(y * map.cols + x) }
        }
      }
    ).allowsHitTesting(!running && !board.won)
    .accessibilityHidden(running || board.won)
  }

  private func inspect(_ cell: Int) {
    guard !running && !board.won else { return }
    blocked = nil
    if board.ready {
      play.tell("航线连好了，点出发")
      return
    }
    if let direction = board.currents[cell] {
      play.tell("蓝色洋流会把潜艇往\(names[direction])推一格")
    } else if map.rocks.contains(cell) {
      blocked = cell
      play.tell("这里是礁石，换个方向吧", sound: "wood")
    } else if cell == map.port {
      play.tell(board.tip.rescued == map.targets ? "让黄线连到红旗，再点出发" : "先接齐小鱼，再回红旗港")
    } else if cell == board.pearl && !board.hasPearl {
      play.tell("珍珠是额外奖励，潜艇经过才能捡到")
    } else if map.targets.contains(cell) && !board.visit.rescued.contains(cell) {
      play.tell("点右边的方向键，让黄线经过小鱼")
    } else {
      play.tell("点方向键排路线，再点出发")
    }
  }

  private var status: String {
    if board.won { return "到港啦！" }
    if running { return board.isDrift(board.cursor) ? "顺着洋流" : "航行中" }
    if blocked != nil || board.conflict != nil { return "绕开礁石" }
    if board.ready { return "航线已连好" }
    if board.tip.rescued == map.targets { return "连到红旗" }
    if board.tip.cell == map.port { return "还有小鱼" }
    return board.canSail ? "接小鱼" : "先选方向"
  }

  private var title: String {
    if board.won { return play.nextTitle("下一关") }
    if running { return pausing ? "停靠中" : "暂停" }
    return board.cursor > 0 && board.canSail ? "继续航行" : "出发"
  }

  private func rail(_ width: CGFloat, _ h: CGFloat) -> some View {
    let size = min(60, max(44, h - 8))
    let chip = h * 0.69
    return HStack(spacing: 6) {
      if board.steps.isEmpty {
        HStack(spacing: 8) {
          Image(systemName: "arrowkeys").font(.system(size: chip * 0.72, weight: .bold))
          Text(board.currents.isEmpty ? "按方向键，排出航线" : "蓝色洋流会多推一格")
            .font(.system(size: chip * 0.53, weight: .bold, design: .rounded))
        }.foregroundStyle(.white).padding(.leading, 10).frame(
          maxWidth: .infinity, alignment: .leading)
      } else {
        ScrollViewReader { reader in
          ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 5) {
              ForEach(board.steps.indices, id: \.self) { i in
                let drift = board.isDrift(i)
                let wet = i < board.cursor
                let active = running && i == board.cursor
                Image(
                  systemName: drift
                    ? "chevron.\(["up","right","down","left"][board.steps[i]]).2"
                    : icons[board.steps[i]]
                )
                .font(.system(size: chip * 0.5, weight: .black))
                .foregroundStyle(wet ? .white : Color.abyss)
                .frame(width: chip, height: chip)
                .background(
                  wet ? Color.white.opacity(0.18) : drift ? Color.cyan : active ? .orange : .yellow,
                  in: RoundedRectangle(cornerRadius: chip * 0.29)
                )
                .overlay(
                  RoundedRectangle(cornerRadius: chip * 0.29).strokeBorder(
                    .white, lineWidth: active ? 3 : 0)
                )
                .accessibilityLabel((drift ? "洋流向" : "向") + names[board.steps[i]])
                .id(i)
              }
            }.padding(.horizontal, 7)
          }.frame(maxWidth: .infinity)
            .onAppear { reader.scrollTo(running ? board.cursor : board.steps.count - 1) }
            .onChange(of: board.steps.count) { _, n in
              if n > 0 { reader.scrollTo(n - 1, anchor: .trailing) }
            }
            .onChange(of: running) { _, v in
              if v { reader.scrollTo(board.cursor, anchor: .leading) }
            }
            .onChange(of: board.cursor) { _, n in if running { reader.scrollTo(n, anchor: .center) }
            }
        }
      }
      if !board.won {
        Button {
          if board.undo() { edited() }
        } label: {
          Image(systemName: "arrow.uturn.backward").frame(width: size, height: size).toy()
        }.accessibilityLabel("撤销上一步").disabled(running || !board.canUndo).opacity(
          board.canUndo ? 1 : 0.5)
        Button {
          if board.clear() { edited() }
        } label: {
          Image(systemName: "arrow.counterclockwise").frame(width: size, height: size).toy()
        }.accessibilityLabel("重新规划航线").disabled(running || board.steps.isEmpty).opacity(
          board.steps.isEmpty ? 0.5 : 1)
      }
    }.font(.system(size: size * 0.43, weight: .bold)).foregroundStyle(Color.abyss)
      .lineLimit(1).minimumScaleFactor(0.65).padding(.horizontal, 6)
      .frame(width: width, height: h).background(
        Color.abyss.opacity(0.89), in: RoundedRectangle(cornerRadius: h * 0.38))
  }

  private func dock(_ width: CGFloat, _ height: CGFloat) -> some View {
    let size = max(44, min((width - 24) / 3, (height - 90) / 3.45))
    let tall = height > 385
    let planning = board.canSail && !running
    let count = planning ? board.tip.rescued.count : board.visit.rescued.count
    let progress = planning ? "预计" : "已接"
    let button = max(44, min(70, height * 0.155))
    return VStack(spacing: tall ? 12 : 5) {
      VStack(spacing: tall ? 8 : 2) {
        if tall {
          Text(reefName).font(.system(size: width * 0.09, weight: .bold)).foregroundStyle(.cyan)
        }
        HStack(spacing: 6) {
          Text(progress).font(.system(size: size * 0.30, weight: .bold))
          Art("fish", size * 0.59)
          Text("\(count)/\(map.targets.count)").monospacedDigit()
          if board.hasPearl { Image(systemName: "sparkles").foregroundStyle(.yellow) }
        }.font(.system(size: size * 0.51, weight: .heavy, design: .rounded))
        Text(status).font(.system(size: size * 0.35, weight: .bold)).foregroundStyle(Color.biscuit)
      }.foregroundStyle(.white).frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .ignore).accessibilityLabel(
          "\(status)，\(progress)\(count)条小鱼，共\(map.targets.count)条")
      if board.won {
        VStack(spacing: 12) {
          Image(systemName: "checkmark.seal.fill").font(.system(size: size)).foregroundStyle(
            .yellow)
          Text(board.hasPearl && !rescue ? "珍珠已收藏" : "小鱼到家了")
          if !rescue {
            Text("最佳 \(best) 格").font(.headline)
            Button {
              board = DiveBoard(level: board.level)
              edited()
            } label: {
              Label("再玩", systemImage: "arrow.counterclockwise").frame(
                width: width - 26, height: button
              ).toy()
            }
            .accessibilityLabel("重新规划航线")
          }
        }.foregroundStyle(.white).frame(maxHeight: .infinity)
      } else {
        ZStack {
          Circle().fill(.black.opacity(0.13)).overlay(
            Circle().stroke(.cyan.opacity(0.36), lineWidth: 2))
          ForEach(0..<4, id: \.self) { d in
            Button {
              steer(d)
            } label: {
              Image(systemName: icons[d]).font(.system(size: size * 0.51, weight: .black))
                .frame(width: size, height: size).toy(suggestedDirection == d)
            }.accessibilityLabel("向" + names[d]).accessibilityValue(
              suggestedDirection == d ? "声呐提示" : ""
            )
            .offset(
              x: CGFloat([0, 1, 0, -1][d]) * (size + 4), y: CGFloat([-1, 0, 1, 0][d]) * (size + 4))
          }
          Button(action: hint) {
            Image(systemName: "lightbulb.fill").font(.system(size: size * 0.44, weight: .bold))
              .foregroundStyle(.yellow).frame(width: size, height: size).background(
                .black.opacity(0.23), in: Circle())
          }.accessibilityLabel("声呐提示")
        }.frame(width: size * 3 + 8, height: size * 3 + 8).disabled(running).opacity(
          running ? 0.57 : 1)
        if tall {
          Text(board.currents.isEmpty ? "一步一格" : "蓝箭头多推一格")
            .font(.system(size: width * 0.075, weight: .bold)).foregroundStyle(.cyan)
        }
      }
      Button(action: action) {
        Label(title, systemImage: board.won ? "forward.fill" : running ? "pause.fill" : "play.fill")
          .frame(width: width - 20, height: button).toy(true)
      }.accessibilityLabel(title).disabled(pausing || (!board.canSail && !board.won && !running))
        .opacity(board.canSail || board.won || running ? 1 : 0.55)
    }.padding(.vertical, tall ? 15 : 6).lineLimit(1).minimumScaleFactor(0.65)
      .font(.system(size: size * 0.4, weight: .heavy, design: .rounded)).foregroundStyle(Color.ink)
      .frame(width: width, height: height)
      .background(
        LinearGradient(
          colors: [Color.abyss.opacity(0.82), .abyss], startPoint: .top, endPoint: .bottom),
        in: RoundedRectangle(cornerRadius: min(33, width * 0.15))
      )
      .overlay(
        RoundedRectangle(cornerRadius: min(33, width * 0.15)).strokeBorder(
          .white.opacity(0.55), lineWidth: 2
        ).allowsHitTesting(false))
  }

  private func hint() {
    blocked = nil
    if board.ready {
      play.tell("航线画好啦，点出发")
      return
    }
    if hintedFish == board.tip.rescued, lastHint != board.tip {
      play.tell(board.tip.rescued == map.targets ? "看看红旗在哪边，自己试一试" : "看看黄线的尽头，哪边能接到小鱼？")
      return
    }
    guard let direction = board.nextCommand() else { return }
    hintedFish = board.tip.rescued
    lastHint = board.tip
    suggestedDirection = direction
    guide = map.adjacent(to: board.tip.cell, direction: direction)
    play.tell("试试往\(names[direction])走一格", sound: "chime")
  }

  private func steer(_ direction: Int) {
    guard !running && !board.won else { return }
    suggestedDirection = nil
    guide = nil
    blocked = nil
    if board.ready {
      play.tell("航线画好了，点出发")
      return
    }
    switch board.steer(direction) {
    case .unchanged: break
    case .edge: play.tell("到边啦，换个方向", sound: "wood")
    case .upstream: play.tell("水流会把你推回来，换个方向", sound: "water")
    case .full: play.tell("航线满了，撤销几步或重新规划", sound: "wood")
    case .blocked(let rock):
      blocked = rock
      play.tell("礁石挡住了，试试另一个方向", sound: "wood")
    case .added:
      edited()
      if board.ready {
        play.tell("航线连好了，点出发", sound: "chime")
      } else if board.isDrift(board.steps.count - 1) {
        play.tell("顺着洋流，多走了一格", sound: "water")
      } else if board.tip.cell == map.port && board.tip.rescued != map.targets {
        play.tell("还没接齐，先去找小鱼")
      }
    }
  }

  private func align() {
    let bearing = board.cursor > 0 ? board.steps[board.cursor - 1] : 1
    turn = ReefTurn(from: bearing, to: bearing)
  }

  private func edited() {
    suggestedDirection = nil
    blocked = nil
    guide = nil
    pickup = nil
    if board.steps.isEmpty {
      lastHint = nil
      hintedFish = nil
    }
    align()
    if !rescue { board.save() }
    play.message = ""
    IslandAudio.shared.play("click")
  }

  private func action() {
    suggestedDirection = nil
    if board.won {
      play.advance()
    } else if running {
      pausing = true
    } else if !board.canSail {
      hint()
    } else {
      blocked = nil
      guide = nil
      play.message = ""
      running = true
      IslandAudio.shared.play("water")
    }
  }

  private func stop() {
    departed = nil
    running = false
    pausing = false
    align()
  }

  @MainActor private func sail() async {
    do {
      var continuous = false
      var nextStart = Date()
      while running && board.canSail && (!pausing || board.isDrift(board.cursor)) {
        let next = board.steps[board.cursor]
        if turn.to != next {
          continuous = false
          turn = ReefTurn(from: turn.to, to: next)
          if !reduced { try await Task.sleep(for: .milliseconds(150)) }
        }
        if pausing && !board.isDrift(board.cursor) { break }
        let before = board.visit.rescued
        let entering = continuous
        let start = continuous ? max(nextStart, Date().addingTimeInterval(-0.03)) : Date()
        continuous = board.throughNextCell && !reduced
        departed = SailLeg(start: start, entering: entering, leaving: continuous)
        nextStart = start.addingTimeInterval((reduced ? 0.235 : SailLeg.seconds) / speed)
        try await Task.sleep(for: .seconds(max(0, nextStart.timeIntervalSinceNow)))
        guard running, !Task.isCancelled else { return }
        board.advance()
        departed = nil
        if !rescue { board.save() }
        if board.visit.cell == board.pearl {
          play.tell("捡到珍珠，带它一起回港", sound: "chime")
        }
        if board.visit.rescued != before {
          continuous = false
          pickup = Date()
          IslandAudio.shared.play("bubble")
          try await Task.sleep(for: .milliseconds(reduced ? 230 : 440))
        }
      }
      let paused = pausing
      stop()
      if board.won {
        if !rescue {
          board.finish()
          best = UserDefaults.standard.integer(forKey: board.bestKey)
        }
        play.complete()
        if rescue { IslandAudio.shared.play("win") }
        else { play.tell(board.hasPearl ? "小鱼和珍珠都到港啦！" : "小鱼都到港啦！", sound: "win") }
      } else if paused {
        IslandAudio.shared.play("tap")
      } else {
        play.tell(board.goals.contains(map.port) ? "接齐啦，用方向键回红旗港" : "再排几步，去接小鱼")
      }
    } catch {
      // The saved cursor always points to the last fully sailed cell.
    }
  }
}

private struct ReefTurn {
  var from = 1
  var to = 1
  let started = Date()
}

private struct ReefBoardView: View {
  let board: DiveBoard
  let u: CGFloat
  let reduced: Bool
  let turn: ReefTurn
  let departed: SailLeg?
  let guide, blocked: Int?
  let pickup: Date?
  let submarine: DispatchModel?
  let speed: Double
  @State private var epoch = Date()
  private var map: Dive { board.chart }

  private func point(_ cell: Int) -> CGPoint {
    CGPoint(x: (CGFloat(cell % map.cols) + 0.5) * u, y: (CGFloat(cell / map.cols) + 0.5) * u)
  }

  var body: some View {
    ZStack {
      ReefField(map: map, level: board.level, u: u)
      ForEach(board.currents.keys.sorted(), id: \.self) { cell in
        let heading = board.currents[cell] ?? 0
        Image(systemName: "chevron.right.2")
          .font(.system(size: u * 0.32, weight: .black)).foregroundStyle(.white)
          .frame(width: u * 0.71, height: u * 0.52)
          .background(
            LinearGradient(colors: [Color.blue, .cyan], startPoint: .leading, endPoint: .trailing),
            in: Capsule()
          )
          .overlay(Capsule().strokeBorder(.white, lineWidth: max(1, u * 0.025)))
          .rotationEffect(.degrees(Double(heading - 1) * 90)).position(point(cell))
      }
      course
      ForEach(map.targets.sorted(), id: \.self) { fish in
        if !board.visit.rescued.contains(fish) {
          ring(marked: board.tip.rescued.contains(fish)).position(point(fish))
        }
      }
      if board.tip.rescued == map.targets && !board.won {
        ring(marked: board.ready).position(point(map.port))
      }
      ReefFlag(u: u).position(point(map.port)).opacity(board.won ? 0.35 : 1)
      if board.pearl >= 0 && !board.hasPearl && !board.won {
        PearlToken(size: u * 0.63, still: reduced)
          .position(point(board.pearl))
      }
      TimelineView(.animation(minimumInterval: 1 / 60, paused: reduced)) { frame in
        let now = frame.date
        let t = reduced ? 0 : now.timeIntervalSince(epoch)
        let travel = reduced ? 0 : travelProgress(now)
        let angle = reduced ? 1 : max(0, min(1, now.timeIntervalSince(turn.started) / 0.15))
        let joining = pickup.map { min(1, max(0, now.timeIntervalSince($0) / 0.42)) } ?? 1
        ZStack {
          if !reduced { bubbles(t, travel: travel, now: now) }
          ReefSwimmers(
            board: board, time: t, travel: travel, from: turn.from, to: turn.to,
            turning: angle * angle * (3 - 2 * angle),
            joining: reduced ? 1 : joining * joining * (3 - 2 * joining), reduced: reduced,
            submarine: submarine)
        }
      }
      if let guide {
        Circle().stroke(.yellow, lineWidth: 4).frame(width: u * 0.86, height: u * 0.86)
          .shadow(color: .orange, radius: 5).position(point(guide))
        symbol("lightbulb.fill", color: .yellow, size: u * 0.46).position(point(guide))
      }
      if let blocked {
        symbol("xmark", color: .white, size: u * 0.36, background: .red)
          .position(point(blocked))
      }
      if board.won {
        symbol("checkmark", color: .white, size: u * 0.33, background: .meadow)
          .position(point(map.port)).offset(x: u * 0.24, y: -u * 0.27)
      }
    }
    .frame(width: u * CGFloat(map.cols), height: u * CGFloat(map.rows))
    .accessibilityHidden(true)
  }

  // Match the interpolation clock to the duration used by sail(), including straight runs.
  private func travelProgress(_ now: Date) -> Double {
    guard let departed else { return 0 }
    let elapsed = now.timeIntervalSince(departed.start)
    return departed.progress(now.addingTimeInterval(elapsed * (speed - 1)))
  }

  private func symbol(
    _ name: String, color: Color, size: CGFloat, background: Color = .abyss
  ) -> some View {
    Image(systemName: name)
      .font(.system(size: size * 0.58, weight: .black))
      .foregroundStyle(color)
      .frame(width: size, height: size)
      .background(background, in: Circle())
      .overlay(Circle().stroke(.white, lineWidth: 2))
  }

  private func ring(marked: Bool) -> some View {
    Circle()
      .fill(.white.opacity(0.19))
      .overlay {
        Circle().strokeBorder(marked ? Color.mint : Color.yellow, lineWidth: u * 0.05)
          .shadow(color: .abyss.opacity(0.6), radius: 2, y: 1)
      }
      .overlay(alignment: .topTrailing) {
        if marked {
          symbol("flag.fill", color: .white, size: u * 0.28, background: .meadow)
        }
      }
      .frame(width: u * 0.9, height: u * 0.9)
  }

  private var course: some View {
    Canvas { ctx, _ in
      for i in board.path.indices.dropFirst() {
        let a = point(board.path[i - 1].cell)
        let b = point(board.path[i].cell)
        let wet = i <= board.cursor
        var line = Path()
        line.move(to: a)
        line.addLine(to: b)
        let base = StrokeStyle(lineWidth: u * 0.135, lineCap: .round)
        ctx.stroke(line, with: .color(.abyss.opacity(wet ? 0.18 : 0.62)), style: base)
        let stroke = StrokeStyle(lineWidth: u * 0.078, lineCap: .round)
        ctx.stroke(
          line, with: .color(wet ? .white.opacity(0.5) : board.isDrift(i - 1) ? .cyan : .yellow),
          style: stroke)
        if wet { continue }
        let x = (a.x + b.x) / 2
        let y = (a.y + b.y) / 2
        let dx = (b.x - a.x) * 0.068
        let dy = (b.y - a.y) * 0.068
        var arrow = Path()
        arrow.addLines([
          CGPoint(x: x - dx - dy, y: y - dy + dx),
          CGPoint(x: x + dx, y: y + dy),
          CGPoint(x: x - dx + dy, y: y - dy - dx),
        ])
        ctx.stroke(
          arrow, with: .color(.abyss),
          style: StrokeStyle(lineWidth: u * 0.06, lineCap: .round, lineJoin: .round))
      }
      if board.canSail && !board.ready {
        let p = point(board.tip.cell)
        let dot = Path(
          ellipseIn: CGRect(x: p.x - u * 0.14, y: p.y - u * 0.14, width: u * 0.28, height: u * 0.28)
        )
        ctx.fill(dot, with: .color(.yellow))
        ctx.stroke(dot, with: .color(.white), lineWidth: u * 0.05)
      }
    }
  }

  private func bubbles(_ t: Double, travel: Double, now: Date) -> some View {
    Canvas { context, size in
      let a = point(board.visit.cell)
      let b = board.canSail ? point(board.path[board.cursor + 1].cell) : a
      let dx = CGFloat([0, 1, 0, -1][turn.to])
      let dy = CGFloat([-1, 0, 1, 0][turn.to])
      let x = a.x + (b.x - a.x) * travel
      let y = a.y + (b.y - a.y) * travel
      for i in 0..<20 {
        let trail = i < (departed == nil ? 4 : 10)
        let speed = trail ? 1.22 : 0.11
        let f = (Double(i) * 0.287 + t * speed).truncatingRemainder(dividingBy: 1)
        let drift = u * sin(t * 2 + Double(i) * 71) * 0.064
        let d = u * (0.42 + f * (departed == nil ? 0.09 : 0.52))
        let left = trail ? x - dx * d + drift : size.width * CGFloat(i * 67 % 101) / 101 + drift
        let top = trail ? y - dy * d + drift - u * f * 0.2 : size.height * (1 - f)
        let diameter = u * (0.028 + CGFloat(i % 5) * 0.011)
        let bubble = Path(ellipseIn: CGRect(x: left, y: top, width: diameter, height: diameter))
        context.stroke(bubble, with: .color(.white.opacity(trail ? 1 - f : 0.45)), lineWidth: 1)
      }
      guard let pickup else { return }
      let p = now.timeIntervalSince(pickup) / 0.65
      guard (0..<1).contains(p) else { return }
      for i in 0..<10 {
        let angle = Double(i) * .pi * 0.2
        let d = (p * 0.51 + 0.29) * u
        let center = CGPoint(x: a.x + cos(angle) * d, y: a.y + sin(angle) * d)
        let r = u * 0.052 * (1 - p)
        let dot = Path(
          ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: 2 * r, height: 2 * r))
        context.fill(dot, with: .color(i.isMultiple(of: 2) ? .white : .yellow))
      }
    }
  }
}

private struct PearlToken: View {
  let size: CGFloat
  let still: Bool
  @State private var pulse = false
  var body: some View {
    ZStack {
      Circle().fill(Color.yellow.opacity(0.29)).scaleEffect(pulse ? 1.19 : 0.91)
      ForEach(-2...2, id: \.self) { index in
        Capsule().fill(
          LinearGradient(
            colors: [.pink, Color.orange, .yellow], startPoint: .bottom, endPoint: .top)
        )
        .overlay(Capsule().strokeBorder(.white.opacity(0.49), lineWidth: 1))
        .frame(width: size * 0.27, height: size * 0.64)
        .rotationEffect(.degrees(Double(index) * 30), anchor: .bottom)
        .offset(y: size * 0.055)
      }
      Circle().fill(
        RadialGradient(
          colors: [.white, Color(red: 1, green: 0.93, blue: 0.94), .purple.opacity(0.7)],
          center: .topLeading, startRadius: 1, endRadius: size * 0.48)
      )
      .frame(width: size * 0.42, height: size * 0.42)
      .overlay(Circle().stroke(.white, lineWidth: 1.3))
      .offset(y: size * 0.094)
      Image(systemName: "sparkle").foregroundStyle(.white).font(.system(size: size * 0.31)).offset(
        x: size * 0.26, y: -size * 0.30)
    }.frame(width: size, height: size)
      .shadow(color: Color.abyss.opacity(0.26), radius: 3, y: 3)
      .onAppear {
        if !still { withAnimation(.easeInOut(duration: 1.3).repeatForever()) { pulse = true } }
      }
  }
}
