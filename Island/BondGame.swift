import SwiftUI

extension Color {
  fileprivate static let lagoon = Color(red: 0.025, green: 0.48, blue: 0.49)
  fileprivate static let berry = Color(red: 0.81, green: 0.28, blue: 0.18)
  fileprivate static let plum = Color(red: 0.38, green: 0.31, blue: 0.7)
}

struct BondGame: View {
  @Environment(Play.self) private var play
  @Environment(\.accessibilityReduceMotion) private var reduced
  @State private var quiz: BondQuiz
  @State private var example: NumberBond
  @State private var house = false
  @State private var picking = false
  @State private var countAlong = false
  @State private var retry: Int?
  @State private var practice: BondQuiz?

  init(stage: Int) {
    let task = NumberBond.stages[stage]
    _quiz = State(initialValue: BondQuiz(task))
    _example = State(initialValue: task)
  }
  private var active: BondQuiz { practice ?? quiz }
  private var item: NumberBond { house ? example : active.bond }
  private var snack: Int { (5 - item.whole % 4) % 4 }
  private var color: Color { active.focus.tint }

  var body: some View {
    GeometryReader { g in
      let s = min(1.54, max(0.80, min(g.size.width / 745, g.size.height / 340)))
      HStack(spacing: 16 * s) {
        diagram(s)
          .frame(width: g.size.width * 0.565)
        VStack(spacing: 12 * s) {
          HStack(spacing: 4) {
            tab(false, "看图填数", "pencil", s)
            tab(true, "分解小屋", "house.fill", s)
          }.padding(4).background(.white.opacity(0.82), in: Capsule())
          if house {
            chart(s)
          } else {
            question(s)
          }
        }
      }
      .font(.system(size: 19 * s, weight: .bold, design: .rounded))
      .foregroundStyle(Color.ink)
      .animation(reduced ? nil : .easeInOut(duration: 0.2), value: active.filled)
      .allowsHitTesting(!picking)
      .accessibilityHidden(picking)
      .overlay {
        if picking {
          Color.ink.opacity(0.25).clipShape(RoundedRectangle(cornerRadius: 26))
            .onTapGesture { picking = false }
          numberPicker
        }
      }
    }
  }

  private func tab(_ show: Bool, _ label: String, _ icon: String, _ s: CGFloat) -> some View {
    Button {
      changeMode(show)
    } label: {
      Label(label, systemImage: icon).lineLimit(1).minimumScaleFactor(0.7)
        .font(.system(size: 17 * s, weight: .heavy, design: .rounded))
        .frame(maxWidth: .infinity, minHeight: max(44, 42 * s))
        .foregroundStyle(house == show ? Color.white : Color.ink)
        .background(house == show ? Color.lagoon : .clear, in: Capsule())
        .contentShape(Capsule())
    }.accessibilityLabel(label).accessibilityAddTraits(house == show ? .isSelected : [])
  }

  private func changeMode(_ show: Bool) {
    guard show != house else { return }
    play.message = ""
    countAlong = false
    retry = nil
    if show { example = active.bond }
    house = show
    IslandAudio.shared.play("wood")
  }

  private func diagram(_ s: CGFloat) -> some View {
    GeometryReader { g in
      let w = g.size.width
      let h = g.size.height
      let tag = min(65 * s, max(43, h * 0.157))
      let gap = max(tag + 14 * s, h * 0.245)
      let height = (h - gap - 12 * s) / 2
      let upper = height + 5 * s
      let lower = upper + gap
      ZStack {
        ForEach([BondField.left, .right], id: \.self) { field in
          Path { p in
            p.move(to: CGPoint(x: w * 0.5, y: upper))
            p.addLine(to: CGPoint(x: w * (field == .left ? 0.245 : 0.755), y: lower))
          }.stroke(field.tint, style: StrokeStyle(lineWidth: 5 * s, lineCap: .round))
        }
        tray(.whole, w: w * 0.91, h: height, s: s, tag: tag)
          .position(x: w / 2, y: upper - height / 2)
        ForEach([BondField.left, .right], id: \.self) { field in
          tray(field, w: w * 0.481, h: height, s: s, tag: tag)
            .position(x: w * (field == .left ? 0.245 : 0.755), y: lower + height / 2)
        }
      }
    }
  }

  private func tray(_ field: BondField, w: CGFloat, h: CGFloat, s: CGFloat, tag: CGFloat)
    -> some View
  {
    let whole = field == .whole
    let known = house || active.filled.contains(field)
    let focus = !known && active.focus == field
    let tint = field.tint
    let n = item[field]
    let border = RoundedRectangle(cornerRadius: 23 * s, style: .continuous)
    return Button {
      if house {
        IslandAudio.shared.say("\(field.name)有\(n)个")
      } else if !known {
        if focus {
          countAlong.toggle()
        } else {
          if practice != nil { practice?.select(field) } else { quiz.select(field) }
          countAlong = false
        }
        retry = nil
        IslandAudio.shared.play("tap")
      }
    } label: {
      BondSnacks(asset: snack, number: n, numbered: focus && countAlong)
        .padding(.horizontal, 8 * s)
        .padding(.top, whole ? 7 * s : tag * 0.54)
        .padding(.bottom, whole ? tag * 0.54 : 7 * s)
        .frame(width: w, height: h)
        .background {
          border.fill(tint.opacity(0.32)).offset(y: 5 * s)
          border.fill(Color.white)
          border.fill(tint.opacity(0.055))
          border.strokeBorder(
            focus ? Color.orange : tint.opacity(0.64), lineWidth: focus ? 4 * s : 2 * s)
        }
        .overlay(alignment: whole ? .bottom : .top) {
          Text(known ? "\(n)" : "?")
            .font(.system(size: tag * 0.66, weight: .black, design: .rounded))
            .foregroundStyle(focus ? Color.caramel : known ? .white : tint)
            .frame(width: tag * 1.22, height: tag)
            .background(
              focus ? Color.yellow : known ? tint : .white,
              in: RoundedRectangle(cornerRadius: tag * 0.3)
            )
            .overlay(
              RoundedRectangle(cornerRadius: tag * 0.3).strokeBorder(
                known ? .white : focus ? .orange : tint, lineWidth: 3 * s)
            )
            .shadow(color: tint.opacity(0.2), radius: 2, y: 3)
            .offset(y: (whole ? 1 : -1) * tag * 0.5)
        }
        .padding(whole ? .bottom : .top, tag * 0.5)
        .contentShape(Rectangle())
        .padding(whole ? .bottom : .top, -tag * 0.5)
    }.accessibilityLabel(
      "\(field.name)，\(n)个" + ["纸杯蛋糕", "甜甜圈", "饼干", "冰棒"][snack] + (known ? "，已填好" : "，待填写"))
  }

  private func question(_ s: CGFloat) -> some View {
    VStack(spacing: 10 * s) {
      if active.solved {
        Label("分对啦！", systemImage: "checkmark.seal.fill")
          .foregroundStyle(Color.meadow)
        equations(item, s: s)
        Button {
          if practice != nil {
            practice = nil
            countAlong = false
            retry = nil
            play.message = ""
          } else {
            play.advance()
          }
        } label: {
          Text(practice == nil ? play.nextTitle("下一关") : "回到闯关")
            .frame(maxWidth: .infinity, minHeight: max(46, 46 * s)).toy(true)
        }
      } else {
        if practice != nil {
          Button("回到闯关") {
            practice = nil
            countAlong = false
            retry = nil
          }
          .font(.system(size: 15 * s, weight: .bold)).foregroundStyle(Color.lagoon)
        }
        Text(retry == nil ? "\(active.focus.name)有几个？" : "再数一数\(active.focus.name)的点心")
          .font(.system(size: 25 * s, weight: .heavy, design: .rounded)).lineLimit(1)
          .minimumScaleFactor(0.69)
          .foregroundStyle(color)
        HStack(spacing: 7 * s) {
          ForEach(active.choices(advanced: play.advanced), id: \.self) { n in
            Button {
              answer(n)
            } label: {
              Text("\(n)").font(.system(size: 32 * s, weight: .heavy, design: .rounded))
                .minimumScaleFactor(0.76).lineLimit(1)
                .frame(maxWidth: .infinity, minHeight: max(48, 60 * s))
                .background(
                  retry == n ? Color.orange.opacity(0.25) : .white,
                  in: RoundedRectangle(cornerRadius: 15 * s)
                )
                .overlay(
                  RoundedRectangle(cornerRadius: 15 * s).strokeBorder(
                    color.opacity(0.6), lineWidth: 2 * s)
                )
                .shadow(color: color.opacity(0.23), radius: 1, y: 4)
            }.accessibilityLabel("填入\(n)")
          }
        }.padding(.bottom, 5 * s)
        Button {
          countAlong.toggle()
          IslandAudio.shared.play("tap")
        } label: {
          Label(countAlong ? "藏起编号" : "帮我数数", systemImage: "hand.tap.fill")
            .font(.system(size: 17 * s, weight: .bold))
            .frame(maxWidth: .infinity, minHeight: max(44, 42 * s)).toy()
        }
      }
    }
    .padding(.horizontal, 13 * s)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.biscuit, in: RoundedRectangle(cornerRadius: 26 * s))
    .shadow(color: Color.ink.opacity(0.12), radius: 5, y: 4)
  }

  private func answer(_ n: Int) {
    var next = active
    guard next.answer(n) else {
      retry = n
      countAlong = true
      IslandAudio.shared.play("wood")
      return
    }
    let free = practice != nil
    if free { practice = next } else { quiz = next }
    retry = nil
    countAlong = false
    if next.solved {
      if !free { play.complete() }
      play.tell("\(item.whole) 可以分成 \(item.left) 和 \(item.right)", sound: "win")
    } else {
      IslandAudio.shared.play("chime")
    }
  }

  private func equations(_ b: NumberBond, s: CGFloat) -> some View {
    VStack(spacing: 2 * s) {
      Text("\(b.left) + \(b.right) = \(b.whole)")
      Text("\(b.whole) − \(b.left) = \(b.right)")
    }.font(.system(size: 26 * s, weight: .heavy, design: .rounded)).monospacedDigit()
  }

  private struct Roof: Shape {
    func path(in r: CGRect) -> Path {
      var p = Path()
      p.move(to: CGPoint(x: r.minX, y: r.maxY))
      p.addLine(to: CGPoint(x: r.minX, y: r.height * 0.4))
      p.addLine(to: CGPoint(x: r.midX, y: 0))
      p.addLine(to: CGPoint(x: r.maxX, y: r.height * 0.4))
      p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
      p.closeSubpath()
      return p
    }
  }

  private func chart(_ s: CGFloat) -> some View {
    VStack(spacing: 6 * s) {
      HStack(spacing: 4 * s) {
        stepper(-1, s)
        Button {
          picking = true
        } label: {
          HStack(spacing: 4 * s) {
            Text("\(item.whole) 的分解").lineLimit(1).minimumScaleFactor(0.7)
            Image(systemName: "chevron.down.circle.fill")
          }
          .padding(.top, 14 * s)
          .padding(.horizontal, 5 * s)
          .frame(maxWidth: .infinity, minHeight: max(48, 52 * s))
          .foregroundStyle(Color.caramel)
          .background {
            Roof().fill(Color.berry).offset(y: 3)
            Roof().fill(
              LinearGradient(colors: [.yellow, .biscuit], startPoint: .top, endPoint: .bottom))
            Roof().stroke(Color.berry, style: StrokeStyle(lineWidth: 3 * s, lineJoin: .round))
          }
        }.accessibilityLabel("选择总数，当前\(item.whole)")
        stepper(1, s)
      }
      ScrollViewReader { reader in
        ScrollView {
          LazyVStack(spacing: 4 * s) {
            ForEach(NumberBond.splits(of: item.whole), id: \.self) { row in
              Button {
                example = row
                IslandAudio.shared.play("tap")
              } label: {
                HStack(spacing: 6 * s) {
                  Text("\(row.left)").foregroundStyle(Color.berry).frame(width: 32 * s)
                  Text("\(row.right)").foregroundStyle(Color.plum).frame(width: 32 * s)
                  Divider().frame(height: 23 * s)
                  Text("\(row.whole) − \(row.left) = \(row.right)").lineLimit(1)
                    .minimumScaleFactor(0.65).frame(maxWidth: .infinity)
                }.monospacedDigit().frame(height: max(44, 39 * s))
                  .background(
                    row == item ? Color.yellow.opacity(0.42) : .white,
                    in: RoundedRectangle(cornerRadius: 10 * s)
                  )
                  .contentShape(Rectangle())
              }.id(row).accessibilityLabel("\(row.whole)分成\(row.left)和\(row.right)")
            }
          }.padding(6 * s)
        }.contentShape(Rectangle()).clipped().scrollIndicators(.visible)
          .background(Color.biscuit, in: RoundedRectangle(cornerRadius: 15 * s))
          .onAppear { reader.scrollTo(item, anchor: .center) }
          .onChange(of: item.whole) { _, _ in reader.scrollTo(item, anchor: .top) }
      }
      Button {
        practice = BondQuiz(item)
        changeMode(false)
      } label: {
        Label("练一练", systemImage: "pencil.circle.fill")
          .frame(maxWidth: .infinity, minHeight: max(44, 41 * s)).toy(true)
      }.accessibilityLabel("练一练").zIndex(1)
    }
  }

  private func stepper(_ delta: Int, _ s: CGFloat) -> some View {
    let n = item.whole + delta
    let allowed = NumberBond.totals.contains(n)
    return Button {
      choose(n)
    } label: {
      Image(systemName: delta < 0 ? "chevron.left" : "chevron.right")
        .frame(width: max(44, 44 * s), height: max(44, 44 * s)).toy()
    }.disabled(!allowed).opacity(allowed ? 1 : 0.42)
      .accessibilityLabel(delta < 0 ? "上一个数" : "下一个数")
  }
  private func choose(_ n: Int) {
    guard let first = NumberBond.splits(of: n).first else { return }
    example = first
    picking = false
    IslandAudio.shared.play("tap")
  }
  private var numberPicker: some View {
    VStack(spacing: 5) {
      HStack {
        Text("想把几分成两份？").font(.title2.bold())
        Spacer()
        Button {
          picking = false
        } label: {
          Image(systemName: "xmark").frame(width: 44, height: 44).toy()
        }.accessibilityLabel("关闭数字选择")
      }
      LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 6) {
        ForEach(NumberBond.totals, id: \.self) { n in
          Button {
            choose(n)
          } label: {
            Text("\(n)").font(.system(size: 25, weight: .heavy, design: .rounded))
              .frame(maxWidth: .infinity, minHeight: 46).toy(n == item.whole)
          }.accessibilityLabel("总数\(n)")
        }
      }
    }.padding(8).frame(maxWidth: 640).buttonStyle(Pop())
      .foregroundStyle(Color.ink).background(Color.biscuit, in: RoundedRectangle(cornerRadius: 26))
      .shadow(radius: 8)
  }
}

extension BondField {
  fileprivate var tint: Color {
    switch self {
    case .whole: return .lagoon
    case .left: return .berry
    case .right: return .plum
    }
  }
}

private struct BondSnacks: View {
  let asset: Int, number: Int, numbered: Bool

  var body: some View {
    GeometryReader { g in
      let width = g.size.width
      let height = g.size.height
      let cols = columns(width, height)
      let rows = (number + cols - 1) / cols
      let cell = min(width / CGFloat(cols), height / CGFloat(rows))
      ForEach(0..<number, id: \.self) { i in
        let r = i / cols
        let inRow = min(cols, number - r * cols)
        let x = width / 2 + (CGFloat(i % cols) - CGFloat(inRow - 1) / 2) * cell
        let y = height / 2 + (CGFloat(r) - CGFloat(rows - 1) / 2) * cell
        Image("bond\(asset)").resizable().scaledToFit().frame(width: cell, height: cell)
          .overlay {
            if numbered {
              Text("\(i+1)").font(
                .system(size: min(27, cell * 0.48), weight: .black, design: .rounded)
              )
              .foregroundStyle(.white).padding(2)
              .frame(width: cell * 0.82, height: cell * 0.82).background(
                Color.ink.opacity(0.89), in: Circle())
            }
          }.position(x: x, y: y)
      }
    }.accessibilityHidden(true)
  }
  private func columns(_ w: CGFloat, _ h: CGFloat) -> Int {
    var best = 1
    var size: CGFloat = 0
    for col in 1...min(10, number) {
      let rows = (number + col - 1) / col
      let candidate = min(w / CGFloat(col), h / CGFloat(rows))
      // Prefer groups of five if the loss of image size is small.
      let score = candidate * (col.isMultiple(of: 5) ? 1.09 : 1)
      if score > size {
        best = col
        size = score
      }
    }
    return best
  }
}
