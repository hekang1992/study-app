import SwiftUI

private extension SchoolGame {
  var symbol: String {
    switch self {
    case .listen: "ear.fill"
    case .hide: "eye.fill"
    case .pairs: "square.on.square.fill"
    }
  }
  var subtitle: String {
    switch self {
    case .listen: "按顺序点伙伴"
    case .hide: "找出躲起来的伙伴"
    case .pairs: "翻出两个一样的"
    }
  }
  var host: MeadowAnimal {
    switch self {
    case .listen: .fox
    case .hide: .panda
    case .pairs: .moonwing
    }
  }
}

private struct SchoolFriend: View {
  let animal: MeadowAnimal
  let side: CGFloat
  @AppStorage("lodgeStegosaurus") private var stego = false
  var body: some View {
    let id = stego && animal == .dinosaur ? 11 : animal.rawValue
    Image.lodge("FenceAnimal\(id).png").resizable().scaledToFit()
      .frame(width: side, height: side).grounded().accessibilityHidden(true)
  }
}

struct AnimalSchool: View {
  @Environment(Play.self) private var play
  @Environment(\.dismiss) private var dismiss
  @State private var game: SchoolGame?
  @AppStorage(SchoolRecord.key) private var history = Data()

  private func back() {
    IslandAudio.shared.stop()
    if game == nil { dismiss() } else { game = nil }
  }

  var body: some View {
    GeometryReader { geo in
      let size = geo.size
      let unit = min(size.width / 14, size.height / 10)
      let button = max(44, unit * 0.74)
      ZStack {
        SchoolField()
        VStack(spacing: unit * 0.22) {
          ZStack {
            HStack {
              Button(action: back) {
                Label(game == nil ? "回小屋" : "换游戏", systemImage: "chevron.left")
                  .padding(.horizontal, button * 0.37).frame(height: button).toy()
              }
              Spacer()
              Button { play.muted.toggle() } label: {
                Image(systemName: play.muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                  .frame(width: button, height: button).toy()
              }.accessibilityLabel(play.muted ? "打开声音" : "关闭声音")
            }.font(.system(size: button * 0.4, weight: .heavy, design: .rounded))
            Label(game?.title ?? "动物幼儿园", systemImage: game?.symbol ?? "pawprint.fill")
              .font(.system(size: button * 0.54, weight: .heavy, design: .rounded))
              .padding(.horizontal, button * 0.5).frame(height: button * 1.1).toy(true)
              .accessibilityAddTraits(.isHeader)
          }
          if let game {
            SchoolPlay(game: game, advanced: play.advanced, unit: unit, leave: back)
              .id(game)
          } else {
            Spacer(minLength: 0)
            HStack(spacing: unit * 0.36) {
              ForEach(SchoolGame.allCases, id: \.self) { kind in
                lesson(kind, unit)
              }
            }
            Spacer(minLength: 0)
            Label("选一个，和小伙伴一起玩", systemImage: "hand.tap.fill")
              .font(.system(size: max(15, unit * 0.3), weight: .bold))
              .padding(.horizontal, unit * 0.42).padding(.vertical, unit * 0.14).toy()
          }
        }
        .padding(.horizontal, size.width * 0.04)
        .padding(.top, unit * 0.32).padding(.bottom, unit * 0.45)
      }.frame(width: size.width, height: size.height)
    }
    .ignoresSafeArea().statusBarHidden().persistentSystemOverlays(.hidden)
    .buttonStyle(Pop()).foregroundStyle(Color.ink)
    .accessibilityAction(.escape, back)
    .onDisappear { IslandAudio.shared.stop() }
  }

  private func lesson(_ kind: SchoolGame, _ u: CGFloat) -> some View {
    let width = u * 3.96
    let shape = RoundedRectangle(cornerRadius: u * 0.42)
    let played = SchoolRecord(data: history).total(kind) > 0
    return Button {
      IslandAudio.shared.play("wood")
      game = kind
    } label: {
      VStack(spacing: u * 0.19) {
        ZStack {
          Image.lodge("LodgeScene\(kind.host.rawValue).jpg")
            .resizable().scaledToFill().frame(width: width, height: u * 3.33).clipped()
          SchoolFriend(animal: kind.host, side: u * 2.15).offset(y: u * 0.31)
          if played {
            Image(systemName: "star.fill").foregroundStyle(.yellow).shadow(radius: 2)
              .font(.system(size: u * 0.54)).offset(x: u * 1.37, y: -u * 1.12)
          }
        }
        Label(kind.title, systemImage: kind.symbol)
          .font(.system(size: u * 0.5, weight: .heavy, design: .rounded))
        Text(kind.subtitle).font(.system(size: max(13, u * 0.28), weight: .bold))
          .foregroundStyle(.secondary)
        Image(systemName: "play.fill").font(.system(size: u * 0.31, weight: .black))
          .frame(width: u * 1.55, height: u * 0.65).toy(true)
          .padding(.bottom, u * 0.26)
      }
      .frame(width: width).background(Color.biscuit).clipShape(shape)
      .overlay(shape.strokeBorder(.white, lineWidth: u * 0.075))
      .background(shape.fill(Color.orange.opacity(0.75)).offset(y: u * 0.09))
      .shadow(color: .black.opacity(0.13), radius: u * 0.1, y: u * 0.13)
    }.accessibilityLabel(kind.title).accessibilityHint(kind.subtitle)
      .accessibilityIdentifier("school-\(kind.rawValue)")
  }
}

private struct SchoolField: View {
  var body: some View {
    GeometryReader { geo in
      let w = geo.size.width
      let h = geo.size.height
      ZStack {
        LinearGradient(colors: [.sea, Color(red: 0.84, green: 0.99, blue: 0.95)],
                       startPoint: .top, endPoint: .bottom)
        ForEach(0..<4, id: \.self) { i in
          Image(systemName: "cloud.fill").foregroundStyle(.white.opacity(0.66))
            .font(.system(size: h * (i.isMultiple(of: 2) ? 0.12 : 0.085)))
            .position(x: w * [0.06, 0.29, 0.75, 0.97][i], y: h * [0.24, 0.13, 0.17, 0.32][i])
        }
        Ellipse().fill(Color(red: 0.41, green: 0.8, blue: 0.61))
          .frame(width: w * 1.5, height: h).position(x: w * 0.87, y: h * 1.02)
        Ellipse().fill(Color(red: 0.64, green: 0.88, blue: 0.38))
          .frame(width: w * 1.75, height: h).position(x: w * 0.12, y: h * 1.1)
        ForEach(0..<12, id: \.self) { i in
          Image(systemName: "camera.macro").foregroundStyle(i.isMultiple(of: 3) ? .yellow : .white)
            .font(.system(size: h * 0.032, weight: .black))
            .position(x: w * (CGFloat(i) + 0.48) / 12, y: h * (0.89 + CGFloat(i * 7 % 5) * 0.021))
        }
      }.frame(width: w, height: h).clipped()
    }.accessibilityHidden(true)
  }
}

private struct SchoolPlay: View {
  @Environment(Play.self) private var play
  @Environment(\.accessibilityReduceMotion) private var reduced
  @AppStorage("lodgeStegosaurus") private var stego = false
  @AppStorage(SchoolRecord.key) private var history = Data()
  @State private var round: SchoolRound
  @State private var number = 1
  @State private var retry = false
  let unit: CGFloat
  let leave: () -> Void

  init(game: SchoolGame, advanced: Bool, unit: CGFloat, leave: @escaping () -> Void) {
    _round = State(initialValue: SchoolRound(game, level: advanced ? 1 : 0))
    self.unit = unit
    self.leave = leave
  }

  private func name(_ animal: MeadowAnimal) -> String { animal.displayName(stego: stego) }
  private var instruction: String {
    if round.won {
      switch round.game {
      case .listen: return "顺序对啦！"
      case .hide: return "找到\(name(round.targets[0]))啦！"
      case .pairs: return "全都配成对啦！"
      }
    }
    switch round.game {
    case .listen:
      let rest = round.targets.dropFirst(round.done.count).map(name)
      return (retry ? "再找找，" : "") + (rest.count > 1 ? "先点" : "点一点") + rest.joined(separator: "，再点")
    case .hide:
      if round.studying { return "记住这些小伙伴，记好就点下面的按钮" }
      return retry ? "再看看，谁藏起来了？" : "谁藏起来了？在下面找一找"
    case .pairs:
      if round.mismatch { return "记住它们的位置，再试一次" }
      return round.open.isEmpty ? "翻两张牌，找一样的伙伴" : "再找一张\(name(round.cards[round.open[0]]))"
    }
  }

  private func speak() {
    IslandAudio.shared.stop()
    if !play.muted { IslandAudio.shared.say(instruction) }
  }

  private func feedback(_ good: Bool) {
    retry = !good
    if round.won {
      var record = SchoolRecord(data: history)
      record.add(round)
      history = record.data
      speak()
      IslandAudio.shared.play("win")
    } else {
      if round.game != .pairs { speak() }
      IslandAudio.shared.play(good ? "chime" : "wood")
    }
  }

  var body: some View {
    VStack(spacing: unit * 0.16) {
      HStack(spacing: unit * 0.12) {
        ForEach(1...3, id: \.self) { n in
          Image(systemName: n < number || (n == number && round.won) ? "star.fill" : "star")
            .foregroundStyle(n <= number ? Color.orange : Color.ink.opacity(0.55))
        }
      }.font(.system(size: unit * 0.32, weight: .black))
        .accessibilityElement(children: .ignore).accessibilityLabel("第\(number)轮，共三轮")
      Button(action: speak) {
        HStack {
          if !play.muted { Image(systemName: "speaker.wave.2.fill") }
          Text(instruction).lineLimit(1).minimumScaleFactor(0.62)
        }
        .font(.system(size: max(16, unit * 0.36), weight: .heavy, design: .rounded))
        .padding(.horizontal, unit * 0.4).frame(height: max(44, unit * 0.72)).toy()
      }.disabled(play.muted).accessibilityLabel(instruction)
      Spacer(minLength: 0)
      switch round.game {
      case .listen: listen
      case .hide: hide
      case .pairs: pairs
      }
      Spacer(minLength: 0)
      controls
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .onAppear { speak() }
    .onChange(of: play.muted) { if !play.muted { speak() } }
    .task(id: round.mismatch) {
      guard round.mismatch else { return }
      do { try await Task.sleep(for: .seconds(1.35)) } catch { return }
      round.cover()
    }
    .animation(reduced ? nil : .easeOut(duration: 0.18), value: round.won)
  }

  @ViewBuilder private var controls: some View {
    let height = max(44, unit * 0.75)
    HStack(spacing: unit * 0.34) {
      if round.won {
        Button {
          if number == 3 { leave() } else {
            number += 1
            retry = false
            round = SchoolRound(round.game, level: round.nextLevel)
            speak()
          }
        } label: {
          Label(number == 3 ? "完成啦，回幼儿园" : "下一轮",
                systemImage: number == 3 ? "star.fill" : "arrow.right.circle.fill")
            .padding(.horizontal, unit * 0.5).frame(height: height).toy(true)
        }
      } else if round.studying {
        Button {
          round.remembered()
          retry = false
          speak()
        } label: {
          Label("记住了", systemImage: "checkmark.circle.fill")
            .padding(.horizontal, unit * 0.56).frame(height: height).toy(true)
        }
      } else {
        Button {
          round.hint()
          retry = false
          speak()
        } label: {
          Label(round.game == .hide ? "再看一次" : "帮帮我", systemImage: "lightbulb.fill")
            .padding(.horizontal, unit * 0.44).frame(height: height).toy()
        }.disabled(round.mismatch)
      }
    }.font(.system(size: max(16, unit * 0.36), weight: .heavy, design: .rounded))
  }

  private var listen: some View {
    VStack(spacing: unit * 0.45) {
      HStack(spacing: unit * 0.17) {
        ForEach(round.targets.indices, id: \.self) { i in
          if i != 0 { Image(systemName: "arrow.right").font(.system(size: unit * 0.38, weight: .heavy)) }
          SchoolFriend(animal: round.targets[i], side: unit * 0.9)
            .padding(unit * 0.15).background(.white.opacity(0.84), in: Circle())
            .overlay {
              if i < round.done.count { check }
            }
        }
      }
      choices(round.friends)
    }
  }

  private var hide: some View {
    VStack(spacing: unit * 0.36) {
      HStack(spacing: unit * 0.32) {
        ForEach(round.friends) { animal in
          let visible = round.visibleFriends.contains(animal)
          ZStack {
            if visible {
              SchoolFriend(animal: animal, side: unit * 1.65)
            } else {
              Image(systemName: "questionmark").font(.system(size: unit * 0.96, weight: .black))
                .foregroundStyle(Color.caramel)
            }
          }.frame(width: unit * 2, height: unit * 2)
            .background(visible ? Color.white.opacity(0.8) : Color.yellow, in: Circle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(visible ? name(animal) : "藏起来了")
        }
      }
      if !round.studying && !round.won { choices(round.options) }
    }
  }

  private func choices(_ animals: [MeadowAnimal]) -> some View {
    let size = min(round.game == .listen ? 3.2 : 2.25, 11.4 / CGFloat(animals.count)) * unit
    return HStack(spacing: unit * 0.26) {
      ForEach(animals) { animal in
        let found = round.done.contains(animal)
        let guide = round.guided.contains(animal.rawValue)
        Button {
          guard !round.won && !round.done.contains(animal) else { return }
          let correct = round.choose(animal)
          feedback(correct)
        } label: {
          VStack(spacing: 0) {
            SchoolFriend(animal: animal, side: size * 0.75)
            Text(name(animal)).font(.system(size: max(13, size * 0.13), weight: .heavy))
          }.frame(width: size, height: size)
            .background(tile(size, guide: guide, revealed: true))
            .overlay(alignment: .topTrailing) { if found { check } else if guide { hand } }
        }.disabled(found || round.won)
          .accessibilityLabel(name(animal)).accessibilityHint(guide ? "点这里" : "")
      }
    }
  }

  private var check: some View {
    Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.meadow, .white)
      .font(.system(size: unit * 0.57, weight: .bold))
  }
  private var hand: some View {
    Image(systemName: "hand.point.down.fill").foregroundStyle(Color.caramel)
      .font(.system(size: unit * 0.55, weight: .bold)).offset(y: -unit * 0.18)
  }
  private func tile(_ size: CGFloat, guide: Bool, revealed: Bool) -> some View {
    let shape = RoundedRectangle(cornerRadius: size * 0.17)
    return shape.fill(revealed ? Color.biscuit : Color(red: 0.14, green: 0.54, blue: 0.68))
      .overlay(shape.strokeBorder(guide ? .yellow : .white, lineWidth: size * (guide ? 0.055 : 0.027)))
      .shadow(color: .black.opacity(0.17), radius: 3, y: size * 0.04)
  }

  private var pairs: some View {
    let columns = round.cards.count / 2
    let side = unit * 2.38
    return VStack(spacing: unit * 0.18) {
      ForEach(0..<2, id: \.self) { row in
        HStack(spacing: unit * 0.24) {
          ForEach(0..<columns, id: \.self) { col in
            card(row * columns + col, side: side)
          }
        }
      }
    }
  }
  private func card(_ i: Int, side: CGFloat) -> some View {
    let matched = round.matched.contains(i)
    let up = matched || round.open.contains(i)
    let guide = round.guided.contains(i)
    return Button {
      guard round.flip(i) else { return }
      if round.won { feedback(true) } else {
        IslandAudio.shared.play(round.matched.contains(i) ? "chime" : "tap")
      }
    } label: {
      ZStack {
        if up {
          SchoolFriend(animal: round.cards[i], side: side * 0.79)
        } else {
          RoundedRectangle(cornerRadius: side * 0.13)
            .strokeBorder(.white.opacity(0.65), style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
            .padding(side * 0.07)
          Image(systemName: "pawprint.fill").font(.system(size: side * 0.42))
            .foregroundStyle(.white).rotationEffect(.degrees(-12))
        }
      }
      .frame(width: side, height: side).background(tile(side, guide: guide, revealed: up))
      .overlay(alignment: .topTrailing) { if matched { check } else if guide { hand } }
      .animation(reduced ? nil : .easeOut(duration: 0.16), value: up)
    }
    .disabled(up || round.mismatch)
    .accessibilityLabel("第\(i+1)张，" + (up ? name(round.cards[i]) : "翻牌"))
    .accessibilityValue(matched ? "已配对" : (guide ? "点这里" : ""))
  }
}
