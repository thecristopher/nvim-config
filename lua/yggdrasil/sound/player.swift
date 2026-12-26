// The sound player nvim keeps open for the whole session, so a sound starts the moment it is asked
// for instead of after afplay wakes the audio device for every keypress. The engine keeps the device
// awake between sounds and rests after a quiet while, since macOS never sleeps with one running.
// Recent files are kept in a bounded cache.
// Reads one command per line on stdin:
//   play <channel> <token> <volume> <path>   plays a file on a channel, cutting what it was playing
//   volume <channel> <volume>               changes the active channel's gain
//   stop <channel>                           cuts the channel short
// and writes "done <channel> <token>" when a sound ends on its own or gets cut.
// It quits when stdin closes, so it never outlives nvim.
import AVFoundation
import Foundation

final class Player {
  private let engine = AVAudioEngine()
  private var nodes: [String: AVAudioPlayerNode] = [:]
  private var formats: [String: AVAudioFormat] = [:]
  private var tokens: [String: String] = [:]
  private let buffers = NSCache<NSString, AVAudioPCMBuffer>()

  // how long the engine waits for the next sound before it lets the Mac sleep
  private let restAfter: TimeInterval = 20
  // every sound takes a new number, so a rest planned before it knows it is stale
  private var plays = 0

  init() {
    buffers.countLimit = 96
    buffers.totalCostLimit = 64 * 1024 * 1024
    // touching the mixer builds the graph, the engine refuses to start without an output
    _ = engine.mainMixerNode
    try? engine.start()
    restSoon()
  }

  private func restSoon() {
    let planned = plays
    DispatchQueue.main.asyncAfter(deadline: .now() + restAfter) {
      guard planned == self.plays, self.tokens.isEmpty else {
        return
      }
      // a node left playing nothing would not start clean once the engine is back
      self.nodes.values.forEach { $0.stop() }
      self.engine.pause()
    }
  }

  private func say(_ line: String) {
    FileHandle.standardOutput.write((line + "\n").data(using: .utf8)!)
  }

  private func buffer(_ path: String) -> AVAudioPCMBuffer? {
    if let cached = buffers.object(forKey: path as NSString) {
      return cached
    }
    guard let file = try? AVAudioFile(forReading: URL(fileURLWithPath: path)),
      let read = AVAudioPCMBuffer(
        pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
      (try? file.read(into: read)) != nil
    else {
      return nil
    }
    let cost = Int(read.frameLength) * Int(read.format.channelCount) * MemoryLayout<Float>.size
    buffers.setObject(read, forKey: path as NSString, cost: cost)
    return read
  }

  // each channel has its own node, connected again only when a file brings another format
  private func node(_ channel: String, _ format: AVAudioFormat) -> AVAudioPlayerNode {
    let node = nodes[channel] ?? AVAudioPlayerNode()
    if nodes[channel] == nil {
      engine.attach(node)
      nodes[channel] = node
    }
    if formats[channel] != format {
      engine.connect(node, to: engine.mainMixerNode, format: format)
      formats[channel] = format
    }
    return node
  }

  private func finish(_ channel: String, _ token: String) {
    guard tokens[channel] == token else {
      return
    }
    tokens[channel] = nil
    say("done \(channel) \(token)")
    if tokens.isEmpty {
      restSoon()
    }
  }

  func stop(_ channel: String) {
    guard let token = tokens[channel] else {
      return
    }
    nodes[channel]?.stop()
    finish(channel, token)
  }

  func play(_ channel: String, _ token: String, _ volume: Float, _ path: String) {
    stop(channel)
    guard let sound = buffer(path) else {
      say("done \(channel) \(token)")
      return
    }
    plays += 1
    if !engine.isRunning {
      try? engine.start()
    }
    // a node told to play without its engine takes the whole player down
    guard engine.isRunning else {
      say("done \(channel) \(token)")
      return
    }
    let player = node(channel, sound.format)
    player.volume = volume
    tokens[channel] = token
    player.scheduleBuffer(sound, at: nil, options: .interrupts, completionCallbackType: .dataPlayedBack) {
      _ in
      DispatchQueue.main.async { self.finish(channel, token) }
    }
    player.play()
  }

  func run(_ line: String) {
    let parts = line.split(separator: " ", maxSplits: 4).map(String.init)
    if parts.first == "play", parts.count == 5 {
      play(parts[1], parts[2], Float(parts[3]) ?? 1, parts[4])
    } else if parts.first == "volume", parts.count == 3, let gain = Float(parts[2]) {
      nodes[parts[1]]?.volume = min(1, max(0, gain))
    } else if parts.first == "stop", parts.count == 2 {
      stop(parts[1])
    }
  }
}

let player = Player()

// stdin is read off the main thread, every command runs on it where the engine lives
Thread.detachNewThread {
  while let line = readLine() {
    DispatchQueue.main.async { player.run(line) }
  }
  DispatchQueue.main.async { exit(0) }
}
RunLoop.main.run()
