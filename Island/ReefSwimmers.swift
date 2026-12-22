import SceneKit
import SwiftUI

// A single orthographic camera uses the same grid as drawing and hit testing.
struct ReefSwimmers: UIViewRepresentable {
  let board: DiveBoard
  let time: Double
  let travel: Double
  let from, to: Int
  let turning, joining: Double
  let reduced: Bool
  let submarine: DispatchModel?

  @MainActor final class Swimmer {
    let root = SCNNode()
    let bearing = SCNNode()
    private var fins = [SCNNode]()
    private var tail: SCNNode?
    private var rotor: SCNNode?

    private var assembled: TripVehicle?

    init(fish: Int? = nil, submarine: DispatchModel? = nil) {
      assembled = submarine.map { TripVehicle($0) }
      let model = assembled?.model ?? Models.make(fish == nil ? "sub" : "fish")
      let bounds = model.boundingBox
      model.position = SCNVector3(
        -(bounds.min.x + bounds.max.x) / 2, -(bounds.min.y + bounds.max.y) / 2,
        -(bounds.min.z + bounds.max.z) / 2)
      let span = max(bounds.max.x - bounds.min.x, bounds.max.y - bounds.min.y)
      bearing.simdScale = SIMD3(repeating: 1 / max(0.001, span))
      bearing.addChildNode(model)
      root.addChildNode(bearing)
      guard assembled == nil else { return }
      var portWindows: [SCNNode] = []
      model.enumerateChildNodes { node, _ in
        let part = node.name?.split(separator: ".").first
        switch part {
        case "Rotor": self.rotor = node
        case "Tail pivot": self.tail = node
        case "Fin": self.fins.append(node)
        case "Window", "Glint":
          // The original side-view model has portholes on only one side.
          let mirror = node.clone()
          mirror.position.z = -node.position.z
          portWindows.append(mirror)
        case "Body", "Tail fan":
          if let fish {
            let colors = ["ff8110", "f45479", "9264eb", "ffb20e", "ef5142"]
            node.geometry?.firstMaterial = Models.coat(UIColor(toy: colors[fish % colors.count]))
          }
        default: break
        }
      }
      for window in portWindows { model.addChildNode(window) }
    }

    func move(
      _ position: CGPoint, depth: Double, width: Float,
      from: Int, to: Int, progress: Double, phase: Double
    ) {
      let pitch: [Double] = [-1.22, 0, 1.22, 0]
      let yaw: [Double] = [0, 0, 0, .pi]
      let tilt = pitch[from] + (pitch[to] - pitch[from]) * progress
      let turn = yaw[from] + (yaw[to] - yaw[from]) * progress
      let bob = sin(phase)
      root.position = SCNVector3(position.x, position.y + bob * 0.034, depth)
      root.simdScale = SIMD3(repeating: width)
      root.eulerAngles = SCNVector3(0.16, 0, -tilt + bob * 0.06)
      bearing.eulerAngles.y = Float(turn + (tail == nil ? 0 : bob * 0.18))
      tail?.eulerAngles.y = Float(bob * 0.63)
      for fin in fins { fin.eulerAngles.x = Float(cos(phase) * 0.47) }
      rotor?.eulerAngles.x = Float(phase * 2.4)
      assembled?.spin(phase: phase)
    }
  }

  @MainActor final class Fleet {
    let sub: Swimmer
    let fish: [(Int, Swimmer)]
    init(_ targets: Set<Int>, submarine: DispatchModel?) {
      sub = Swimmer(submarine: submarine)
      fish = targets.sorted().enumerated().map { ($1, Swimmer(fish: $0)) }
    }
  }

  func makeCoordinator() -> Fleet { Fleet(board.chart.targets, submarine: submarine) }

  func makeUIView(context: Context) -> ToyView {
    let scene = ToyView()
    scene.preferredFramesPerSecond = 60
    scene.camera(span: Double(board.chart.rows), pitch: 0)
    scene.content.addChildNode(context.coordinator.sub.root)
    for (_, friend) in context.coordinator.fish { scene.content.addChildNode(friend.root) }
    return scene
  }

  private func position(_ a: Int, _ b: Int, _ fraction: Double) -> CGPoint {
    let cols = board.chart.cols
    let x = Double(a % cols) + Double(b % cols - a % cols) * fraction
    let y = Double(a / cols) + Double(b / cols - a / cols) * fraction
    return CGPoint(x: x - Double(cols - 1) / 2, y: Double(board.chart.rows - 1) / 2 - y)
  }

  func updateUIView(_ scene: ToyView, context: Context) {
    SCNTransaction.begin()
    SCNTransaction.disableActions = true
    let fleet = context.coordinator
    let here = board.visit.cell
    let next = board.canSail ? board.path[board.cursor + 1].cell : here
    let sub = position(here, next, travel)
    fleet.sub.move(
      sub, depth: 1, width: 0.96, from: from, to: to, progress: turning,
      phase: time * 2.65 + (Double(board.cursor) + travel) * 2 * .pi)
    for (lane, pair) in fleet.fish.enumerated() {
      let (id, friend) = pair
      let trail = board.trail(for: id, progress: travel, joining: joining)
      let facing = id % board.chart.cols > here % board.chart.cols ? 3 : 1
      var p = trail.map { position($0.from, $0.to, $0.fraction) } ?? position(id, id, 0)
      // A rescue can require an immediate U-turn. Let the school dip below the hull.
      let separation = hypot(p.x - sub.x, p.y - sub.y)
      if trail != nil {
        // Offset along a stable side of the hull. Avoid jumping across the centre seam.
        let safeSide = -tanh(sub.y * 1.5)
        let amount = max(0, 1 - separation / 0.82)
        let spacing = amount * amount * (3 - 2 * amount)
        p.y += (0.19 + 0.36 * safeSide) * spacing
        p.x -= tanh(sub.x * 2) * 0.22 * spacing
      }
      friend.move(
        p, depth: -Double(lane) * 0.92, width: trail == nil ? 0.73 : 0.51,
        from: trail?.previous ?? facing, to: trail?.direction ?? facing,
        progress: reduced ? 1 : min(1, (trail?.fraction ?? 1) * 3),
        phase: reduced ? 0 : time * 3.4 + Double(id))
    }
    SCNTransaction.commit()
    scene.setNeedsDisplay()
  }
}
