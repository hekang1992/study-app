import SwiftUI

struct KitPicture: View {
  let model: KitModel
  let slots: [Int?]
  var body: some View {
    BuilderView(id: model.id, slots: slots, progress: 0, yaw: 0, stage: false)
      .frame(width: 460, height: 250).allowsHitTesting(false)
  }
}
private struct OperatedKit: View, Animatable {
  let model: KitModel
  let slots: [Int?]
  let running: Bool
  let phase: Double
  var yaw: Double
  var pull: Double
  var animatableData: AnimatablePair<Double, Double> {
    get { AnimatablePair(yaw, pull) }
    set {
      yaw = newValue.first
      pull = newValue.second
    }
  }
  var body: some View {
    BuilderView(id: model.id, slots: slots, progress: pull, yaw: yaw, stage: false)
      .frame(width: 460, height: 250).allowsHitTesting(false)
  }
}
struct KitStage: View {
  let model: KitModel
  let slots: [Int?]
  let running: Bool
  let solved: Bool
  @Environment(\.accessibilityReduceMotion) var reduced
  @GestureState(resetTransaction: Transaction(animation: .easeOut(duration: 0.26))) private
    var offset = CGSize.zero
  let phase: Double
  let highlight: Int?
  let remove: (Int) -> Void
  var body: some View {
    let yaw = min(0.67, max(-0.67, Double(offset.width) / 150))
    let pull = min(0.5, max(0, -Double(offset.height) / 140))
    ZStack {
      Ellipse().fill(.black.opacity(0.14)).frame(width: 246, height: 18).blur(radius: 6).offset(
        y: 92)
      OperatedKit(model: model, slots: slots, running: running, phase: phase, yaw: yaw, pull: pull)
        .transaction { if reduced { $0.animation = nil } }
      if !running && !solved {
        ForEach(0..<4, id: \.self) { i in
          let p = model.parts[2 * i + (slots[i] ?? 0)]
          // Only a completed tap removes a part. A drag over the same region orbits the model.
          ZStack {
              if slots[i] == nil || highlight == i {
                Circle().fill(highlight == i ? Color.orange : Color.ink.opacity(0.82))
                  .overlay(
                    Circle().strokeBorder(Color.white, style: .init(lineWidth: 2.5, dash: [5, 4]))
                  )
                  .frame(width: 43, height: 43)
                Image(systemName: "plus").font(.system(size: 20, weight: .black)).foregroundStyle(
                  .white)
              }
            }.frame(width: 58, height: 56).contentShape(Rectangle())
          .onTapGesture { remove(i) }
          .accessibilityElement(children: .ignore)
          .accessibilityAddTraits(.isButton)
          .accessibilityAction { remove(i) }
          .accessibilityLabel((slots[i] == nil ? "装上" : "拆下") + p.name)
          .offset(x: p.x, y: p.y)
        }
      }
    }.frame(width: 460, height: 250)
      .contentShape(Rectangle())
      .simultaneousGesture(
        DragGesture(minimumDistance: 5).updating($offset) { value, state, transaction in
          transaction.animation = nil
          state = value.translation
        })
  }
}
