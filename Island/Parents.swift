import SwiftUI

struct Parents: View {
  @Environment(Play.self) var play
  @Environment(\.dismiss) var dismiss
  @State private var a = Int.random(in: 11...19)
  @State private var b = Int.random(in: 6...9)
  @State private var answer = ""
  @State private var retry = false
  @State private var open = false
  var body: some View {
    @Bindable var options = play
    NavigationStack {
      Group {
        if open {
          Form {
            Section("玩耍方式") {
              Picker("年龄段", selection: $options.advanced) {
                Text("3–4 岁").tag(false)
                Text("5–6 岁").tag(true)
              }.pickerStyle(.segmented)
              Text(play.advanced ? "看图填数有四个选项，遇到难题可以用提示。" : "看图填数有三个选项，交通小镇和农场会主动提示。")
              Toggle("音效和点读", isOn: Binding(get: { !play.muted }, set: { play.muted = !$0 }))
            }
            Section("探索记录 · 仅保存在本机") {
              ForEach(Place.stops) { item in
                let cleared =
                  item == .patterns ? PatternRun.load().cleared : play.progress.total(item.id)
                LabeledContent(item.title, value: "已过 \(cleared) / 100 关")
              }
              LabeledContent("发明工坊", value: "已完成 \(WorkshopBook.load().finished) / 20 个模型")
              Text("同一关重玩只计一次。分解小屋的自由练习不计入闯关。").font(.footnote)
            }
          }
        } else {
          ScrollView {
            VStack(spacing: 16) {
              Text("请家长算一算").font(.headline)
              Text("\(a) + \(b) = " + (answer.isEmpty ? "?" : answer)).font(.largeTitle.bold())
              LazyVGrid(columns: Array(repeating: GridItem(.fixed(48)), count: 5), spacing: 12) {
                ForEach(0...9, id: \.self) { n in
                  Button {
                    answer += String(n)
                    if answer.count == 2 {
                      open = Int(answer) == a + b
                      retry = !open
                      answer = ""
                    }
                  } label: {
                    Text("\(n)").font(.title2.bold()).frame(width: 44, height: 48).toy()
                  }
                }
              }.padding(.bottom, 6)
              if retry { Text("请再试一次") }
            }.frame(maxWidth: .infinity).padding()
          }
        }
      }
      .navigationTitle("家长中心").navigationBarTitleDisplayMode(.inline)
      .toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { dismiss() } } }
    }
  }
}
