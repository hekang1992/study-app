import Foundation

/// A seekable timeline. Joint positions depend on phase, never the number of frames drawn.
struct WorkshopAction {
  let id: Int, mask: Int
  let t: Double
  init(_ id: Int, _ mask: Int, _ phase: Double) {
    self.id = id
    self.mask = mask
    t = max(0, min(1, phase))
  }
  func alt(_ i: Int) -> Bool { mask & (1 << i) != 0 }
  func ramp(_ a: Double, _ b: Double) -> Double {
    let f = max(0, min(1, (t - a) / (b - a)))
    return f * f * (3 - 2 * f)
  }
  func arc(_ a: Double, _ b: Double) -> Double {
    let f = max(0, min(1, (t - a) / (b - a)))
    return 4 * f * (1 - f)
  }
  func curve(_ data: [(Double, Double)]) -> Double {
    for (p, q) in zip(data, data.dropFirst()) where t <= q.0 {
      return p.1 + (q.1 - p.1) * ramp(p.0, q.0)
    }
    return data.last?.1 ?? 0
  }
  static let seconds: [Double] = [
    9.6, 8.6, 7.8, 7.5, 7.9, 9.5, 8.4, 8.1, 8.8, 8.2, 7.6, 7.8, 7.7, 8, 7.6, 7.9, 9.8, 8.5, 8.4, 9,
    8.6, 8.2, 7.9, 8.1, 8.5, 9.2, 8.9, 8.1, 8.8, 8.4,
  ]
  static let cues = [
    ["伸出大臂", "挖起沙土", "抬高转运", "倒入料箱"],
    ["停靠货场", "升起吊钩", "移动货物", "放上货台"],
    ["倒车进场", "举起车斗", "卸下货物", "放平车斗"],
    ["驶向沙堆", "放下铲板", "推开路障", "路通了"],
    ["准备搅拌", "滚筒搅拌", "倒出水泥", "铺平路面"],
    ["螺旋桨加速", "沿跑道滑行", "机头抬起", "穿过云层"],
    ["旋翼加速", "垂直升空", "飞向山谷", "降落停机坪"],
    ["引擎预热", "点火升空", "穿过云层", "飞向星球"],
    ["观察水面", "潜入海底", "探访珊瑚", "照亮鱼群"],
    ["汽笛启航", "明轮拨水", "穿过浮标", "靠近码头"],
    ["接通信号", "抬起双臂", "迈步巡逻", "挥手致意"],
    ["发现小球", "加速追球", "接住小球", "摇尾返回"],
    ["张开鞘翅", "振翅起飞", "飞过花丛", "停在花旁"],
    ["探头闻叶", "迈过石头", "甩动尾巴", "低头吃叶"],
    ["举起双钳", "横着走", "捡起贝壳", "送回沙滩"],
    ["微风吹来", "叶片加速", "齿轮传动", "吹散种子"],
    ["坐好出发", "慢慢上升", "越过顶点", "回到起点"],
    ["木马上场", "绕着转台跑", "木马起伏", "转回原位"],
    ["茶杯出发", "绕圈旋转", "反向自转", "慢慢停稳"],
    ["夜幕降临", "灯光亮起", "巡照海湾", "引船入港"],
    ["钢轮向前", "压平路面", "慢慢倒车", "回到起点"],
    ["对准货物", "托起箱子", "运到前方", "放低货叉"],
    ["开动双刷", "靠近落叶", "扫净路面", "慢慢停稳"],
    ["驶到工位", "升起吊篮", "高处停留", "收回升降臂"],
    ["刀盘启动", "伸出钻头", "旋转推进", "收回钻头"],
    ["点燃火焰", "气球上升", "随风飘动", "缓缓降落"],
    ["尾桨启动", "飞艇上升", "空中巡航", "下降减速"],
    ["四桨加速", "垂直起飞", "向前飞行", "平稳降落"],
    ["转动主帆", "顺风出发", "调整前帆", "迎风减速"],
    ["风扇加速", "船身抬高", "贴水滑行", "缓缓停稳"],
  ]
  static func marks(_ model: Int) -> [Double] {
    switch model {
    case 0: return [0.19, 0.40, 0.67, 0.846]
    case 1: return [0.11, 0.39, 0.66, 0.94]
    case 2: return [0.21, 0.39, 0.67, 1]
    case 5: return [0.11, 0.33, 0.54, 0.91]
    default: return [0.19, 0.435, 0.69, 0.96]
    }
  }
  var cue: String {
    let cut: [Double]
    switch id {
    case 0: cut = [0.25, 0.425, 0.695]
    case 1: cut = [0.13, 0.4, 0.69]
    case 2: cut = [0.23, 0.43, 0.77]
    case 5: cut = [0.14, 0.36, 0.62]
    default: cut = [0.25, 0.5, 0.75]
    }
    return Self.cues[id][cut.firstIndex(where: { t < $0 }) ?? 3]
  }
  var dumpTilt: Double { 1.02 * (ramp(0.23, 0.60) - ramp(0.77, 1)) }
  var drumSpin: Double { (alt(3) ? -1 : 1) * cycle * 2.4 }
  var bladeTilt: Double { 0.43 - 0.43 * ramp(0.08, 0.25) + 0.42 * ramp(0.83, 1) }
  var hover: Double { ramp(0.15, 0.42) - ramp(0.74, 0.985) }
  var skidAngle: Double { 0.046 * sin(t * 10) * hover }
  var helicopterPitch: Double { -0.13 * arc(0.34, 0.74) }
  var rotorTime: Double {
    // Integrate the ramp so acceleration never reverses as it ends.
    let f = min(1, t / 0.25)
    return 0.25 * (f * f * f - 0.5 * f * f * f * f) + max(0, t - 0.25)
  }
  // A single body-space contact pose feeds the bed and the airborne cargo.
  func loadPoint(_ i: Int) -> SIMD3<Double> {
    let dx = sin(Double(i) * 9.31)
    let dy = cos(Double(i) * 17.62)
    let when = 0.448 + Double(i % 13) * 0.014
    let stop = WorkshopAction(2, mask, min(t, when))
    let slip = stop.ramp(when - 0.141, when)
    let x = (1 - slip) * (64 + dx * 46) - slip * 24
    let y = 32 + dy * 7
    let point = SIMD3(
      stop.travel - 109 + x * cos(stop.dumpTilt) - y * sin(stop.dumpTilt),
      94 + x * sin(stop.dumpTilt) + y * cos(stop.dumpTilt), dy * 29)
    let f = min(1, max(0, (t - when) / 0.126))
    return point + SIMD3(-f * (56 + dx * 32), f * f * (11 + Double(i % 22) - point.y), dy * 6 * f)
  }
  func concrete(_ i: Int) -> SIMD3<Double> {
    let pour = 0.48 + Double(i) * 0.01
    let f = max(0, min(1, (t - pour) / 0.117))
    let x = WorkshopAction(4, mask, pour).travel - 150 + sin(Double(i) * 9.31) * 7
    return SIMD3(x - 52 * f, 70 - 65 * f * f, cos(Double(i) * 17.62) * 23)
  }
  // The tool, load and telescoping actuator share the same displacement.
  var stroke: Double {
    switch id {
    case 21: return 104 * (ramp(0.19, 0.46) - ramp(0.75, 0.98))
    case 23: return 90 * (ramp(0.24, 0.55) - ramp(0.72, 0.98))
    case 24: return 48 * (ramp(0.22, 0.68) - ramp(0.77, 1))
    default: return 0
    }
  }
  // Smooth acceleration and coast-down with zero angular speed at both ends.
  var propellerTurn: Double {
    let duration = 0.2
    func ease(_ u: Double) -> Double {
      let x = min(1, u / duration)
      return duration * x * x * x * (1 - x / 2) + max(0, u - duration)
    }
    return (t <= 0.5 ? ease(t) : 1 - duration - ease(1 - t)) * 2 * .pi
  }
  // The drill cylinder spans local x=24...34. Hold the inboard face at 24.
  var shaftScale: Double { 1 + stroke / 10 }
  var shaftOffset: Double { 24 * (1 - shaftScale) }
  var sailAngle: Double { 0.47 * sin(2 * .pi * t) }
  var travel: Double {
    switch id {
    case 0: return -221 + 36 * ramp(0, 0.15) + 94 * ramp(0.48, 0.69) - 94 * ramp(0.845, 1)
    case 1: return -154 + 18 * ramp(0, 0.11) + 137 * ramp(0.40, 0.66)
    case 2: return 139 - 104 * ramp(0, 0.27)
    case 3: return -177 + 246 * ramp(0.05, 0.86)
    case 4: return 82 + 42 * ramp(0.76, 1)
    case 5:
      let u = max(0, t - 0.11)
      return 1170 * u * u
    case 6: return -108 + 216 * ramp(0.39, 0.76)
    case 7: return 12 * sin(t * 4) * ramp(0.34, 1)
    case 8: return -124 + 260 * ramp(0.06, 1)
    case 9: return -168 + 314 * ramp(0.06, 0.97)
    case 10: return -111 + 195 * ramp(0.37, 0.86)
    case 11: return -154 + 223 * ramp(0.16, 0.61) - 209 * ramp(0.69, 1)
    case 12: return -128 + 256 * ramp(0.22, 0.85)
    case 13: return -132 + 189 * ramp(0.13, 0.74)
    case 20: return -108 + 216 * (ramp(0, 0.49) - ramp(0.51, 1))
    case 21: return -116 + 34 * ramp(0, 0.19) + 163 * ramp(0.46, 0.75)
    case 22: return -176 + 329 * ramp(0.12, 0.94)
    case 23: return -92 + 107 * ramp(0, 0.24)
    case 24: return -115 + 81 * ramp(0.38, 0.71)
    case 25: return -89 + 178 * ramp(0.34, 0.89)
    case 26: return -160 + 320 * ramp(0.18, 0.96)
    case 27: return -108 + 216 * ramp(0.43, 0.76)
    case 28: return -168 + 325 * ramp(0.12, 0.98)
    case 29: return -190 + 368 * ramp(0.29, 0.97)
    case 14: return -111 + 220 * ramp(0, 0.53) - 172 * ramp(0.64, 1)
    default: return 0
    }
  }
  // Pitch around the rear contact patch until the wheels clear the runway.
  var noseUp: Double { 0.205 * ramp(0.36, 0.575) + 0.036 * arc(0.575, 0.9) }
  var airborne: Double {
    let d = max(0, t - 0.409)
    return 828 * d * d
  }
  // This airframe has fixed gear. Coast down after liftoff instead of folding through the cabin.
  var wheelDistance: Double {
    let dt = min(0.19, max(0, t - 0.409))
    return min(travel, 1170 * 0.299 * 0.299) + 2340 * 0.299 * dt * (1 - dt / 0.38)
  }
  var bank: Double { 0.17 * sin(12 * t) * ramp(0.52, 0.77) }
  var heading: Double { 0.44 * ramp(0.49, 0.94) }
  static let boomX = 86.0
  static let binX = 177.0
  static let windZ = -211.0
  var slew: Double { 0.045 - 0.135 * (ramp(0.27, 0.43) - ramp(0.43, 0.58)) }
  var jaw: Double { 0.48 * (1 - ramp(0.27, 0.43) + ramp(0.714, 0.81)) }
  func grit(_ i: Int, grab: Bool) -> SIMD3<Double> {
    let dx = sin(Double(i) * 9.31)
    let dy = cos(Double(i) * 17.62)
    let slide = ramp(0.685 + Double(i % 9) * 0.009, 0.74 + Double(i % 9) * 0.009)
    return SIMD3(grab ? dx * 6 : -7 + dx * 8 - 49 * slide, -49 + dy * 5, dy * 12)
  }
  func release(_ i: Int, grab: Bool) -> SIMD3<Float> {
    let when = WorkshopAction(0, mask, 0.74 + Double(i % 9) * 0.009)
    let k = when.excavator
    let offset = when.grit(i, grab: grab)
    let x = k.x + offset.x * cos(k.tilt) - offset.y * sin(k.tilt)
    let y = k.y + offset.x * sin(k.tilt) + offset.y * cos(k.tilt)
    return SIMD3(
      Float(when.travel + x * cos(when.slew) + offset.z * sin(when.slew)),
      Float(y), Float(offset.z * cos(when.slew) - x * sin(when.slew)))
  }
  static let runway = 1.0
  var wheelRise: Double { 97 * sin(noseUp) + 11 * (1 - cos(noseUp)) }
  var lift: Double {
    switch id {
    case 5: return Self.runway + wheelRise + airborne
    case 6: return (alt(2) ? 3 : -3.5) + hover * (177 + 6 * sin(19 * t))
    case 7:
      let u = max(0, t - 0.238)
      return 1480 * u * u
    case 8: return -48 * ramp(0.18, 0.53) + 13 * sin(8 * t)
    case 9: return 5 * sin(23 * t)
    case 10: return abs(sin(travel * 0.063)) * 7
    case 11: return 47 * arc(0.4, 0.62) + abs(sin(travel * 0.054)) * 5
    case 12: return 146 * arc(0.22, 0.89) + 7 * sin(t * 33) * arc(0.22, 0.89)
    case 25: return 124 * (ramp(0.19, 0.56) - ramp(0.73, 1))
    case 26: return 36 + 112 * hover + 6 * sin(14 * t)
    case 27: return (151 + 5 * sin(19 * t)) * hover
    case 28: return 3 * sin(13 * t)
    case 29: return 14 * (ramp(0.15, 0.36) - ramp(0.79, 1))
    case 13: return 30 * arc(0.29, 0.59) + abs(sin(travel * 0.061)) * 4
    default: return 0
    }
  }
  // Two-link inverse kinematics. The bucket hinge follows the digging arc and unloads above the bin.
  var excavator: (x: Double, y: Double, boom: Double, stick: Double, curl: Double, tilt: Double) {
    let desiredX = curve([
      (0, 155), (0.20, 189), (0.39, 154), (0.56, 151), (0.72, 181), (0.87, 186), (1, 155),
    ])
    let y = curve([
      (0, 96), (0.17, 110), (0.27, 87), (0.35, 86), (0.44, 121), (0.56, 152), (0.71, 165),
      (0.83, 163), (0.92, 156), (1, 125),
    ])
    let curl =
      alt(3)
      ? 0
      : curve([
        (0, 0), (0.25, 0.26), (0.42, -0.34), (0.67, -0.52), (0.755, 1.08), (0.85, 1.08), (0.975, 0),
        (1, 0),
      ])
    let x = Self.boomX + min(desiredX - 18, sqrt(max(0, 198 * 198 - (y - 87) * (y - 87))))
    let dx = x - Self.boomX
    let dy = y - 87
    let a = hypot(65.0, 77)
    let b = hypot(72.0, 68)
    let ab = -acos(max(-1, min(1, (dx * dx + dy * dy - a * a - b * b) / (2 * a * b))))
    let main = atan2(dy, dx) - atan2(b * sin(ab), a + b * cos(ab)) - atan2(77.0, 65.0)
    let fore = ab + atan2(77.0, 65.0) + atan2(68.0, 72.0)
    return (x, y, main, fore, curl - main - fore, curl)
  }
  var cycle: Double { 2 * .pi * (t - sin(t * 2 * .pi) / (2 * .pi)) }
}

/// Motion between two poses, shared by the display clock and the controls.
struct WorkshopMove: Equatable {
  let start: Date
  let from: Double
  let to: Double
  let duration: Double
  init(model: Int, from: Double, index: Int, now: Date) {
    start = now
    self.from = from
    to = WorkshopAction.marks(model)[index]
    duration = max(0.18, abs(to - from) * WorkshopAction.seconds[model] * 0.88)
  }
  func position(_ elapsed: Double) -> Double {
    let x = max(0, min(1, elapsed / duration))
    return from + (to - from) * x * x * (3 - 2 * x)
  }
}

extension WorkshopAction {
  /// Three equally spaced seats, starting exactly at the authored rest pose.
  func rideSeat(_ index: Int) -> (x: Double, z: Double, yaw: Double, bob: Double) {
    let delta = 2 * cycle
    let phase = Double(index - 1) * (2 * Double.pi / 3) + delta
    let r = id == 17 ? 86.0 : 92.0
    let turn = id == 17 ? delta : -cycle * (alt(index) ? 6 : 4)
    let rise = 9 * sin(3 * delta + Double(index) * 2) * ramp(0, 0.12) * (1 - ramp(0.88, 1))
    return (r * sin(phase), r * cos(phase), turn, id == 17 ? rise : 0)
  }
}

extension WorkshopAction {
  // The claw extends upwards in its rest frame. Sweep outwards from the
  // shoulder so a raised claw stays clear of the rotating head.
  func shoulder(_ index: Int) -> Double {
    let side = index == 0 ? -1.0 : 1.0
    let salute = ramp(0, 0.2) - ramp(0.26, 0.39) + ramp(0.73, 0.84) - ramp(0.95, 1)
    let wave = salute * (0.35 + 0.14 * sin(42 * t + side))
    let march = sin(travel / 14) * 0.16 * arc(0.35, 0.87)
    return side * min(-0.23, -0.75 + wave + side * march)
  }
  var beetleBank: Double { 0.24 * sin(2 * t * .pi) * ramp(0.22, 0.31) * (1 - ramp(0.8, 0.89)) }
}
