import Foundation

@main enum AtlasMotionTests {
  static func main() {
    typealias Motion = AtlasMotion
    var jumps = 0
    var lastHeight = 0.0
    for i in 0...6000 {
      let time = Double(i) / 120
      let a = Motion.Fish(time, trailing: false)
      let b = Motion.Fish(time, trailing: true)
      let next = Motion.Fish(time + 0.001, trailing: false)
      let heading = atan2(next.z - a.z, next.x - a.x)
      precondition(cos(a.yaw + heading) > 0.99999)
      precondition(hypot(a.x - b.x, a.z - b.z) > 1.8)
      precondition(hypot(a.x / 2.22, a.z / 2.4) < 0.95)
      let chick = Motion.Chick(time)
      let dino = Motion.Dino(time)
      let bunny = Motion.Bunny(time)
      for blink in [chick.blink, dino.blink, bunny.blink] {
        precondition((0...1).contains(blink))
      }
      precondition((0.85...1.04).contains(bunny.stretch))
      precondition((0...0.51).contains(bunny.height))
      precondition(abs(bunny.height - lastHeight) < 0.031)
      if time < 6.1 && bunny.height > 0 && lastHeight == 0 { jumps += 1 }
      lastHeight = bunny.height
      precondition(abs(chick.wing - Motion.Chick(time + 0.001).wing) < 0.014)
      precondition(abs(dino.nod - Motion.Dino(time + 0.001).nod) < 0.003)
    }
    precondition(jumps == 2)
    print("PASS 6001 atlas poses, swim direction and spacing, double hop and joint continuity")
  }
}
