import XCTest

final class SchoolExperience: XCTestCase {
  @MainActor func testAnimalSchool() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = ["-muted", "YES", "-advanced", "NO"]
    app.launch()
    func tap(_ id: String) {
      let button = app.buttons[id].firstMatch
      XCTAssertTrue(button.waitForExistence(timeout: 8), id)
      button.tap()
    }
    func photo(_ title: String) {
      Thread.sleep(forTimeInterval: 0.65)
      let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
      shot.name = title
      shot.lifetime = .keepAlways
      add(shot)
    }
    tap("animal-lodge")
    XCTAssertTrue(app.buttons["animal-school"].waitForExistence(timeout: 6))
    photo("01-Lodge")
    tap("animal-school")
    photo("02-Nursery")
    tap("school-listen")
    photo("03-Listen")
    let prompt = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '点一点'")).firstMatch
    XCTAssertTrue(prompt.waitForExistence(timeout: 4))
    tap(String(prompt.label.dropFirst(3)))
    tap("下一轮")
    tap("帮帮我")
    photo("04-Hint")
    tap("换游戏")
    tap("school-hide")
    tap("记住了")
    photo("05-Hidden")
    tap("再看一次")
    tap("记住了")
    tap("换游戏")
    tap("school-pairs")
    tap("第1张，翻牌")
    tap("帮帮我")
    photo("06-Pairs")
    tap("换游戏")
    tap("回小屋")
    tap("回小岛")
    tap("家长中心")
    let question = app.staticTexts.matching(NSPredicate(format:"label CONTAINS '+'")).firstMatch
    XCTAssertTrue(question.waitForExistence(timeout:5))
    let total = question.label.split(whereSeparator:{!$0.isNumber}).compactMap{Int($0)}.reduce(0,+)
    for digit in String(total) { tap(String(digit)) }
    XCTAssertTrue(app.staticTexts["听听找找"].waitForExistence(timeout: 4))
    photo("07-Parents")
  }
}
