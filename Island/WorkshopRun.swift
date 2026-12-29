import SceneKit
import SwiftUI

struct WorkshopRun: View {
  let model: KitModel
  let slots: [Int?]
  let started: Date
  let solved: Bool
  let stop: () -> Void
  let advance: () -> Void
  var paint = 0
  @Environment(Play.self) private var play
  @Environment(\.accessibilityReduceMotion) private var reduced
  @StateObject private var controls = Pilot()
  private func actionIcon(_ tool: WorkshopDrive.Tool) -> String {
    switch model.id {
    case 1, 2, 6, 21, 23, 27:
      return controls.active ? "arrow.down.circle.fill" : "arrow.up.circle.fill"
    case 3, 8: return controls.active ? "arrow.up.circle.fill" : "arrow.down.circle.fill"
    case 5: return controls.active ? "airplane.arrival" : "airplane.departure"
    case 7, 25: return controls.active ? "arrow.down.circle.fill" : "flame.fill"
    case 9: return controls.active ? "speaker.slash.fill" : tool.icon
    case 11: return "pawprint.fill"
    case 19: return controls.active ? "lightbulb.slash.fill" : tool.icon
    default: return tool.icon
    }
  }

  var body: some View {
    GeometryReader { g in
      let s = max(0.86, min(1.48, min(g.size.width / 757, g.size.height / 370)))
      let night = [7, 19].contains(model.id)
      let tool = WorkshopDrive.tools[model.id]
      ZStack {
        LinearGradient(
          colors: model.id == 8
            ? [Color.cyan, .blue]
            : night
              ? [.indigo, Color(uiColor: UIColor(toy: "6384c5"))]
              : [Color(uiColor: UIColor(toy: "68cef1")), Color(uiColor: UIColor(toy: "fff4c6"))],
          startPoint: .top, endPoint: .bottom)
        Playground(id: model.id, slots: slots, paint: paint, pilot: controls, reduced: reduced)
          .accessibilityHidden(true)
        VStack {
          HStack(spacing: 8 * s) {
            Button(action: stop) {
              Label("装配台", systemImage: "chevron.left").padding(.horizontal, 13 * s).frame(
                height: max(44, 45 * s)
              ).toy()
            }.accessibilityLabel("停止")
            Spacer(minLength: 0)
            if solved {
              Button(action: advance) {
                Label(play.nextTitle("下一关"), systemImage: "forward.fill")
                  .frame(width: 116 * s, height: max(44, 48 * s)).toy(true)
              }
            } else {
              Button(action: controls.reset) {
                Image(systemName: "arrow.counterclockwise").frame(
                  width: 50 * s, height: max(44, 45 * s)
                ).toy()
              }.accessibilityLabel("重新开始")
            }
          }
          Spacer()
          HStack(alignment: .bottom) {
            HStack(spacing: 10 * s) {
              DrivePad(sign: -1, s: s, pilot: controls)
              DrivePad(sign: 1, s: s, pilot: controls)
            }
            Spacer()
            Button(action: controls.camera) {
              Image(systemName: "rotate.3d").frame(width: 52 * s, height: max(44, 48 * s)).toy()
            }.accessibilityLabel("切换视角")
            if solved {
              Button(action: controls.reset) {
                Image(systemName: "arrow.counterclockwise").frame(
                  width: 48 * s, height: max(44, 48 * s)
                ).toy()
              }.accessibilityLabel("重新开始")
            }
            Spacer()
            Button(action: controls.toggle) {
              HStack(spacing: 9 * s) {
                Image(systemName: actionIcon(tool)).font(.system(size: 29 * s, weight: .heavy))
                Text(controls.active ? tool.off : tool.on).lineLimit(1).minimumScaleFactor(0.7)
              }.frame(width: 172 * s, height: 61 * s).toy(true)
            }.accessibilityLabel(controls.active ? tool.off : tool.on)
              .accessibilityIdentifier("workshop.tool")
              .accessibilityValue(model.id == 11 ? "已跳\(controls.landings)次" : "")
          }
        }.padding(13 * s)
      }.foregroundStyle(Color.ink)
        .font(.system(size: 17 * s, weight: .heavy, design: .rounded))
        .clipShape(RoundedRectangle(cornerRadius: 25 * s))
        .onAppear { play.message = "" }
    }
  }
}

private struct DrivePad: View {
  let sign: Int
  let s: CGFloat
  let pilot: Pilot
  @GestureState private var down = false
  @State private var startedPress = false
  private func release() {
    guard startedPress else { return }
    startedPress = false
    pilot.press(sign, false)
  }
  var body: some View {
    Image(systemName: sign < 0 ? "arrow.left" : "arrow.right")
      .font(.system(size: 29 * s, weight: .black)).foregroundStyle(.white)
      .frame(width: 72 * s, height: 60 * s)
      .background(
        LinearGradient(
          colors: [Color(uiColor: UIColor(toy: "10b2b3")), Color(uiColor: UIColor(toy: "00738a"))],
          startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 20 * s)
      )
      .overlay(
        RoundedRectangle(cornerRadius: 20 * s).strokeBorder(.white.opacity(0.86), lineWidth: 2)
      )
      .shadow(color: .black.opacity(0.22), radius: 2, y: down ? 1 : 4)
      .scaleEffect(down ? 0.94 : 1)
      .contentShape(Rectangle())
      .gesture(
        DragGesture(minimumDistance: 0)
          .updating($down) { _, state, _ in state = true }
          .onChanged { _ in
            guard !startedPress else { return }
            startedPress = true
            pilot.press(sign, true)
          }
          .onEnded { _ in release() }
      )
      .onChange(of: down) { _, pressed in if !pressed { release() } }
      .accessibilityElement().accessibilityAddTraits(.isButton)
      .accessibilityLabel(sign < 0 ? "向左" : "向右")
      .accessibilityAction { pilot.nudge(sign) }
  }
}

@MainActor private final class Pilot: NSObject, ObservableObject {
  @Published var active = false
  private var done = false
  @Published var landings = 0
  weak var scene: FoundryView?
  var drive = WorkshopDrive(0)
  var reduced = false
  private var last: CFTimeInterval = 0
  private var orbit = 0.0, targetOrbit = 0.0, zoom = 1.0
  private var anchor = 0.0, lift = 0.0
  private var startTime = 0.0, holdTime = 0.0
  private var axis = 0
  private var needsFrame = true
  private var viewport = CGSize.zero
  private var link: CADisplayLink?
  func attach(_ view: FoundryView) {
    scene = view
    drive = WorkshopDrive(view.id)
    let tap = UITapGestureRecognizer(target: self, action: #selector(touch(_:)))
    let pan = UIPanGestureRecognizer(target: self, action: #selector(panScene(_:)))
    let pinch = UIPinchGestureRecognizer(target: self, action: #selector(magnify(_:)))
    tap.require(toFail: pan)
    view.isUserInteractionEnabled = true
    for g in [tap, pan, pinch] { view.addGestureRecognizer(g) }
    let clock = CADisplayLink(target: self, selector: #selector(frame(_:)))
    clock.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
    clock.add(to: .main, forMode: .common)
    link = clock
  }
  func detach() {
    link?.invalidate()
    link = nil
    scene = nil
  }
  func reset() {
    needsFrame = true
    drive = WorkshopDrive(drive.id)
    zoom = 1
    orbit = 0
    targetOrbit = 0
    holdTime = 0
    IslandAudio.shared.play("wood")
  }
  func camera() { targetOrbit += .pi / 2 }
  func toggle() {
    needsFrame = true
    drive.toggle()
    IslandAudio.shared.play(drive.id == 9 && drive.goal > 0 ? "rail" : "click")
  }
  func nudge(_ sign: Int) {
    drive.steer(sign)
    holdTime = 0.36
  }
  func press(_ sign: Int, _ pushed: Bool) {
    if pushed {
      startTime = drive.clock
      holdTime = 0
      drive.steer(sign)
    } else if drive.input == Double(sign) {
      holdTime = max(0, 0.28 - (drive.clock - startTime))
      if holdTime == 0 { drive.input = 0 }
    }
  }
  @objc func touch(_ gesture: UITapGestureRecognizer) {
    guard let view = scene else { return }
    let whereTapped = gesture.location(in: view)
    let hits = view.hitTest(whereTapped, options: [.ignoreHiddenNodes: true])
    let tapped = hits.contains { hit in
      var node: SCNNode? = hit.node
      while let current = node {
        if current === view.model { return true }
        node = current.parent
      }
      return false
    }
    if tapped {
      toggle()
    } else {
      nudge(whereTapped.x < view.bounds.midX ? -1 : 1)
    }
  }
  @objc func magnify(_ gesture: UIPinchGestureRecognizer) {
    needsFrame = true
    zoom = max(0.72, min(1.7, zoom * Double(gesture.scale)))
    gesture.scale = 1
  }
  @objc func panScene(_ gesture: UIPanGestureRecognizer) {
    guard let view = scene else { return }
    let delta = gesture.translation(in: view)
    if gesture.state == .began {
      anchor = drive.x
      lift = drive.tool
      // UIKit may still report zero translation when the recognizer begins.
      axis = gesture.numberOfTouches > 1 ? 2 : -1
      drive.dragging = false
      drive.input = 0
    }
    defer {
      if gesture.state == .ended {
        drive.dragging = false
        needsFrame = true
      }
    }
    if gesture.state == .cancelled || gesture.state == .failed {
      needsFrame = true
      drive.dragging = false
      return
    }
    if axis == -1 {
      guard max(abs(delta.x), abs(delta.y)) > 4 else { return }
      axis = abs(delta.y) > abs(delta.x) ? 1 : 0
      drive.dragging = axis == 0
    }
    if axis == 2 {
      targetOrbit += Double(delta.x) / 148
      gesture.setTranslation(.zero, in: view)
    } else if axis == 1 {
      let direction = [3, 8, 13].contains(drive.id) ? -1.0 : 1.0
      drive.goal = max(
        0,
        min(1, lift - direction * Double(delta.y) / max(80, Double(view.bounds.height) * 0.28))
      )
    } else {
      let factor =
        drive.ride
        ? 0.012
        : (view.lens.camera?.orthographicScale ?? 165) * 3 / Double(max(1, view.bounds.height))
      drive.drag(to: anchor + Double(delta.x) * factor)
    }
  }
  @objc func frame(_ tick: CADisplayLink) {
    guard let scene, scene.window != nil else {
      last = 0
      return
    }
    let dt = last == 0 ? 0 : min(0.05, max(0, tick.timestamp - last))
    last = tick.timestamp
    if holdTime > 0 {
      holdTime -= dt
      if holdTime <= 0 { drive.input = 0 }
    }
    // Keep accepting gestures while parked, without re-rendering an unchanged scene.
    let changing = drive.moving || abs(targetOrbit - orbit) > 0.0001
    guard changing || needsFrame || viewport != scene.bounds.size else { return }
    viewport = scene.bounds.size
    needsFrame = changing
    drive.step(dt)
    orbit += (targetOrbit - orbit) * (reduced ? 1 : 1 - exp(-dt * 12))
    if landings != drive.landings { landings = drive.landings }
    if active != (drive.goal > 0.5) { active = drive.goal > 0.5 }
    if drive.delivered && !done { IslandAudio.shared.play("chime") }
    done = drive.delivered
    scene.operate(drive, orbit: orbit, zoom: zoom, reduced: reduced)
  }
}

private struct Playground: UIViewRepresentable {
  let id: Int
  let slots: [Int?]
  let paint: Int
  let pilot: Pilot
  let reduced: Bool
  func makeCoordinator() -> Pilot { pilot }
  func makeUIView(context: Context) -> FoundryView {
    let view = FoundryView(id, stage: true)
    pilot.attach(view)
    return view
  }
  func updateUIView(_ view: FoundryView, context: Context) {
    view.selectSlots(slots)
    view.repaint(paint)
    pilot.reduced = reduced
  }
  static func dismantleUIView(_ view: FoundryView, coordinator: Pilot) { coordinator.detach() }
}
