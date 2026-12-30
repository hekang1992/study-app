import XCTest
final class FenceChecks: XCTestCase {
  @MainActor func testChooseAnimals() throws {
    let app = XCUIApplication()
    app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN","-muted","YES"]
    app.launch()
    func enter() throws {
      let parents = app.buttons["家长中心"]
      XCTAssertTrue(parents.waitForExistence(timeout:8))
      parents.tap()
      let question = app.staticTexts.matching(NSPredicate(format:"label CONTAINS '+'")).firstMatch
      XCTAssertTrue(question.waitForExistence(timeout:5))
      let total = question.label.split(whereSeparator:{!$0.isNumber}).compactMap{Int($0)}.reduce(0,+)
      for digit in String(total) {app.buttons[String(digit)].tap()}
      let item = app.buttons["meadow-settings"]
      XCTAssertTrue(item.waitForExistence(timeout:4))
      item.tap()
      XCTAssertTrue(app.buttons["全不选"].waitForExistence(timeout:4))
    }
    func capture(_ name:String) {
      let a=XCTAttachment(screenshot:XCUIScreen.main.screenshot())
      a.name=name
      a.lifetime = .keepAlways
      add(a)
    }
    try enter()
    if app.buttons["全选"].isEnabled { app.buttons["全选"].tap() }
    capture("围栏设置")
    app.buttons["全不选"].tap()
    XCTAssertTrue(app.staticTexts["已选 0 / 11"].waitForExistence(timeout:3))
    let panda = app.switches["meadow-animal-3"].firstMatch
    XCTAssertTrue(panda.exists)
    panda.coordinate(withNormalizedOffset:CGVector(dx:0.92,dy:0.5)).tap()
    XCTAssertTrue(app.staticTexts["已选 1 / 11"].waitForExistence(timeout:3))
    capture("只选熊猫")
    app.buttons["完成"].firstMatch.tap()
    sleep(2)
    capture("小岛")
    app.terminate()
    app.launch()
    try enter()
    XCTAssertTrue(app.staticTexts["已选 1 / 11"].waitForExistence(timeout:3))
    app.buttons["全选"].tap()
    XCTAssertTrue(app.staticTexts["已选 11 / 11"].waitForExistence(timeout:3))
  }
}
