import Foundation

@main enum DriveChecks {
  static func main() {
    precondition(WorkshopDrive.tools.count == 30)
    for id in 0..<30 {
      var d = WorkshopDrive(id)
      let origin = d.x
      for _ in 0..<300 { d.step(1 / 60) }
      precondition(d.x == origin && d.tool == 0 && d.turn == 0, "uncommanded motion")
      d.goal = 1
      for _ in 0..<180 { d.step(1 / 60) }
      if id == 11 {
        precondition(d.jump == 0 && d.x == origin, "jump did not land")
      } else if id == 5 {
        precondition(d.wheels > 0 && d.tool > 0.99, "missing ground roll")
      } else {
        precondition(d.tool > 0.99 && d.x == origin, "tool coupled to travel")
      }
      d.input = 1
      for _ in 0..<90 { d.step(1 / 60) }
      precondition(d.x > origin && (d.tool > 0.99 || id == 11))
      d.input = 0
      for _ in 0..<120 { d.step(1 / 60) }
      let parked = d.x
      for _ in 0..<120 { d.step(1 / 60) }
      precondition(abs(d.x - parked) < 0.01)
      d.input = -1
      d.goal = 0
      for _ in 0..<240 { d.step(1 / 60) }
      precondition(d.x < parked && d.tool == 0 && d.x >= d.road.lowerBound)
      for rate in [30, 60, 120] {
        var m = WorkshopDrive(id)
        m.input = 1
        m.goal = 0.48
        for _ in 0..<rate * 2 { m.step(1 / Double(rate)) }
        precondition(abs(m.tool - 0.48) < 0.001 && m.x <= m.road.upperBound)
        let distance = m.x
        m.input = 0
        m.step(20)
        precondition(abs(m.x - distance) < 15, "resumed after suspension")
      }
    }
    // No part of the free-play road should depend on doing a job first.
    for id in 0..<30 {
      for rate in [30, 60, 120] {
        var play = WorkshopDrive(id)
        for sign in [1, -1] {
          let start = play.x
          play.steer(sign)
          for _ in 0..<(3 * rate) { play.step(1 / Double(rate)) }
          if play.ride {
            precondition((play.x - start) * Double(sign) > 1)
          } else {
            let edge = sign > 0 ? play.road.upperBound : play.road.lowerBound
            precondition(play.x == edge, "travel blocked for model \(id)")
            play.steer(sign)
            for _ in 0..<(rate / 10) { play.step(1 / Double(rate)) }
            precondition(abs(play.x - edge) > 5, "no edge feedback for \(id)")
          }
        }
        play.input = 0
        play.drag(to: 0)
        play.toggle()
        for _ in 0..<(rate / 5) { play.step(1 / Double(rate)) }
        precondition(play.tool > 0 || id == 19)
      }
    }
    var digger = WorkshopDrive(0)
    digger.toggle()
    for _ in 0..<120 { digger.step(1 / 60) }
    digger.drag(to: -140)
    digger.toggle()
    for _ in 0..<120 { digger.step(1 / 60) }
    precondition(digger.tool == 0 && !digger.moving)
    var crane = WorkshopDrive(1)
    crane.goal = 1
    for _ in 0..<120 { crane.step(1 / 60) }
    precondition(crane.x == crane.road.lowerBound)
    crane.input = 1
    for _ in 0..<180 { crane.step(1 / 60) }
    crane.goal = 0
    for _ in 0..<120 { crane.step(1 / 60) }
    precondition(crane.delivered)
    crane.toggle()
    crane.steer(-1)
    for _ in 0..<60 { crane.step(1 / 60) }
    precondition(crane.tool > 0.9 && crane.x < -80)
    print("PASS free travel and edge response for 30 models, mid-trip tools and continued play")
    print(
      "PASS 30 independent tools, idle, braking, reversal, intermediate stops, suspension and delivery"
    )
  }
}
