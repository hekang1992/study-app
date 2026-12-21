import SwiftUI

struct PatternToken: View {
  let bead: Bead
  let size: CGFloat
  var body: some View {
    let names = [
      "circle.fill", "triangle.fill", "square.fill", "star.fill", "heart.fill", "diamond.fill",
    ]
    let colors: [Color] = [
      Color(red: 0.96, green: 0.22, blue: 0.22), Color(red: 1, green: 0.77, blue: 0.045),
      Color(red: 0.105, green: 0.52, blue: 0.92), Color(red: 0.1, green: 0.7, blue: 0.43), .purple,
      .orange,
    ]
    let color = colors[bead.color]
    let token = Image(systemName: names[bead.shape]).resizable().scaledToFit()
    ZStack {
      token.foregroundStyle(color).brightness(-0.17).offset(y: size * 0.068)
      token.foregroundStyle(
        LinearGradient(
          colors: [color.opacity(0.67), color, color], startPoint: .topLeading,
          endPoint: .bottomTrailing))
    }.frame(width: size, height: size).shadow(color: color.opacity(0.2), radius: 2, y: 3)
      .accessibilityLabel(bead.title)
  }
}
struct PatternsGame: View {
  @Environment(Play.self) private var play
  @Environment(\.accessibilityReduceMotion) private var reduced
  @State private var run = PatternRun.load()
  @State private var focus: Int?
  @State private var grouping = false
  @State private var chapter: Int?
  @State private var misses = 0
  @State private var wrong: Bead?
  var selected: Int? { focus ?? run.next }
  private var prompt: String {
    if let rule = run.level.rule.prompt { return rule }
    if run.extending { return "接着排一排" }
    if run.current < 10 { return run.current.isMultiple(of: 2) ? "颜色轮流排" : "形状轮流排" }
    return PatternLevel.chapters[run.current / 10]
  }
  var body: some View {
    GeometryReader { g in
      let w = g.size.width
      let h = g.size.height
      let unit = min(1.6, max(0.83, min(w / 740, h / 316)))
      if let c = chapter {
        index(c, w, h, unit)
      } else {
        VStack(spacing: 0) {
          HStack(spacing: 14) {
            Button {
              chapter = run.current / 10
            } label: {
              Label("第 \(run.current+1) 关", systemImage: "square.grid.2x2.fill")
                .padding(.horizontal, 17 * unit).frame(height: max(44, 46 * unit)).toy()
            }.accessibilityLabel("第\(run.current+1)关，选择关卡")
            VStack(spacing: 6) {
              Text(prompt).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.72)
              HStack(spacing: 4) {
                ForEach(0..<10, id: \.self) { j in
                  Capsule().fill(
                    j + run.current / 10 * 10 < run.cleared
                      ? Color.meadow : j == run.current % 10 ? Color.orange : .white.opacity(0.96)
                  )
                  .frame(width: 15 * unit, height: 7 * unit)
                }
              }
            }
            Button {
              grouping.toggle()
              IslandAudio.shared.play("wood")
            } label: {
              Label(grouping ? "收起" : "提示", systemImage: "lightbulb.fill")
                .padding(.horizontal, 16 * unit).frame(height: max(44, 46 * unit)).toy(grouping)
            }
            if run.extending && !run.done {
              nextButton(unit, compact: true)
            }
          }.font(.system(size: 18 * unit, weight: .heavy, design: .rounded))
          Spacer(minLength: 5)
          row(w, h)
          Spacer(minLength: 6)
          if run.done {
            HStack(spacing: 14) {
              Art("bunny", h * 0.27)
              Text(
                run.current == PatternLevel.count - 1 ? "\(PatternLevel.count) 关全部完成！" : "规律找对啦！"
              ).fontWeight(.heavy).foregroundStyle(
                Color.meadow)
              if !run.extending {
                Button {
                  if run.extend() { startBoard() }
                } label: {
                  Label("再填两格", systemImage: "plus.circle.fill")
                    .padding(.horizontal, 16 * unit).frame(height: 56 * unit).toy()
                }
              }
              nextButton(unit)
            }.font(.system(size: 21 * unit, weight: .bold, design: .rounded)).frame(
              height: h * 0.31)
          } else {
            HStack(spacing: w * 0.028) {
              ForEach(run.level.choices, id: \.self) { item in
                let side = min(h * 0.296, w * 0.135)
                Button {
                  choose(item)
                } label: {
                  PatternToken(bead: item, size: side * 0.633).frame(width: side, height: side)
                    .toy()
                    .overlay(
                      Circle().strokeBorder(wrong == item ? Color.orange : .clear, lineWidth: 4))
                }.accessibilityLabel(item.title)
              }
            }.frame(height: h * 0.31)
          }
          Spacer(minLength: 5)
        }.frame(width: w, height: h).animation(
          reduced ? nil : .easeInOut(duration: 0.24), value: run.done
        )
        .animation(reduced ? nil : .easeInOut(duration: 0.18), value: run.filled)
      }
    }
  }
  private func nextButton(_ unit: CGFloat, compact: Bool = false) -> some View {
    let last = run.current == PatternLevel.count - 1
    return Button {
      if last { chapter = PatternLevel.chapters.count - 1 } else { load(run.current + 1) }
    } label: {
      Label(last ? "回顾关卡" : "下一关", systemImage: last ? "trophy.fill" : "arrow.right.circle.fill")
        .padding(.horizontal, (compact ? 14 : 22) * unit)
        .frame(height: max(44, (compact ? 46 : 56) * unit)).toy(!compact)
    }
  }
  func row(_ w: CGFloat, _ h: CGFloat) -> some View {
    let level = run.level
    let cell = min((w - 28) / CGFloat(level.items.count), h * 0.329)
    let advanced = level.rule.prompt != nil
    let target = selected
    let guideHeight = advanced ? max(16, cell * 0.29) : 6
    return HStack(spacing: 0) {
      ForEach(level.items.indices, id: \.self) { i in
        let answer = level.items[i]
        let vacant = level.holes.contains(i) && !run.filled.contains(i)
        VStack(spacing: 6) {
          if vacant {
            Button {
              focus = i
              wrong = nil
              IslandAudio.shared.play("tap")
            } label: {
              Text("?").font(.system(size: cell * 0.45, weight: .black, design: .rounded))
                .foregroundStyle(target == i ? Color.meadow : Color.gray)
                .frame(width: cell * 0.824, height: cell * 0.824)
                .background(
                  target == i ? Color.mint.opacity(0.22) : Color.white,
                  in: RoundedRectangle(cornerRadius: cell * 0.21)
                )
                .overlay(
                  RoundedRectangle(cornerRadius: cell * 0.21).strokeBorder(
                    target == i ? Color.meadow : Color.gray.opacity(0.6),
                    style: .init(lineWidth: 3, dash: [5, 3]))
                )
                .frame(width: cell, height: max(44, cell * 0.92)).contentShape(Rectangle())
            }.accessibilityLabel("第\(i+1)格，空白").accessibilityAddTraits(
              target == i ? .isSelected : [])
          } else {
            Color.clear.accessibilityElement().accessibilityLabel(answer.title)
              .frame(width: cell, height: max(44, cell * 0.92))
              .overlay(alignment: .topTrailing) {
                if run.filled.contains(i) {
                  Image(systemName: "checkmark.circle.fill").foregroundStyle(.white, Color.meadow)
                    .font(.system(size: cell * 0.253))
                }
              }
          }
          if grouping, let target {
            if advanced {
              clue(level, i, target, vacant)
                .frame(width: cell, height: guideHeight)
            } else {
              Rectangle().fill(i / level.period % 2 == 0 ? Color.meadow : Color.orange)
                .frame(height: 6).padding(
                  .trailing, i % level.period == level.period - 1 ? 5 : 0
                ).frame(width: cell).clipped()
            }
          }
        }
        .overlay(alignment: .leading) {
          if i > 0 && level.startsGroup(i) {
            Capsule().fill(Color.ink.opacity(0.23)).frame(width: 2, height: cell * 0.84)
              .offset(x: -1).allowsHitTesting(false)
          }
        }
      }
    }.overlay {
      PatternSculpture(level: level, filled: run.filled, cell: cell, reduced: reduced)
        .frame(width: cell * CGFloat(level.items.count), height: cell).offset(
          y: grouping && target != nil ? -(guideHeight + 6) / 2 : 0
        )
        .allowsHitTesting(false).accessibilityHidden(true)
    }.padding(.horizontal, 11).padding(.vertical, 11).background(
      Color.biscuit, in: RoundedRectangle(cornerRadius: 24)
    )
    .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(.white, lineWidth: 3))
    .shadow(color: .black.opacity(0.1), radius: 3, y: 5)
  }
  private func clue(_ level: PatternLevel, _ i: Int, _ target: Int, _ vacant: Bool) -> some View {
    let need = level.slots(target)
    let source = level.slots(i)
    let shape = !vacant && source.shape == need.shape
    let color = !vacant && source.color == need.color
    let text = shape && color ? "形色" : shape ? "形状" : color ? "颜色" : ""
    return Text(text)
      .font(.system(size: 18, weight: .heavy)).minimumScaleFactor(0.62).lineLimit(1)
      .foregroundStyle(Color.ink).padding(.horizontal, 3)
      .background(
        (shape && color ? Color.mint : shape ? Color.cyan : Color.yellow)
          .opacity(text.isEmpty ? 0 : 0.38), in: Capsule()
      )
      .accessibilityLabel(text.isEmpty ? "" : "参考" + text)
  }

  func choose(_ bead: Bead) {
    guard let target = selected else { return }
    if run.fill(target, bead) {
      focus = nil
      wrong = nil
      misses = 0
      run.save()
      if run.done {
        if !run.extending { play.complete() }
        play.tell(run.extending ? "两格都填对啦！" : "接上了！", sound: "win")
      } else {
        play.message = ""
        IslandAudio.shared.play("chime")
      }
    } else {
      misses += 1
      wrong = bead
      if misses > 1 { grouping = true }
      let hint = run.level.rule.prompt == nil ? "沿着下方的色条，分组看一看" : "看下方标记，找相同的形状和颜色"
      play.tell(misses > 1 ? hint : "再看看两边的排列", sound: "wood")
    }
  }
  func load(_ i: Int) {
    if run.jump(i) { startBoard() }
  }
  private func startBoard() {
    run.save()
    focus = nil
    wrong = nil
    grouping = false
    chapter = nil
    misses = 0
    play.message = ""
    IslandAudio.shared.play("click")
  }
  func index(_ c: Int, _ w: CGFloat, _ h: CGFloat, _ s: CGFloat) -> some View {
    let side = min(w / 6.7, h / 3.49)
    return VStack(spacing: h * 0.045) {
      HStack(spacing: 14) {
        Button {
          chapter = max(0, c - 1)
        } label: {
          Image(systemName: "chevron.left").frame(width: 47 * s, height: max(44, 44 * s)).toy()
        }.disabled(c == 0).opacity(c == 0 ? 0.43 : 1).accessibilityLabel("上一组")
        Text("\(c+1) / \(PatternLevel.chapters.count)   " + PatternLevel.chapters[c]).fontWeight(
          .bold
        ).frame(minWidth: 197 * s)
        Button {
          chapter = min(PatternLevel.chapters.count - 1, c + 1)
        } label: {
          Image(systemName: "chevron.right").frame(width: 47 * s, height: max(44, 44 * s)).toy()
        }.disabled(c == PatternLevel.chapters.count - 1).opacity(
          c == PatternLevel.chapters.count - 1 ? 0.43 : 1
        ).accessibilityLabel("下一组")
        Button {
          chapter = nil
        } label: {
          Image(systemName: "xmark").frame(width: 47 * s, height: max(44, 44 * s)).toy()
        }.accessibilityLabel("关闭关卡选择")
      }
      ForEach(0..<2, id: \.self) { row in
        HStack(spacing: 14 * s) {
          ForEach(0..<5, id: \.self) { col in
            let i = c * 10 + 5 * row + col
            Button {
              if i == run.current && !run.done { chapter = nil } else { load(i) }
            } label: {
              ZStack {
                Text(String(i + 1)).font(
                  .system(size: side * (i >= 99 ? 0.31 : 0.38), weight: .heavy, design: .rounded))
                if i != run.cleared {
                  Image(systemName: i < run.cleared ? "checkmark.seal.fill" : "lock.fill")
                    .font(.system(size: side * 0.24)).foregroundStyle(
                      i < run.cleared ? Color.meadow : .gray
                    ).offset(x: side * 0.35, y: -side * 0.31)
                }
              }.frame(width: side, height: side).toy(i == run.cleared)
            }.disabled(i > run.cleared).opacity(i > run.cleared ? 0.58 : 1)
              .accessibilityLabel(
                "第\(i+1)关" + (i < run.cleared ? "，已完成" : i == run.cleared ? "，已解锁" : "，未解锁"))
          }
        }
      }
    }.font(.system(size: 19 * s, weight: .bold, design: .rounded)).foregroundStyle(Color.ink).frame(
      width: w, height: h)
  }
}
