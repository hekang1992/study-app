import Foundation

@main enum Check {
  static func main() {
    let name = UUID().uuidString
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    var log = IslandProgress.load(defaults)
    log.choose(0, 59)
    _ = log.clear(0, 59)
    log.save(defaults)
    let resumed = IslandProgress.load(defaults)
    precondition(resumed.has(0, 59) && resumed.current(0) == 59)
    log = IslandProgress()
    for game in [0, 2, 4, 5, 6, 7, 9] {
      for level in (0..<100).reversed() {
        log.choose(game, level)
        precondition(log.current(game) == level)
        precondition(log.clear(game, level))
        precondition(!log.clear(game, level))
        log.save(defaults)
        log = IslandProgress.load(defaults)
        precondition(log.has(game, level))
      }
      log.choose(game, 100)
      precondition(log.current(game) == 0 && log.total(game) == 100)
    }
    for retired in [1, 3, 8, 10] {
      log.choose(retired, 75)
      precondition(log.current(retired) == 0 && !log.clear(retired, 75))
    }
    let legacy =
      #"{"selected":{"0":18,"1":90,"2":62,"3":53,"9":99},"clears":{"1":[55],"2":[20,62],"3":[6],"9":[91]}}"#
    defaults.set(Data(legacy.utf8), forKey: "island.journeys.v1")
    let restored = IslandProgress.load(defaults)
    precondition(
      restored.current(0) == 18 && restored.current(2) == 62 && restored.current(9) == 99)
    precondition(restored.total(2) == 2 && restored.has(9, 91))
    precondition(restored.total(1) == 0 && restored.current(3) == 0)
    print("PASS 700 saved stages, isolated completion and bounds")
  }
}
