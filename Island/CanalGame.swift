import SwiftUI

struct CanalGame: View {
  @Environment(Play.self) private var play
  var body: some View {
    CanalRound(stage: play.stage, advanced: play.advanced)
  }
}

private struct CanalRound: View {
  @Environment(Play.self) private var play
  @Environment(\.accessibilityReduceMotion) private var reduced
  let stage: Int
  @State private var board: CanalBoard
  @State private var history: [CanalBoard] = []
  @State private var suggestion: Int?
  @State private var wet = Set<Int>()
  @State private var starts = [Int: TimeInterval]()
  @State private var awarded = false
  private var seconds: Double { reduced ? 0.065 : 0.32 }
  @State private var won = false
  @State private var revision = 0

  init(stage: Int, advanced: Bool) {
    self.stage = stage
    _board = State(initialValue: CanalBoard(level: stage, advanced: advanced))
  }

  var body: some View {
    RailField(columns: board.columns, rows: board.rows) { u in
      let stream = board.stream
      let guide = won ? nil : (play.advanced ? suggestion : board.hint)
      ZStack {
        ForEach(0..<(board.columns * board.rows), id: \.self) { i in
          cell(i, u, guided: guide == i)
            .position(
              x: (CGFloat(i % board.columns) + 0.5) * u,
              y: (CGFloat(i / board.columns) + 0.5) * u)
        }
        CanalWater(
          board: board, stream: stream, starts: starts, seconds: seconds, reduced: reduced, u: u
        )
        .allowsHitTesting(false).accessibilityHidden(true)
        ForEach(board.cells, id: \.self) { i in
          ZStack {
            if i == board.source {
              Circle().fill(
                LinearGradient(colors: [.cyan, .blue], startPoint: .top, endPoint: .bottom)
              )
              .frame(width: u * 0.68).overlay(Circle().strokeBorder(.white, lineWidth: u * 0.045))
              Image(systemName: "drop.fill").font(.system(size: u * 0.37)).foregroundStyle(.white)
            } else if let index = board.crops.firstIndex(of: i) {
              crop(index, u, wet.contains(i))
            }
            if wet.contains(i) {
              ForEach(stream.leaks[i] ?? [], id: \.self) { d in
                Image(systemName: "exclamationmark.circle.fill")
                  .font(.system(size: u * 0.30, weight: .heavy)).foregroundStyle(.white, .orange)
                  .background(Circle().fill(Color.caramel).padding(-1))
                  .offset(x: [0, 0.46, 0, -0.46][d] * u, y: [-0.46, 0, 0.46, 0][d] * u)
              }
            }
          }
          .frame(width: u, height: u)
          .position(
            x: (CGFloat(i % board.columns) + 0.5) * u, y: (CGFloat(i / board.columns) + 0.5) * u
          )
          .allowsHitTesting(false).accessibilityHidden(true)
        }
      }
    } controls: { s in
      buttons(s)
    }
    .task(id: revision) { await flow() }
  }

  @ViewBuilder private func cell(_ i: Int, _ u: CGFloat, guided: Bool) -> some View {
    let active = wet.contains(i)
    ZStack {
      RailGrass(i: i, columns: board.columns, u: u)
      if board.cells.contains(i) {
        let angle = board.turns[i]
        let directions = board.openings(i)
        let base = directions.map { ($0 + 4 - angle % 4) % 4 }
        CanalTube(ports: base, u: u)
          .rotationEffect(.degrees(Double(angle) * 90))
          .animation(reduced ? nil : .easeInOut(duration: 0.17), value: angle)
        if guided {
          RoundedRectangle(cornerRadius: u * 0.13)
            .strokeBorder(.orange, lineWidth: u * 0.055)
            .frame(width: u * 0.96, height: u * 0.96)
          Image(systemName: "arrow.clockwise.circle.fill")
            .font(.system(size: u * 0.34, weight: .heavy)).foregroundStyle(
              Color.white, Color.meadow
            )
            .offset(x: u * 0.27, y: -u * 0.27)
        } else if board.canTurn(i) && !active {
          Image(systemName: "arrow.clockwise")
            .font(.system(size: u * 0.15, weight: .heavy))
            .foregroundStyle(Color.caramel.opacity(0.68))
            .offset(x: u * 0.31, y: -u * 0.31)
        }
      } else if i.isMultiple(of: 2) {
        Art("tree", u * 0.83)
      } else {
        Image(systemName: "camera.macro").font(.system(size: u * 0.31))
          .foregroundStyle(.orange, .white)
          .accessibilityHidden(true)
      }
    }
    .frame(width: u, height: u)
    .contentShape(Rectangle())
    .onTapGesture { touch(i) }
    .accessibilityElement(children: .ignore)
    .accessibilityHidden(!board.cells.contains(i))
    .accessibilityLabel(label(i) + (guided ? "，推荐转动" : ""))
    .accessibilityAddTraits(.isButton)
    .accessibilityAction { touch(i) }
  }

  private func label(_ i: Int) -> String {
    let ports = board.openings(i).map { ["上", "右", "下", "左"][$0] }.joined()
    let state = wet.contains(i) ? (board.stream.leaks[i] == nil ? "已通水" : "水停在这里") : "未通水"
    let name = i == board.source ? "放水" : board.canTurn(i) ? "旋转水渠" : "菜地"
    return "第\(i/board.columns+1)行，第\(i%board.columns+1)列，\(name)，开口\(ports)，\(state)"
  }

  private func crop(_ index: Int, _ u: CGFloat, _ active: Bool) -> some View {
    let kinds = ["carrot", "tomato", "corn"]
    return ZStack {
      Ellipse().fill(Color.caramel).frame(width: u * 0.83, height: u * 0.51).offset(y: u * 0.15)
      GrowingCrop(
        kind: kinds[index % kinds.count], size: u * 0.98, watered: active,
        growth: active ? 1 : 0
      )
      .offset(y: -u * 0.055)
      .animation(reduced ? nil : .easeInOut(duration: active ? 0.67 : 0.24), value: active)
      Image(systemName: active ? "checkmark.circle.fill" : "drop.fill")
        .foregroundStyle(active ? Color.meadow : Color.blue)
        .font(.system(size: 0.25 * u, weight: .heavy))
        .frame(width: u * 0.33, height: u * 0.33)
        .background(Circle().fill(.white))
        .offset(x: u * 0.28, y: -u * 0.29)
    }
  }

  private func buttons(_ s: CGFloat) -> some View {
    VStack(spacing: 10 * s) {
      HStack(spacing: 3 * s) {
        ForEach(board.crops, id: \.self) { i in
          Image(systemName: wet.contains(i) ? "checkmark.circle.fill" : "drop")
            .foregroundStyle(wet.contains(i) ? Color.meadow : Color.blue)
        }
      }
      .font(.system(size: min(19, 72 / CGFloat(board.crops.count)) * s, weight: .heavy))
      .frame(width: 104 * s, height: 34 * s).toy()
      .accessibilityElement(children: .ignore)
      .accessibilityLabel("已浇水\(board.crops.filter(wet.contains).count)棵，共\(board.crops.count)棵")
      if !won {
        HStack(spacing: 9 * s) {
          Button {
            if let old = history.popLast() {
              if let i = board.cells.first(where: { old.turns[$0] != board.turns[$0] }) {
                wet = board.retained(wet, turning: i)
              }
              board = old
              changed()
            }
          } label: {
            Image(systemName: "arrow.uturn.backward").frame(width: 49 * s, height: 49 * s).toy()
          }.accessibilityLabel("撤回上次转动")
            .disabled(history.isEmpty).opacity(history.isEmpty ? 0.55 : 1)
          Button {
            reset()
            IslandAudio.shared.play("wood")
          } label: {
            Image(systemName: "arrow.counterclockwise").frame(width: 49 * s, height: 49 * s).toy()
          }.accessibilityLabel("重新摆放水渠")
        }
        Button {
          suggestion = board.hint
          if let i = suggestion {
            play.tell("试试第\(i/board.columns+1)行，第\(i%board.columns+1)列")
          } else {
            play.tell("接好啦，看水流过来")
          }
        } label: {
          Label("提示", systemImage: "lightbulb.fill").frame(width: 112 * s, height: 48 * s).toy()
        }.accessibilityLabel("提示下一段水渠")
      } else {
        HStack(spacing: 9 * s) {
          Button {
            reset()
          } label: {
            Image(systemName: "arrow.counterclockwise").frame(width: 49 * s, height: 49 * s).toy()
          }.accessibilityLabel("再玩一次")
          Button {
            release()
          } label: {
            Image(systemName: "drop.fill").frame(width: 49 * s, height: 49 * s).toy()
          }.accessibilityLabel("放水再看一次")
        }
      }
      Button {
        if won { play.advance() } else { release() }
      } label: {
        HStack(spacing: 5 * s) {
          Image(systemName: won ? "arrow.right.circle.fill" : "drop.fill")
          Text(won ? play.nextTitle("下一关") : "放水")
        }.frame(width: 113 * s, height: 57 * s).toy(true)
      }
    }
  }

  private func touch(_ i: Int) {
    guard !won else { return }
    if i == board.source {
      release()
    } else if board.canTurn(i) {
      history.append(board)
      wet = board.retained(wet, turning: i)
      board.turn(i)
      changed()
    } else if board.crops.contains(i) {
      play.tell(wet.contains(i) ? "这棵菜喝饱啦" : "把水引到这里吧")
    }
  }

  private func changed() {
    IslandAudio.shared.play("click")
    wet.formIntersection(board.distances.keys)
    starts = starts.filter { wet.contains($0.key) }
    if suggestion != nil { suggestion = board.hint }
    revision += 1
  }

  private func reset() {
    suggestion = nil
    board.reset()
    history.removeAll()
    wet = []
    starts = [:]
    won = false
    revision += 1
  }

  private func release() {
    wet = []
    starts = [:]
    revision += 1
    IslandAudio.shared.play("water")
  }

  private func flow() async {
    let stream = board.stream
    let generation = revision
    let delay = seconds
    let next = stream.depth.keys.filter { !wet.contains($0) }
    let depths = Set(next.compactMap { stream.depth[$0] }).sorted()
    let origin = Date.timeIntervalSinceReferenceDate + (reduced ? 0 : 0.17)
    var updated = starts
    for (step, n) in depths.enumerated() {
      for cell in next where stream.depth[cell] == n {
        updated[cell] = origin + Double(step) * delay
      }
    }
    guard generation == revision, !Task.isCancelled else { return }
    starts = updated
    do {
      for (step, n) in depths.enumerated() {
        let time = origin + Double(step + 1) * delay
        try await Task.sleep(for: .seconds(max(0, time - Date.timeIntervalSinceReferenceDate)))
        guard generation == revision else { return }
        let front = next.filter { stream.depth[$0] == n }
        wet.formUnion(front)
        if front.contains(where: board.crops.contains) {
          IslandAudio.shared.play("chime")
        } else if n > 0 && n.isMultiple(of: 5) {
          IslandAudio.shared.play("water")
        }
      }
      guard !won, generation == revision, board.crops.allSatisfy(wet.contains) else { return }
      try await Task.sleep(for: .milliseconds(reduced ? 140 : 710))
      guard !Task.isCancelled, !won, stage == play.stage, generation == revision else { return }
      won = true
      if !awarded {
        awarded = true
        play.complete()
      }
      play.tell("每棵菜都喝饱啦！", sound: "win")
    } catch { return }
  }
}

// Interpolate the model's growth parameter while keeping the planting bed fixed.
private struct GrowingCrop: View, Animatable {
  let kind: String
  let size: CGFloat
  let watered: Bool
  var growth: Double
  var animatableData: Double {
    get { growth }
    set { growth = newValue }
  }
  var body: some View {
    LiveToy(kind, size: size, motion: min(1, max(0, growth)), active: watered)
  }
}

private struct CanalTube: View {
  let ports: [Int]
  let u: CGFloat

  private func channel(_ d: Int) -> Path {
    let centre = CGPoint(x: u / 2, y: u / 2)
    let end = CGPoint(x: [0.5, 1, 0.5, 0][d] * u, y: [0, 0.5, 1, 0.5][d] * u)
    return Path { p in
      p.move(to: centre)
      p.addLine(to: end)
    }
  }

  private func layer(_ color: Color, _ width: CGFloat) -> some View {
    ZStack {
      Circle().fill(color).frame(width: width)
      ForEach(ports, id: \.self) { d in
        channel(d).stroke(color, lineWidth: width)
      }
    }
  }

  var body: some View {
    ZStack {
      layer(Color(red: 0.53, green: 0.32, blue: 0.15), 0.48 * u)
      layer(Color(red: 1, green: 0.8, blue: 0.43), 0.42 * u)
      layer(Color(red: 0.7, green: 0.44, blue: 0.23), 0.31 * u)
      layer(Color(red: 0.87, green: 0.62, blue: 0.35), 0.24 * u)
    }
    .frame(width: u, height: u)
  }
}

// Each branch shares its parent's departure time. The moving white chevrons
// follow the inlet first, then travel away from the centre down every outlet.
private struct CanalWater: View {
  let board: CanalBoard
  let stream: CanalBoard.Stream
  let starts: [Int: TimeInterval]
  let seconds: TimeInterval
  let reduced: Bool
  let u: CGFloat

  var body: some View {
    TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduced)) { tick in
      Canvas { ctx, _ in
        let now = tick.date.timeIntervalSinceReferenceDate
        for (cell, start) in starts {
          let progress = reduced ? 1.0 : min(1, (now - start) / seconds)
          guard progress > 0 else { continue }
          let centre = CGPoint(
            x: (CGFloat(cell % board.columns) + 0.5) * u,
            y: (CGFloat(cell / board.columns) + 0.5) * u)
          for direction in board.openings(cell) {
            let incoming = stream.inlets[cell] == direction
            let fraction = min(1, progress * 2 - (incoming ? 0 : 1))
            guard fraction > 0 else { continue }
            let dx: CGFloat = [0, 1, 0, -1][direction]
            let dy: CGFloat = [-1, 0, 1, 0][direction]
            let v = incoming ? -1.0 : 1.0
            let a =
              incoming ? CGPoint(x: centre.x + 0.5 * u * dx, y: centre.y + 0.5 * u * dy) : centre
            func point(_ t: CGFloat) -> CGPoint {
              CGPoint(x: a.x + v * dx * t * 0.5 * u, y: a.y + v * dy * t * 0.5 * u)
            }
            var path = Path()
            path.move(to: a)
            path.addLine(to: point(fraction))
            ctx.stroke(
              path, with: .color(Color(red: 0.01, green: 0.48, blue: 0.85)),
              style: StrokeStyle(lineWidth: 0.289 * u, lineCap: .round))
            ctx.stroke(
              path, with: .color(Color(red: 0.12, green: 0.77, blue: 0.97)),
              style: StrokeStyle(lineWidth: 0.23 * u, lineCap: .round))
            let t = reduced ? 0.56 : (now * 2.5).truncatingRemainder(dividingBy: 1)
            guard t < fraction else { continue }
            let b = point(0.15 + t * 0.60)
            var chevron = Path()
            chevron.move(to: CGPoint(x: b.x + dy * 0.062 * u, y: b.y - dx * 0.062 * u))
            chevron.addLine(to: CGPoint(x: b.x + v * dx * 0.069 * u, y: b.y + v * dy * 0.069 * u))
            chevron.addLine(to: CGPoint(x: b.x - dy * 0.062 * u, y: b.y + dx * 0.062 * u))
            ctx.stroke(
              chevron, with: .color(.white),
              style: StrokeStyle(lineWidth: 0.035 * u, lineCap: .round, lineJoin: .round))
          }
        }
      }
    }
  }
}
