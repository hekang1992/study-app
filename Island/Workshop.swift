import SwiftUI

private struct WorkshopTab {
  let name: String
  let icon: String
  let tint: Color
  static let all = [
    WorkshopTab(
      name: "工程机械", icon: "wrench.and.screwdriver.fill",
      tint: Color(red: 0.83, green: 0.37, blue: 0.088)),
    WorkshopTab(name: "海空交通", icon: "airplane", tint: Color(red: 0.05, green: 0.43, blue: 0.73)),
    WorkshopTab(
      name: "机械伙伴", icon: "pawprint.fill", tint: Color(red: 0.065, green: 0.53, blue: 0.42)),
    WorkshopTab(
      name: "游乐设施", icon: "party.popper.fill", tint: Color(red: 0.57, green: 0.29, blue: 0.7)),
  ]
}

struct Workshop: View {
  @Environment(Play.self) var play
  @Environment(\.accessibilityReduceMotion) var reduced
  @State private var book = WorkshopBook.load()
  @State private var tab = KitModel.category(WorkshopBook.load().current ?? 0)
  @State private var editing: Int?
  @State private var challenge: KitChallenge?
  @State private var studio: Int?
  @State private var classic = false
  @State private var archive = false
  @State private var harbor = false
  @State private var dockLevel = DockBoard.load().level
  var body: some View {
    GeometryReader { area in
      let width = area.size.width
      let height = area.size.height
      if harbor {
        CargoHarbor {
          dockLevel = DockBoard.load().level
          harbor = false
          play.message = ""
        }
      } else if let seed = studio {
        ModuleStudio(
          kit: seed,
          back: {
            studio = nil
            play.message = ""
          },
          classic: {
            studio = nil
            if seed == 20 {
              classic = true
            } else {
              let id = TemplateID.model(seed)
              book.open(id)
              editing = id
            }
            play.tell("原型试车 · 保留自由作品")
          }
        ).id(seed)
      } else if classic {
        ZStack(alignment: .leading) {
          MachineGame()
          Button {
            classic = false
            play.message = ""
          } label: {
            Image(systemName: "square.grid.2x2.fill").frame(width: 46, height: 46).toy()
          }.padding(.leading, 9).accessibilityLabel("作品库")
        }
      } else if let id = editing, KitModel.all.indices.contains(id) {
        let model = KitModel.all[id]
        if archive {
          DesignShelf(model: model, book: $book) {
            archive = false
            play.message = ""
          }
        } else if challenge == nil {
          FreeBench(
            model: model, book: $book,
            back: {
              editing = nil
              play.message = ""
            },
            shelf: {
              archive = true
              play.message = ""
            }
          )
          .id(id)
        } else {
          AssemblyBench(
            model: model, book: $book, challenge: $challenge,
            back: {
              play.buildingChallenge = false
              challenge = nil
              editing = nil
              play.message = ""
            },
            shelf: {
              archive = true
              play.message = ""
            }
          )
          .id(id)
        }
      } else {
        library(width, height)
      }
    }
    .animation(reduced ? nil : .easeInOut(duration: 0.21), value: editing)
    .onChange(of: play.stage, initial: true) { _, selected in
      if play.roundID > 0, let task = KitChallenge(stage: selected) {
        play.buildingChallenge = true
        challenge = task
        editing = task.modelID
      }
    }
    .onChange(of: book) { _, new in new.save() }
  }
  func library(_ w: CGFloat, _ h: CGFloat) -> some View {
    let s = min(w / 745, h / 313, 1.64)
    let gap = max(6, 12 * s)
    let width = (w - gap * 4) / 5
    let expanded = tab < 2
    let available = h - max(44, 46 * s) * 2 - max(48, min(56 * s, h * 0.155))
    let cardH =
      expanded ? min(width * 1.12, (available - gap - 25) / 2) : min(h * 0.49, width * 1.33)
    let color = WorkshopTab.all[tab].tint
    return VStack(spacing: 0) {
      HStack(spacing: 7 * s) {
        ForEach(0..<4, id: \.self) { i in
          let t = WorkshopTab.all[i]
          Button {
            tab = i
            IslandAudio.shared.play("wood")
          } label: {
            HStack(spacing: 6 * s) {
              Image(systemName: t.icon).font(.system(size: 18 * s, weight: .bold))
              Text(t.name)
            }
            .font(.system(size: 18 * s, weight: .heavy, design: .rounded))
            .foregroundStyle(tab == i ? Color.white : .ink)
            .frame(maxWidth: .infinity, minHeight: max(44, 46 * s))
            .background(Capsule().fill(tab == i ? t.tint.gradient : Color.biscuit.gradient))
            .shadow(color: Color.caramel.opacity(0.16), radius: 2, y: 3)
          }.accessibilityLabel(t.name).accessibilityAddTraits(tab == i ? .isSelected : [])
        }
      }
      Spacer(minLength: 5)
      Button {
        harbor = true
        IslandAudio.shared.play("click")
      } label: {
        HStack(spacing: 14 * s) {
          Image(systemName: "shippingbox.fill").font(.system(size: 23 * s))
            .foregroundStyle(.yellow).padding(.leading, 16 * s)
          Text("港口起重机").font(.system(size: 20 * s, weight: .heavy, design: .rounded))
          Text("动手吊货箱").font(.system(size: 15 * s, weight: .bold)).opacity(0.9)
          Spacer()
          HStack(spacing: 5 * s) {
            ForEach(0..<4, id: \.self) { index in
              Image(systemName: ["heart.fill", "star.fill", "circle.fill", "diamond.fill"][index])
                .font(.system(size: 14 * s)).frame(width: 28 * s, height: 26 * s)
                .background(
                  Color(uiColor: UIColor(toy: ["e84944", "ee9511", "098d9f", "8354d3"][index])),
                  in: RoundedRectangle(cornerRadius: 5 * s)
                )
                .overlay(
                  RoundedRectangle(cornerRadius: 5 * s).stroke(.white.opacity(0.46), lineWidth: 1.2)
                )
            }
          }
          Spacer()
          Text("第\(dockLevel+1) / 100 关").font(
            .system(size: 16 * s, weight: .bold, design: .rounded)
          ).monospacedDigit()
          Image(systemName: "play.circle.fill").font(.system(size: 29 * s)).foregroundStyle(.yellow)
            .padding(.trailing, 14 * s)
        }
        .frame(height: max(48, min(56 * s, h * 0.155)))
        .foregroundStyle(.white)
        .background(
          LinearGradient(
            colors: [
              Color(uiColor: UIColor(toy: "165571")), Color(uiColor: UIColor(toy: "008e97")),
            ],
            startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 18 * s))
      }.accessibilityLabel("港口起重机").accessibilityValue("第\(dockLevel+1)关")
      Spacer(minLength: 5)
      LazyVGrid(
        columns: Array(repeating: GridItem(.fixed(width), spacing: gap), count: 5), spacing: gap
      ) {
        ForEach(KitModel.all.filter { KitModel.category($0.id) == tab }) { kit in
          let n = book.tried(kit.id).count
          let active = book.current == kit.id
          Button {
            challenge = nil
            play.buildingChallenge = false
            book.current = kit.id
            studio = TemplateID.fromModel(kit.id)
            IslandAudio.shared.play("click")
          } label: {
            VStack(spacing: 0) {
              if !expanded {
                HStack {
                  if active {
                    Text("上次玩").fontWeight(.bold).foregroundStyle(color)
                  } else {
                    Text("自由搭").foregroundStyle(Color.ink.opacity(0.69))
                  }
                  Spacer()
                  Image(systemName: n > 0 ? "checkmark.seal.fill" : "circle.dashed")
                    .foregroundStyle(
                      n > 0 ? Color.meadow : color.opacity(0.7))
                }.font(.system(size: max(11, 13 * s), weight: .bold, design: .rounded)).padding(
                  .horizontal, width * 0.085)
              }
              Spacer(minLength: 1)
              Image("poster" + String(kit.id)).resizable().scaledToFit()
                .frame(width: width * 0.9, height: cardH * (expanded ? 0.65 : 0.48))
                .shadow(color: Color.black.opacity(0.12), radius: 2, y: 4)
              Spacer(minLength: 2)
              Text(kit.name).foregroundStyle(Color.ink).font(
                .system(size: max(12, min(18 * s, cardH * 0.19)), weight: .heavy, design: .rounded)
              ).lineLimit(1).minimumScaleFactor(0.7)
              if !expanded {
                Text(n == 0 ? "点开拆装" : "已试 \(n) 种").font(
                  .system(size: max(12, 14 * s), weight: .bold, design: .rounded)
                ).foregroundStyle(Color.caramel).padding(.top, 3)
              }
            }.padding(.vertical, cardH * (expanded ? 0.042 : 0.068)).frame(
              width: width, height: cardH
            )
            .background(
              RoundedRectangle(cornerRadius: 21 * s).fill(
                LinearGradient(colors: [.white, .biscuit], startPoint: .top, endPoint: .bottom))
            )
            .overlay(
              RoundedRectangle(cornerRadius: 21 * s).strokeBorder(
                active ? color : .white, lineWidth: 3)
            )
            .shadow(color: Color.caramel.opacity(0.17), radius: 3, y: 5)
            .overlay(alignment: .topTrailing) {
              if expanded && (active || n > 0) {
                Image(systemName: active ? "bookmark.fill" : "checkmark.seal.fill")
                  .foregroundStyle(active ? color : Color.meadow).padding(7)
              }
            }
          }.accessibilityLabel(kit.name).accessibilityValue("已试过\(n)种搭配")
        }
      }.id(tab).transition(.opacity)
      Spacer(minLength: 7)
      HStack(spacing: 9 * s) {
        HStack(spacing: 8 * s) {
          Label("\(book.finished)/\(KitModel.all.count)", systemImage: "hammer.fill")
            .accessibilityLabel("已试玩\(book.finished)个模型")
          Label("\(book.total)/\(KitModel.all.count * 16)", systemImage: "square.stack.3d.up.fill")
            .accessibilityLabel("已发现\(book.total)种搭配")
        }
        .font(.system(size: max(12, 15 * s), weight: .bold, design: .rounded))
        .lineLimit(1).minimumScaleFactor(0.8)
        Spacer(minLength: 0)
        Button {
          studio = 20
          IslandAudio.shared.play("wood")
        } label: {
          Label("经典小车", systemImage: "car.fill").padding(.horizontal, 15 * s).frame(
            height: max(44, 46 * s)
          ).toy()
        }
        Button {
          studio = -1
        } label: {
          Label("空白搭建", systemImage: "plus.square.fill").padding(.horizontal, 12 * s).frame(
            height: max(44, 46 * s)
          ).toy(true)
        }
        if let task = KitChallenge(stage: play.stage), KitModel.all.indices.contains(task.modelID) {
          let model = KitModel.all[task.modelID]
          Button {
            play.buildingChallenge = true
            challenge = task
            editing = task.modelID
            play.message = ""
            IslandAudio.shared.play("click")
          } label: {
            HStack(spacing: 6 * s) {
              Image(systemName: "map.fill")
              Text("图纸挑战")
              Text("第\(task.stage+1)关").font(.system(size: 16 * s, weight: .medium))
              Image(systemName: "chevron.right").font(.system(size: 13 * s, weight: .heavy))
            }
            .lineLimit(1).minimumScaleFactor(0.8)
            .padding(.horizontal, 14 * s)
            .frame(height: max(44, 46 * s)).toy()
          }
          .accessibilityLabel("挑战第\(task.stage + 1)关，\(model.name)")
        }
      }.font(.system(size: max(14, 17 * s), weight: .bold, design: .rounded)).foregroundStyle(
        Color.caramel)
    }.frame(width: w, height: h).animation(reduced ? nil : .easeInOut(duration: 0.18), value: tab)
  }
}

struct DesignShelf: View {
  let model: KitModel
  @Binding var book: WorkshopBook
  let close: () -> Void
  var body: some View {
    GeometryReader { g in
      let d = min(g.size.height / 4.7, g.size.width / 8)
      let discovered = book.tried(model.id)
      VStack(spacing: 6) {
        HStack {
          Text("\(model.name) · 收藏册").fontWeight(.heavy)
          Spacer()
          Text("\(discovered.count) / 16")
          Button(action: close) { Image(systemName: "xmark").frame(width: 46, height: 44).toy() }
            .accessibilityLabel("返回装配台")
        }.font(.headline).foregroundStyle(Color.ink)
        ScrollView {
          LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10
          ) {
            ForEach(0..<16, id: \.self) { mask in
              let slots: [Int?] = (0..<4).map { (mask >> $0) & 1 }
              let tried = discovered.contains(mask)
              Button {
                for i in 0..<4 { _ = book.fit(model.id, slot: i, option: slots[i]) }
                IslandAudio.shared.play("wood")
                close()
              } label: {
                ZStack(alignment: .topTrailing) {
                  KitPicture(model: model, slots: slots)
                    .scaleEffect(d / 250).frame(width: d * 1.84, height: d)
                    .opacity(tried ? 1 : 0.22).saturation(tried ? 1 : 0.3)
                  Image(systemName: tried ? "checkmark.seal.fill" : "lock.fill").font(.caption)
                    .padding(6)
                }.foregroundStyle(Color.meadow).frame(maxWidth: .infinity).background(
                  .white.opacity(0.84), in: RoundedRectangle(cornerRadius: 15))
              }.disabled(!tried).accessibilityLabel("搭配\(mask+1)" + (tried ? "，调出作品" : "，还没试过"))
            }
          }
        }
      }
    }
  }
}
