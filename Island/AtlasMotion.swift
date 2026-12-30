import Foundation

/// Absolute poses in island coordinates. All timing is in seconds of visible map time.
enum AtlasMotion {
  private static func pulse(_ t: Double, _ center: Double, _ radius: Double) -> Double {
    let u = abs(t - center) / radius
    return u < 1 ? 0.5 + 0.5 * cos(.pi * u) : 0
  }

  struct Chick {
    let turn, lean, wing, blink: Double
    init(_ time: Double) {
      let t = time.truncatingRemainder(dividingBy: 5.7)
      let look = pulse(t, 1.2, 1.1)
      let flutter = pulse(t, 3.65, 1.12)
      turn = -0.21 - 0.38 * look + 0.65 * pulse(t, 3.6, 1.55)
      lean = -0.23 + 0.12 * pulse(t, 1.25, 0.26) - 0.16 * flutter + 0.03 * sin(time * 2.9)
      wing = 0.25 + 0.12 * cos(time * 3.2) + flutter * (0.86 + 0.69 * sin(t * 15))
      blink = pulse(t, 1.52, 0.1) + pulse(t, 4.68, 0.1)
    }
  }

  struct Dino {
    let nod, turn, tail, blink: Double
    init(_ time: Double) {
      let t = time.truncatingRemainder(dividingBy: 6.8)
      let look = pulse(t, 2.3, 1.95)
      let dip = pulse(t, 2.04, 0.34) + 0.76 * pulse(t, 2.77, 0.31)
      nod = 0.11 + 0.06 * sin(time * 2.4) + 0.24 * look - 0.42 * dip
      turn = -0.08 - 0.48 * look + 0.13 * sin(time * 1.7)
      tail = 0.12 + 0.40 * sin(time * 2.68) + 0.16 * sin(time * 5.36 + 0.4)
      blink = pulse(t, 2.05, 0.11) + pulse(t, 5.68, 0.11)
    }
  }

  struct Bunny {
    let height, stretch, ear, wave, tilt, blink: Double
    init(_ time: Double) {
      let t = time.truncatingRemainder(dividingBy: 6.1)
      // Take off from the feet. The ears trail the landing and settle after the body.
      func arc(_ start: Double, _ duration: Double) -> Double {
        let u = (t - start) / duration
        return max(0, 4 * u * (1 - u))
      }
      height = 0.51 * arc(0.94, 0.58) + 0.24 * arc(1.72, 0.4)
      let crouch = pulse(t, 0.81, 0.23) + pulse(t, 1.61, 0.17) + 0.6 * pulse(t, 2.2, 0.18)
      stretch = 1 - 0.14 * crouch + 0.06 * height
      ear =
        0.08 * sin(time * 3.3) + 0.36 * pulse(t, 1.68, 0.24)
        + 0.23 * pulse(t, 2.28, 0.21) - 0.24 * height
      let greet = pulse(t, 4.15, 1.36)
      wave = greet * (1.37 + 0.39 * sin(t * 11)) + height * 1.5
      tilt = -0.18 * greet + 0.05 * sin(time * 2.4)
      blink = pulse(t, 0.8, 0.09) + pulse(t, 2.17, 0.09) + pulse(t, 4.88, 0.1)
    }
  }

  struct Fish {
    let x, lift, z, yaw, tail: Double
    init(_ time: Double, trailing: Bool) {
      // Swim around the sign, following the tangent even on the tight side turns.
      let phase = time * (2 * .pi / 9.6) + (trailing ? .pi : 0)
      let c = cos(phase)
      let s = sin(phase)
      x = 1.69 * c
      lift = 0.09 * (1 - s)
      z = 1.17 + 0.95 * s + (0.24 * s - 0.25) * c * c
      let dz = c * (0.95 + 0.24 * c * c - 2 * s * (0.24 * s - 0.25))
      yaw = -atan2(dz, -1.69 * s)
      tail = 0.57 * sin(time * (trailing ? 10.8 : 9.6) + (trailing ? 1.7 : 0))
    }
  }

  struct Garden {
    let angle, light, x, z, heading, tail: Double
    init(_ time: Double, index: Int) {
      let t = time + 0.83 * Double(index)
      angle = (0.62 + t * 0.91 + 0.09 * sin(t * 1.62)).truncatingRemainder(dividingBy: 2 * .pi)
      light = 0.46 + 0.54 * pow(0.5 + 0.5 * cos(1.72 * t), 2)
      let phase = t * 0.83
      x = 0.34 * cos(phase)
      z = 0.216 * sin(phase)
      tail = 0.53 * sin(9.7 * t)
      heading = -atan2(0.216 * cos(phase), -0.34 * sin(phase)) + 0.085 * tail
    }
  }
}
