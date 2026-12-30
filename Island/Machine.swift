import Foundation

enum MachinePart: String, CaseIterable, Codable {
  case motor, belt, gear, wheel, tire, fan

  var name: String {
    switch self {
    case .motor: "马达"
    case .belt: "皮带"
    case .gear: "齿轮"
    case .wheel: "小轮"
    case .tire: "大轮"
    case .fan: "风扇"
    }
  }
}

enum MachineSocket: String, CaseIterable, Codable {
  case motor, drive, rear, front

  func accepts(_ part: MachinePart) -> Bool {
    switch self {
    case .motor: part == .motor
    case .drive: part == .belt || part == .gear
    case .rear, .front: part == .wheel || part == .tire || part == .fan
    }
  }
}

enum MachineExperiment: String, Codable, CaseIterable {
  case noPower, disconnected, idle, wobble
  case drive, race, reverse, uneven, wheelie, fly, gust

  var isDiscovery: Bool {
    switch self {
    case .noPower, .disconnected, .idle, .wobble: false
    default: true
    }
  }

  var title: String {
    switch self {
    case .noPower: "装个马达试试"
    case .disconnected: "皮带或齿轮能传递动力"
    case .idle: "转轴上可以装轮子或风扇"
    case .wobble: "还有一边空着呢"
    case .drive: "小轮快跑"
    case .race: "大轮飞驰"
    case .reverse: "倒着开"
    case .uneven: "高低轮"
    case .wheelie: "翘翘车"
    case .fly: "双扇飞船"
    case .gust: "旋风吹吹"
    }
  }
}

struct MachinePose {
  var shaft = 0.0
  var axle = 0.0
  var angle = 0.0
  var lift = 0.0
  var travel = 0.0
}

struct Machine: Equatable, Codable {
  private var parts: [MachineSocket: MachinePart] = [:]

  subscript(socket: MachineSocket) -> MachinePart? { parts[socket] }

  // Prefer a free axle, then replace a different part. Dragging chooses an axle explicitly.
  func destination(for part: MachinePart) -> MachineSocket? {
    let sockets = MachineSocket.allCases.filter { $0.accepts(part) }
    return sockets.first { self[$0] == nil } ?? sockets.first { self[$0] != part }
  }

  mutating func install(_ part: MachinePart, at selected: MachineSocket? = nil) -> Bool {
    guard let seat = selected ?? destination(for: part), seat.accepts(part),
      self[seat] != part
    else { return false }
    parts[seat] = part
    return true
  }

  mutating func remove(_ socket: MachineSocket) -> Bool {
    parts.removeValue(forKey: socket) != nil
  }

  var experiment: MachineExperiment {
    guard self[.motor] != nil else { return .noPower }
    guard let drive = self[.drive] else { return .disconnected }
    let outputs = [self[.front], self[.rear]].compactMap { $0 }
    guard outputs.count == 2 else { return outputs.isEmpty ? .idle : .wobble }
    if outputs.allSatisfy({ $0 == .fan }) { return drive == .gear ? .gust : .fly }
    if outputs.contains(.fan) { return .wheelie }
    if self[.front] != self[.rear] { return .uneven }
    if drive == .gear { return .reverse }
    return self[.front] == .wheel ? .drive : .race
  }

  static let duration = 4.0

  // Smooth acceleration and braking. The belt keeps the direction, meshed gears reverse it.
  func pose(at seconds: Double) -> MachinePose {
    guard self[.motor] != nil else { return MachinePose() }
    let progress = min(max(seconds / Self.duration, 0), 1)
    let power = sin(.pi * progress)
    let turns = progress - sin(2 * .pi * progress) / (2 * .pi)
    return driven(shaft: turns * 8 * .pi, power: power)
  }

  func driven(shaft: Double, power: Double) -> MachinePose {
    guard self[.motor] != nil else { return MachinePose() }
    var pose = MachinePose(shaft: shaft)
    guard let drive = self[.drive] else { return pose }
    pose.axle = pose.shaft * (drive == .gear ? -1 : 1)
    let wave = sin(pose.axle)
    let rearHigh = self[.rear] == .tire ? 1.0 : -1.0
    switch experiment {
    case .noPower, .disconnected, .idle: break
    case .wobble:
      pose.angle = (self[.rear] == nil ? -1.0 : 1.0) * power * (0.055 + 0.03 * wave)
      pose.lift = abs(pose.angle) * 108
    case .drive, .race, .reverse:
      pose.travel = pose.axle * (self[.rear] == .tire ? 45 : 34)
      pose.lift = power * (1 + wave)
    case .uneven:
      pose.travel = pose.axle * 39.5
      pose.angle = rearHigh * power * (0.052 + 0.015 * wave)
      pose.lift = power * 6
    case .wheelie:
      let direction = self[.rear] == .fan ? 1.0 : -1.0
      pose.angle = direction * power * (0.182 + 0.02 * wave)
      pose.lift = abs(pose.angle) * 108
      pose.travel = pose.axle * 29
    case .fly:
      pose.lift = (38 + 4 * wave) * power
    case .gust: break
    }
    return pose
  }

  fileprivate var valid: Bool { parts.allSatisfy { $0.key.accepts($0.value) } }
}

struct MachineLab: Codable, Equatable {
  var machine = Machine()
  private(set) var discoveries = Set<MachineExperiment>()

  mutating func record() -> Bool {
    let result = machine.experiment
    return result.isDiscovery && discoveries.insert(result).inserted
  }

  private static let key = "island.machines.v1"

  func save(to defaults: UserDefaults = .standard) {
    guard let data = try? JSONEncoder().encode(self) else { return }
    defaults.set(data, forKey: Self.key)
  }

  static func load(from defaults: UserDefaults = .standard) -> Self {
    guard let data = defaults.data(forKey: key),
      let saved = try? JSONDecoder().decode(Self.self, from: data),
      saved.machine.valid, saved.discoveries.allSatisfy(\.isDiscovery)
    else { return Self() }
    return saved
  }
}
