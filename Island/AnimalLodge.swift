import SwiftUI

extension Image {
  // These Blender renders are copied as resources by the synchronized project group.
  static func lodge(_ file: String) -> Image {
    guard let image = UIImage(named: file, in: .main, compatibleWith: nil) else {
      assertionFailure("Missing lodge image \(file)")
      return Image(systemName: "pawprint.fill")
    }
    return Image(uiImage: image).renderingMode(.original)
  }
}

// The house always uses the complete meadow roster, including animals
// temporarily hidden from the island in the parent settings.
extension MeadowAnimal: Identifiable {
  var id: Int { rawValue }
  var name: String {
    switch self {
    case .fox: "小狐狸"
    case .sheep: "小绵羊"
    case .fawn: "梅花鹿"
    case .panda: "大熊猫"
    case .pig: "小猪"
    case .corgi: "柯基"
    case .dinosaur: "小恐龙"
    case .skyfin: "小飞龙"
    case .starflare: "星火龙"
    case .moonwing: "月羽龙"
    case .butterfly: "蝴蝶"
    }
  }

  func displayName(stego: Bool) -> String {
    self == .dinosaur ? (stego ? "小剑龙" : "小三角龙") : name
  }

  var angle: Double {
    [0.45, -0.31, -0.4, 0.18, -0.27, 0.42, -0.48, -0.47, 0.32, -0.43, -0.14][id]
  }

  var action: String {
    ["摇尾巴", "跳一跳", "点头", "挥爪", "拱鼻子", "摇屁股", "跺脚", "扇翅膀", "喷火", "和小骑手起飞", "翩翩飞舞"][id]
  }

  var sound: String {
    switch self {
    case .moonwing: "resident-7"
    case .butterfly: "chime"
    default: "resident-\(id)"
    }
  }

  // Coordinates on the 1920 x 1440 cabinet. Share the exact same anchors
  // for SceneKit, the room artwork, hit testing and accessibility.
  var shelf: (x: Double, top: Double, width: Double) {
    let row = id / 4
    let count = min(4, Self.allCases.count - 4 * row)
    let pitch = 1623.0 / Double(count)
    let center = 960 + (Double(id % 4) - Double(count - 1) / 2) * pitch
    return (center, 238 + Double(row) * 346, pitch - 29)
  }
}

struct AnimalLodge: View {
  @Environment(Play.self) private var play
  @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduce
  @AppStorage("lodgeStegosaurus") private var stego = false
  @State private var school = false
  @State private var selection: MeadowAnimal?
  @State private var zoom = 1.0
  @State private var yaw = 0.0
  @State private var trigger = 0
  @GestureState private var twist = 0.0
  @GestureState private var pinch = 1.0

  private func show(_ resident: MeadowAnimal?) {
    IslandAudio.shared.stop()
    IslandAudio.shared.play("wood")
    zoom = 1
    yaw = 0
    trigger = 0
    selection = resident
  }

  private func back() {
    if selection != nil { show(nil) } else { dismiss() }
  }

  private func react(_ resident: MeadowAnimal) {
    trigger += 1
    IslandAudio.shared.play(resident.sound)
  }

  private func scale(_ value: Double) -> Double { min(1.42, max(0.65, value)) }

  var body: some View {
    GeometryReader { geo in
      let size = geo.size
      let d = min(80, max(44, size.height * 0.071))
      ZStack {
        if let selection {
          room(selection, size, d)
        } else {
          house(size)
        }
        HStack {
          Button(action: back) {
            HStack(spacing: 7) {
              Image(systemName: "chevron.left")
              Text(selection == nil ? "回小岛" : "回小屋")
            }.padding(.horizontal, d * 0.36).frame(height: d).toy()
          }
          Spacer()
          Button {
            play.muted.toggle()
            IslandAudio.shared.play("tap")
          } label: {
            Image(systemName: play.muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
              .frame(width: d, height: d).toy()
          }.accessibilityLabel(play.muted ? "打开声音" : "关闭声音")
        }
        .font(.system(size: d * 0.39, weight: .heavy, design: .rounded))
        .padding(.horizontal, max(18, size.width * 0.035))
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.top, max(7, size.height * 0.025))
        if selection == .dinosaur {
          HStack(spacing: 10) {
            ForEach([false, true], id: \.self) { plates in
              let active = stego == plates
              Button {
                if !active {
                  yaw = 0
                  zoom = 1
                  trigger = 0
                  stego = plates
                  IslandAudio.shared.play("wood")
                }
              } label: {
                HStack(spacing: 6) {
                  if active { Image(systemName: "checkmark.circle.fill") }
                  Text(plates ? "小剑龙" : "小三角龙")
                }
                .font(.system(size: max(16, d * 0.34), weight: .heavy, design: .rounded))
                .frame(width: d * 2.49, height: d).toy(active)
              }.accessibilityLabel(plates ? "小剑龙" : "小三角龙")
                .accessibilityAddTraits(active ? .isSelected : [])
                .accessibilityIdentifier(plates ? "pick-sunny" : "pick-sprout")
            }
          }.position(x: size.width / 2, y: max(d * 0.78, size.height * 0.07))
        } else {
          HStack(spacing: d * 0.22) {
            Image(systemName: "pawprint.fill").foregroundStyle(
              Color(uiColor: UIColor(toy: "d65b22")))
            Text(selection?.name ?? "动物小屋")
          }.font(.system(size: d * 0.59, weight: .heavy, design: .rounded))
            .foregroundStyle(Color(uiColor: UIColor(toy: "623619")))
            .padding(.horizontal, d * 0.54).frame(height: d * 1.12)
            .background(Capsule().fill(Color.biscuit))
            .background(Capsule().fill(Color(uiColor: UIColor(toy: "b26432"))).offset(y: 6))
            .shadow(color: .black.opacity(0.17), radius: 5, y: 5)
            .accessibilityAddTraits(.isHeader)
            .position(x: size.width / 2, y: max(d * 0.78, size.height * 0.07))
            .allowsHitTesting(false)
        }
      }.frame(width: size.width, height: size.height)
    }
    .ignoresSafeArea().statusBarHidden().persistentSystemOverlays(.hidden)
    .buttonStyle(Pop())
    .fullScreenCover(isPresented: $school) { AnimalSchool() }
    .accessibilityAction(.escape, back)
    .onDisappear { IslandAudio.shared.stop() }
  }

  // Keep the cabinet visible behind each room.
  private func house(_ size: CGSize) -> some View {
    let h = min(size.height, size.width * 0.90)
    let w = min(size.width, h * 1.65)
    let sx = w / 1920
    let sy = h / 1440
    return ZStack {
      LinearGradient(
        colors: [
          Color(uiColor: UIColor(toy: "6bd9e9")), Color(uiColor: UIColor(toy: "d3f2df")),
          Color(uiColor: UIColor(toy: "b4e668")),
        ], startPoint: .top, endPoint: .bottom)
      ZStack {
        Image.lodge("LodgeHouse11.jpg").resizable().accessibilityHidden(true)
        ForEach(MeadowAnimal.allCases) { animal in
          let slot = animal.shelf
          let x = slot.x * sx
          let y = slot.top * sy
          let textSize = max(14, 36 * sy)
          Button {
            show(animal)
          } label: {
            ZStack(alignment: .top) {
              Image.lodge("LodgeCell\(animal.id).jpg").resizable().scaledToFill()
                .frame(width: slot.width * sx, height: 262 * sy)
                .clipShape(RoundedRectangle(cornerRadius: 35 * sy))
              Text(animal.displayName(stego: stego)).font(
                .system(size: textSize, weight: .heavy, design: .rounded)
              )
              .padding(.horizontal, textSize * 0.65).frame(
                minWidth: 195 * sx, minHeight: max(20, 58 * sy)
              )
              .toy().offset(y: 262 * sy - max(3, textSize * 0.32))
            }.frame(width: slot.width * sx, height: 322 * sy, alignment: .top).contentShape(Rectangle())
          }.position(x: x, y: y + 161 * sy)
            .accessibilityLabel(animal.name + "的房间")
            .accessibilityIdentifier("room-\(animal.id)")
        }
        LodgeCast(size: CGSize(width: w, height: h), stego: stego)
          .frame(width: w, height: h).allowsHitTesting(false).accessibilityHidden(true)
        HStack(spacing: max(12, 36 * sx)) {
          Text("点房间看伙伴").padding(.horizontal, max(14, 36 * sx))
            .frame(height: max(29, 74 * sy)).toy()
          Button {
            IslandAudio.shared.stop()
            school = true
          } label: {
            Label("动物幼儿园", systemImage: "graduationcap.fill")
              .padding(.horizontal, max(18, 45 * sx)).frame(height: max(44, 94 * sy)).toy(true)
          }.accessibilityIdentifier("animal-school")
        }
        .font(.system(size: max(15, 40 * sy), weight: .heavy, design: .rounded))
        .position(x: w / 2, y: min(h * 0.935, h - 28))
      }.frame(width: w, height: h)
    }
  }

  private func room(_ resident: MeadowAnimal, _ size: CGSize, _ d: CGFloat) -> some View {
    let magnification = scale(zoom * pinch)
    let spin = yaw + twist
    let drag = DragGesture(minimumDistance: 5)
      .updating($twist) { value, state, _ in
        state = Double(value.translation.width / size.height) * 5.6
      }
      .onEnded { yaw += Double($0.translation.width / size.height) * 5.6 }
    let magnify = MagnifyGesture()
      .updating($pinch) { value, state, _ in state = Double(value.magnification) }
      .onEnded { zoom = scale(zoom * Double($0.magnification)) }
    return ZStack {
      Image.lodge("LodgeScene\(resident.id).jpg").resizable()
        .frame(width: size.width, height: size.height).accessibilityHidden(true)
      ResidentModel(
        resident: resident, yaw: spin, zoom: magnification, trigger: trigger, stego: stego
      )
      .frame(width: size.width, height: size.height).allowsHitTesting(false).accessibilityHidden(
        true)
      Color.clear.contentShape(Rectangle())
        .gesture(drag.simultaneously(with: magnify))
        .onTapGesture { react(resident) }
        .accessibilityElement(children: .ignore).accessibilityAddTraits(.isButton)
        .accessibilityLabel(resident.name + "，" + resident.action)
        .accessibilityValue(
          "大小\(Int((zoom*100).rounded()))%，转动\(Int((yaw*180 / .pi).rounded()) % 360)度，互动\(trigger)次"
        )
        .accessibilityAction { react(resident) }
        .accessibilityIdentifier("resident-model")
      HStack {
        arrow(-1, resident, d)
        Spacer()
        arrow(1, resident, d)
      }.padding(.horizontal, max(18, 0.034 * size.width))
      HStack(spacing: d * 0.24) {
        zoomButton(-0.18, d)
        Button {
          if reduce {
            yaw += .pi / 4
          } else {
            withAnimation(.easeInOut(duration: 0.5)) { yaw += .pi / 2 }
          }
        } label: {
          Label("拖动\(resident.name)转一转", systemImage: "rotate.3d")
            .font(.system(size: max(16, d * 0.405), weight: .heavy, design: .rounded))
            .foregroundStyle(Color.ink).frame(height: d)
        }.accessibilityLabel("旋转模型")
        zoomButton(0.18, d)
      }.padding(.horizontal, 0.28 * d).padding(.vertical, 0.11 * d).toy()
        .position(x: size.width / 2, y: size.height - max(d * 0.96, size.height * 0.10))
    }
  }

  private func arrow(_ offset: Int, _ resident: MeadowAnimal, _ d: CGFloat) -> some View {
    Button {
      let all = MeadowAnimal.allCases
      show(all[(resident.id + offset + all.count) % all.count])
    } label: {
      Image(systemName: offset < 0 ? "chevron.left" : "chevron.right")
        .font(.system(size: d * 0.46, weight: .heavy)).frame(width: d * 1.1, height: d * 1.1).toy()
    }.accessibilityLabel(offset < 0 ? "上一个伙伴" : "下一个伙伴")
      .accessibilityIdentifier(offset < 0 ? "lodge-previous" : "lodge-next")
  }

  private func zoomButton(_ change: Double, _ d: CGFloat) -> some View {
    Button {
      zoom = scale(zoom + change)
    } label: {
      Image(systemName: change < 0 ? "minus" : "plus")
        .font(.system(size: d * 0.41, weight: .heavy)).frame(width: d, height: d).toy(true)
    }.disabled(zoom == scale(zoom + change))
      .accessibilityLabel(change < 0 ? "缩小模型" : "放大模型")
  }
}
