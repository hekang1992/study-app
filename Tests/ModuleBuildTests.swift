import Foundation

@main enum LooseTests {
  static func main() throws {
    checkGuide()
    try checkCraneHook()
    checkTray()
    checkStackedExcavator()
    let dir = URL(fileURLWithPath: "Island")
    let parts = ModulePart.catalog
    precondition(parts.count == 389)
    let suite = "assembly.tests." + UUID().uuidString
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }
    checkCrane(defaults)
    precondition(TemplateID.classic == 20)
    for id in 0..<30 {
      let kit = TemplateID.fromModel(id)
      precondition(kit != 20 && TemplateID.model(kit) == id)
    }
    for id in 0...30 {
      var draft = ModuleBuild(id)
      let factory = draft
      precondition(!factory.pieces.isEmpty)
      for piece in factory.pieces { draft.remove(piece.id) }
      precondition(draft.pieces.isEmpty)
      draft.save(defaults)
      precondition(ModuleBuild.load(id, defaults).pieces.isEmpty)
      for piece in factory.pieces.reversed() {
        draft.place(piece, near: SIMD3.zero, preferOriginal: true)
        precondition(draft.pieces.last == piece)
      }
      precondition(draft.pieces.count == factory.pieces.count)
      draft.save(defaults)
      precondition(ModuleBuild.load(id, defaults) == draft)
      let data = try Data(contentsOf: dir.appendingPathComponent("Loose\(id).json"))
      let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]
      let models = json["models"] as! [String: Any]
      for part in parts where part.kit == id {
        precondition(models["brick\(part.id)"] != nil)
        precondition(parts[part.id].id == part.id && (part.size.min() ?? 0) > 0)
      }
    }
    let changed = parts.filter { $0.legacyOrigin != nil }
    precondition(!changed.isEmpty)
    for part in changed {
      let previous = part.legacyOrigin!
      var old = ModuleBuild(-1)
      var seat = PlacedPart(source: part.id, center: SIMD3(previous[0], previous[1], previous[2]))
      old.place(seat, near: seat.center)
      old.save(defaults)
      let originalBytes = defaults.data(forKey: ModuleBuild.key(-1))
      let migrated = ModuleBuild.load(-1, defaults)
      precondition(migrated.pieces.first?.seated == true && migrated.pieces.first?.id == seat.id)
      precondition(defaults.data(forKey: ModuleBuild.key(-1)) == originalBytes)
      seat.center.x += 39
      old.place(seat, near: seat.center)
      old.save(defaults)
      precondition(ModuleBuild.load(-1, defaults) == old)
    }
    print("PASS legacy sockets, unmodified free placements and read-only load", changed.count)
    var assembly = ModuleBuild(-1)
    let original = PlacedPart(source: 0, center: SIMD3(0, 90, 0), turns: 3, scale: 1.25)
    assembly.place(original, near: original.center)
    let twin = original.duplicate()
    precondition(
      twin.source == 0 && twin.id != original.id && twin.scale == 1.25 && twin.turns == 3)
    assembly.place(twin, near: SIMD3(0, 180, 0))
    precondition(assembly.pieces.count == 2 && assembly.pieces.allSatisfy { assembly.fits($0) })
    assembly.save(defaults)
    let reopened = ModuleBuild.load(-1, defaults)
    precondition(reopened == assembly)
    assembly.remove(twin.id)
    precondition(assembly.pieces == [original])
    print("PASS independent copied parts retain their scale and orientation after reopening")
    for part in parts {
      var build = ModuleBuild(-1)
      for i in 0...5 {
        let p = PlacedPart(
          source: (part.id + i * 19) % parts.count, center: .zero, turns: i % 4, scale: 1.25)
        build.place(p, near: SIMD3(15, 10, 0))
        precondition(build.pieces.allSatisfy { build.fits($0) })
      }
    }
    print("PASS 31 empty and restored templates, 389 parts and 2334 mixed placements")
  }
}

extension LooseTests {
  static func checkGuide() {
    let empty = ModuleBuild(-1)
    precondition(AssemblyGuide(library: 0, draft: empty).next?.title == "底盘")
    precondition(AssemblyGuide(library: 5, draft: empty).next?.title == "机身")
    var count = 0
    for kit in 0...30 {
      var draft = empty
      let total = ModuleBuild(kit).pieces.count
      for step in 0..<total {
        let guide = AssemblyGuide(library: kit, draft: draft)
        guard let p = guide.next else { preconditionFailure("guide ended early") }
        precondition(guide.installed == step && guide.supports(p, in: draft))
        draft.place(
          PlacedPart(source: p.id, center: p.center), near: SIMD3(0, 90, 0), preferOriginal: true)
        precondition(
          draft.pieces.last?.center == p.center, "Blank build misses socket for \(p.title)")
        count += 1
      }
      precondition(AssemblyGuide(library: kit, draft: draft).complete)
      let first = draft.pieces[0]
      draft.remove(first.id)
      precondition(AssemblyGuide(library: kit, draft: draft).next?.id == first.source)
      precondition(draft.pieces.allSatisfy { draft.fits($0) })
    }
    print("PASS guide steps", count, "for 31 templates, completion and removal")
  }
}

extension LooseTests {
  static func checkCrane(_ defaults: UserDefaults) {
    let cab = ModulePart.catalog[36]
    precondition(cab.title == "驾驶室" && cab.center == SIMD3(-54, 99, 0))
    for kit in [-1, 1] {
      var build = ModuleBuild(kit)
      build.clear()
      for p in AssemblyGuide.sequences[1] {
        precondition(build.install(p) != nil)
        precondition(build.pieces.last?.native == true)
      }
      precondition(build.pieces.count == 12)
      let old = build.pieces.first { $0.source == cab.id }!
      build.remove(old.id)
      precondition(build.install(cab) != nil)
      let id = build.pieces.last!.id
      var displaced = build.pieces.last!
      displaced.center.x += 400
      displaced.turns = 1
      displaced.scale = 1.25
      build.place(displaced, near: displaced.center, allowLoose: true)
      build.save(defaults)
      build = ModuleBuild.load(kit, defaults)
      let guide = AssemblyGuide(library: 1, draft: build)
      precondition(guide.next?.id == cab.id && guide.supports(cab, in: build))
      precondition(build.install(cab) == id && build.pieces.count == 12)
      precondition(build.install(cab) == nil)
      precondition(build.pieces.allSatisfy { $0.native && build.fits($0) })
      build.save(defaults)
      precondition(ModuleBuild.load(kit, defaults) == build)
    }
    var blocked = ModuleBuild(-1)
    let other = PlacedPart(source: 0, center: cab.center)
    blocked.place(other, near: cab.center)
    precondition(blocked.install(cab) == nil && blocked.pieces == [other])
    print("PASS Crane 12 sockets, repair, retained ID, reopen, blocked install")
  }
}

extension LooseTests {
  static func checkStackedExcavator() {
    var draft = ModuleBuild(-1)
    for (id, y) in [(18, 90.0), (7, 165.0), (2, 240.8174)] {
      let b = PlacedPart(source: id, center: SIMD3(0, y, 0))
      draft.place(b, near: b.center, allowLoose: true)
    }
    let original = draft
    let guide = AssemblyGuide(library: 0, draft: draft)
    let base = guide.next!
    precondition(
      base.title == "底盘" && guide.supports(base, in: draft),
      "No first-step target for a saved stack")
    precondition(draft == original)
    precondition(draft.install(base) != nil)
    precondition(draft.pieces.count == 4 && draft.pieces.allSatisfy(\.native))
    precondition(draft.pieces.prefix(3).map(\.id) == original.pieces.map(\.id))
    precondition(AssemblyGuide(library: 0, draft: draft).next?.title == "车顶")
    print("PASS stacked excavator keeps three IDs and offers chassis then roof")
  }
}

extension LooseTests {
  static func checkTray() {
    let parts = ModulePart.catalog
    var crane = ModuleBuild(-1)
    for n in [35, 36, 37, 24, 28] { crane.install(parts[n]) }
    let ball = PlacedPart(source: 34, center: SIMD3(180.38, 27.69, -11.35))
    crane.place(ball, near: ball.center, allowLoose: true)
    let before = crane
    let arm = crane.proposal(for: parts[20], anchor: nil)
    precondition(arm.block.center == parts[20].center)
    precondition(arm.result.pieces.first { $0.id == ball.id }?.center == parts[34].center)
    precondition(crane == before && arm.result.pieces.count == 7)
    let wheel = crane.proposal(for: parts[26], anchor: nil)
    precondition(wheel.block.center == parts[26].center && wheel.result.pieces.count == 6)
    precondition(!wheel.result.pieces.contains { $0.source == 24 })
    for part in parts {
      let full = ModuleBuild(part.kit)
      let proposal = full.proposal(for: part, anchor: nil)
      precondition(proposal.block.center == part.center, part.title)
      precondition(proposal.result.pieces.count == full.pieces.count, part.title)
      precondition(proposal.result.pieces.allSatisfy { proposal.result.fits($0) }, part.title)
      if part.original {
        precondition(proposal.result == full)
        var missing = full
        missing.remove(full.pieces.first { $0.source == part.id }!.id)
        let repair = missing.proposal(for: part, anchor: nil)
        precondition(repair.block.native && repair.result.pieces.count == full.pieces.count)
      }
      let mix = ModuleBuild((part.kit + 1) % 31)
      let extra = mix.proposal(for: part, anchor: mix.pieces.first)
      precondition(
        extra.result.fits(extra.block) && extra.result.pieces.count == mix.pieces.count + 1)
    }
    print("PASS 389 tray previews, 254 empty sockets, alternate swaps, crane cable, mixed kits")
  }
}

extension LooseTests {
  static func checkCraneHook() throws {
    let parts = ModulePart.catalog
    var crane = ModuleBuild(1)
    for item in crane.pieces where [31, 33].contains(item.source) { crane.remove(item.id) }
    let light = PlacedPart(source: 32, center: parts[32].center)
    crane = crane.proposal(for: light.part, anchor: nil).result
    // Reproduce the old stacking bug with a real save layout, without changing the fixture on load.
    var rows = crane.pieces
    rows.append(PlacedPart(source: 34, center: SIMD3(165.5472, 87.5, -47)))
    rows.append(PlacedPart(source: 33, center: SIMD3(-54, 252.25, 2.6748)))
    rows.append(PlacedPart(source: 34, center: SIMD3(-32.75, 313.5, -57.3252)))
    struct Save: Encodable {
      let kit = 1
      let pieces: [PlacedPart]
    }
    let old = try JSONDecoder().decode(
      ModuleBuild.self, from: JSONEncoder().encode(Save(pieces: rows)))
    precondition(old.trayParts(library: 1).prefix(2).map { $0.id } == [33, 34])
    precondition(ModuleBuild(1).trayParts(library: 1).first?.id == 20)
    for choice in [33, 34] {
      let hint = old.proposal(for: parts[choice], anchor: rows.last)
      precondition(
        hint.action != .nearby && hint.block.seated,
        "The hook must not move above the previous load")
      precondition(old.pieces == rows && hint.result.pieces.count == 12)
      precondition(hint.scene == crane)
      var saved = hint.result
      for i in [34, 34, 33, 33, 34, 33] {
        let next = saved.proposal(for: parts[i], anchor: hint.block)
        precondition(next.block.seated && next.block.source == i && next.result.pieces.count == 12)
        precondition(next.scene == crane && next.result.pieces.allSatisfy { next.result.fits($0) })
        saved = next.result
      }
      precondition(
        AssemblyGuide(library: 1, draft: saved).complete, "An alternate occupies the same socket")
    }
    crane.remove(crane.pieces.first { $0.source == 20 }!.id)
    let pending = crane.proposal(for: parts[34], anchor: nil)
    precondition(
      pending.block.source == 20 && !pending.result.pieces.contains { $0.source == 34 },
      "Offer the boom before a suspended load")
    print("PASS legacy crane stack, single hook, alternate swaps and missing boom")
  }
}
