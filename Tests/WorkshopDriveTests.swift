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
    var crane = WorkshopDrive(1)
    crane.goal = 1
    for _ in 0..<120 { crane.step(1 / 60) }
    precondition(crane.x == crane.road.lowerBound)
    crane.input = 1
    for _ in 0..<180 { crane.step(1 / 60) }
    crane.goal = 0
    for _ in 0..<120 { crane.step(1 / 60) }
    precondition(crane.delivered)
    print(
      "PASS 30 independent tools, idle, braking, reversal, intermediate stops, suspension and delivery"
    )
  }
}
