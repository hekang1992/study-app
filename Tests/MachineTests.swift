import Foundation

// swiftc Island/Machine.swift Tests/MachineTests.swift -o work/MachineTests && work/MachineTests
@main
enum MachineTests {
  static func main() throws {
    var machine = Machine()
    precondition(machine.experiment == .noPower)
    precondition(!machine.install(.motor, at: .front))
    precondition(machine == Machine())
    precondition(machine.install(.motor))
    precondition(machine.experiment == .disconnected)
    precondition(!machine.install(.motor))
    precondition(machine.install(.belt))
    precondition(machine.experiment == .idle)
    precondition(machine.install(.wheel))
    precondition(machine.experiment == .wobble)
    precondition(machine.install(.wheel))
    precondition(machine.experiment == .drive)
    precondition(machine[.front] == .wheel && machine[.rear] == .wheel)
    let drive = machine.pose(at: 1.7)
    precondition(drive.travel > 0 && drive.angle == 0)
    precondition(machine.install(.gear))
    precondition(machine[.drive] == .gear && machine.experiment == .reverse)
    let reverse = machine.pose(at: 1.7)
    precondition(reverse.travel < 0 && reverse.shaft > 0 && reverse.axle < 0)
    precondition(machine.install(.tire, at: .rear))
    precondition(machine.experiment == .uneven)
    precondition(machine.pose(at: 1.7).angle > 0)
    precondition(machine.install(.belt))
    precondition(machine.install(.tire))
    precondition(machine.experiment == .race)
    precondition(machine.pose(at: 1.7).travel > drive.travel)
    precondition(machine.install(.fan, at: .front))
    precondition(machine.experiment == .wheelie)
    let tilted = machine.pose(at: 1.7)
    precondition(tilted.angle < 0 && tilted.lift > 0)
    precondition(machine.install(.fan))
    precondition(machine.experiment == .fly)
    precondition(machine.pose(at: 1.7).lift > tilted.lift)
    precondition(machine.pose(at: 1.7).angle == 0)
    precondition(machine.install(.gear))
    precondition(machine.experiment == .gust)
    precondition(machine.pose(at: 1.7).lift == 0)
    precondition(machine.remove(.motor))
    precondition(!machine.remove(.motor))
    precondition(machine.pose(at: 1.7).shaft == 0 && machine.pose(at: 1.7).axle == 0)
    print("PASS power, transmission, axle swaps, tilt, flight and reverse airflow")

    var lab = MachineLab()
    let suite = "MachineTests.\(UUID())"
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }
    var seen = Set<MachineExperiment>()
    for drive in [MachinePart.gear, .belt] {
      for rear in [MachinePart.wheel, .tire, .fan] {
        for front in [MachinePart.wheel, .tire, .fan] {
          var car = Machine()
          precondition(car.install(front, at: .front))
          precondition(car.install(rear, at: .rear))
          precondition(car.install(drive))
          precondition(car.install(.motor))
          lab.machine = car
          precondition(car.experiment.isDiscovery)
          precondition(lab.record() == seen.insert(car.experiment).inserted)
          precondition(!lab.record())
          for frame in 0...240 {
            let pose = car.pose(at: Double(frame) / 60)
            precondition(abs(pose.angle) < 0.27 && abs(pose.lift) < 55)
            precondition(pose.travel.isFinite && pose.axle.isFinite)
          }
          lab.save(to: defaults)
          precondition(MachineLab.load(from: defaults) == lab)
        }
      }
    }
    precondition(seen == Set(MachineExperiment.allCases.filter(\.isDiscovery)))
    lab.machine = Machine()
    precondition(!lab.record() && seen == lab.discoveries)
    print("PASS 18 complete designs, unique discoveries and local persistence")
  }
}
