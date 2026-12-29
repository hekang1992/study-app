import SwiftUI

struct Parents: View {
  @Environment(Play.self) var play
  @Environment(\.dismiss) var dismiss
  @State private var a = Int.random(in: 11...19)
  @State private var b = Int.random(in: 6...9)
  @State private var answer = ""
  @State private var retry = false
  @State private var open = false
  @AppStorage(SchoolRecord.key) private var schoolData = Data()
  @AppStorage(MeadowSelection.key) private var animals = MeadowSelection.all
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
              NavigationLink {
                MeadowSettings(selection: $animals) { dismiss() }
              } label: {
                LabeledContent {
                  Text("\(animals.count) / \(MeadowAnimal.allCases.count)")
                } label: {
                  Label("围栏动物", systemImage: "pawprint.fill")
                }
              }
              .accessibilityIdentifier("meadow-settings")
            }
            Section("动物幼儿园 · 本机累计") {
              let record = SchoolRecord(data: schoolData)
              ForEach(SchoolGame.allCases, id: \.self) { game in
                LabeledContent(game.title, value: "完成 \(record.total(game)) 轮 · 其中 \(record.withHelp(game)) 轮用过提示")
              }
              Text("只记录完成的轮次。再看一次和小手引导都算提示，重听题目不算。").font(.footnote)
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

private struct MeadowSettings: View {
  @Binding var selection: MeadowSelection
  let finish: () -> Void
  @AppStorage("lodgeStegosaurus") private var stego = false
  @Environment(\.dynamicTypeSize) private var typeSize

  private var columns: [GridItem] {
    if typeSize.isAccessibilitySize { return [GridItem(.flexible())] }
    return [GridItem(.adaptive(minimum: 218), spacing: 12)]
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 12) {
        HStack(spacing: 16) {
          Text("已选 \(selection.count) / \(MeadowAnimal.allCases.count)")
            .font(.headline).monospacedDigit()
          Spacer()
          Button("全选") { selection = .all }.disabled(selection == .all)
          Button("全不选") { selection = .none }.disabled(selection == .none)
        }
        .buttonStyle(.borderless)
        .frame(minHeight: 44)
        LazyVGrid(columns: columns, spacing: 12) {
          ForEach(MeadowAnimal.allCases, id: \.self) { animal in
            let icon = animal == .dinosaur && stego ? 11 : animal.rawValue
            Toggle(isOn: $selection[animal]) {
              HStack(spacing: 10) {
                Image.lodge("FenceAnimal\(icon).png")
                  .resizable().scaledToFit().frame(width: 52, height: 52)
                  .opacity(selection[animal] ? 1 : 0.55)
                  .accessibilityHidden(true)
                Text(animal.displayName(stego: stego)).font(.body.weight(.medium))
              }
            }
            .toggleStyle(.switch)
            .tint(.teal)
            .accessibilityIdentifier("meadow-animal-\(animal.rawValue)")
            .padding(.vertical, 7).padding(.horizontal, 14)
            .background(Color(uiColor: .secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
          }
        }
        Text("返回小岛后生效。月羽龙和小骑手一起出现。这里的选择不影响动物小屋。")
          .font(.footnote).foregroundStyle(.secondary)
      }
      .padding(.horizontal, 20).padding(.vertical, 12)
    }
    .background(Color(uiColor: .systemGroupedBackground))
    .navigationTitle("围栏动物").navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .confirmationAction) { Button("完成", action: finish) }
    }
  }
}
