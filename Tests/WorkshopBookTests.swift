import Foundation

// swiftc Island/WorkshopBook.swift Tests/WorkshopBookTests.swift -o work/WorkshopBookTests && work/WorkshopBookTests
@main
enum WorkshopBookTests {
  static func main() {
    let suite = "WorkshopBookTests.\(UUID())"
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }
    let classic = Data("classic".utf8)
    defaults.set(classic, forKey: "island.machines.v1")
    var book = WorkshopBook.load(from: defaults)
    precondition(book == WorkshopBook() && book.current == nil)
    let empty: [Int?] = [nil, nil, nil, nil]
    for id in [-1, 20, Int.max] {
      book.current = id
      precondition(book.current == nil && book.slots(id) == empty)
      precondition(book.mask(id) == nil && book.tried(id).isEmpty)
      precondition(!book.fit(id, slot: 0, option: 1))
      precondition(!book.record(id) && !book.reset(id))
    }
    for slot in [-1, 4] { precondition(!book.fit(0, slot: slot, option: 1)) }
    for option in [-1, 2] { precondition(!book.fit(0, slot: 1, option: option)) }
    precondition(book == WorkshopBook())
    print("PASS bounds and empty state")

    for id in 0..<20 {
      book.current = id
      precondition(book.slots(id) == empty && !book.record(id))
      precondition(book.fit(id, slot: 2, option: 1))
      precondition(!book.fit(id, slot: 2, option: 1))
      precondition(book.mask(id) == nil && !book.record(id))
      book.save(to: defaults)
      precondition(WorkshopBook.load(from: defaults) == book)
      precondition(book.fit(id, slot: 2, option: nil))
      precondition(!book.reset(id))
      for mask in 0..<16 {
        let choices = [mask % 2, mask / 2 % 2, mask / 4 % 2, mask / 8]
        for slot in 0..<4 { book.fit(id, slot: slot, option: choices[slot]) }
        precondition(book.slots(id) == choices && book.mask(id) == mask)
        precondition(book.record(id) && !book.record(id))
        precondition(book.finished == id + 1 && book.total == id * 16 + mask + 1)
        precondition(book.tried(id) == Set(0...mask))
      }
      precondition(book.reset(id) && book.slots(id) == empty)
      precondition(book.tried(id).count == 16 && !book.record(id))
      book.fit(id, slot: id % 4, option: id % 2)
      book.save(to: defaults)
      precondition(WorkshopBook.load(from: defaults) == book)
    }
    book.current = nil
    book.save(to: defaults)
    let restored = WorkshopBook.load(from: defaults)
    precondition(restored == book && restored.total == 320 && restored.finished == 20)
    for id in 0..<20 {
      precondition(restored.slots(id)[id % 4] == id % 2)
      precondition(restored.tried(id) == Set(0..<16))
    }
    print("PASS all 320 discoveries, duplicate runs, partial designs and independent resets")

    var creative = WorkshopBook()
    for model in 0..<20 {
      creative.open(model)
      precondition(creative.mask(model) == 0)
      creative.paint(model, model % 6)
      creative.fit(model, slot: 3, option: 1)
      creative.rememberParts(model)
      for i in 0..<4 { creative.fit(model, slot: i, option: nil) }
      creative.save(to: defaults)
      creative = WorkshopBook.load(from: defaults)
      creative.open(model)
      precondition(creative.reassembly(model) == [0, 0, 0, 1])
      precondition(creative.slots(model) == empty && creative.finish(model) == model % 6)
      creative.fit(model, slot: 2, option: 1)
      creative.open(model)
      precondition(creative.slots(model) == [nil, nil, 1, nil])
    }
    print("PASS 20 free models, disassembly, paint, reopen and partial restoration")
    let key = "island.workshop.v1"
    defaults.set(Data("invalid".utf8), forKey: key)
    precondition(WorkshopBook.load(from: defaults) == WorkshopBook())
    let malformed = """
      {"current":20,"designs":{"0":[1,0],"2":[1,2,0,1],"3":[1,null,null,0],"20":[1,1,1,1]},
       "discoveries":{"0":[1,1,7,16,-1],"20":[1]}}
      """
    defaults.set(Data(malformed.utf8), forKey: key)
    let clean = WorkshopBook.load(from: defaults)
    precondition(clean.current == nil && clean.slots(0) == empty && clean.slots(2) == empty)
    precondition(clean.slots(3) == [1, nil, nil, 0] && clean.slots(20) == empty)
    precondition(clean.total == 2 && clean.finished == 1 && clean.tried(0) == [1, 7])
    precondition(defaults.data(forKey: "island.machines.v1") == classic)
    print("PASS corrupt storage recovery and untouched classic save")
  }
}
