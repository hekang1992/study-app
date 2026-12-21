import SwiftUI

struct ForestGame: View {
  @Environment(Play.self) private var play
  @Environment(\.accessibilityReduceMotion) private var reduced
  @State private var board = ForestBoard()
  @State private var suggestedCrop: ForestCrop?
  @State private var side: ForestBoard.Side = .right
  @GestureState private var drag: (ForestCrop, CGPoint)?
  private let wood = Color(red: 0.68, green: 0.34, blue: 0.15)
  private let honey = Color(red: 1, green: 0.76, blue: 0.31)

  var body: some View {
    GeometryReader { proxy in
      let w = min(proxy.size.width, proxy.size.height * 2.65)
      let h = min(proxy.size.height, w * 0.61)
      let s = min(w / 570, h / 240)
      let trayOffset: CGFloat = board.choices.count == 5 && !board.lab ? 10 * s : 0
      ZStack {
        scale(w, h, s)
        pan(.left, w, h, s)
        pan(.right, w, h, s)
        HStack {
          Button {
            board.toggleLab()
            side = board.lab ? .left : .right
            play.tell(board.lab ? "点盘子，再选食材" : "让两边一样重")
          } label: {
            Label(board.lab ? "回到挑战" : "自由实验", systemImage: board.lab ? "flag.fill" : "flask.fill")
              .frame(width: 110 * s, height: max(44, 44 * s)).toy()
          }
          Spacer()
          if board.solved {
            Button {
              IslandAudio.shared.play("chime")
              play.advance()
            } label: {
              Label(play.nextTitle("下一题"), systemImage: "arrow.right.circle.fill")
                .frame(width: 118 * s, height: max(44, 44 * s)).toy(true)
            }
          } else {
            HStack(spacing: 7 * s) {
              Text(status)
              if let quota = board.quota {
                HStack(spacing: 2 * s) {
                  Art(quota.crop.rawValue, 29 * s)
                  Text("×\(quota.amount)")
                  if board.quotaMet {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.meadow)
                  }
                }.accessibilityElement(children: .ignore)
                  .accessibilityLabel("\(quota.crop.name)正好\(quota.amount)件")
              }
              if let kinds = board.requiredKinds, !board.solved {
                let types = Set(board.right).count
                ForEach(0..<max(kinds, types), id: \.self) { i in
                  Image(systemName: i < types ? "leaf.fill" : "leaf")
                    .font(.system(size: 13 * s))
                    .foregroundStyle(i >= kinds ? Color.red : Color.meadow)
                }
              }
              if let count = board.requiredCount, !board.solved {
                ForEach(0..<max(count, board.right.count), id: \.self) { i in
                  Circle().fill(
                    i >= count ? Color.red : i < board.right.count ? Color.meadow : Color.clear
                  )
                  .overlay(
                    Circle().strokeBorder(i >= count ? Color.red : Color.meadow, lineWidth: 1.2 * s)
                  )
                  .frame(width: 10 * s, height: 10 * s)
                }
              }
            }.font(.system(size: 15 * s, weight: .heavy, design: .rounded))
              .lineLimit(1).minimumScaleFactor(0.74)
              .foregroundStyle(Color.ink).padding(.horizontal, 12 * s).frame(height: 35 * s)
              .background(Color.biscuit.opacity(0.94), in: Capsule())
          }
          Spacer()
          Button {
            board.reset()
            IslandAudio.shared.play("wood")
          } label: {
            Label("重来", systemImage: "arrow.counterclockwise").frame(
              width: 90 * s, height: max(44, 44 * s)
            )
            .toy()
          }
        }.padding(.horizontal, 12 * s).position(x: w / 2, y: 23 * s)
        HStack(spacing: 10 * s) {
          ForEach(board.choices, id: \.self) { crop in
            choice(crop, w, h, s)
          }
        }.position(x: w / 2 + trayOffset, y: h - 34 * s)
        if !board.lab && !board.solved {
          Button {
            if let crop = board.hint {
              suggestedCrop = play.advanced ? nil : crop
              play.tell(play.advanced ? "试试重\(crop.weight)的食材" : "再放一个\(crop.name)")
            } else {
              play.tell("点一下盘里的食材，换一换")
            }
          } label: {
            Image(systemName: "lightbulb.fill").frame(
              width: max(44, 44 * s), height: max(44, 44 * s)
            ).toy(true)
          }.accessibilityLabel("提示").position(x: 29 * s, y: h - 34 * s)
        }
        if let (crop, location) = drag {
          Art(crop.rawValue, 62 * s).shadow(radius: 5, y: 6)
            .position(location).allowsHitTesting(false)
        }
      }.font(.system(size: 15 * s, weight: .bold, design: .rounded))
        .frame(width: w, height: h).coordinateSpace(name: "scale")
        .animation(reduced ? nil : .spring(duration: 0.44, bounce: 0.18), value: board.tilt)
        .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
    }.onChange(of: board.right) { _, _ in suggestedCrop = nil }
      .onChange(of: board.lab) { _, _ in suggestedCrop = nil }
      .onChange(of: play.stage, initial: true) { _, value in
        board = ForestBoard(level: value)
        side = .right
      }
  }

  private var status: String {
    let left = board.mass(.left)
    let right = board.mass(.right)
    let difference = abs(left - right)
    if board.lab {
      let compare = left == right ? "一样重" : (left > right ? "左重" : "右重") + String(difference)
      return (side == .left ? "放左盘" : "放右盘") + " · " + compare
    }
    if board.solved { return "一样重！" }
    let count = board.requiredCount.map { "\($0)件" } ?? ""
    let kinds = board.requiredKinds.map { "共\($0)种" } ?? ""
    if board.quota != nil { return "右盘" + count + kinds + " · 恰好" }
    if count.isEmpty && kinds.isEmpty {
      if !board.right.isEmpty {
        return right > left ? "右边多了 \(difference)" : "右边还差 \(difference)"
      }
      return board.limited ? "食材有限，配到一样重" : "让两边一样重"
    }
    return "一样重  ·  右盘" + count + kinds
  }

  private func scale(_ w: CGFloat, _ h: CGFloat, _ s: CGFloat) -> some View {
    let beam = ForestBeam(width: w, height: h, tilt: board.tilt)
    let cy = beam.hingeY
    let base = h - 70 * s
    return ZStack {
      Ellipse().fill(.black.opacity(0.15)).blur(radius: 4)
        .frame(width: 134 * s, height: 10 * s).position(x: w / 2, y: base)
      Capsule().fill(wood.gradient).frame(width: 35 * s, height: max(20 * s, base - cy + 15 * s))
        .position(x: w / 2, y: (base + cy) / 2)
      Capsule().fill(LinearGradient(colors: [honey, wood], startPoint: .top, endPoint: .bottom))
        .frame(width: 115 * s, height: 14 * s).position(x: w / 2, y: base - 5 * s)
      Capsule().fill(LinearGradient(colors: [honey, wood], startPoint: .top, endPoint: .bottom))
        .overlay(Capsule().strokeBorder(wood, lineWidth: 2 * s))
        .frame(width: beam.length, height: 16 * s)
        .rotationEffect(.radians(beam.angle)).position(x: w / 2, y: cy)
      Circle().fill(board.tilt == 0 ? Color.meadow.gradient : Color.biscuit.gradient)
        .overlay(Circle().strokeBorder(honey, lineWidth: 4 * s))
        .overlay {
          Image(systemName: board.tilt == 0 ? "equal" : board.tilt > 0 ? "lessthan" : "greaterthan")
            .foregroundStyle(board.tilt == 0 ? Color.white : .ink)
            .font(.system(size: 21 * s, weight: .black))
        }.frame(width: 44 * s).position(x: w / 2, y: cy)
      TimelineView(.animation(minimumInterval: 1 / 30, paused: reduced)) { moment in
        let phase =
          reduced
          ? 0
          : moment.date.timeIntervalSinceReferenceDate.truncatingRemainder(
            dividingBy: 2 * Double.pi) * 2
        LiveToy(
          "chick", size: 61 * s, motion: phase, turn: board.tilt * 0.38,
          tilt: reduced ? 0 : beam.angle, active: board.solved)
      }.frame(width: 61 * s, height: 61 * s)
        .position(x: w / 2, y: cy - 45 * s)
    }.allowsHitTesting(false).accessibilityHidden(true)
  }

  private func pan(_ which: ForestBoard.Side, _ w: CGFloat, _ h: CGFloat, _ s: CGFloat) -> some View
  {
    let left = which == .left
    let crops = left ? board.left : board.right
    let fixed = left && !board.lab
    let active = side == which
    let beam = ForestBeam(width: w, height: h, tilt: board.tilt)
    let point = beam.anchor(which)
    let width = w * 0.355
    let d = min(width / 4, 54 * s)
    let preview = drag.map { ($0.1.x < w / 2) == left && $0.1.y < h - 58 * s } ?? false
    let highlight = !fixed && (drag == nil ? active : preview)
    let rim = highlight ? Color.meadow : wood
    return ZStack {
      Button {
        if fixed {
          play.tell("左边是题目，试试右边")
        } else {
          side = which
          IslandAudio.shared.play("click")
        }
      } label: {
        ZStack {
          RoundedRectangle(cornerRadius: 18 * s)
            .fill(Color.white.opacity(highlight ? 0.32 : 0.001))
            .overlay {
              if highlight {
                RoundedRectangle(cornerRadius: 18 * s)
                  .strokeBorder(
                    Color.meadow.opacity(0.68),
                    style: StrokeStyle(lineWidth: 2 * s, dash: [6 * s, 5 * s]))
              }
              if crops.isEmpty {
                Image(systemName: "plus.circle.fill").symbolRenderingMode(.palette)
                  .foregroundStyle(Color.white, Color.meadow)
                  .font(.system(size: 30 * s, weight: .bold))
              }
            }.frame(width: width - 6 * s, height: d + 5 * s).offset(y: -d / 2 - 5 * s)
          Capsule().fill(
            LinearGradient(colors: [.biscuit, honey, wood], startPoint: .top, endPoint: .bottom)
          )
          .frame(width: width, height: 17 * s)
          .overlay(Capsule().strokeBorder(rim, lineWidth: 2 * s))
          .overlay {
            HStack {
              Circle().fill(.white.opacity(0.7)).frame(width: 5 * s)
              Spacer()
              Circle().fill(.white.opacity(0.7)).frame(width: 5 * s)
            }.padding(.horizontal, 9 * s)
          }
          massBadge(which, s, fixed).offset(y: 17 * s)
        }.frame(width: width, height: 2 * d + 18 * s)
          .contentShape(Rectangle().inset(by: 0))
      }.accessibilityLabel("\(left ? "左盘" : "右盘")，重量\(board.mass(which))")
      HStack(spacing: 0) {
        ForEach(crops.indices, id: \.self) { i in
          let crop = crops[i]
          Button {
            if fixed {
              play.tell("\(crop.name)重\(crop.weight)")
            } else {
              board.remove(at: i, from: which)
              side = which
              feedback()
            }
          } label: {
            Art(crop.rawValue, d)
              .shadow(color: .black.opacity(0.2), radius: 1.4 * s, y: 2 * s)
              .contentShape(Rectangle())
          }.accessibilityLabel((fixed ? "" : "拿走") + crop.name)
            .transition(reduced ? .identity : .offset(y: -13 * s).combined(with: .opacity))
        }
      }.offset(y: -d / 2 - 4 * s)
    }.position(point)
  }

  private func massBadge(_ which: ForestBoard.Side, _ s: CGFloat, _ fixed: Bool) -> some View {
    let mass = board.mass(which)
    let other = board.mass(which == .left ? .right : .left)
    return HStack(spacing: 5 * s) {
      if fixed { Image(systemName: "lock.fill").font(.system(size: 10 * s)) }
      Text("\(mass)").monospacedDigit().contentTransition(.numericText())
      if !play.advanced && max(mass, other) > 0 {
        HStack(spacing: 1.5 * s) {
          ForEach(0..<max(mass, other), id: \.self) { i in
            Circle().fill(i >= mass ? .clear : i < other ? .white : honey)
              .overlay(Circle().strokeBorder(.white.opacity(0.9), lineWidth: s))
              .frame(width: 5 * s, height: 5 * s)
              .padding(.leading, i > 0 && i % 3 == 0 ? 2 * s : 0)
          }
        }
      }
    }.foregroundStyle(Color.white).padding(.horizontal, 10 * s).frame(height: 23 * s)
      .background(which == side ? Color.meadow : Color.caramel, in: Capsule())
  }

  private func choice(_ crop: ForestCrop, _ w: CGFloat, _ h: CGFloat, _ s: CGFloat) -> some View {
    let remaining = board.remaining(crop)
    let suggested = suggestedCrop == crop
    return HStack(spacing: 0) {
      Art(crop.rawValue, 47 * s)
      VStack(spacing: 3 * s) {
        Text("\(crop.weight)")
        HStack(spacing: 2 * s) {
          ForEach(0..<crop.weight, id: \.self) { _ in
            Circle().fill(Color.meadow).frame(width: (crop.weight <= 3 ? 6 : 4) * s)
          }
        }
      }.frame(width: 28 * s)
    }.frame(width: 86 * s, height: 50 * s).toy()
      .overlay {
        if suggested {
          Capsule().strokeBorder(Color.meadow, lineWidth: 3 * s)
        }
      }
      .overlay(alignment: .topLeading) {
        if board.limited {
          Text("×\(remaining)").font(.system(size: 13 * s, weight: .bold, design: .rounded))
            .foregroundStyle(Color.white).padding(.horizontal, 5 * s).frame(height: 19 * s)
            .background(Color.meadow, in: Capsule()).offset(x: -3 * s, y: -5 * s)
        }
      }
      .opacity(remaining == 0 ? 0.44 : 1)
      .contentShape(Capsule())
      .gesture(
        DragGesture(minimumDistance: 0, coordinateSpace: .named("scale"))
          .updating($drag) { value, state, _ in
            if remaining > 0 && abs(value.translation.height) > 6 { state = (crop, value.location) }
          }.onEnded { value in
            let p = value.location
            if abs(value.translation.height) < 8 && abs(value.translation.width) < 8 {
              add(crop, side)
            } else if p.y < h - 58 * s && p.y > 30 * s && p.x > 0 && p.x < w {
              add(crop, p.x < w / 2 ? .left : .right)
            }
          }
      )
      .accessibilityElement(children: .ignore).accessibilityLabel("\(crop.name)，重\(crop.weight)")
      .accessibilityValue(board.limited ? "剩\(remaining)件" : "")
      .accessibilityAddTraits(.isButton).accessibilityAction { add(crop, side) }
  }

  private func add(_ crop: ForestCrop, _ which: ForestBoard.Side) {
    guard board.choices.contains(crop) else { return }
    guard board.remaining(crop) > 0 else {
      play.tell("这个用完啦，换一种吧")
      return
    }
    guard board.lab || which == .right else {
      play.tell("试试右边的盘子")
      return
    }
    side = which
    guard (which == .left ? board.left : board.right).count < 4 else {
      play.tell("盘子满啦，点一下拿走")
      return
    }
    board.add(crop, to: which)
    feedback()
  }
  private func feedback() {
    if board.award() {
      play.complete()
      play.tell("两边一样重！", sound: "win")
    } else if !board.lab && !board.solved && board.tilt == 0 {
      if let quota = board.quota, !board.quotaMet {
        play.tell("右盘要刚好有\(quota.amount)件\(quota.crop.name)")
      } else if let count = board.requiredCount, count != board.right.count {
        play.tell("一样重了，试着放\(count)件")
      } else if let kinds = board.requiredKinds {
        play.tell("一样重了，试试\(kinds)种食材")
      }
    } else if !play.advanced && !board.lab && !board.solved && board.hint == nil {
      play.tell("拿走一个，换一换")
    } else {
      IslandAudio.shared.play(board.tilt == 0 ? "chime" : "wood")
    }
  }
}
