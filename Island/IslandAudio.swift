import AVFoundation

@MainActor
final class IslandAudio {
  static let shared = IslandAudio()

  var enabled = true {
    didSet {
      if !enabled { stop() } else if !oldValue { prewarm() }
    }
  }

  private let speech = AVSpeechSynthesizer()
  private let names = ["wood", "tap", "click", "water", "rail", "gear", "bubble", "chime", "win"]
  private var pools: [String: [AVAudioPlayer]] = [:]
  private var lastPlayed: [String: ContinuousClock.Instant] = [:]

  private init() {
    // The family's music and the device's silent switch remain in control.
    try? AVAudioSession.sharedInstance().setCategory(.ambient)
    speech.usesApplicationAudioSession = true
    prewarm()
  }

  private func prewarm() {
    Task {
      for name in names {
        await Task.yield()
        guard enabled else { return }
        prepare(name)
      }
    }
  }

  private func prepare(_ name: String) {
    guard pools[name] == nil else { return }
    let variants = ["tap", "wood", "click"].contains(name) ? ["", "2", "3"] : [""]
    pools[name] = variants.compactMap { suffix in
      guard let url = Bundle.main.url(forResource: name + suffix, withExtension: "wav"),
        let player = try? AVAudioPlayer(contentsOf: url)
      else { return nil }
      player.prepareToPlay()
      return player
    }
  }

  // Only the help button requests narration. Repeated taps leave the sentence intact.
  func say(_ text: String) {
    guard enabled, !text.isEmpty, !speech.isSpeaking,
      let voice = AVSpeechSynthesisVoice(language: "zh-CN")
    else { return }
    let prompt = AVSpeechUtterance(string: text)
    prompt.voice = voice
    prompt.rate = AVSpeechUtteranceDefaultSpeechRate * 0.92
    prompt.volume = 0.72
    speech.speak(prompt)
  }

  func play(_ name: String) {
    guard enabled, names.contains(name) || name.hasPrefix("resident-") else { return }
    let now = ContinuousClock.now
    if let last = lastPlayed[name], now - last < .milliseconds(95) { return }
    prepare(name)
    // Rotate touch sounds, skipping busy voices instead of cutting off their tails.
    guard var pool = pools[name], let index = pool.firstIndex(where: { !$0.isPlaying }) else {
      return
    }
    let player = pool.remove(at: index)
    player.currentTime = 0
    player.volume = speech.isSpeaking ? 0.26 : 0.55
    if player.play() { lastPlayed[name] = now }
    pool.append(player)
    pools[name] = pool
  }

  func stop() {
    speech.stopSpeaking(at: .immediate)
    lastPlayed.removeAll()
    for pool in pools.values {
      for player in pool where player.isPlaying {
        if enabled {
          // On scene changes let the old sound fade. Muting is immediate.
          player.setVolume(0, fadeDuration: 0.045)
        } else {
          player.stop()
        }
      }
    }
  }
}
