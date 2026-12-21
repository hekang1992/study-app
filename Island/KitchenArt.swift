import SwiftUI

extension Color {
  init(kitchen rgb: Int) {
    self.init(
      red: Double((rgb >> 16) & 255) / 255,
      green: Double((rgb >> 8) & 255) / 255, blue: Double(rgb & 255) / 255)
  }
}

// Draw produce and the matching cut pieces with the same palette at any scale.
// Whole vegetables use a 100 x 100 coordinate space centred on the origin.
struct MarketFood: View {
  let food: Produce
  let size: CGFloat
  var body: some View {
    Canvas { context, bounds in
      context.translateBy(x: bounds.width / 2, y: bounds.height / 2)
      KitchenPainter(g: context).food(food, 0, 0, bounds.width)
    }
    .frame(width: size, height: size)
    .accessibilityHidden(true)
  }
}

private struct KitchenPainter {
  var g: GraphicsContext

  func local(_ x: CGFloat, _ y: CGFloat, _ scale: CGFloat = 1, _ angle: Double = 0) -> Self {
    var copy = self
    copy.g.translateBy(x: x, y: y)
    copy.g.rotate(by: .degrees(angle))
    copy.g.scaleBy(x: scale, y: scale)
    return copy
  }

  func shade(_ path: Path, _ light: Int, _ dark: Int) {
    let box = path.boundingRect
    let gradient = Gradient(colors: [Color(kitchen: light), Color(kitchen: dark)])
    g.fill(
      path,
      with: .linearGradient(
        gradient,
        startPoint: CGPoint(x: box.minX + box.width * 0.3, y: box.minY),
        endPoint: CGPoint(x: box.maxX - box.width * 0.2, y: box.maxY)))
  }

  func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ a: Int, _ b: Int? = nil) {
    let path = Path(ellipseIn: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h))
    if let b { shade(path, a, b) } else { g.fill(path, with: .color(Color(kitchen: a))) }
  }

  func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ a: Int, _ b: Int)
  {
    shade(
      Path(roundedRect: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h), cornerRadius: r),
      a, b)
  }

  func polygon(_ pairs: [CGFloat], _ a: Int, _ b: Int) {
    var p = Path()
    p.move(to: CGPoint(x: pairs[0], y: pairs[1]))
    for i in stride(from: 2, to: pairs.count, by: 2) {
      p.addLine(to: CGPoint(x: pairs[i], y: pairs[i + 1]))
    }
    p.closeSubpath()
    shade(p, a, b)
  }

  func food(
    _ food: Produce, _ x: CGFloat, _ y: CGFloat, _ d: CGFloat,
    _ angle: Double = 0, cut: Bool = false
  ) {
    let p = local(x, y, d / 100, angle)
    switch food {
    case .tomato:
      p.oval(0, 6, 88, 77, 0xff8053, 0xc92926)
      if cut {
        p.oval(0, 4, 76, 65, 0xffb96f, 0xff6655)
        for n in 0..<4 {
          let q = p.local(0, 4, 1, Double(n) * 90)
          q.oval(0, 18, 29, 20, 0xff7045, 0xe33720)
          q.oval(0, 17, 6, 9, 0xffe593)
        }
      } else {
        for n in 0..<5 {
          let q = p.local(0, -23, 1, Double(n) * 72)
          q.oval(0, -11, 12, 29, 0x9acf43, 0x277942)
        }
        p.local(-24, -7, 1, 30).oval(0, 0, 10, 17, 0xffd2a0)
      }
    case .corn:
      if cut {
        for (x, y) in [(-17, -17), (18, -16), (0, 15)] {
          p.box(CGFloat(x), CGFloat(y), 36, 35, 12, 0xffed65, 0xf2990e)
        }
      } else {
        let q = p.local(0, 0, 1, 30)
        q.oval(0, -3, 55, 87, 0xffcd27, 0xda8117)
        for i in -2...2 {
          for j in -1...1 {
            q.box(CGFloat(j * 16), CGFloat(i * 15) - 5, 15, 14, 5, 0xffef76, 0xffb609)
          }
        }
        for sign: CGFloat in [-1, 1] {
          q.local(sign * 16, 23, 1, Double(sign) * 28).oval(0, 0, 21, 55, 0xace84c, 0x279442)
        }
      }
    case .broccoli:
      p.box(0, 19, 25, 51, 10, 0xb7ed74, 0x59a944)
      for n in [-1, 1] {
        p.local(0, 22, 1, Double(n) * 47).box(0, -14, 14, 39, 6, 0xadea65, 0x5eac36)
      }
      for n in -1...1 {
        let x = CGFloat(n * 22)
        let y: CGFloat = n == 0 ? -21 : -6
        p.oval(x, y, 46, 44, 0x89d849, 0x137343)
        p.oval(x - 8, y - 6, 18, 16, 0x9fe856, 0x50ac3d)
        p.oval(x + 5, y - 9, 15, 15, 0x8cde53, 0x54b347)
      }
    case .carrot:
      if cut {
        p.oval(0, 0, 86, 85, 0xffba38, 0xea6117)
        p.oval(0, -3, 67, 65, 0xffda64, 0xff9032)
        p.oval(0, 0, 34, 34, 0xff8223)
      } else {
        let q = p.local(0, 2, 1, 36)
        for a in [-33.0, 0, 33] {
          q.local(0, -21, 1, a).oval(0, -14, 16, 34, 0x97df52, 0x399039)
        }
        q.polygon([-30, -12, 30, -12, 6, 40, 0, 45, -7, 40], 0xffae21, 0xe15818)
        q.oval(0, -13, 60, 31, 0xffc73a, 0xff9616)
        q.box(-15, 1, 15, 4, 2, 0xf97918, 0xe67011)
        q.box(9, 16, 12, 4, 2, 0xf67c15, 0xe76912)
      }
    case .mushroom:
      p.box(0, 17, 34, 55, 14, 0xd6a471, 0xffefc0)
      p.oval(0, -10, 90, 45, 0x8a432c, 0xc17744)
      var crown = Path()
      crown.move(to: CGPoint(x: -45, y: 0))
      crown.addCurve(
        to: CGPoint(x: 45, y: 0), control1: CGPoint(x: -42, y: -60),
        control2: CGPoint(x: 42, y: -60))
      crown.addQuadCurve(to: CGPoint(x: -45, y: 0), control: CGPoint(x: 0, y: 13))
      p.shade(crown, cut ? 0xffedc6 : 0xf7b168, cut ? 0xe6b879 : 0xa75231)
      p.local(-21, -26, 1, -35).oval(0, 0, 19, 9, 0xffda97)
    case .cheese:
      if cut {
        for i in -1...1 {
          p.local(CGFloat(i * 20), 0, 1, 24).box(0, 0, 17, 62, 6, 0xffed81, 0xffac14)
        }
      } else {
        p.polygon([-41, 2, 15, -36, 43, -9, 43, 27, -41, 35], 0xffdf42, 0xf09009)
        p.polygon([-41, 2, 15, -36, 43, -9, 9, 14], 0xfff78d, 0xffd545)
        p.polygon([-41, 2, 9, 14, 9, 43, -41, 35], 0xffdf44, 0xffb313)
        p.oval(8, -11, 17, 10, 0xf5ac16)
        p.oval(-25, 21, 14, 14, 0xf3990d)
        p.oval(26, 20, 10, 13, 0xe98604)
      }
    }
  }

  func board() {
    box(0, 7, 292, 178, 32, 0xc57538, 0x9e5027)
    box(0, 0, 292, 176, 32, 0xffdb91, 0xefaa58)
    for i in -3...3 {
      box(0, CGFloat(i * 21), 281, 2, 1, 0xeaa65c, 0xffde9d)
    }
    box(-123, 0, 14, 51, 7, 0xa85835, 0xc9793c)
  }

  func prep(_ item: Produce, _ action: KitchenMove, _ amount: CGFloat, _ time: Double) {
    let dx = (amount - 0.5) * 120
    board()
    if action == .rinse {
      oval(0, 10, 232, 145, 0xf5fffe, 0x3e9daf)
      oval(0, 9, 218, 125, 0x3697bb, 0x96e7f2)
      food(item, dx, 4, 107, Double(dx) / 3)
      for i in 0..<12 {
        let angle = Double(i) * 2.4 + time
        oval(
          cos(angle) * 92, 8 + sin(angle) * 44, CGFloat(5 + i % 3 * 3), CGFloat(5 + i % 3 * 3),
          0xffffff, 0xa7f4ff)
      }
      return
    }
    if action == .grate {
      box(0, 8, 197, 116, 18, 0x697579, 0x4d6869)
      box(0, 3, 197, 116, 18, 0xffffff, 0xb1cfd1)
      for j in -2...2 {
        for i in -4...4 { oval(CGFloat(i * 20), CGFloat(j * 21), 10, 7, 0x48636c, 0xbfd1cd) }
      }
    }
    let processed = max(0, (amount - 0.5) * 2)
    if processed < 0.96 {
      let x = action == .grate ? dx : 0
      food(item, x, 6, 133 - 85 * processed)
    }
    if processed > 0 {
      for i in -1...1 {
        food(
          item, CGFloat(i) * 78 * processed, 20 + CGFloat(i * i) * 9, 77 * processed,
          Double(i * 18), cut: true)
      }
    }
    switch action {
    case .slice:
      let blade = local(37, -55 + amount * 98, 1, -13)
      blade.box(49, 0, 91, 23, 11, 0x53d4be, 0x0a837e)
      blade.box(-21, 0, 92, 34, 11, 0x99b8c4, 0xf8ffff)
      blade.box(-23, 12, 78, 4, 2, 0xf5ffff, 0xffffff)
      blade.oval(79, -1, 8, 8, 0xcdffff)
    case .peel:
      for sign: CGFloat in [-1, 1] {
        local(sign * (24 + amount * 44), 10 + amount * 43, 1, Double(sign) * (-17 - amount * 52))
          .oval(0, 0, 23, 85, 0xb6e74c, 0x449637)
      }
    case .separate:
      for sign: CGFloat in [-1, 1] {
        local(sign * (39 + amount * 57), 0, 1, Double(sign) * (-50))
          .oval(0, 0, 32, 45, 0xa6e843, 0x268547)
      }
    default: break
    }
  }

  func dough(_ amount: CGFloat) {
    board()
    oval(0, 12, 135 + amount * 95, 111 + amount * 39, 0xf9b75a, 0xc57b36)
    oval(0, 6, 135 + amount * 95, 111 + amount * 39, 0xffefbe, 0xffce77)
    let pin = local((amount - 0.5) * 172, 0, 1, 6)
    pin.box(0, 0, 16, 185, 8, 0x8f442d, 0xb66b37)
    pin.box(0, 0, 41, 122, 12, 0xa85727, 0xd99039)
    pin.box(-5, -2, 20, 119, 8, 0xffcc72, 0xe69142)
  }

  func vessel(_ dish: KitchenDish, served: Bool) {
    if served || dish == .pizza || dish == .noodles {
      oval(0, 7, 274, 180, 0x69b7b4, 0x397978)
      oval(0, 0, 275, 180, 0xf9ffff, 0xaceee2)
      oval(0, 0, 256, 165, 0x54c6b9, 0x48a498)
      oval(0, 0, 249, 159, 0xfcfbdf, 0xffffff)
    } else if dish == .salad {
      oval(0, 25, 257, 162, 0x8ef6dd, 0x177d7e)
      oval(0, 1, 269, 170, 0xffffff, 0xcafff1)
      oval(0, 1, 248, 150, 0x5bbbb5, 0xd4fff4)
    } else {
      let handle = local(102, 40, 1, 31)
      handle.box(18, 0, 92, 28, 14, 0x5d6576, 0x1e2936)
      handle.oval(48, 0, 12, 12, 0x9fa1ac)
      oval(0, 14, 256, 164, 0xff8c53, 0xb63922)
      oval(0, 0, 261, 169, 0xd4e1e8, 0xf2f6f9)
      oval(0, 0, 251, 159, 0x202634, 0x475365)
      oval(0, 5, 231, 140, 0x303747, 0x495669)
    }
  }

  func base(_ dish: KitchenDish, cooked: Int) {
    switch dish {
    case .pizza:
      oval(0, 6, 233, 146, 0xffbb56, 0xb85923)
      oval(0, 0, 233, 146, 0xffef9d, 0xf59b39)
      oval(0, 0, 214, 128, 0xd3432e, 0xed5943)
      oval(0, -1, 201, 120, 0xffdf77, cooked == 2 ? 0xffad32 : 0xffedb4)
      for i in 0..<26 {
        let angle = Double(i) * 2.4
        oval(cos(angle) * 109, sin(angle) * 67, 8, 4, 0xc6762c)
      }
    case .rice:
      oval(0, 5, 207, 116, 0xffeca1, 0xe1913c)
      for i in 0..<126 {
        let radius = sqrt(Double(i) / 126)
        let a = Double(i) * 2.4
        let grain = local(cos(a) * radius * 98, sin(a) * radius * 55, 1, Double(i * 53))
        grain.oval(0, 0, 16, 9, 0xfffeed, i % 3 == 0 ? 0xfaa32a : 0xffdc79)
      }
    case .noodles:
      oval(0, 1, 199, 115, 0xeb7343, 0xb53c20)
      for i in 0..<32 {
        let a = Double(i) * 2.4
        let r = sqrt(Double(i) / 32)
        let p = local(cos(a) * r * 96, sin(a) * r * 49, 1, Double(i * 47))
        p.polygon([-16, -11, 0, -6, 16, -11, 16, 11, 0, 6, -16, 11], 0xffef8e, 0xe89525)
        p.oval(0, 0, 8, 16, 0xffcd54, 0xe28c1c)
      }
    case .salad:
      for i in 0..<35 {
        let a = Double(i) * 2.4
        let r = sqrt(Double(i) / 35)
        let leaf = local(cos(a) * r * 95, sin(a) * r * 49, 1, Double(i * 21))
        leaf.oval(0, 0, 33, 52, i % 3 == 0 ? 0x7ada57 : 0xbdef5e, 0x1d954e)
        leaf.oval(0, 0, 2, 33, 0xa2df69)
      }
    case .pancake:
      oval(0, 5, 208, 125, 0xeda333, 0xb55722)
      oval(0, 0, 208, 125, 0xffe985, cooked == 2 ? 0xe98524 : 0xffcf6d)
      for i in 0..<27 {
        let a = Double(i) * 2.4
        let r = sqrt(Double(i) / 27)
        oval(cos(a) * r * 94, sin(a) * r * 54, 10, 6, cooked == 2 ? 0xc7752c : 0xfffbbe)
      }
    }
  }

  func dish(
    _ kind: KitchenDish, _ foods: [Produce], _ action: KitchenMove?,
    _ cooked: Int, _ amount: CGFloat, _ time: Double, served: Bool
  ) {
    let toss = action == .flip || action == .toss
    let jump = toss ? sin(amount * .pi) : 0
    let stir = action == .stir || action == .shake
    let orbit = stir ? Double(amount) * 2 * .pi : 0
    let oven = action == .bake
    if oven {
      box(0, 0, 316, 193, 25, 0xc2482c, 0x8f321f)
      box(0, -5, 316, 193, 25, 0xffb368, 0xf57442)
      box(-26, -5, 235, 163, 18, 0x593131, 0x973420)
      box(-26, -5, 220, 147, 14, 0xac4926, 0xffb342)
      for n in 0..<2 {
        oval(127, 49 + CGFloat(n * 17), 10, 10, n == cooked ? 0xffeb73 : 0xaa4c2b)
      }
      oval(123, -18, 58, 58, 0x67332e, 0xa54d32)
      oval(123, -20, 49, 49, 0xffffff, 0xffe4ae)
      local(123, -20, 1, Double(amount) * 270 + Double(cooked) * 130).box(
        0, -10, 7, 19, 3, 0x69646b, 0x362e38)
    }
    let pan = oven ? local(-26, -3, 0.74) : local(0, jump * 17, 1, Double(jump) * (-9))
    pan.vessel(kind, served: served)
    var fill = pan.local(0, -jump * 62)
    if action == .flip { fill.g.scaleBy(x: 1, y: max(0.07, abs(cos(amount * .pi)))) }
    fill.base(kind, cooked: cooked)
    if !foods.isEmpty {
      let count = max(6, foods.count * 3)
      for i in 0..<count {
        let a = Double(i) * 2 * .pi / Double(count) + orbit + Double(cooked)
        let r: CGFloat = i % 3 == 0 ? 39 : 82
        let lift = CGFloat(i % 4) * 4 * jump
        let x = cos(a) * r
        let y = sin(a) * r * 0.55 - lift
        fill.food(
          foods[i % foods.count], x, y, kind == .pizza ? 43 : 37, Double(i * 19) + orbit * 90,
          cut: true)
      }
    }
    if (kind == .salad || kind == .noodles) && (cooked > 0 || action == .pour) {
      let length = cooked > 0 ? 51 : Int(amount * 51)
      for i in 0..<length {
        let x = CGFloat(i) * 3 - 75
        fill.oval(x, sin(Double(i) * 0.32) * 31, 8, 7, kind == .noodles ? 0xe64723 : 0xfff6c9)
      }
    }
    if stir {
      let spoon = local(cos(orbit) * 61, sin(orbit) * 36, 1, 28)
      spoon.box(0, -55, 15, 121, 8, 0x9e5026, 0xd8873e)
      spoon.box(-3, -55, 5, 110, 3, 0xf0b262, 0xb56834)
      spoon.oval(0, 0, 45, 55, 0xffc571, 0xb5682f)
      spoon.oval(0, 0, 32, 43, 0x9f5428, 0xf8bd64)
    } else if action == .pour {
      let bottle = local(amount * 150 - 75, -28, 1, 35)
      bottle.box(0, 0, 12, 31, 6, 0xe88020, 0xca5b11)
      bottle.box(0, -39, 41, 68, 15, 0xffe78a, 0xffb73f)
      bottle.box(0, -34, 42, 25, 4, 0xfff8da, 0xffe9b8)
      bottle.oval(0, -34, 18, 18, 0xfa6746)
    }
    if (cooked > 0 || served) && kind != .salad {
      for i in 0..<3 {
        let t = (time + Double(i) * 2) / 1.45
        var steam = local(CGFloat(i * 55 - 55), -60)
        steam.g.opacity = 0.58
        var path = Path()
        for j in 0..<20 {
          let pt = CGPoint(x: sin(t * 4 + Double(j) * 0.29) * 5, y: -Double(j) * 1.9)
          if j == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        steam.g.stroke(
          path, with: .color(.white), style: StrokeStyle(lineWidth: 5, lineCap: .round))
      }
    }
  }
}

struct KitchenStation: View {
  let game: Lunch
  let amount: CGFloat
  let time: Double
  var preview = false

  var body: some View {
    Canvas { context, size in
      let scale = min(size.width / 348, size.height / 232)
      context.translateBy(x: size.width / 2, y: size.height / 2)
      context.scaleBy(x: scale, y: scale)
      let canvas = KitchenPainter(g: context)
      if preview {
        canvas.dish(game.recipe.dish, game.recipe.foods, nil, 2, 0, 0, served: true)
      } else {
        switch game.step {
        case .prepare(let item, let move): canvas.prep(item, move, amount, time)
        case .cook(.roll): canvas.dough(amount)
        default:
          let plated = game.step == .serve || game.won || game.cooked == 2
          canvas.dish(
            game.recipe.dish, game.prepared, game.step.move, game.cooked, amount, time,
            served: plated)
        }
      }
    }.accessibilityHidden(true)
  }
}
