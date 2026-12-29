import SwiftUI

extension MachineSocket {
  fileprivate var label: String {
    switch self {
    case .motor: "马达"
    case .drive: "传动"
    case .rear: "后轴"
    case .front: "前轴"
    }
  }
}

struct MachineGame: View {
  @Environment(Play.self) private var play
  @Environment(\.accessibilityReduceMotion) private var reduced
  @Environment(\.scenePhase) private var phase
  @State private var lab = MachineLab.load()
  @State private var history: [Machine] = []
  @State private var start: Date?
  @State private var runningCar = Machine()
  @State private var shaft = 0.0
  @State private var throttle = 0.0
  @State private var target = 0.0
  @State private var lastTick: Date?
  @State private var challenge = MachineExperiment.drive
  @GestureState private var drag: (part: MachinePart, at: CGPoint)?

  private var experiments: [MachineExperiment] {
    MachineExperiment.allCases.filter(\.isDiscovery)
  }

  var body: some View {
    GeometryReader { area in
      ZStack {
        TimelineView(
          .animation(
            minimumInterval: 1.0 / 60, paused: start == nil || (target == 0 && throttle == 0))
        ) { frame in
          machine(at: shaft)
            .onChange(of: frame.date) { _, now in
              let dt = max(0, min(0.05, now.timeIntervalSince(lastTick ?? now)))
              lastTick = now
              throttle += (target - throttle) * (1 - exp(-dt * 8))
              if abs(throttle - target) < 0.001 { throttle = target }
              shaft += dt * throttle * 10
            }
        }
        tools
        if start == nil {
          tray
        } else {
          HStack(spacing: 14) {
            Button {
              target = 0
            } label: {
              Label("刹车", systemImage: "hand.raised.fill").frame(width: 105, height: 57).toy(
                target == 0)
            }
            Button {
              target = 0.38
            } label: {
              Label("慢慢开", systemImage: "tortoise.fill").frame(width: 115, height: 57).toy(
                target == 0.38)
            }
            Button {
              target = 1
            } label: {
              Label("加速", systemImage: "hare.fill").frame(width: 105, height: 57).toy(target == 1)
            }
            Button(action: test) {
              Label("停车", systemImage: "wrench.fill").frame(width: 110, height: 57).toy()
            }
          }.foregroundStyle(Color.ink).position(x: 350, y: 252)
        }
        if let drag {
          MachinePartArt(part: drag.part)
            .position(drag.at).allowsHitTesting(false)
        }
      }
      .frame(width: 700, height: 300)
      .coordinateSpace(name: "MachineGame")
      .scaleEffect(min(area.size.width / 700, area.size.height / 300))
      .position(x: area.size.width / 2, y: area.size.height / 2)
      .font(.system(size: 18, weight: .heavy, design: .rounded))
    }
    .onChange(of: phase) { _, next in if next != .active { start = nil } }
    .onAppear { challenge = experiments.first { !lab.discoveries.contains($0) } ?? .drive }
  }

  private func machine(at seconds: Double) -> some View {
    let frame = ClassicFrame(
      start == nil ? lab.machine : runningCar, seconds: start == nil ? 0 : seconds,
      reduced: reduced,
      throttle: start == nil ? nil : throttle)
    return ZStack {
      ClassicRig(frame: frame)
        .allowsHitTesting(false).accessibilityHidden(true)
      if start == nil {
        ForEach(MachineSocket.allCases, id: \.self) { socket in
          socketView(socket).position(frame.point(socket))
        }
      }
    }
    .frame(width: 700, height: 300)
  }

  private func socketView(_ socket: MachineSocket) -> some View {
    let part = lab.machine[socket]
    let emphasis = drag.map { socket.accepts($0.part) } ?? false
    let round = socket == .rear || socket == .front
    let shape = RoundedRectangle(cornerRadius: round ? 40 : 14)
    let width: CGFloat = round ? 76 : socket == .drive ? 70 : 54
    return Button {
      if part != nil {
        var machine = lab.machine
        if machine.remove(socket) { edit(machine) }
      } else {
        switch socket {
        case .motor: install(.motor, at: socket)
        case .drive: install(.belt, at: socket)
        case .rear, .front: install(.wheel, at: socket)
        }
      }
    } label: {
      ZStack {
        Color.clear
        if part == nil || emphasis {
          shape.fill(
            emphasis ? Color.yellow.opacity(part == nil ? 0.93 : 0.23) : Color.ink.opacity(0.85)
          )
          .overlay(
            shape.strokeBorder(
              emphasis ? Color.yellow : Color.biscuit,
              style: StrokeStyle(lineWidth: 3, dash: [5, 5]))
          )
          .frame(width: width, height: round ? 72 : 50)
        }
        if part == nil {
          VStack(spacing: 0) {
            Image(systemName: "plus").font(.system(size: 18, weight: .heavy))
            Text(socket.label).font(.system(size: 16, weight: .bold))
          }.foregroundStyle(emphasis ? Color.ink : Color.biscuit)
        }
      }.frame(width: width, height: round ? 75 : 54).contentShape(Rectangle())
    }
    .accessibilityLabel(part.map { "拆下" + socket.label + "的" + $0.name } ?? "装上" + socket.label)
  }

  private var tray: some View {
    HStack(spacing: 11) {
      HStack(spacing: 5) {
        ForEach(MachinePart.allCases, id: \.self) { part in
          VStack(spacing: 0) {
            MachinePartArt(part: part).scaleEffect(0.59).frame(width: 73, height: 49)
            Text(part.name).foregroundStyle(Color.ink).font(.system(size: 16, weight: .heavy))
          }
          .frame(width: 78, height: 72)
          .background(Color.biscuit.gradient, in: RoundedRectangle(cornerRadius: 16))
          .shadow(color: Color.caramel.opacity(0.26), radius: 1, y: 3)
          .contentShape(Rectangle())
          .gesture(partGesture(part))
          .accessibilityElement(children: .ignore)
          .accessibilityLabel("装上" + part.name)
          .accessibilityAddTraits(.isButton)
          .accessibilityAction { install(part) }
        }
      }
      .padding(7)
      .background(Color.caramel.opacity(0.51), in: RoundedRectangle(cornerRadius: 22))
      Button(action: test) {
        Label(start == nil ? "启动" : "停车", systemImage: start == nil ? "play.fill" : "stop.fill")
          .font(.system(size: 24, weight: .heavy)).frame(width: 128, height: 65).toy(start == nil)
      }
    }
    .position(x: 350, y: 252)
  }

  private func partGesture(_ part: MachinePart) -> some Gesture {
    DragGesture(minimumDistance: 0, coordinateSpace: .named("MachineGame"))
      .updating($drag) { value, state, _ in
        if hypot(value.translation.width, value.translation.height) > 8 {
          state = (part, value.location)
        }
      }
      .onEnded { value in
        if hypot(value.translation.width, value.translation.height) < 30 {
          install(part)
          return
        }
        let frame = ClassicFrame(lab.machine)
        func distance(_ socket: MachineSocket) -> CGFloat {
          let p = frame.point(socket)
          return hypot(p.x - value.location.x, p.y - value.location.y)
        }
        let target = MachineSocket.allCases
          .filter { $0.accepts(part) }
          .min { distance($0) < distance($1) }
        if let target, distance(target) < 88 {
          install(part, at: target)
        }
      }
  }

  private var tools: some View {
    ZStack {
      Button {
        let index = experiments.firstIndex(of: challenge) ?? 0
        challenge = experiments[(index + 1) % experiments.count]
        IslandAudio.shared.play("tap")
      } label: {
        VStack(spacing: 5) {
          Label("\(lab.discoveries.count) / \(experiments.count)", systemImage: "star.fill")
          if play.advanced {
            HStack(spacing: 4) {
              Text(challenge.title)
              Image(
                systemName: lab.discoveries.contains(challenge)
                  ? "checkmark.circle.fill" : "chevron.right")
            }.font(.system(size: 16, weight: .heavy))
          }
        }
        .frame(width: play.advanced ? 143 : 111, height: play.advanced ? 72 : 55).toy()
      }
      .disabled(!play.advanced)
      .accessibilityHint(play.advanced ? "换一个发明挑战" : "")
      .position(x: 89, y: 51)
      HStack(spacing: 9) {
        Button {
          if let previous = history.popLast() { edit(previous, remember: false) }
        } label: {
          Image(systemName: "arrow.uturn.backward").frame(width: 56, height: 56).toy()
        }.accessibilityLabel("撤销").disabled(history.isEmpty).opacity(history.isEmpty ? 0.66 : 1)
        Button {
          edit(Machine())
        } label: {
          Image(systemName: "arrow.counterclockwise").frame(width: 56, height: 56).toy()
        }.accessibilityLabel("拆下所有零件")
      }
      .position(x: 613, y: 51)
    }.opacity(start == nil ? 1 : 0).allowsHitTesting(start == nil).accessibilityHidden(start != nil)
  }

  private func install(_ part: MachinePart, at socket: MachineSocket? = nil) {
    var next = lab.machine
    if next.install(part, at: socket) { edit(next) } else { play.tell("点车上的零件可以拆下") }
  }

  private func edit(_ next: Machine, remember: Bool = true) {
    guard lab.machine != next else { return }
    start = nil
    if remember {
      if history.count >= 30 { history.removeFirst() }
      history.append(lab.machine)
    }
    withAnimation(reduced ? nil : .spring(duration: 0.35, bounce: 0.34)) {
      lab.machine = next
    }
    lab.save()
    IslandAudio.shared.play("click")
  }

  private func test() {
    if start != nil {
      start = nil
      IslandAudio.shared.play("tap")
      return
    }
    // Lend missing parts only for this run. Discovery and saves use the actual build.
    var car = lab.machine
    if car[.motor] == nil { _ = car.install(.motor) }
    if car[.drive] == nil { _ = car.install(.belt) }
    for axle in [MachineSocket.rear, .front] where car[axle] == nil {
      _ = car.install(.wheel, at: axle)
    }
    runningCar = car
    shaft = 0
    throttle = 0
    target = 0.38
    lastTick = nil
    start = Date()
    if lab.record() {
      lab.save()
      play.recordFreePlay()
      play.tell("新发明 · " + car.experiment.title, sound: "win")
    } else {
      IslandAudio.shared.play("gear")
    }
  }
}
