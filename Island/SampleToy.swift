import SwiftUI

/// A factory assembly shown independently of the saved drafts, including the blank build.
struct SampleToy: View {
  let name: String
  @State private var sample: ModuleBuild
  @State private var pose = SampleAngle()
  @State private var large = false
  @State private var generation = 0

  init(kit: Int, name: String) {
    self.name = name
    _sample = State(initialValue: ModuleBuild(kit))
  }

  private func assembly(_ expanded: Bool) -> some View {
    ModuleStage(
      sample: pose, draft: sample, selected: nil, display: false, pick: { _ in }, drop: { _, _ in }
    )
    .id(generation)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(name + "示例")
    .accessibilityHint("拖动旋转，双指缩放")
    .accessibilityIdentifier(expanded ? "sampleDetail" : "sampleModel")
    .accessibilityAdjustableAction { direction in
      pose.yaw += direction == .increment ? 0.45 : -0.45
      generation += 1
    }
  }
  private var sky: some View {
    LinearGradient(
      colors: [Color(red: 0.69, green: 0.91, blue: 0.97), Color(red: 0.91, green: 0.98, blue: 1)],
      startPoint: .top, endPoint: .bottom)
  }
  var body: some View {
    ZStack {
      sky
      Ellipse().fill(Color.ink.opacity(0.1)).frame(height: 9).blur(radius: 4)
        .padding(.horizontal, 54).frame(maxHeight: .infinity, alignment: .bottom).padding(
          .bottom, 9)
      assembly(false).padding(.horizontal, 12)
      VStack {
        HStack(alignment: .top) {
          Text("示例").font(.system(size: 13, weight: .heavy)).foregroundStyle(Color.ink)
            .padding(.horizontal, 8).padding(.vertical, 4).background(
              .white.opacity(0.87), in: Capsule()
            )
            .padding(6).allowsHitTesting(false)
          Spacer()
          Button {
            large = true
          } label: {
            Image(systemName: "arrow.up.left.and.arrow.down.right")
              .font(.system(size: 16, weight: .bold)).foregroundStyle(Color.ink)
              .frame(width: 32, height: 32).background(.white, in: Circle())
              .frame(width: 44, height: 44).contentShape(Rectangle())
          }.accessibilityLabel("放大示例")
        }
        Spacer()
        Image(systemName: "rotate.3d").font(.headline).foregroundStyle(Color.ink)
          .frame(maxWidth: .infinity, alignment: .trailing).padding(9).allowsHitTesting(false)
      }
    }.clipShape(RoundedRectangle(cornerRadius: 17))
      .overlay(
        RoundedRectangle(cornerRadius: 17).strokeBorder(.white, lineWidth: 2).allowsHitTesting(
          false)
      )
      .fullScreenCover(isPresented: $large, onDismiss: { generation += 1 }) {
        ZStack {
          sky.ignoresSafeArea()
          assembly(true).padding(.horizontal, 20).padding(.vertical, 40)
          VStack {
            HStack {
              Button {
                pose.reset()
                generation += 1
              } label: {
                Image(systemName: "arrow.counterclockwise").frame(width: 50, height: 48).toy()
              }.accessibilityLabel("示例回正")
              Spacer()
              Text(name + " · 示例").font(.title2.bold()).foregroundStyle(Color.ink)
              Spacer()
              Button {
                large = false
              } label: {
                Image(systemName: "xmark").frame(width: 50, height: 48).toy(true)
              }.accessibilityLabel("收起示例")
            }
            Spacer()
            Label("拖动旋转，双指缩放", systemImage: "hand.draw.fill")
              .font(.headline).foregroundStyle(Color.ink)
          }.padding(.horizontal, 22).padding(.vertical, 9)
        }.buttonStyle(Pop())
      }
  }
}
