import Foundation

@main enum ClearanceSamples {
  static func main() {
    // Sweep the interactive controls as well as the independent story poses.
    for id in [0, 5] {
      var drive = WorkshopDrive(id)
      for frame in 0...840 {
        drive.goal = frame < 240 || (frame >= 480 && frame < 690) ? 1 : 0
        drive.input = frame >= 130 && frame < 340 ? 1 : frame >= 600 ? -1 : 0
        drive.step(1.0 / 120)
        if id == 0 {
          let a = WorkshopAction(0, 0, drive.armPose)
          let k = a.excavator
          print(
            0, a.t, drive.x, k.x, k.y, k.tilt, 0, a.jaw, WorkshopAction.binX, WorkshopAction.boomX,
            k.boom, k.stick)
        } else {
          print(
            5, drive.clock, drive.x, drive.airplaneLift, -0.29, drive.airplanePitch, 0,
            drive.wheels, WorkshopAction.windZ, 1, drive.rotor, 0)
        }
      }
    }
    for id in [0, 2, 4, 5, 6] + Array(20...29) {
      let frames = Int(120 * WorkshopAction.seconds[id])
      for i in 0...frames {
        let t = Double(i) / Double(frames)
        let a = WorkshopAction(id, 0, t)
        if id >= 20 {
          print(
            id, t, a.stroke, a.shaftScale, a.shaftOffset, a.propellerTurn, a.sailAngle,
            a.lift, a.travel, 0, 0, 0)
        } else if id == 0 {
          let k = a.excavator
          print(
            id, t, a.travel, k.x, k.y, k.tilt, a.slew, a.jaw, WorkshopAction.binX,
            WorkshopAction.boomX, k.boom, k.stick)
        } else if id == 2 || id == 4 || id == 6 {
          let alt = WorkshopAction(id, 15, t)
          print(
            id, t, a.dumpTilt, a.drumSpin, alt.drumSpin, a.skidAngle, a.helicopterPitch, a.lift,
            alt.lift, 0, 0, 0)
        } else {
          print(
            id, t, a.travel, a.lift, a.heading, a.noseUp, a.bank, a.wheelDistance,
            WorkshopAction.windZ, WorkshopAction.runway, a.rotorTime, 0)
        }
      }
    }
  }
}
