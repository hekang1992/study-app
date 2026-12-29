import Foundation

/// The child controls translation and a separate actuator. The unbounded
/// rotary coordinate on rides is an angle, elsewhere x is in workshop units.
struct WorkshopDrive {
  struct Tool {
    let on, off, icon: String
    init(_ on: String, _ off: String, _ icon: String) {
      self.on = on
      self.off = off
      self.icon = icon
    }
  }
  static let tools = [
    Tool("挖起沙土", "倒出沙土", "arrow.down.to.line"),
    Tool("吊起货物", "放下货物", "arrow.up.and.down"),
    Tool("举起车斗", "放平车斗", "truck.box.fill"),
    Tool("放下铲板", "抬起铲板", "arrow.down.to.line"),
    Tool("转动搅拌筒", "停止搅拌", "rotate.right.fill"),
    Tool("起飞", "降落", "airplane.departure"),
    Tool("升空", "降落", "arrow.up.and.down"),
    Tool("点火升空", "返回地面", "flame.fill"),
    Tool("下潜", "上浮", "water.waves"),
    Tool("拉响汽笛", "关掉汽笛", "speaker.wave.2.fill"),
    Tool("挥挥手", "放下手", "hand.wave.fill"),
    Tool("跳起来", "轻轻落地", "tennisball.fill"),
    Tool("展开翅膀", "收起翅膀", "leaf.fill"),
    Tool("低头吃叶子", "抬头", "leaf.fill"),
    Tool("夹紧钳子", "松开钳子", "scissors"),
    Tool("吹起风", "停风", "wind"),
    Tool("带我兜风", "慢慢停下", "ferriswheel"),
    Tool("木马起伏", "停下来", "arrow.up.and.down"),
    Tool("茶杯自转", "停止自转", "cup.and.saucer.fill"),
    Tool("打开灯", "关掉灯", "lightbulb.fill"),
    Tool("打开振动", "停止振动", "waveform"),
    Tool("举起货叉", "放下货叉", "shippingbox.fill"),
    Tool("打开扫刷", "关掉扫刷", "sparkles"),
    Tool("升起吊篮", "降下吊篮", "arrow.up.and.down"),
    Tool("伸出钻头", "收回钻头", "gearshape.2.fill"),
    Tool("加热升空", "缓缓降落", "flame.fill"),
    Tool("启动尾桨", "降落", "wind"),
    Tool("四桨起飞", "落地", "arrow.up.and.down"),
    Tool("扬起风帆", "回正风帆", "sailboat.fill"),
    Tool("鼓起气垫", "放下船身", "wind"),
  ]
  let id: Int
  var input = 0.0, goal = 0.0
  private(set) var x = 0.0, velocity = 0.0, tool = 0.0, turn = 0.0
  private(set) var clock = 0.0, rotor = 0.0
  var motor = false
  var dragging = false
  private(set) var collected = false, delivered = false
  private(set) var swept: Set<Int> = []
  private(set) var wheels = 0.0
  private(set) var jump = 0.0
  private(set) var landings = 0
  private var jumpSpeed = 0.0
  private(set) var dropX: Double?
  private(set) var pushed = -190.0
  private(set) var fall = 0.0
  private(set) var scoop = 0.0
  private(set) var release = 0.0
  private(set) var cargoSlide = 0.0
  private(set) var dumpAngle = 0.0
  private(set) var scoopPose = 0.0
  private(set) var scoopX = 0.0
  var cabMoving: Bool { abs(velocity) > 0.001 || dragging || input != 0 }
  var moving: Bool {
    if cabMoving || tool != goal || jump > 0 { return true }
    if id == 0 && (collected && scoop < 1 || delivered && release < 1) { return true }
    if id == 2 && (dropX != nil ? fall < 1 : tool > 0.42) { return true }
    if [8, 9, 19, 28].contains(id) { return true }
    return tool > 0
      && [4, 5, 6, 7, 10, 11, 12, 13, 17, 18, 20, 22, 24, 25, 26, 27, 29].contains(id)
  }
  var ride: Bool { (15...19).contains(id) }
  var road: ClosedRange<Double> {
    switch id {
    case 0: return -185 ... -75
    case 1: return -154...1
    case 7: return -68...68
    case 15...19: return -Double.greatestFiniteMagnitude...Double.greatestFiniteMagnitude
    case 21, 24: return -175...106
    default: return -190...190
    }
  }
  init(_ id: Int) {
    self.id = id
    if id == 0 || id == 1 { x = road.lowerBound } else if !ride && id != 7 { x = -92 }
  }
  // Raise the bucket over the rim as the chassis approaches it. This is
  // a pose correction only: neither travel nor the actuator waits for a pickup.
  var armPose: Double {
    let across = min(1, max(0, (x + 185) / 92))
    let lowered = 0.23 + 0.62 * across
    // Curl through the middle of the stroke even when its endpoints coincide.
    return lowered + (0.56 - lowered) * tool - 0.075 * across * sin(.pi * tool)
  }
  var airplanePitch: Double { max(0, (tool - 0.22) / 0.78) * (0.09 + 0.06 * velocity / 140) }
  var airplaneLift: Double {
    let f = max(0, (tool - 0.22) / 0.78)
    // Include the rear tyre contact while pivoting off and onto the runway.
    return 1 + 97 * sin(airplanePitch) + 11 * (1 - cos(airplanePitch)) + f * f * (3 - 2 * f) * 154
  }
  // At a hard stop, give an outward tap a short rebound instead of swallowing it.
  mutating func steer(_ sign: Int) {
    let direction = Double(sign)
    let edge = sign < 0 ? road.lowerBound : road.upperBound
    if !ride && abs(edge - x) < 8 {
      velocity = -direction * 190
    } else if velocity * direction < 0 {
      velocity = 0
    }
    input = direction
    if id == 19 && goal == 0 { goal = 1 }
  }
  mutating func toggle() {
    goal = goal > 0.5 ? 0 : 1
    motor = goal == 1
  }
  mutating func drag(to value: Double) {
    velocity = 0
    let before = x
    x = clamped(value)
    if id == 5 && tool < 0.08 { wheels += x - before }
    if id == 19 && x != before { goal = 1 }
  }
  private func clamped(_ value: Double) -> Double {
    min(road.upperBound, max(road.lowerBound, value))
  }
  static func leaf(_ i: Int) -> Double { 88 + 109 * sin(Double(i) * 9.31) }
  mutating func step(_ elapsed: Double) {
    let dt = max(0, min(0.05, elapsed))
    guard dt > 0 else { return }
    clock += dt
    let amount = min(1, max(0, goal))
    let delta = amount - tool
    let rate: Double
    switch id {
    case 7: rate = 0.38
    case 5, 6, 25, 26, 27: rate = 0.75
    case 0, 1, 21, 23, 24: rate = 1.05
    default: rate = 2.5
    }
    let change = min(rate * dt, abs(delta) * (1 - exp(-11 * dt)))
    tool = abs(delta) < 0.001 ? amount : tool + (delta > 0 ? change : -change)
    if id == 11 {
      // A jump has a launch impulse and gravity. Landing does not need a second tap.
      if goal > 0.5 && jump == 0 && jumpSpeed == 0 { jumpSpeed = 214 }
      if jump > 0 || jumpSpeed > 0 {
        let gravity = goal > 0.5 ? 392.0 : 546.0
        jump += jumpSpeed * dt - 0.5 * gravity * dt * dt
        jumpSpeed -= gravity * dt
        if jump <= 0 {
          jump = 0
          jumpSpeed = 0
          landings += 1
          goal = 0
        }
      }
    }
    let power = max(-1, min(1, input))
    var target = power * (ride ? 2.45 : 140)
    if id == 5 && goal > 0 && tool < 0.32 && power == 0 && !dragging {
      target = 126 * min(1, tool * 8)
    }
    if motor && ride && power == 0 && !dragging && (15...18).contains(id) {
      target = tool * (id == 16 ? 0.78 : 1.1)
    }
    if !dragging {
      velocity += (target - velocity) * (1 - exp(-dt * (target == 0 ? 12 : 7)))
      if abs(velocity) < 0.0001 { velocity = 0 }
      let next = x + velocity * dt
      let oldX = x
      x = clamped(next)
      if id == 5 && tool < 0.24 { wheels += x - oldX }
      if abs(x - next) > 0.001 { velocity = 0 }
    }
    turn += dt * tool
    rotor += dt * max(tool, min(1, abs(velocity) / 140))
    if id == 0 || id == 1 {
      if x <= road.lowerBound + 24 && tool > 0.74 { collected = true }
      if collected && x >= road.upperBound - 18 && tool < 0.22 { delivered = true }
    }
    if id == 0 {
      if collected { scoop = min(1, scoop + dt * 4.2) }
      if delivered {
        if release == 0 {
          scoopPose = armPose
          scoopX = x
        }
        release = min(1, release + dt * 1.9)
      }
    }
    if id == 3 && tool > 0.7 { pushed = max(pushed, x) }
    if id == 22 && tool > 0.4 {
      for i in 0..<36 where abs(Self.leaf(i) - x - 124) < 24 { swept.insert(i) }
      delivered = swept.count == 36
    }
    if id == 13 && abs(x - 57) < 36 && tool > 0.8 { delivered = true }
    if id == 14 {
      if abs(x - (dropX ?? 99)) < 30 && tool > 0.68 { collected = true }
      if collected && tool < 0.3 {
        dropX = x
        delivered = x < -30
        collected = false
      }
    }
    if id == 2 && dropX == nil {
      cargoSlide = max(0, min(1, cargoSlide + dt * max(0, tool - 0.42) * 3.9))
      if cargoSlide == 1 {
        dropX = x
        dumpAngle = 1.02 * tool
      }
    }
    if dropX != nil { fall = min(1, fall + dt * 1.7) }
  }
}
