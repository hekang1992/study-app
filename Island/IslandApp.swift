import Observation
import SwiftUI

@main struct IslandApp: App {
  var body: some Scene {
    WindowGroup {
      ContentView().preferredColorScheme(.light).statusBarHidden().persistentSystemOverlays(.hidden)
    }
  }
}
enum Place: Int, CaseIterable, Identifiable {
  // IDs are also persistent storage keys and asset suffixes. Never renumber them.
  case town = 0
  case farm = 2
  case forest = 4
  case kitchen = 5
  case home = 6
  case ocean = 7
  case patterns = 8
  case bonds = 9
  case shore = 10
  var id: Int { rawValue }
  static let stops: [Place] = [.town, .farm, .bonds, .patterns, .forest, .home, .kitchen, .ocean]
  var title: String {
    switch self {
    case .town: "交通小镇"
    case .farm: "阳光农场"
    case .forest: "森林学校"
    case .kitchen: "美味厨房"
    case .home: "我的家园"
    case .ocean: "海底世界"
    case .patterns: "找规律"
    case .bonds: "数的分解"
    case .shore: "芽芽奇趣岛"
    }
  }
  var hint: String {
    switch self {
    case .town: "沿加号铺路，接齐小朋友再到站"
    case .farm: "转动水渠，把水引到每棵菜"
    case .forest: "把食材放到右盘，称到一样重"
    case .kitchen: "按图选食材，动手做好菜"
    case .home: "我的家园 · 自由搭配"
    case .ocean: "排方向，接小鱼回红旗港"
    case .patterns: "找一找，哪些图案在重复？"
    case .bonds: "数一数，把点心分成两份"
    case .shore: ""
    }
  }
  var help: String {
    switch self {
    case .town: "从车子出发，点或拖过加号铺路。右边可以换乘校车和火车。先接齐小朋友，再开到车站。点灯泡看下一步，按发车试跑。"
    case .farm: "点水渠，把它转到接通的位置。看水滴停在哪里，接好前面的水渠，水就会继续流。"
    case .forest: "比较两边的小圆点。低的那边重一些。把桌上的菜放到右边，让两盘一样重。"
    case .kitchen: "看看客人想吃什么。把右边的食材拖到中间，顺着箭头切菜、搅拌。也能点一下。做好后拖给客人，或点上餐。"
    case .home: "点模型上的部件，再点拆下。拖动可以移动，点已装能找到藏起来的部件。点右边的名称，换一组零件自由拼搭。"
    case .ocean: "按右边的方向键，一次走一格。让黄线绕过礁石，经过小鱼，最后连到红旗。点出发试一试。"
    case .patterns: "找出前面重复的一小组，再点下面的图案，填进问号里。点灯泡可以看看怎么分组。"
    case .bonds: "先数一共有几个，再数左右两份。点问号，选数字。点分解小屋，看看还有哪些分法。"
    case .shore: ""
    }
  }
}
@MainActor @Observable final class Play {
  var place = Place.shore
  var parents = false
  var picking = false
  var buildingChallenge = false
  var inHarbor = false
  var progress = IslandProgress.load()
  var journal = IslandJournal.load()
  var atlas = true
  var editingIsland = false
  var chartReset = 0
  var showStories = false
  var tale: IslandTale?
  var job: IslandJob?
  var jobDone = false
  var ride: DispatchModel?
  var parked: DispatchModel?
  var garageSource = 0
  var stage: Int {
    guard let job else { return progress.current(place.id) }
    switch job {
    case .dive: return advanced ? 5 : 0
    case .weigh: return advanced ? 2 : 0
    default: return 0
    }
  }
  func begin(_ story: IslandTale) {
    if journal.next(story) == nil { journal.replay(story) }
    guard let next = journal.next(story), let destination = Place(rawValue: next.location) else {
      return
    }
    journal.recent = story.id
    journal.save()
    go(destination)
    tale = story
    job = next
    if !muted { IslandAudio.shared.say(next.prompt) }
  }
  func leave() {
    let wasStory = tale != nil
    go(.shore)
    showStories = wasStory
  }
  func nextJob() {
    guard let story = tale, jobDone else { return }
    if journal.next(story) == nil {
      go(.shore)
      atlas = true
      chartReset += 1
    } else {
      begin(story)
    }
  }

  var roundID = 0
  var prompt: String {
    if inHarbor { return "港口起重机 · 货箱归位" }
    if let job { return job.prompt }
    switch place {
    case .ocean where stage >= 5: return "接小鱼回港，蓝箭头多推一格"
    case .home where !buildingChallenge: return place.hint
    case .home where stage < 60: return "按图纸组装，点启动试一试"
    case .patterns where stage >= 60: return "看图案，补上空位"
    case .home where stage >= 80: return "记住图纸，再把零件装上"
    case .home where stage >= 60: return "避开红叉，按图修好机器"
    default: return place.hint
    }
  }
  var explanation: String {
    if inHarbor { return "先点一堆货箱，再点要放的地方。一次只能搬最上面一箱。条纹台可以暂放，最后把货箱送到图案一样的码头。" }
    if let job { return job.prompt }
    if place == .ocean && stage >= 5 { return place.help + "遇到蓝色箭头，洋流会顺着箭头再推一格。" }
    if place == .home && !buildingChallenge { return place.help }
    guard stage >= 60 else { return place.help }
    switch place {
    case .home: return prompt + "。装好后按启动。左右拖动模型，点它试试。"
    default: return place.help
    }
  }
  func select(_ n: Int) {
    // A cleared stage can be replayed. Keep an unfinished round when the same tile is tapped.
    guard (0..<100).contains(n), n != stage || progress.has(place.id, n) else { return }
    progress.choose(place.id, n)
    progress.save()
    roundID += 1
    message = ""
    IslandAudio.shared.stop()
  }
  func nextTitle(_ next: String) -> String {
    stage == 99 ? "选关" : next
  }
  func advance() {
    if job != nil {
      nextJob()
      return
    }
    if stage < 99 { select(stage + 1) } else { picking = true }
  }
  var message = ""
  var advanced = UserDefaults.standard.bool(forKey: "advanced") {
    didSet { UserDefaults.standard.set(advanced, forKey: "advanced") }
  }
  var muted = UserDefaults.standard.bool(forKey: "muted") {
    didSet {
      UserDefaults.standard.set(muted, forKey: "muted")
      IslandAudio.shared.enabled = !muted
    }
  }
  var records = UserDefaults.standard.dictionary(forKey: "discoveries.v2") as? [String: Int] ?? [:]
  @ObservationIgnored private var dismiss: Task<Void, Never>?
  func complete() {
    guard place != .shore else { return }
    if let tale, let job {
      if !jobDone && journal.finish(job, in: tale) {
        journal.save()
        jobDone = true
      }
      return
    }
    if place != .patterns {
      guard progress.clear(place.id, stage) else { return }
      progress.save()
    }
    recordFreePlay()
  }
  func recordFreePlay() {
    records[place.title, default: 0] += 1
    UserDefaults.standard.set(records, forKey: "discoveries.v2")
  }
  func tell(_ text: String, sound: String = "tap") {
    dismiss?.cancel()
    message = text
    IslandAudio.shared.play(sound)
    if UIAccessibility.isVoiceOverRunning {
      UIAccessibility.post(notification: .announcement, argument: text)
    }
    dismiss = Task {
      try? await Task.sleep(for: .seconds(3.4))
      if !Task.isCancelled { message = "" }
    }
  }
  func go(_ p: Place) {
    dismiss?.cancel()
    message = ""
    IslandAudio.shared.stop()
    roundID = 0
    inHarbor = false
    buildingChallenge = false
    job = nil
    tale = nil
    ride = nil
    jobDone = false
    parked = nil
    garageSource = 0
    editingIsland = false
    showStories = false
    place = p
    IslandAudio.shared.play("wood")
  }
}

struct ContentView: View {
  @State private var play = Play()
  @Environment(\.accessibilityReduceMotion) var reduce
  @Environment(\.scenePhase) var phase
  var body: some View {
    GeometryReader { geo in
      let w = geo.size.width
      let h = geo.size.height
      let pad = max(18, min(w * 0.071, 62))
      let top = min(98, max(58, h * 0.156))
      let d = min(64, max(44, top * 0.705))
      let map = play.place == .shore
      ZStack {
        if w < h {
          VStack {
            Art("bunny", 154)
            Text("横过屏幕，一起去探险").font(.title2.bold())
          }
        } else {
          Landscape(place: play.place).allowsHitTesting(false)
          if map {
            if play.atlas {
              ChartHome()
                .frame(width: w, height: h - top)
                .position(x: w / 2, y: (h + top) / 2)
            } else {
              World()
            }
          } else {
            game.id("\(play.place.id)-\(play.roundID)-\(play.job?.rawValue ?? -1)").transition(
              .opacity
            )
            .frame(
              width: w - 2
                * ([Place.town, .home, .ocean].contains(play.place) ? max(16, pad * 0.57) : pad),
              height: h - top - max(14, h * 0.04)
            )
            .position(x: w / 2, y: (h + top - max(14, h * 0.04)) / 2)
          }
          HStack(spacing: 10) {
            if map {
              ChartBar(d: d, compact: w < 900)
            } else {
              Button {
                play.leave()
              } label: {
                Image(systemName: "house.fill").frame(width: d, height: d).toy()
              }.accessibilityLabel("返回小岛")
            }
            if !map && play.job == nil && play.place != .patterns
              && (play.place != .home || play.buildingChallenge)
            {
              Button {
                play.picking = true
              } label: {
                HStack(spacing: 5) {
                  Image(
                    systemName: play.progress.has(play.place.id, play.stage)
                      ? "checkmark.seal.fill" : "square.grid.2x2.fill")
                  Text("\(play.stage+1)/100").monospacedDigit()
                }.font(.system(size: d * 0.34, weight: .heavy, design: .rounded))
                  .padding(.horizontal, d * 0.27).frame(height: d).toy(true)
              }.accessibilityLabel("第\(play.stage+1)关，选择关卡")
            }
            Spacer()
            if let tale = play.tale, let job = play.job {
              Text("\((tale.steps.firstIndex(of:job) ?? 0)+1)/\(tale.steps.count)")
                .monospacedDigit().padding(.horizontal, 12).frame(height: d).toy(true)
            }
            if play.place == .home && play.job == nil && !play.buildingChallenge && !play.inHarbor {
              Text(play.message.isEmpty ? "我的家园" : play.message)
                .font(.system(size: max(16, d * 0.36), weight: .bold, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.7).foregroundStyle(Color.ink)
                .frame(maxWidth: w * 0.475)
              Spacer()
            } else if !map {
              Button {
                if play.muted {
                  play.tell(play.prompt)
                } else {
                  IslandAudio.shared.say(play.message.isEmpty ? play.explanation : play.message)
                }
              } label: {
                HStack(spacing: 8) {
                  Image(systemName: play.muted ? "lightbulb.fill" : "speaker.wave.2.fill")
                  Text(play.message.isEmpty ? play.prompt : play.message).lineLimit(2)
                    .minimumScaleFactor(0.71)
                }.font(.system(size: max(16, d * 0.36), weight: .bold, design: .rounded)).padding(
                  .horizontal, 18
                ).frame(minHeight: d).toy()
              }.frame(maxWidth: w * (play.place == .patterns ? 0.63 : 0.475))
              Spacer()
            }
            Button {
              play.muted.toggle()
              IslandAudio.shared.play("tap")
            } label: {
              Image(systemName: play.muted ? "speaker.slash.fill" : "speaker.wave.2.fill").frame(
                width: d, height: d
              ).toy()
            }.accessibilityLabel(play.muted ? "打开声音" : "关闭声音")
            if map {
              Button {
                play.parents = true
              } label: {
                Image(systemName: "person.2.fill").frame(width: d, height: d).toy()
              }.accessibilityLabel("家长中心")
            }
          }.font(.system(size: d * 0.423, weight: .bold)).frame(width: w - 2 * pad, height: top)
            .position(x: w / 2, y: top / 2 + 3)
          if play.showStories { StoryShelf() }
          if play.jobDone { JourneyResult() }
        }
      }.frame(width: w, height: h).clipped()
        .animation(reduce ? nil : .easeInOut(duration: 0.24), value: play.place)
    }.ignoresSafeArea().buttonStyle(Pop())
      .onAppear { IslandAudio.shared.enabled = !play.muted }
      .onChange(of: phase) { _, p in if p != .active { IslandAudio.shared.stop() } }
      .sheet(isPresented: $play.parents) { Parents().presentationDetents([.large]) }
      .sheet(isPresented: $play.picking) { StageMap().presentationDetents([.large]) }
      .environment(play)
  }
  @ViewBuilder var game: some View {
    if let job = play.job {
      JourneyStage(job: job)
    } else {
      switch play.place {
      case .town: RailGame()
      case .farm: CanalGame()
      case .forest: ForestGame()
      case .kitchen: SandwichGame(hard: play.advanced, level: play.stage)
      case .home: Workshop()
      case .ocean: DiveGame()
      case .patterns: PatternsGame()
      case .bonds: BondGame(stage: play.stage)
      case .shore: EmptyView()
      }
    }
  }
}
extension Color {
  static let ink = Color(red: 0.13, green: 0.26, blue: 0.25)
  static let sea = Color(red: 0.2, green: 0.77, blue: 0.88)
  static let biscuit = Color(red: 1, green: 0.99, blue: 0.905)
  static let caramel = Color(red: 0.44, green: 0.238, blue: 0.094)
  static let meadow = Color(red: 0.03, green: 0.41, blue: 0.29)
}
struct Pop: ButtonStyle {
  @Environment(\.accessibilityReduceMotion) var reduced
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.scaleEffect(configuration.isPressed && !reduced ? 0.93 : 1)
      .brightness(configuration.isPressed ? -0.08 : 0)
      .animation(.easeOut(duration: 0.11), value: configuration.isPressed)
  }
}

struct Art: View {
  var name: String
  var size: CGFloat
  init(_ name: String, _ size: CGFloat) {
    self.name = name
    self.size = size
  }
  var body: some View {
    Image(name).resizable().scaledToFit().frame(width: size, height: size).accessibilityHidden(true)
  }
}

extension View {
  func toy(_ sunny: Bool = false) -> some View {
    self.foregroundStyle(sunny ? Color.caramel : Color.ink)
      .background {
        Capsule().fill(sunny ? Color.orange : Color(red: 0.84, green: 0.8, blue: 0.65)).offset(y: 4)
        Capsule().fill(
          LinearGradient(
            colors: sunny
              ? [.init(red: 1, green: 0.92, blue: 0.43), .init(red: 1, green: 0.71, blue: 0.13)]
              : [.white, .biscuit], startPoint: .top, endPoint: .bottom)
        )
        .overlay(Capsule().strokeBorder(.white.opacity(0.85), lineWidth: 2))
      }
      .shadow(color: .black.opacity(0.14), radius: 4, y: 5)
  }
  func grounded() -> some View {
    background {
      GeometryReader { g in
        Ellipse().fill(Color.black.opacity(0.19))
          .frame(width: g.size.width * 0.7, height: g.size.height * 0.11)
          .blur(radius: 3).position(x: g.size.width / 2, y: g.size.height * 0.88)
      }
    }
  }
}
