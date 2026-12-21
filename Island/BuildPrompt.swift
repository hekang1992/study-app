import SwiftUI

@MainActor final class DropSignal: ObservableObject {
  @Published var ready = false
}

struct BuildPrompt: View {
  let part: ModulePart
  let step: Int
  let total: Int
  let dragging: Bool
  @ObservedObject var signal: DropSignal
  private var over: Bool { signal.ready }
  let unit: CGFloat
  let aligning: Int
  let correcting: Bool
  let replay: () -> Void
  @Environment(Play.self) private var play
  private var tip: String {
    if aligning > 0 { return "点右边的\(part.title)，摆好这\(aligning)件" }
    if correcting { return "点一下，放回原位" }
    if step == 1 { return "点橙圈，或把零件拖进圈" }
    switch part.title {
    case "驾驶室": return "装在底盘上面"
    case "车顶": return "盖在驾驶室上面"
    case "警示灯": return "放到车顶上"
    case "木箱": return "挂到吊钩下面"
    case "吊臂": return "装在驾驶室旁边"
    case "后轮内侧", "前轮内侧": return "装在车身另一面"
    case "后轮外侧", "前轮外侧": return "装在靠近你的这一面"
    default: return "把亮的零件拖到圈里"
    }
  }
  var body: some View {
    Button {
      replay()
      if !play.muted { IslandAudio.shared.say("第\(step)步，找到\(part.title)，\(tip)。也可以点左边的橙色圈。") }
    } label: {
      HStack(spacing: 7 * unit) {
        Text("\(step)/\(total)").monospacedDigit()
          .font(.system(size: 15 * unit, weight: .heavy, design: .rounded))
          .padding(.horizontal, 8 * unit).padding(.vertical, 5 * unit)
          .foregroundStyle(.white).background(Color.meadow, in: Capsule())
        Image("brick\(part.id)").resizable().scaledToFit()
          .frame(width: 39 * unit, height: 34 * unit)
        VStack(alignment: .leading, spacing: 1) {
          Text(
            dragging
              ? (over ? "现在松手" : "拖到橙色圈里")
              : (correcting ? "摆正" : step == 1 ? "先装" : "装上") + part.title
          )
          .font(.system(size: 17 * unit, weight: .heavy, design: .rounded))
          Text(dragging ? (over ? "对准了！" : "看到小勾再松手") : tip)
            .font(.system(size: max(12, 13 * unit), weight: .semibold)).foregroundStyle(
              Color.ink.opacity(0.8))
        }.lineLimit(1).minimumScaleFactor(0.72)
        Image(systemName: play.muted ? "hand.draw.fill" : "speaker.wave.2.fill").foregroundStyle(
          Color.meadow)
      }.padding(.horizontal, 9 * unit).frame(minHeight: max(44, 44 * unit))
        .background(.white, in: RoundedRectangle(cornerRadius: 17 * unit))
        .overlay(
          RoundedRectangle(cornerRadius: 17 * unit).strokeBorder(
            Color.meadow.opacity(0.2), lineWidth: 1.5))
    }
    .accessibilityLabel("第\(step)步，\(part.title)，\(tip)")
    .accessibilityHint("点一下再看示范")
  }
}

struct LandingGuide: View {
  @ObservedObject var projection: BenchProjection
  @ObservedObject var signal: DropSignal
  private var over: Bool { signal.ready }
  let unit: CGFloat
  let title: String
  let fit: () -> Void
  var body: some View {
    if let pin = projection.point {
      let radius = max(23, 24 * unit)
      Button(action: fit) {
        ZStack {
          Circle().strokeBorder(.white, lineWidth: 6 * unit)
          Circle().strokeBorder(
            over ? Color.meadow : Color.orange,
            style: StrokeStyle(lineWidth: 3.5 * unit, dash: over ? [] : [8, 4]))
          if over {
            Image(systemName: "checkmark.circle.fill").font(
              .system(size: radius * 1.32, weight: .heavy)
            )
            .foregroundStyle(.white, Color.meadow)
          }
        }.frame(width: radius * 2, height: radius * 2).contentShape(Circle())
          .shadow(color: Color.ink.opacity(0.19), radius: 2, y: 2)
      }.accessibilityIdentifier("guideTarget").accessibilityLabel("安装" + title)
        .position(pin)
    }
  }
}

// Only this floating image subscribes to touch coordinates. The workbench and its
// two SceneKit views do not participate in per-touch layout.
@MainActor final class TrayPointer: ObservableObject {
  @Published var location = CGPoint.zero
}
struct FloatingBrick: View {
  @ObservedObject var pointer: TrayPointer
  let index: Int
  let unit: CGFloat
  var body: some View {
    Image("brick\(index)").resizable().scaledToFit()
      .frame(width: 79 * unit, height: 66 * unit)
      .shadow(color: Color.ink.opacity(0.22), radius: 4, y: 5)
      .position(x: pointer.location.x, y: pointer.location.y - 34 * unit)
      .allowsHitTesting(false).accessibilityHidden(true)
  }
}

struct GuideRoute: View {
  @ObservedObject var projection: BenchProjection
  let stage: CGRect
  let start: CGPoint
  let part: ModulePart
  let unit: CGFloat
  @Environment(\.accessibilityReduceMotion) private var reduced
  @State private var progress: CGFloat = 0
  @State private var visible = false
  var body: some View {
    if let pin = projection.point, start.y < stage.maxY, start.y > stage.minY - unit * 46,
      start.x > stage.maxX
    {
      let end = CGPoint(x: stage.minX + pin.x, y: stage.minY + pin.y)
      let d = CGVector(dx: end.x - start.x, dy: end.y - start.y)
      let length = max(1, hypot(d.dx, d.dy))
      let route = Path { path in
        path.move(
          to: CGPoint(
            x: start.x + 39 * unit * d.dx / length, y: start.y + 39 * unit * d.dy / length))
        path.addLine(
          to: CGPoint(x: end.x - 36 * unit * d.dx / length, y: end.y - 36 * unit * d.dy / length))
      }
      ZStack(alignment: .topLeading) {
        route.stroke(.white.opacity(0.85), lineWidth: 4 * unit)
        route.stroke(
          .orange,
          style: StrokeStyle(lineWidth: 2.5 * unit, lineCap: .round, dash: [3 * unit, 7 * unit]))
        Image(systemName: "arrowtriangle.right.fill").foregroundStyle(.orange)
          .font(.system(size: 14 * unit)).rotationEffect(.radians(atan2(d.dy, d.dx)))
          .position(x: end.x - 34 * unit * d.dx / length, y: end.y - 34 * unit * d.dy / length)
        if !reduced {
          ZStack {
            Image("brick\(part.id)").resizable().scaledToFit().frame(
              width: 47 * unit, height: 43 * unit)
            Image(systemName: "hand.point.up.left.fill")
              .font(.system(size: 31 * unit)).foregroundStyle(.white)
              .shadow(color: Color.ink, radius: 1.5, y: 1).offset(x: 15 * unit, y: 19 * unit)
          }.shadow(color: Color.ink.opacity(0.25), radius: 3, y: 2)
            .position(x: start.x + d.dx * progress, y: start.y + d.dy * progress)
            .opacity(visible ? 1 : 0)
        }
      }
      .task(id: reduced) {
        guard !reduced else { return }
        do {
          try await Task.sleep(for: .milliseconds(850))
          while !Task.isCancelled {
            progress = 0
            withAnimation(.easeIn(duration: 0.18)) { visible = true }
            try await Task.sleep(for: .milliseconds(260))
            withAnimation(.easeInOut(duration: 1.35)) { progress = 1 }
            try await Task.sleep(for: .milliseconds(1480))
            withAnimation(.easeOut(duration: 0.22)) { visible = false }
            try await Task.sleep(for: .seconds(4))
          }
        } catch {}
      }
    }
  }
}

struct TrayPrompt: View {
  let preview: TrayProposal
  let dragging: Bool
  @ObservedObject var signal: DropSignal
  let unit: CGFloat
  let cancel: () -> Void
  @Environment(Play.self) private var play
  private var name: String { preview.block.part.title }
  private var instruction: String {
    if preview.action == .blocked { return "先移开挡住吊臂的零件" }
    if preview.requestedLoad != nil { return "先点橙圈装吊臂，再挂东西" }
    if dragging { return signal.ready ? "对准了，松手吧" : "拖进橙色圈里" }
    if let load = preview.alignedLoad { return "点橙圈，把" + load + "挂好" }
    switch preview.action {
    case .repair: return "只挂一件，点圈放回吊钩"
    case .blocked: return "先移开挡住吊臂的零件"
    case .replace: return "点橙圈，换上这一件"
    case .move: return "点橙圈，放回这里"
    case .installed: return "已经装好啦，点圈选中"
    case .nearby: return "试试这里，点橙圈装上"
    case .add: return "点橙圈，装在这里"
    }
  }
  var body: some View {
    HStack(spacing: 4 * unit) {
      Button {
        if !play.muted { IslandAudio.shared.say(name + "，" + instruction) }
      } label: {
        HStack(spacing: 6 * unit) {
          Image("brick\(preview.block.source)").resizable().scaledToFit()
            .frame(width: 43 * unit, height: 37 * unit)
          VStack(alignment: .leading, spacing: 1) {
            Text(name).font(.system(size: 17 * unit, weight: .heavy))
            Text(instruction).font(.system(size: max(12, 13 * unit), weight: .semibold))
          }.lineLimit(1).minimumScaleFactor(0.7)
          if !play.muted { Image(systemName: "speaker.wave.2.fill").foregroundStyle(Color.meadow) }
        }.padding(.horizontal, 8 * unit).frame(minHeight: max(44, 44 * unit))
      }.accessibilityLabel("预览" + name + "，" + instruction)
      if !dragging {
        Button(action: cancel) {
          Image(systemName: "xmark.circle.fill").font(.system(size: 23 * unit))
            .foregroundStyle(Color.ink.opacity(0.65)).frame(width: 44, height: 44)
        }.accessibilityLabel("取消预览")
      }
    }.background(.white, in: RoundedRectangle(cornerRadius: 17 * unit))
      .overlay(
        RoundedRectangle(cornerRadius: 17 * unit).strokeBorder(
          Color.orange.opacity(0.56), lineWidth: 1.5
        ).allowsHitTesting(false))
  }
}
