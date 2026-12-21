import SwiftUI

extension Color {
  static let abyss = Color(red: 0.025, green: 0.21, blue: 0.36)
}

private let apricot = Color(red: 1, green: 0.61, blue: 0.22)
private let coral = Color(red: 1, green: 0.33, blue: 0.35)
private let lagoon = Color(red: 0.02, green: 0.48, blue: 0.53)

extension GraphicsContext {
  fileprivate func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Color) {
    fill(Path(ellipseIn: CGRect(x: x, y: y, width: w, height: h)), with: .color(color))
  }

  fileprivate func branch(_ x: CGFloat, _ y: CGFloat, size: CGFloat, color: Color) {
    var g = self
    g.translateBy(x: x, y: y)
    g.scaleBy(x: size, y: size)
    var branch = Path()
    branch.move(to: .zero)
    branch.addCurve(
      to: CGPoint(x: 0.05, y: -1),
      control1: CGPoint(x: 0.1, y: -0.52), control2: CGPoint(x: -0.07, y: -0.65))
    for side in [-1.0, 1.0] {
      let h = side < 0 ? -0.31 : -0.49
      branch.move(to: CGPoint(x: 0, y: h))
      branch.addCurve(
        to: CGPoint(x: side * 0.39, y: h - 0.39),
        control1: CGPoint(x: side * 0.25, y: h),
        control2: CGPoint(x: side * 0.36, y: h - 0.03))
      branch.move(to: CGPoint(x: side * 0.33, y: h - 0.15))
      branch.addQuadCurve(
        to: CGPoint(x: side * 0.6, y: h - 0.28),
        control: CGPoint(x: side * 0.56, y: h - 0.1))
    }
    g.stroke(
      branch, with: .color(.abyss.opacity(0.28)),
      style: StrokeStyle(lineWidth: 0.197, lineCap: .round))
    g.stroke(branch, with: .color(color), style: StrokeStyle(lineWidth: 0.16, lineCap: .round))
    g.translateBy(x: -0.027, y: -0.038)
    g.stroke(
      branch, with: .color(.white.opacity(0.38)),
      style: StrokeStyle(lineWidth: 0.045, lineCap: .round))
  }

  fileprivate func kelp(_ x: CGFloat, _ y: CGFloat, size: CGFloat) {
    var g = self
    g.translateBy(x: x, y: y)
    g.scaleBy(x: size, y: size)
    for i in -2...2 {
      var leaf = g
      leaf.rotate(by: .degrees(Double(i) * 17))
      let tip = CGPoint(x: 0.11, y: -1 + abs(CGFloat(i)) * 0.17)
      var p = Path()
      p.move(to: .zero)
      p.addCurve(
        to: tip, control1: CGPoint(x: -0.23, y: -0.33),
        control2: CGPoint(x: -0.1, y: tip.y + 0.08))
      p.addCurve(
        to: .zero, control1: CGPoint(x: 0.06, y: tip.y + 0.37),
        control2: CGPoint(x: 0.19, y: -0.25))
      let green = i.isMultiple(of: 2) ? Color.mint : Color(red: 0.58, green: 0.94, blue: 0.43)
      leaf.fill(
        p,
        with: .linearGradient(Gradient(colors: [lagoon, green]), startPoint: .zero, endPoint: tip))
    }
  }

  fileprivate func shell(_ x: CGFloat, _ y: CGFloat, size: CGFloat) {
    var g = self
    g.translateBy(x: x, y: y)
    g.scaleBy(x: size, y: size)
    g.oval(-0.46, -0.13, 0.92, 0.19, .abyss.opacity(0.28))
    for i in -3...3 {
      var rib = g
      rib.rotate(by: .degrees(Double(i) * 17))
      let length = 0.58 - abs(CGFloat(i)) * 0.036
      rib.oval(-0.115, -length, 0.23, length, i.isMultiple(of: 2) ? apricot : coral)
      rib.oval(-0.055, -length + 0.035, 0.097, length * 0.7, .white.opacity(0.56))
    }
    g.oval(-0.16, -0.125, 0.32, 0.16, apricot)
  }
}

struct ReefBackdrop: View {
  let level: Int

  var body: some View {
    Canvas { g, size in
      let w = size.width
      let h = size.height
      let waters = [
        ["81f3ed", "03aaca", "104684"], ["95ddff", "278ece", "283477"],
        ["82efcc", "109e9f", "145067"], ["c3c4fa", "6680d2", "452b75"],
        ["92edfe", "24afd2", "1a5394"], ["6291cd", "2c5692", "171e50"],
        ["ffddae", "42baca", "2e6192"], ["93ffdd", "14b3a2", "124577"],
        ["807ddb", "475ab3", "182754"], ["70eacd", "177ab4", "252666"],
      ]
      let water = Gradient(colors: waters[level / 10].map { Color(uiColor: UIColor(toy: $0)) })
      g.fill(
        Path(CGRect(origin: .zero, size: size)),
        with: .linearGradient(
          water,
          startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
      for i in 0..<9 {
        let x = w * CGFloat(2 + (i * 29 + level * 7) % 124) * 0.01
        let d = w * CGFloat(i % 3 + 1) * 0.017
        var beam = Path()
        beam.addLines([
          CGPoint(x: x, y: 0), CGPoint(x: x + d, y: 0),
          CGPoint(x: x - h * 0.32 + d * 1.8, y: h), CGPoint(x: x - h * 0.42, y: h),
        ])
        g.fill(
          beam,
          with: .linearGradient(
            Gradient(colors: [.white.opacity(0.22), .clear]),
            startPoint: .zero, endPoint: CGPoint(x: 0, y: h * 0.84)))
      }
      // Small, distant silhouettes stay outside the bright rescue markers.
      for i in 0..<7 {
        var fish = g
        let s = h * CGFloat(10 + (i * 7) % 6) / 320
        let f = CGFloat(i * 41 % 113) / 113
        let x = level.isMultiple(of: 2) ? 0.05 + f * 0.23 : 0.71 + f * 0.23
        let y = CGFloat(6 + (i * 11) % 8) * 0.01
        fish.translateBy(x: w * x, y: h * y)
        fish.scaleBy(x: level.isMultiple(of: 2) ? s : -s, y: s)
        fish.oval(0, -0.22, 0.86, 0.44, .abyss.opacity(0.17))
        var tail = Path()
        tail.addLines([
          CGPoint(x: -0.33, y: -0.23), CGPoint(x: 0.07, y: 0),
          CGPoint(x: -0.33, y: 0.23),
        ])
        fish.fill(tail, with: .color(.abyss.opacity(0.17)))
      }
      for layer in 0..<3 {
        var dune = Path()
        dune.move(to: CGPoint(x: 0, y: h))
        for i in 0...80 {
          let f = Double(i) / 80
          let base = [0.79, 0.91, 0.977][layer]
          let wave = sin(f * 17 + Double(layer) * 2) * 0.047 / Double(layer + 1)
          dune.addLine(to: CGPoint(x: w * f, y: h * (base + wave)))
        }
        dune.addLine(to: CGPoint(x: w, y: h))
        let sand = Color(red: 1, green: 0.86, blue: 0.52)
        g.fill(dune, with: .color([.abyss.opacity(0.15), lagoon.opacity(0.53), sand][layer]))
      }
      for side in [false, true] {
        var shore = g
        if side {
          shore.translateBy(x: w, y: 0)
          shore.scaleBy(x: -1, y: 1)
        }
        shore.kelp(w * 0.018, h * 1.02, size: h * 0.29)
        shore.branch(w * 0.057, h * 1.005, size: h * 0.125, color: side ? apricot : coral)
        shore.kelp(w * 0.11, h, size: h * 0.095)
        shore.shell(w * (side ? 0.20 : 0.14), h * 0.988, size: h * 0.089)
      }
      for i in 0..<38 {
        let x = w * CGFloat((i * 37 + level) % 79) / 79
        let y = h * CGFloat(978 + (i * 19) % 21) / 1000
        let r = h * CGFloat(i % 3 + 1) / 310
        g.oval(x, y, r * 1.7, r, .white.opacity(0.62))
      }
      for i in 0..<40 {
        let x = w * CGFloat(i * 41 % 103) / 103
        let y = h * CGFloat(i * 37 % 77) / 900
        g.oval(x, y, w * 0.049, h * 0.009, .white.opacity(0.19))
      }
    }.accessibilityHidden(true)
  }
}

struct ReefField: View {
  let map: Dive
  let level: Int
  let u: CGFloat

  var body: some View {
    Canvas { context, _ in
      for cell in 0..<(map.cols * map.rows) {
        var g = context
        g.translateBy(x: CGFloat(cell % map.cols) * u, y: CGFloat(cell / map.cols) * u)
        g.scaleBy(x: u, y: u)
        if map.rocks.contains(cell) {
          boulder(g, seed: cell * 17 + level)
        } else {
          g.oval(0.391, 0.41, 0.218, 0.218, .abyss.opacity(0.2))
          g.oval(0.391, 0.391, 0.218, 0.218, .white.opacity(0.83))
          g.oval(0.412, 0.412, 0.176, 0.176, lagoon.opacity(0.37))
          g.oval(0.434, 0.429, 0.074, 0.059, .white)
        }
      }
    }
  }

  private func boulder(_ canvas: GraphicsContext, seed: Int) {
    var g = canvas
    if seed.isMultiple(of: 2) {
      g.translateBy(x: 1, y: 0)
      g.scaleBy(x: -1, y: 1)
    }
    g.oval(0.05, 0.70, 0.93, 0.28, .abyss.opacity(0.39))
    if seed % 3 == 0 { g.kelp(0.79, 0.71, size: 0.54) }
    var rock = Path()
    rock.move(to: CGPoint(x: 0.08, y: 0.76))
    rock.addQuadCurve(to: CGPoint(x: 0.31, y: 0.23), control: CGPoint(x: 0.1, y: 0.35))
    rock.addQuadCurve(to: CGPoint(x: 0.64, y: 0.25), control: CGPoint(x: 0.5, y: 0.12))
    rock.addQuadCurve(to: CGPoint(x: 0.88, y: 0.77), control: CGPoint(x: 0.85, y: 0.48))
    rock.addQuadCurve(to: CGPoint(x: 0.08, y: 0.76), control: CGPoint(x: 0.53, y: 1.02))
    let violet = Color(red: 0.29, green: 0.29, blue: 0.54)
    let sky = Color(red: 0.56, green: 0.69, blue: 0.87)
    g.fill(
      rock,
      with: .linearGradient(
        Gradient(colors: [sky, violet, .abyss]),
        startPoint: CGPoint(x: 0.22, y: 0.23), endPoint: CGPoint(x: 0.72, y: 0.86)))
    g.oval(0.25, 0.32, 0.18, 0.085, .white.opacity(0.32))
    g.oval(0.21, 0.46, 0.084, 0.061, .white.opacity(0.22))
    g.oval(0.57, 0.57, 0.37, 0.31, violet)
    g.oval(0.64, 0.61, 0.12, 0.062, sky)
    if seed % 3 != 0 {
      g.branch(0.68, 0.61, size: 0.45, color: seed % 3 == 1 ? coral : apricot)
    }
    g.kelp(0.24, 0.87, size: 0.34)
    g.oval(0.32, 0.81, 0.25, 0.13, sky)
    g.oval(0.37, 0.83, 0.095, 0.037, .white.opacity(0.52))
  }
}

struct ReefFlag: View {
  let u: CGFloat
  var body: some View {
    Canvas { context, _ in
      context.scaleBy(x: u, y: u)
      context.oval(0.13, 0.71, 0.74, 0.19, .abyss.opacity(0.24))
      context.oval(0.17, 0.62, 0.66, 0.20, .red)
      context.oval(0.17, 0.56, 0.66, 0.20, .white)
      context.oval(0.27, 0.6, 0.46, 0.11, .red)
      context.fill(
        Path(
          roundedRect: CGRect(x: 0.34, y: 0.16, width: 0.058, height: 0.51),
          cornerRadius: 0.026), with: .color(.white))
      var flag = Path()
      flag.move(to: CGPoint(x: 0.39, y: 0.19))
      flag.addCurve(
        to: CGPoint(x: 0.82, y: 0.22), control1: CGPoint(x: 0.55, y: 0.02),
        control2: CGPoint(x: 0.72, y: 0.3))
      flag.addLine(to: CGPoint(x: 0.82, y: 0.47))
      flag.addCurve(
        to: CGPoint(x: 0.39, y: 0.45), control1: CGPoint(x: 0.69, y: 0.56),
        control2: CGPoint(x: 0.54, y: 0.3))
      flag.closeSubpath()
      context.stroke(flag, with: .color(.white), lineWidth: 0.047)
      context.fill(
        flag,
        with: .linearGradient(
          Gradient(colors: [coral, .red]),
          startPoint: CGPoint(x: 0.4, y: 0.3), endPoint: CGPoint(x: 0.82, y: 0.3)))
      context.oval(0.315, 0.12, 0.11, 0.11, .yellow)
    }.frame(width: u, height: u)
  }
}
