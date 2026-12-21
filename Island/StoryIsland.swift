import SwiftUI

struct ChartBar: View {
  @Environment(Play.self) var play
  let d: CGFloat
  let compact: Bool
  var body: some View {
    if !compact {
      Image("logo").resizable().scaledToFit().frame(width: d * 3.2).accessibilityLabel("芽芽奇趣岛")
    }
    Spacer()
    Group {
      Button {
        play.editingIsland = false
        play.atlas.toggle()
      } label: {
        Label(
          play.atlas ? "快捷入口" : "我的小岛",
          systemImage: play.atlas ? "square.grid.2x2.fill" : "map.fill"
        )
        .padding(.horizontal, d * 0.29).frame(height: d).toy()
      }
      Button {
        play.showStories = true
        play.editingIsland = false
      } label: {
        Label("故事", systemImage: "book.fill").padding(.horizontal, d * 0.31).frame(height: d).toy(
          true)
      }
      if play.atlas {
        Button {
          play.chartReset += 1
          play.editingIsland.toggle()
          if play.editingIsland && !play.muted { IslandAudio.shared.say("点小岛中间的加号，选一个喜欢的建筑吧。") }
        } label: {
          Label(
            play.editingIsland ? "完成" : "建造",
            systemImage: play.editingIsland ? "checkmark" : "hammer.fill"
          )
          .padding(.horizontal, d * 0.26).frame(height: d).toy(play.editingIsland)
        }
        Button {
          play.chartReset += 1
        } label: {
          Image(systemName: "scope").frame(width: d, height: d).toy()
        }.accessibilityLabel("地图回正")
      }
    }.font(.system(size: d * 0.34, weight: .heavy, design: .rounded)).lineLimit(1)
      .minimumScaleFactor(0.7)
  }
}

struct ChartHome: View {
  @Environment(Play.self) var play
  @State private var lot: Int?
  @State private var history = [IslandJournal]()
  private let names = ["空地", "树林", "小屋", "风车", "花圃", "灯塔", "池塘"]
  private let glyphs = [
    "trash", "tree.fill", "house.fill", "wind", "camera.macro", "light.beacon.max.fill",
    "fish.fill",
  ]
  private var focus: Int? {
    guard !play.editingIsland, let recent = IslandTale(rawValue: play.journal.recent),
      play.journal.page(recent) > 0
    else { return nil }
    return play.journal.next(recent)?.location
  }
  var body: some View {
    ZStack {
      IslandAtlas(
        focus: focus, rewards: play.journal.rewards, editing: play.editingIsland,
        lots: play.journal.lots, reset: play.chartReset,
        open: { id in
          if id == focus, let tale = IslandTale(rawValue: play.journal.recent) {
            play.begin(tale)
          } else if let place = Place(rawValue: id), !play.editingIsland {
            play.go(place)
          }
        }, build: { lot = $0 })
      if play.editingIsland {
        VStack {
          Spacer()
          HStack {
            Text("点加号，装扮小岛").padding(.horizontal, 14).frame(height: 44).toy()
            if !history.isEmpty {
              Button {
                if let old = history.popLast() {
                  play.journal = old
                  old.save()
                }
              } label: {
                Label("撤销", systemImage: "arrow.uturn.backward").padding(.horizontal, 14).frame(
                  height: 44
                ).toy()
              }
            }
          }.padding(.bottom, 7)
        }
      } else if let focus, let tale = IslandTale(rawValue: play.journal.recent),
        let next = play.journal.next(tale), next.location == focus
      {
        VStack {
          Spacer()
          Button {
            play.begin(tale)
          } label: {
            Label("继续故事 · " + next.title, systemImage: "play.circle.fill").padding(.horizontal, 18)
              .frame(height: 44).toy(true)
          }.padding(.bottom, 7)
        }
      }
      if let lot, play.editingIsland {
        Color.abyss.opacity(0.50).onTapGesture { self.lot = nil }
        VStack(spacing: 14) {
          HStack {
            Text("第\(lot+1)块地").font(.title2.bold())
            Spacer()
            Button {
              self.lot = nil
            } label: {
              Image(systemName: "xmark.circle.fill").font(.title2).frame(width: 44, height: 44)
            }.accessibilityLabel("关闭建造")
          }
          HStack(spacing: 8) {
            ForEach([1, 2, 3, 4, 5, 6, 0], id: \.self) { n in
              Button {
                let previous = play.journal
                if play.journal.decorate(lot, with: n) {
                  history.append(previous)
                  play.journal.save()
                  IslandAudio.shared.play("wood")
                }
                self.lot = nil
              } label: {
                VStack(spacing: 9) {
                  Image(systemName: glyphs[n]).font(.title).foregroundStyle(
                    [Color.gray, .meadow, .orange, .blue, .pink, .red, .cyan][n])
                  Text(names[n]).font(.headline)
                }.frame(maxWidth: .infinity, minHeight: 88)
                  .background(
                    play.journal.lots[lot] == n ? Color.yellow.opacity(0.4) : .white,
                    in: RoundedRectangle(cornerRadius: 16))
              }.accessibilityLabel("建造" + names[n])
            }
          }
        }.padding(20).frame(maxWidth: 750).background(
          Color.biscuit, in: RoundedRectangle(cornerRadius: 26)
        ).padding()
      }
    }.font(.headline).foregroundStyle(Color.ink)
      .onChange(of: play.editingIsland) { _, _ in
        lot = nil
        history = []
      }
  }
}

struct StoryShelf: View {
  @Environment(Play.self) var play
  var body: some View {
    GeometryReader { area in
      let d = min(area.size.width / 840, area.size.height / 390, 1.56)
      ZStack {
        Color.abyss.opacity(0.74).onTapGesture { play.showStories = false }
        VStack(spacing: 14 * d) {
          HStack {
            Label("小岛故事", systemImage: "book.fill").font(.system(size: 26 * d, weight: .heavy))
            Spacer()
            Button {
              play.showStories = false
            } label: {
              Image(systemName: "xmark").frame(width: max(44, 42 * d), height: max(44, 42 * d))
                .toy()
            }.accessibilityLabel("关闭故事")
          }.foregroundStyle(.white)
          HStack(spacing: 17 * d) {
            ForEach(IslandTale.allCases) { tale in
              let step = play.journal.next(tale)
              let n = play.journal.page(tale)
              Button {
                play.begin(tale)
              } label: {
                VStack(spacing: 9 * d) {
                  HStack {
                    Text(tale.title).font(.system(size: 23 * d, weight: .heavy))
                    Spacer()
                    Text("\(n)/\(tale.steps.count)").monospacedDigit().foregroundStyle(.white)
                      .padding(.horizontal, 9 * d).padding(.vertical, 4 * d).background(
                        Color.meadow, in: Capsule())
                  }
                  Text(tale.subtitle).frame(maxWidth: .infinity, alignment: .leading)
                  Art(tale.picture, 108 * d).grounded()
                  HStack(spacing: 5 * d) {
                    ForEach(tale.steps.indices, id: \.self) { i in
                      if i > 0 { Image(systemName: "chevron.right").font(.caption) }
                      Art("land\(tale.steps[i].location)", 33 * d).opacity(i < n ? 0.44 : 1)
                        .overlay {
                          if i < n {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(
                              .white, Color.meadow)
                          }
                        }
                    }
                  }
                  Label(
                    step == nil ? "再玩一次" : n == 0 ? "开始冒险" : "继续 · " + step!.title,
                    systemImage: "play.fill"
                  )
                  .frame(maxWidth: .infinity, minHeight: max(44, 42 * d)).toy(true)
                }.padding(15 * d).frame(width: 241 * d)
                  .background(
                    LinearGradient(
                      colors: [.white, .biscuit], startPoint: .top, endPoint: .bottom),
                    in: RoundedRectangle(cornerRadius: 24 * d)
                  )
                  .shadow(color: .black.opacity(0.16), radius: 6, y: 6)
              }.accessibilityLabel(tale.title).accessibilityValue(step?.title ?? "已完成")
            }
          }
        }.frame(width: 757 * d).font(.system(size: 16 * d, weight: .bold, design: .rounded))
          .lineLimit(1).minimumScaleFactor(0.72).foregroundStyle(Color.ink)
      }
    }
  }
}

struct JourneyResult: View {
  @Environment(Play.self) var play
  @State private var visible = false
  var body: some View {
    if let tale = play.tale, let job = play.job {
      let step = play.journal.next(tale)
      ZStack {
        Color.abyss.opacity(visible ? 0.48 : 0.01)
        if visible {
          VStack(spacing: 16) {
            Image(systemName: step == nil ? "star.circle.fill" : "checkmark.circle.fill").font(
              .system(size: 52)
            ).foregroundStyle(Color.meadow)
            Text(step == nil ? tale.title + "完成啦！" : job.title + "完成啦！").font(.title2.bold())
            Text(step.map { "下一站 · " + $0.title } ?? ["小岛亮起了桥灯", "小岛收获了蔬菜", "海湾迎来小船"][tale.id])
            HStack(spacing: 16) {
              if step != nil {
                Button("稍后继续") { play.go(.shore) }.padding(.horizontal, 18).frame(height: 50).toy()
              }
              Button {
                play.nextJob()
              } label: {
                Label(step == nil ? "回小岛" : "下一站", systemImage: "arrow.right.circle.fill").padding(
                  .horizontal, 20
                ).frame(height: 50).toy(true)
              }
            }
          }.padding(26).font(.headline).foregroundStyle(Color.ink).background(
            Color.biscuit, in: RoundedRectangle(cornerRadius: 30))
        }
      }.task {
        do {
          try await Task.sleep(for: .milliseconds(job == .school ? 1700 : 850))
          visible = true
        } catch {}
      }.accessibilityAddTraits(.isModal)
    }
  }
}
