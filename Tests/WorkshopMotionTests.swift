import Foundation

@main enum Checks {
  static func main() throws {
    for id in [17, 18] {
      for mask in 0..<16 {
        for frame in 0...1200 {
          let action = WorkshopAction(id, mask, Double(frame)/1200)
          let seats = (0..<3).map { action.rideSeat($0) }
          for i in seats.indices {
            let p = seats[i], q = seats[(i + 1) % 3]
            precondition(abs(p.bob) <= 9 && hypot(p.x, p.z) > 85.99)
            precondition(hypot(p.x - q.x, p.z - q.z) > 148)
            if frame == 0 || frame == 1200 { precondition(abs(p.bob) < 1e-6) }
          }
        }
      }
    }
    print("PASS 32 ride variants, constant spacing, closed orbit and pony lift")
    for frame in 0...1200 {
      let time = Double(frame) / 1200
      let robot = WorkshopAction(10, 0, time)
      let beetle = WorkshopAction(12, 0, time)
      precondition(robot.shoulder(0) >= 0.23 && robot.shoulder(1) <= -0.23)
      if time <= 0.22 || time >= 0.89 { precondition(abs(beetle.beetleBank) < 0.00001) }
    }
    let arrival = WorkshopAction(1, 0, WorkshopAction.marks(1)[0])
    precondition(arrival.travel - WorkshopAction(1, 0, 0).travel >= 12, "Arrival must visibly move")
    let raised = WorkshopAction(1, 0, WorkshopAction.marks(1)[1])
    let transferred = WorkshopAction(1, 0, WorkshopAction.marks(1)[2])
    precondition(abs(raised.travel - arrival.travel) < 0.001, "No translation before lifting")
    precondition(
      abs(transferred.travel + 179 - 180) < 0.001, "Align load with landing pad before lowering")
    for frame in 0...600 {
      let a = WorkshopAction(5, 0, Double(frame) / 600)
      let rear = a.lift - 97 * sin(a.noseUp) + 11 * cos(a.noseUp) - 11
      precondition(rear >= WorkshopAction.runway - 0.00001)
      if a.t <= 0.409 { precondition(abs(rear - WorkshopAction.runway) < 0.00001) }
      precondition(a.wheelDistance <= a.travel + 1e-6)
    }
    for model in 0..<30 {
      for n in 0..<4 {
        let move = WorkshopMove(model: model, from: 0.616, index: n, now: Date())
        precondition(
          move.position(0) == move.from && abs(move.position(move.duration) - move.to) < 1e-7)
        precondition(WorkshopAction(model, 0, move.to).cue == WorkshopAction.cues[model][n])
        var last = move.from
        for frame in 1...120 {
          let q = move.position(Double(frame) / 120 * move.duration)
          precondition((q - last) * (move.to - move.from) >= -1e-9)
          last = q
        }
      }
    }
    for i in 0..<36 {
      let drop = 0.448 + Double(i % 13) * 0.014
      let land = 0.48 + Double(i) * 0.01 + 0.117
      for time in [drop, land] {
        let a = WorkshopAction(2, 0, time - 1e-7)
        let b = WorkshopAction(2, 0, time + 1e-7)
        for delta in [a.loadPoint(i) - b.loadPoint(i), a.concrete(i) - b.concrete(i)] {
          precondition(abs(delta.x) + abs(delta.y) + abs(delta.z) < 0.01)
        }
      }
    }
    print("PASS 120 manual cues, continuous cargo and concrete delivery")
    var unique = Set<[String]>()
    for id in 0..<30 {
      precondition(unique.insert(WorkshopAction.cues[id]).inserted)
      for mask in 0..<16 {
        for frame in 0...120 {
          let a = WorkshopAction(id, mask, Double(frame) / 120)
          precondition(a.travel.isFinite && a.lift.isFinite && !a.cue.isEmpty)
          if id == 0 {
            let pose = a.excavator
            let u = pose.boom + atan2(77.0, 65.0)
            let v = pose.boom + pose.stick - atan2(68.0, 72.0)
            let x = WorkshopAction.boomX + hypot(65.0, 77) * cos(u) + hypot(72.0, 68) * cos(v)
            let y = 87 + hypot(65.0, 77) * sin(u) + hypot(72.0, 68) * sin(v)
            precondition(hypot(x - pose.x, y - pose.y) < 0.01)
          }
        }
      }
    }
    precondition(WorkshopAction(5, 0, 0.95).lift > 200 && WorkshopAction(5, 0, 0.22).lift < 10)
    print("PASS 30 scene timelines, bucket reach, smooth flight and finite motion for 480 builds")
    let models = try JSONDecoder().decode(
      [KitModel].self, from: Data(contentsOf: URL(fileURLWithPath: "Island/Workshop.json")))
    precondition(models.count == 30)
    precondition(KitChallenge(stage: -1) == nil && KitChallenge(stage: 100) == nil)
    var prompts = Set<[Int]>()
    for stage in 0..<100 {
      guard let fresh = KitChallenge(stage: stage) else { preconditionFailure("stage missing") }
      precondition(fresh.modelID == stage % 20 && fresh.tier == stage / 20)
      let model = models[fresh.modelID]
      let targets = model.targets(fresh.tier)
      precondition(Set(targets.map { $0 / 2 }).count == min(4, fresh.tier + 2))
      precondition(prompts.insert([model.id] + targets.sorted()).inserted)
      precondition(fresh.slots == [nil, nil, nil, nil] && !fresh.solved)
      precondition(!model.matches(-1, fresh.tier) && !model.matches(16, fresh.tier))
      for mask in 0..<16 {
        var trial = fresh
        let choices: [Int?] = (0..<4).map { (mask >> $0) & 1 }
        let expected = targets.allSatisfy { choices[$0 / 2] == $0 % 2 }
        if mask == 0 || mask == 15 { precondition(!expected) }
        precondition(!trial.launch(model, current: stage))
        trial.replace(Array(choices.prefix(3)) + [nil])
        precondition(!trial.launch(model, current: stage))
        trial.replace(choices)
        precondition(!trial.solved)
        precondition(!trial.launch(models[(fresh.modelID + 1) % 20], current: stage))
        precondition(!trial.launch(model, current: (stage + 20) % 100))
        precondition(trial.launch(model, current: stage) == expected)
        precondition(trial.solved == expected)
        precondition(!trial.launch(model, current: stage))
      }
    }
    print(
      "PASS 100 challenge identities, launch only, 1600 mask tests, stale stage and duplicate protection"
    )
    for (i, model) in models.enumerated() {
      precondition(model.id == i && model.parts.count == 8)
      var wins = [0, 0, 0, 0, 0]
      for mask in 0..<16 {
        let tiers = (0..<5).filter { model.matches(mask, $0) }
        precondition(tiers.count <= 1)
        for task in tiers { wins[task] += 1 }
        let slots: [Int?] = (0..<4).map { (mask >> $0) & 1 }
        let task = WorkshopAction(i, mask, 0)
        for slot in 0..<4 { precondition(task.alt(slot) == (slots[slot] == 1)) }
      }
      precondition(wins == [4, 2, 1, 1, 1])
    }
    print("PASS 30 kits, 100 build prompts, 480 different part selections")
  }
}
