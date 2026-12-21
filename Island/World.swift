import SwiftUI

struct Landscape: View {
  let place: Place
  var aquatic: Bool { place == .shore || place == .ocean }
  var colors: [Color] {
    switch place {
    case .town:
      return [.init(red: 0.62, green: 0.91, blue: 0.98), .init(red: 0.12, green: 0.68, blue: 0.85)]
    case .ocean:
      return [
        Color(red: 0.34, green: 0.87, blue: 0.91), Color(red: 0.055, green: 0.566, blue: 0.79),
      ]
    case .shore:
      return [
        Color(red: 0.41, green: 0.872, blue: 0.93), Color(red: 0.09, green: 0.663, blue: 0.85),
      ]
    case .home:
      return [.init(red: 1, green: 0.907, blue: 0.69), .init(red: 1, green: 0.77, blue: 0.515)]
    case .bonds:
      return [
        Color(uiColor: UIColor(toy: "92dfea")), Color(uiColor: UIColor(toy: "ccefe0")),
        Color(uiColor: UIColor(toy: "aeda83")),
      ]
    case .kitchen:
      return [.init(red: 1, green: 0.937, blue: 0.77), .init(red: 1, green: 0.727, blue: 0.561)]
    default:
      return [
        Color(red: 0.66, green: 0.901, blue: 0.872), Color(red: 0.702, green: 0.871, blue: 0.463),
      ]
    }
  }
  var body: some View {
    GeometryReader { g in
      let w = g.size.width
      let h = g.size.height
      ZStack {
        LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
        Canvas { ctx, sz in
          if place == .town {
            for j in 0..<86 {
              let x = w * CGFloat(j * 47 % 97) / 96
              let y = h * CGFloat(j * j * 37 % 101) / 100
              let wide = w * CGFloat(10 + j % 15) / 1050
              ctx.fill(
                Path(roundedRect: CGRect(x: x, y: y, width: wide, height: 2.6), cornerRadius: 2),
                with: .color(.white.opacity(0.33)))
            }
          } else if place == .kitchen {
            for n in 0...28 {
              let step = sz.width / 20
              ctx.fill(
                Path(CGRect(x: CGFloat(n) * step, y: 0, width: step * 0.46, height: h)),
                with: .color(.white.opacity(0.18)))
              ctx.fill(
                Path(CGRect(x: 0, y: CGFloat(n) * step, width: w, height: step * 0.46)),
                with: .color(.white.opacity(0.18)))
            }
          } else {
            for i in 0..<188 {
              let x = CGFloat(i * 701 % 991) / 991 * w
              let y = CGFloat(i * i * 73 % 983) / 983 * h
              let ww = CGFloat(i % 5 + 2) * w * 0.004
              let rect = CGRect(x: x, y: y, width: ww, height: aquatic ? 2.6 : ww)
              ctx.fill(
                Path(roundedRect: rect, cornerRadius: ww / 2),
                with: .color(.white.opacity(aquatic ? 0.27 : 0.105)))
            }
          }
        }
        if place == .shore {
          Art("cloud", 0.144 * w).position(x: 0.04 * w, y: h * 0.23)
          Art("cloud", 0.128 * w).position(x: 0.97 * w, y: h * 0.68)
        } else if place == .ocean {
          ForEach(0..<12, id: \.self) { i in
            let size = CGFloat(6 + (i * 7) % 15)
            Circle().stroke(.white.opacity(0.38), lineWidth: 1.6).frame(width: size, height: size)
              .position(x: i % 2 == 0 ? w * 0.032 : w * 0.969, y: CGFloat(i + 2) * h * 0.074)
          }
        } else if [.farm, .forest].contains(place) {
          ForEach(0..<8, id: \.self) { i in
            Art("tree", w * (i % 3 == 0 ? 0.162 : 0.112)).position(
              x: i % 2 == 0 ? w * 0.009 : w * 0.991, y: CGFloat(1 + i / 2) * h * 0.253)
          }
        }
      }
    }.accessibilityHidden(true)
  }
}

struct World: View {
  @Environment(Play.self) var play
  @Environment(\.accessibilityReduceMotion) var reduced
  @State private var sail = false
  var body: some View {
    GeometryReader { g in
      let w = g.size.width
      let h = g.size.height
      let span = min(w * 0.211, h * 0.40)
      let islands = Place.stops.enumerated().map { i, place in
        let column = i % 4
        let y: CGFloat = (i < 4 ? 0.34 : 0.766) - (column.isMultiple(of: 2) ? 0 : 0.037)
        return (place, CGPoint(x: w * (0.157 + 0.2286667 * CGFloat(column)), y: h * y))
      }
      let fontSize = min(24, max(14, span * 0.104))
      ZStack {
        Canvas { context, _ in
          for (_, p) in islands {
            for ring in 0...1 {
              let radius = (0.44 + CGFloat(ring) * 0.042) * span
              let rect = CGRect(
                x: p.x - radius, y: p.y + span * 0.107 - radius * 0.30, width: 2 * radius,
                height: 0.60 * radius)
              context.stroke(
                Path(ellipseIn: rect), with: .color(.white.opacity(ring == 0 ? 0.36 : 0.19)),
                lineWidth: max(1, span * 0.008))
            }
          }
          var route = Path()
          let order = [0, 1, 2, 3, 7, 6, 5, 4]
          route.addLines(order.map { islands[$0].1 })
          route.closeSubpath()
          context.stroke(
            route, with: .color(.white.opacity(0.69)),
            style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [2, 9]))
        }.allowsHitTesting(false)
        Art("boat", span * 0.212)
          .offset(x: reduced ? 0 : sail ? 0.045 * w : -0.045 * w)
          .animation(.easeInOut(duration: 14).repeatForever(), value: sail)
          .position(x: w * 0.5, y: h * 0.545).allowsHitTesting(
            false)
        ForEach(islands, id: \.0.id) { place, point in
          Button {
            play.go(place)
          } label: {
            VStack(spacing: -span * 0.086) {
              Image("land" + String(place.id)).resizable().scaledToFit()
                .frame(width: span, height: span * 0.776)
                .shadow(color: .black.opacity(0.105), radius: 5, y: 7)
              Text(place.title).font(.system(size: fontSize, weight: .heavy, design: .rounded))
                .padding(.horizontal, fontSize * 0.89).padding(.vertical, fontSize * 0.345).toy()
            }.contentShape(Rectangle())
          }.position(point)
            .accessibilityLabel(place == .patterns ? "找规律，100关" : place.title)
        }
      }.onAppear { sail = true }
    }
  }
}
