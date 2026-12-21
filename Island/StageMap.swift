import SwiftUI

struct StageMap: View {
  @Environment(Play.self) var play
  @Environment(\.dismiss) var dismiss
  @State private var page: Int = 0
  private let pearls = Set(
    (0..<Dive.count).filter { UserDefaults.standard.bool(forKey: "island.pearls.\($0)") })
  var body: some View {
    GeometryReader { g in
      let side = min((g.size.width - 90) / 5, (g.size.height - 172) / 1.65, 103)
      VStack(spacing: 10) {
        HStack {
          Text(play.place.title).font(.title2.bold())
          Text("已过 \(play.progress.total(play.place.id)) / 100").font(.headline)
          if play.place == .ocean {
            Label("珍珠 \(pearls.count)", systemImage: "sparkles").font(.headline).foregroundStyle(
              Color.abyss)
          }
          Spacer()
          Button {
            dismiss()
          } label: {
            Image(systemName: "xmark").frame(width: 46, height: 44).toy()
          }.accessibilityLabel("关闭选关")
        }
        LazyVGrid(
          columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5), spacing: 10
        ) {
          ForEach(0..<10, id: \.self) { i in
            Button {
              page = i
            } label: {
              Text("\(10*i+1)–\(10*i+10)").font(.system(size: 16, weight: .bold, design: .rounded))
                .frame(maxWidth: .infinity, minHeight: 44).toy(i == page)
            }
          }
        }
        ForEach(0..<2, id: \.self) { r in
          HStack(spacing: 12) {
            ForEach(0..<5, id: \.self) { col in
              let n = page * 10 + r * 5 + col
              let done = play.progress.has(play.place.id, n)
              Button {
                play.select(n)
                dismiss()
              } label: {
                Text("\(n+1)").font(
                  .system(size: min(side * 0.46, 32), weight: .heavy, design: .rounded)
                )
                .frame(width: max(45, side), height: max(45, side * 0.79)).toy(play.stage == n)
                .overlay(alignment: .topLeading) {
                  if play.place == .ocean && pearls.contains(n) {
                    Image(systemName: "sparkles").font(.headline).foregroundStyle(.white).padding(3)
                      .background(Color.pink, in: Circle())
                  }
                }
                .overlay(alignment: .topTrailing) {
                  if done {
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(.white, Color.meadow)
                      .font(.title3)
                  }
                }
              }.accessibilityLabel(
                "第\(n+1)关" + (done ? "，已过关" : "")
                  + ((play.place == .ocean && pearls.contains(n)) ? "，有珍珠" : ""))
            }
          }
        }
      }.foregroundStyle(Color.ink).padding(.horizontal, 22).frame(
        maxWidth: 760, maxHeight: .infinity
      )
      .position(x: g.size.width / 2, y: g.size.height / 2)
    }.background(Color.biscuit).onAppear { page = play.stage / 10 }.buttonStyle(Pop())
  }
}
