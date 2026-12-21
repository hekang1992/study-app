import Foundation

@main enum ClearanceSamples {
  static func main() {
    for id in [0, 2, 4, 5, 6] {
      let frames = Int(120 * WorkshopAction.seconds[id])
      for i in 0...frames {
        let t = Double(i) / Double(frames)
        let a = WorkshopAction(id, 0, t)
        if id == 0 {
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
