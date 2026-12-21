import XCTest

final class WorkshopFlow: XCTestCase {
  private let app = XCUIApplication()
  private let groups = [
    ("工程机械", ["挖掘机", "起重机", "自卸车", "推土机", "搅拌车"]),
    ("海空交通", ["螺旋桨飞机", "直升机", "火箭", "潜水艇", "明轮船"]),
    ("机械伙伴", ["机器人", "机械狗", "独角仙", "机械恐龙", "螃蟹"]),
    ("游乐设施", ["风车", "摩天轮", "旋转木马", "旋转茶杯", "灯塔"]),
  ]

  override func setUpWithError() throws {
    continueAfterFailure = false
    app.launchArguments = [
      "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN", "-muted", "YES", "-advanced", "NO",
    ]
    app.launch()
    openLibrary()
  }

  private func openLibrary() {
    let home = app.buttons["我的家园"]
    XCTAssertTrue(home.waitForExistence(timeout: 5))
    home.tap()
    // A saved workshop may reopen directly in the last model.
    let entry = app.buttons.matching(
      NSPredicate(format: "label BEGINSWITH %@ OR label == %@", "工程机械", "作品库")
    ).firstMatch
    XCTAssertTrue(entry.waitForExistence(timeout: 5))
    if entry.label == "作品库" { entry.tap() }
  }

  private func button(_ prefix: String, file: StaticString = #filePath, line: UInt = #line)
    -> XCUIElement
  {
    let item = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    XCTAssertTrue(item.waitForExistence(timeout: 4), "Expected \(prefix)", file: file, line: line)
    return item
  }

  private func install(_ parts: [Int]) {
    for number in parts { button("零件\(number)，").tap() }
  }

  private func startAndStop() {
    button("启动").tap()
    button("停止").tap()
    XCTAssertTrue(button("启动").isEnabled)
  }

  func testBuildAcrossGroupsAndResume() {
    let builds = [
      ("工程机械", "挖掘机", [1, 3, 5, 7]),
      ("海空交通", "直升机", [2, 4, 6, 8]),
      ("机械伙伴", "机械狗", [2, 3, 6, 7]),
      ("游乐设施", "摩天轮", [1, 4, 5, 8]),
    ]
    for (group, model, parts) in builds {
      button(group).tap()
      button(model).tap()
      button("原型试车").tap()
      let reset = button("清空零件")
      if reset.isEnabled { reset.tap() }
      install(parts)
      startAndStop()
      button("作品库").tap()
    }

    // The previously built machine must run without reinstalling anything.
    app.terminate()
    app.launch()
    openLibrary()
    button("工程机械").tap()
    button("挖掘机").tap()
    button("原型试车").tap()
    startAndStop()
    button("作品库").tap()
  }

  func testEveryModelOffersEightParts() {
    let tray = app.buttons.matching(NSPredicate(format: "label MATCHES %@", "零件[1-8]，.+"))
    let expected = (1...8).map { "零件\($0)，" }
    for (group, models) in groups {
      button(group).tap()
      for model in models {
        button(model).tap()
        button("原型试车").tap()
        XCTAssertTrue(tray.firstMatch.waitForExistence(timeout: 4), model)
        let labels = tray.allElementsBoundByIndex.map { String($0.label.prefix(4)) }
        XCTAssertEqual(labels.sorted(), expected, "\(group) · \(model)")
        button("作品库").tap()
      }
    }
  }
}
