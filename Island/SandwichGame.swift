import SwiftUI

struct SandwichGame: View {
  @Environment(Play.self) private var play
  @Environment(\.accessibilityReduceMotion) private var reduced
  @State private var game: Lunch
  @State private var dragFood: (Produce, CGPoint)?
  @State private var stroke = KitchenStroke()
  @State private var motion: CookingMotion?
  @State private var mistake: Produce?
  @State private var showHint = false
  @State private var reaction = 0
  @State private var custom = false
  @State private var choosing = false
  @State private var basket: [Produce] = []
  let hard: Bool
  let level: Int

  init(hard: Bool, level: Int, ingredients: [Produce] = []) {
    self.hard = hard
    self.level = level
    _game = State(
      initialValue: Lunch(dish: .pizza, ingredients: ingredients) ?? Lunch(number: level))
  }

  private var instruction: String {
    switch game.step {
    case .pick:
      if game.cooked == 2 { return "加最后一味" }
      if game.recipe.ordered { return "从左往右选" }
      return "找一找食材"
    case .prepare(let food, let move): return move.title + food.name
    case .cook(let move): return move.title
    case .serve: return "上餐"
    case .done: return custom ? "再配一份" : play.nextTitle("下一份")
    }
  }

  var body: some View {
    GeometryReader { area in
      let w = min(area.size.width, area.size.height * 2.75)
      let h = min(area.size.height, w * 0.56)
      let s = min(w / 720, h / 300)
      let center = CGRect(x: w * 0.26, y: 0, width: w * 0.46, height: h)
      ZStack {
        KitchenCounter()
          .allowsHitTesting(false)
        customer(w, h, s)
        pantry(w, h, s, center)
        if choosing {
          VStack(spacing: 16 * s) {
            Text("挑两样，做" + game.recipe.dish.title)
              .font(.system(size: 20 * s, weight: .heavy)).foregroundStyle(Color.ink)
            HStack(spacing: 10 * s) {
              ForEach(0..<2, id: \.self) { index in
                ZStack {
                  Circle().fill(Color.biscuit)
                  if basket.indices.contains(index) {
                    MarketFood(food: basket[index], size: 74 * s)
                  } else {
                    Image(systemName: "plus").font(.largeTitle).foregroundStyle(Color.meadow)
                  }
                }.frame(width: 85 * s, height: 85 * s)
              }
            }
            Button {
              guard let next = Lunch(dish: game.recipe.dish, ingredients: basket) else { return }
              game = next
              choosing = false
              motion = nil
              custom = true
              showHint = false
              play.tell("来做自己的配方！")
            } label: {
              Text("开始做").frame(width: 130 * s, height: 48 * s).toy(true)
            }.disabled(basket.count != 2).opacity(basket.count == 2 ? 1 : 0.5)
          }.position(x: center.midX, y: center.midY)
        } else {
          cookingArea(center, s)
        }
        if game.won || custom {
          Button {
            if custom || choosing {
              play.advance()
            } else {
              basket = []
              choosing = true
              motion = nil
              play.tell("从右边选两样喜欢的食材")
            }
          } label: {
            Text(custom || choosing ? play.nextTitle("下一份") : "自由配菜")
              .font(.system(size: 17 * s, weight: .bold)).frame(
                width: 130 * s, height: max(44, 44 * s)
              ).toy()
          }.position(x: w * 0.135, y: h * 0.19)
        }
        if let (food, location) = dragFood {
          MarketFood(food: food, size: 94 * s)
            .shadow(color: .black.opacity(0.24), radius: 5 * s, y: 9 * s)
            .position(location).allowsHitTesting(false)
        }
      }
      .frame(width: w, height: h)
      .coordinateSpace(name: "kitchen")
      .position(x: area.size.width / 2, y: area.size.height / 2)
    }
    .task(id: reaction) {
      guard mistake != nil else { return }
      do { try await Task.sleep(for: .milliseconds(620)) } catch { return }
      mistake = nil
    }
    .task(id: motion?.start) {
      guard let motion else { return }
      do { try await Task.sleep(for: .seconds(motion.duration)) } catch { return }
      self.motion = nil
    }
  }

  @ViewBuilder private func customer(_ w: CGFloat, _ h: CGFloat, _ s: CGFloat) -> some View {
    let size = min(w * 0.25, h * 0.57)
    KitchenGuest(
      level: level, size: size, reduced: reduced, excited: game.won || motion != nil,
      confused: mistake != nil, served: game.won
    )
    .position(x: w * 0.135, y: h * 0.68)
    .accessibilityHidden(true)
    if !game.won && !custom && !choosing {
      KitchenOrder(game: game, scale: s, highlight: showHint || !hard)
        .frame(width: w * 0.245, height: h * 0.335)
        .position(x: w * 0.135, y: h * 0.187)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
          game.recipe.dish.title + "，" + game.recipe.foods.map(\.name).joined(separator: "、"))
    }
  }

  private func pantry(_ w: CGFloat, _ h: CGFloat, _ s: CGFloat, _ center: CGRect) -> some View {
    let d = min(w * 0.115, h * 0.267)
    return VStack(spacing: 7 * s) {
      ForEach(0..<3, id: \.self) { row in
        HStack(spacing: 7 * s) {
          ForEach(0..<2, id: \.self) { column in
            ingredient(Produce.allCases[row * 2 + column], d, s, center)
          }
        }
      }
    }
    .padding(9 * s)
    .background {
      let frame = RoundedRectangle(cornerRadius: 24 * s)
      frame.fill(Color(kitchen: 0x9f522e)).offset(y: 6 * s)
      frame.fill(
        LinearGradient(
          colors: [Color(kitchen: 0xffd078), Color(kitchen: 0xd77d3a)],
          startPoint: .top, endPoint: .bottom))
      frame.strokeBorder(Color(kitchen: 0xffdea5), lineWidth: 3 * s)
    }
    .shadow(color: Color.brown.opacity(0.28), radius: 5 * s, y: 7 * s)
    .position(x: w * 0.855, y: h * 0.49)
  }

  private func ingredient(_ food: Produce, _ d: CGFloat, _ s: CGFloat, _ center: CGRect)
    -> some View
  {
    let used = choosing ? basket.contains(food) : game.prepared.contains(food)
    let active = game.available.contains(food) && (!hard || showHint)
    let shape = RoundedRectangle(cornerRadius: 16 * s)
    return Button {
      choose(food)
    } label: {
      ZStack {
        shape.fill(Color(kitchen: 0xad592c))
        shape.fill(
          LinearGradient(
            colors: [Color(kitchen: 0xffdfa8), Color(kitchen: 0xfff3cd)],
            startPoint: .top, endPoint: .bottom)
        ).padding(.top, 4 * s)
        MarketFood(food: food, size: d * 0.82)
          .shadow(color: Color.brown.opacity(0.32), radius: 2 * s, y: 4 * s)
          .opacity(used || dragFood?.0 == food ? 0.38 : 1)
          .offset(y: 2 * s)
        if used {
          Image(systemName: "checkmark.circle.fill")
            .font(.system(size: d * 0.35, weight: .heavy)).foregroundStyle(.white, Color.meadow)
            .offset(x: d * 0.29, y: d * 0.29)
        }
        if active || mistake == food {
          shape.strokeBorder(
            mistake == food ? Color(kitchen: 0xeb6438) : Color.meadow,
            lineWidth: 4 * s)
        }
      }
      .frame(width: d, height: d)
      .contentShape(Rectangle())
      .rotationEffect(.degrees(!reduced && mistake == food ? 8 : 0))
      .animation(reduced ? nil : .spring(duration: 0.26, bounce: 0.45), value: mistake)
    }
    .accessibilityLabel("拿" + food.name)
    .accessibilityValue(used ? "已经放好" : active ? "订单需要" : "")
    .disabled(!choosing && (game.won || used))
    .simultaneousGesture(
      DragGesture(minimumDistance: 12, coordinateSpace: .named("kitchen"))
        .onChanged { dragFood = (food, $0.location) }
        .onEnded { drag in
          dragFood = nil
          if center.insetBy(dx: -16 * s, dy: 0).contains(drag.location) { choose(food) }
        })
  }

  private func cookingArea(_ area: CGRect, _ s: CGFloat) -> some View {
    let w = area.width
    let h = area.height
    let workHeight = h - max(58, 65 * s)
    let target = dragFood.map { area.contains($0.1) } ?? false
    return ZStack {
      RoundedRectangle(cornerRadius: 28 * s)
        .strokeBorder(
          target ? Color.meadow : .clear,
          style: StrokeStyle(lineWidth: 4 * s, dash: [8 * s, 6 * s])
        )
        .frame(width: w, height: workHeight)
        .position(x: area.midX, y: workHeight / 2)
      KitchenWorktop(
        game: game, motion: motion, reduced: reduced, stroke: stroke,
        size: CGSize(width: w, height: workHeight), scale: s
      )
      .frame(width: w, height: workHeight)
      .contentShape(Rectangle())
      .gesture(workGesture(s))
      .position(x: area.midX, y: workHeight / 2 + 4 * s)
      actionButton(s)
        .position(x: area.midX, y: h - max(33, 35 * s))
    }
  }

  private func actionButton(_ s: CGFloat) -> some View {
    let symbol =
      game.won ? "arrow.right.circle.fill" : game.step.move?.symbol ?? "hand.point.right.fill"
    return Button {
      if game.won && custom {
        basket = []
        choosing = true
      } else if game.won {
        play.advance()
      } else if game.step == .pick {
        hint()
      } else {
        perform()
      }
    } label: {
      HStack(spacing: 10 * s) {
        Image(systemName: symbol)
          .font(.system(size: 23 * s, weight: .heavy))
        Text(instruction).font(.system(size: max(16, 19 * s), weight: .heavy, design: .rounded))
        if game.step == .pick, let next = game.available.first, showHint || !hard {
          MarketFood(food: next, size: 36 * s)
        }
        if case .cook(let move) = game.step, move != .roll {
          HStack(spacing: 3 * s) {
            ForEach(0..<2, id: \.self) { n in
              Circle().strokeBorder(Color.caramel, lineWidth: 1.6 * s)
                .background(Circle().fill(n <= game.cooked ? Color.caramel : Color.clear))
                .frame(width: 9 * s, height: 9 * s)
            }
          }
        }
      }
      .padding(.horizontal, 18 * s)
      .frame(height: max(46, 49 * s))
      .toy(game.step != .pick)
    }
    .accessibilityLabel(instruction)
    .accessibilityHint(game.step == .pick ? "提示下一步" : "")
  }

  private func workGesture(_ s: CGFloat) -> some Gesture {
    DragGesture(minimumDistance: 0)
      .onChanged { drag in
        stroke.update(drag)
        motion = nil
      }
      .onEnded { drag in
        stroke.update(drag)
        defer { stroke = KitchenStroke() }
        guard let move = game.step.move else {
          if !game.won { hint() }
          return
        }
        if move.accepts(
          dx: drag.translation.width, dy: drag.translation.height,
          travel: stroke.travel, minimum: 22 * s)
        {
          perform()
        } else {
          play.tell("顺着箭头动一动，也能点一下")
        }
      }
  }

  private func hint() {
    showHint = true
    if let next = game.available.first {
      play.tell("试试右边的" + next.name, sound: "chime")
    } else {
      play.tell("点中间，" + instruction)
    }
  }

  private func choose(_ food: Produce) {
    if choosing {
      if let index = basket.firstIndex(of: food) {
        basket.remove(at: index)
      } else if basket.count < 2 {
        basket.append(food)
      } else {
        play.tell("先点一下选过的食材，再换一个")
        return
      }
      IslandAudio.shared.play("tap")
      return
    }
    guard game.step == .pick else {
      if !game.won { hint() }
      return
    }
    guard game.choose(food) else {
      mistake = food
      reaction += 1
      showHint = true
      if let next = game.available.first {
        play.tell("再看看订单，试试" + next.name, sound: "bubble")
      }
      return
    }
    showHint = false
    motion = nil
    mistake = nil
    play.tell("顺着箭头" + instruction, sound: "wood")
  }

  private func perform() {
    guard let move = game.step.move, play.stage == level else { return }
    let previous = game
    guard game.perform(move) else { return }
    if !reduced {
      motion = CookingMotion(previous: previous, start: Date(), from: stroke.progress(move))
    }
    if game.won {
      if !custom { play.complete() }
      play.tell("真好吃！谢谢小厨师", sound: "win")
    } else {
      let sound: String
      switch move {
      case .rinse, .pour: sound = "water"
      case .stir, .shake: sound = "bubble"
      case .bake, .flip, .toss: sound = "chime"
      default: sound = "wood"
      }
      play.tell(game.step == .serve ? "做好啦，端给客人吧" : "接下来，" + instruction, sound: sound)
    }
  }
}

private struct KitchenStroke {
  var last: CGPoint?
  var travel = 0.0
  var delta = CGSize.zero
  mutating func update(_ touch: DragGesture.Value) {
    let previous = last ?? touch.startLocation
    travel += hypot(previous.x - touch.location.x, previous.y - touch.location.y)
    last = touch.location
    delta = touch.translation
  }

  func progress(_ action: KitchenMove?) -> CGFloat {
    let distance: CGFloat
    switch action {
    case .slice, .peel: distance = max(0, delta.height)
    case .stir, .shake, .bake: distance = travel * 0.53
    case .toss, .flip: distance = max(0, -delta.height)
    case .serve: distance = max(0, -delta.width)
    default: distance = abs(delta.width)
    }
    return min(1, distance / 145)
  }
}

private struct CookingMotion {
  let previous: Lunch
  let start: Date
  let from: CGFloat
  var duration: Double { previous.step == .serve ? 1.15 : 0.39 }
}

private struct KitchenWorktop: View {
  let game: Lunch
  let motion: CookingMotion?
  let reduced: Bool
  let stroke: KitchenStroke
  let size: CGSize
  let scale: CGFloat

  var body: some View {
    TimelineView(.animation(minimumInterval: 1 / 60, paused: reduced)) { clock in
      let t =
        reduced ? 0 : clock.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 60)
      let shown = motion?.previous ?? game
      let progress = fraction(clock.date)
      let serve = shown.step == .serve ? min(1, progress * 1.65) : 0
      let bite = max(0, (progress - 0.61) / 0.39)
      ZStack {
        if game.won && motion == nil {
          served
        } else {
          KitchenStation(game: shown, amount: progress, time: t)
            .shadow(color: Color.brown.opacity(0.38), radius: 6 * scale, y: 8 * scale)
            .scaleEffect(1 - serve * 0.63)
            .offset(x: -size.width * 0.77 * serve, y: size.height * 0.46 * serve)
          if shown.step == .serve, bite > 0, let first = game.prepared.first {
            let bounce = sin(bite * .pi)
            let dx = size.width * (-0.77 + 0.07 * bounce)
            let dy = size.height * (0.46 - 0.2 * bite - 0.06 * bounce)
            MarketFood(food: first, size: 32 * scale)
              .scaleEffect(bounce)
              .offset(x: dx, y: dy)
              .allowsHitTesting(false)
          }
        }
        if stroke.last == nil && motion == nil && !game.won {
          guide(t)
        }
      }
    }
  }

  private func fraction(_ date: Date) -> CGFloat {
    if let motion {
      let elapsed = min(1, max(0, date.timeIntervalSince(motion.start) / motion.duration))
      let eased = elapsed * elapsed * (3 - 2 * elapsed)
      let start = motion.previous.step == .serve ? min(0.6, motion.from) : motion.from
      return start + (1 - start) * eased
    }
    let drag = stroke.progress(game.step.move)
    return game.step == .serve ? min(0.6, drag) : drag
  }

  private var served: some View {
    ZStack {
      KitchenStation(game: game, amount: 0, time: 0)
        .shadow(color: Color.brown.opacity(0.3), radius: 4 * scale, y: 5 * scale)
        .scaleEffect(0.37)
        .offset(x: -size.width * 0.77, y: size.height * 0.46)
      VStack(spacing: 8 * scale) {
        HStack(spacing: 6 * scale) {
          ForEach(0..<3, id: \.self) { n in
            Art("star", (n == 1 ? 78 : 60) * scale)
              .offset(y: n == 1 ? -10 * scale : 0)
              .rotationEffect(.degrees(Double(n - 1) * 16))
          }
        }
        Text(game.recipe.dish.title + "做好啦")
          .font(.system(size: 22 * scale, weight: .heavy, design: .rounded))
          .foregroundStyle(Color.caramel)
      }
    }
  }

  private func guide(_ time: Double) -> some View {
    let move = game.step.move
    let wave = reduced ? 0 : sin(time * 4)
    let x: CGFloat = move == .serve ? -0.37 : 0.35
    let horizontal = move == nil || move == .serve || move?.symbol == "arrow.left.and.right"
    let arrow = move?.symbol ?? "hand.point.right.fill"
    let distance = CGFloat(wave) * 6 * scale
    let dx = size.width * x + (horizontal ? distance : 0)
    let dy = -size.height * 0.31 + (horizontal ? 0 : distance)
    let angle: Double = arrow == "arrow.clockwise" ? wave * 32 : 0
    return Image(systemName: arrow)
      .font(.system(size: 24 * scale, weight: .black))
      .foregroundStyle(Color.meadow)
      .frame(width: 44 * scale, height: 44 * scale)
      .background(.white, in: Circle())
      .shadow(color: Color.brown.opacity(0.21), radius: 3 * scale, y: 3 * scale)
      .rotationEffect(.degrees(angle))
      .offset(x: dx, y: dy)
      .accessibilityHidden(true)
  }
}

private struct KitchenGuest: View {
  let level: Int
  let size: CGFloat
  let reduced: Bool
  let excited: Bool
  let confused: Bool
  let served: Bool

  var body: some View {
    TimelineView(.animation(minimumInterval: 1 / 60, paused: reduced)) { clock in
      let t =
        reduced ? 0 : clock.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 60)
      let phase = t * (excited ? 6 : 1.8)
      let bounce = served ? abs(sin(phase)) * size * 0.07 : sin(phase) * size * 0.012
      let look = confused ? 0.4 * sin(t * 17) : 0.18 + 0.06 * sin(phase)
      let tilt = confused ? -0.18 : (excited ? 0.1 : 0.025) * sin(phase)
      ZStack {
        Ellipse().fill(Color.brown.opacity(0.25))
          .frame(width: size * 0.78, height: size * 0.17)
          .offset(y: size * 0.40)
        LiveToy(
          ["bunny", "chick", "dino0", "dino1", "dino3", "dino2"][level % 6],
          size: size, motion: phase, turn: look, tilt: tilt, active: excited
        )
        .offset(y: -bounce)
        if served || confused {
          Image(systemName: served ? "heart.fill" : "questionmark.circle.fill")
            .font(.system(size: size * 0.23, weight: .heavy))
            .foregroundStyle(served ? Color(kitchen: 0xe94658) : Color.caramel)
            .shadow(color: .white, radius: 2)
            .offset(x: size * 0.34, y: -size * 0.29 - bounce)
        }
      }
    }.frame(width: size, height: size)
  }
}

private struct KitchenOrder: View {
  let game: Lunch
  let scale: CGFloat
  let highlight: Bool

  var body: some View {
    let s = scale
    let size = game.recipe.foods.count == 4 ? 34 * s : 44 * s
    return VStack(spacing: 2 * s) {
      HStack(spacing: 0) {
        KitchenStation(game: game, amount: 0, time: 0, preview: true).frame(
          width: 65 * s, height: 42 * s)
        Text(game.recipe.dish.title)
          .font(.system(size: 18 * s, weight: .heavy, design: .rounded))
          .lineLimit(1).minimumScaleFactor(0.75)
          .foregroundStyle(Color.caramel)
      }
      HStack(spacing: 4 * s) {
        ForEach(game.recipe.foods, id: \.self) { food in
          let used = game.prepared.contains(food)
          let wanted = highlight && game.available.contains(food)
          MarketFood(food: food, size: size)
            .opacity(used ? 0.5 : 1)
            .background(Circle().fill(wanted ? Color(kitchen: 0xffedac) : Color.clear))
            .overlay(alignment: .bottomTrailing) {
              if used {
                Image(systemName: "checkmark.circle.fill")
                  .font(.system(size: 17 * s)).foregroundStyle(.white, Color.meadow)
              }
            }
        }
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background {
      ZStack(alignment: .bottom) {
        RoundedRectangle(cornerRadius: 7 * s)
          .fill(.white).frame(width: 25 * s, height: 25 * s)
          .rotationEffect(.degrees(45)).offset(y: 7 * s)
        RoundedRectangle(cornerRadius: 21 * s).fill(.white)
      }
      .shadow(color: Color.brown.opacity(0.22), radius: 4 * s, y: 4 * s)
    }
  }
}

private struct KitchenCounter: View {
  var body: some View {
    GeometryReader { proxy in
      let w = proxy.size.width
      let h = proxy.size.height
      let plank = RoundedRectangle(cornerRadius: h * 0.084)
      ZStack {
        plank.fill(Color(kitchen: 0xaf6339)).offset(y: h * 0.018)
        plank.fill(
          LinearGradient(
            colors: [Color(kitchen: 0xffe9bf), Color(kitchen: 0xffc588)],
            startPoint: .top, endPoint: .bottom))
        Canvas { context, size in
          for n in 1..<6 {
            let y = size.height * CGFloat(n) / 6
            let line = CGRect(x: 0, y: y, width: size.width, height: 1.4)
            context.fill(Path(line), with: .color(Color.brown.opacity(0.12)))
            context.fill(Path(line.offsetBy(dx: 0, dy: 1.4)), with: .color(.white.opacity(0.43)))
          }
          for i in 0..<34 {
            let x = w * CGFloat((i * 83) % 100) / 100
            let y = h * CGFloat((i * 71) % 100) / 100
            let grain = CGRect(x: x, y: y, width: w * CGFloat(i % 3 + 1) / 18, height: 2)
            context.fill(
              Path(roundedRect: grain, cornerRadius: 1), with: .color(Color.brown.opacity(0.09)))
          }
        }.clipShape(plank)
        plank.strokeBorder(.white.opacity(0.5), lineWidth: h * 0.012)
        let cloth = RoundedRectangle(cornerRadius: h * 0.085)
        cloth.fill(Color(kitchen: 0x57bbb1)).offset(y: h * 0.015)
          .frame(width: w * 0.447, height: h * 0.94)
        cloth.fill(
          LinearGradient(
            colors: [Color(kitchen: 0xbff4e9), Color(kitchen: 0x85ded0)],
            startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .frame(width: w * 0.447, height: h * 0.94)
        .overlay {
          cloth.inset(by: h * 0.02)
            .strokeBorder(
              .white.opacity(0.8), style: StrokeStyle(lineWidth: h * 0.006, dash: [8, 6]))
        }
      }
    }
    .shadow(color: Color.brown.opacity(0.19), radius: 6, y: 5)
    .accessibilityHidden(true)
  }
}
