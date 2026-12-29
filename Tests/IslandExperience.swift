import XCTest

final class IslandExperience: XCTestCase {
  let app = XCUIApplication()
  override func setUp() {
    continueAfterFailure = false
    app.launchArguments = [
      "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN", "-muted", "YES", "-advanced", "NO",
    ]
    app.launch()
  }
  func item(_ value: String) -> XCUIElement {
    app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", value)).firstMatch
  }
  func check(_ label: String, file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertTrue(
      item(label).waitForExistence(timeout: 9), "Expected \(label)", file: file, line: line)
  }
  func press(_ label: String) {
    let button = item(label)
    if !button.exists { XCTAssertTrue(button.waitForExistence(timeout: 4), label) }
    button.tap()
  }
  func capture(_ name: String) {
    RunLoop.current.run(until: Date().addingTimeInterval(0.65))
    let photo = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    photo.name = name
    photo.lifetime = .keepAlways
    add(photo)
  }
  func test02Rail() {
    capture("island")
    press("交通小镇")
    check("换成火车")
    capture("rail")
    press("换成火车")
    check("换成校车")
    press("换成校车")
    check("换成火车")
    press("切换俯视")
    press("第2行，第2列")
    press("撤回一段轨道")
    check("第2行，第2列，可铺轨")
    press("切换立体")
    check("全图")
    capture("zoom")
    press("第2行，第2列")
    check("第2行，第2列，已有轨道")
    press("撤回一段轨道")
    press("全图")
    check("放大地图")
    press("放大地图")
    for n in [13, 14, 15, 16, 17, 18, 30, 31, 32, 33, 34, 35] { press("第\(n/12+1)行，第\(n%12+1)列") }
    capture("curves")
    press("发车")
    capture("ride")
    capture("boarding")
    capture("coach")
    check("下一关")
    capture("arrive")
    press("下一关")
    check("第2关，选择")
    capture("second")
    press("第2关，选择")
    press("第1关")
  }
  func test07ReadableTown() {
    press("交通小镇")
    press("第1关，选择")
    press("第7关")
    check("第7关，选择")
    check("全图")
    capture("near7")
    press("第4行，第12列")
    check("第4行，第12列，已有轨道")
    press("撤回一段轨道")
    press("全图")
    check("放大地图")
    capture("all7")
    press("放大地图")
    press("第7关，选择")
    press("第1关")
  }
  func test14LongTrain() {
    press("交通小镇")
    press("第1关，选择")
    press("31–40")
    press("第31关")
    check("第31关，选择")
    for n in [35, 34, 46, 58, 57, 56, 55, 43, 31, 30, 29, 17, 16, 4, 3, 2, 1, 13, 12, 24] {
      press("第\(n/12+1)行，第\(n%12+1)列")
    }
    capture("threeRoute")
    press("换成火车")
    check("换成校车")
    capture("steamRoute")
    press("发车")
    XCTAssertTrue(item("下一关").waitForExistence(timeout: 20))
    capture("three")
    press("再玩一次")
    check("发车")
  }
  func test03Canal() {
    press("阳光农场")
    capture("canal")
    for n in [2, 4, 14, 8, 8, 8] { press("第\(n/6+1)行，第\(n%6+1)列") }
    check("下一关")
  }
  func test04Forest() throws {
    press("森林学校")
    capture("scale")
    press("胡萝卜，重1")
    capture("mass")
    press("胡萝卜，重1")
    check("下一题")
    press("下一题")
    press("自由实验")
    check("回到挑战")
  }
  func test05Dive() throws {
    press("海底世界")
    capture("dive")
    for label in ["第1行第1列", "第3行第3列", "第2行第5列"] { press(label) }
    XCTAssertFalse(item("出发").isEnabled)
    press("向右")
    press("向右")
    capture("blocked")
    press("撤销上一步")
    XCTAssertFalse(item("出发").isEnabled)
    for d in ["向下", "向右", "向右", "向右", "向右", "向上"] { press(d) }
    capture("trail")
    press("出发")
    check("下一关")
    capture("rescue")
    press("重新规划航线")
    check("出发")
  }
  func test06Kitchen() throws {
    press("美味厨房")
    capture("order")
    press("拿蘑菇")
    XCTAssertFalse(item("下一份").exists)
    press("拿番茄")
    capture("slice")
    for step in ["切番茄", "拿玉米", "剥玉米", "搅一搅"] { press(step) }
    capture("wok")
    press("颠一颠锅")
    check("上餐")
    press("上餐")
    check("下一份")
    capture("meal")
    press("自由配菜")
    press("拿蘑菇")
    press("拿胡萝卜")
    capture("custom")
    press("开始做")
    press("拿蘑菇")
    check("洗蘑菇")
    press("下一份")
    check("第2关，选择")
  }
  func test10Workshop() throws {
    press("我的家园")
    // On a repeated run the challenge button resumes the last saved stage.
    press("挑战第")
    if !item("第1关，选择关卡").exists {
      let picker = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", "，选择关卡"))
        .firstMatch
      XCTAssertTrue(picker.waitForExistence(timeout: 4))
      picker.tap()
      if item("1–10").exists { press("1–10") }
      press("第1关")
    }
    check("第1关，选择关卡")
    capture("bench")
    for i in [2, 3, 5, 7] { press("零件\(i)，") }
    let start = app.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.55))
    start.press(
      forDuration: 0.12, thenDragTo: app.coordinate(withNormalizedOffset: .init(dx: 0.62, dy: 0.38))
    )
    XCTAssertFalse(item("下一关").exists)
    capture("assembled")
    press("启动")
    check("下一关")
    capture("moving")
    press("挖起沙土")
    check("倒出沙土")
    capture("scoop")
    item("向右").press(forDuration: 1.4)
    press("倒出沙土")
    capture("dump")
    press("下一关")
    check("第2关，选择")
    check("零件1，")
  }
  func test11PickAndResume() {
    press("交通小镇")
    press("第1关，选择")
    press("51–60")
    press("第60关")
    check("第60关，选择")
    capture("rail60")
    app.terminate()
    app.launch()
    press("交通小镇")
    check("第60关，选择")
    press("第60关，选择")
    press("1–10")
    press("第1关")
    check("第1关，选择")
  }
  func test12Patterns() {
    press("找规律")
    capture("beads")
    press("黄色圆形")
    XCTAssertFalse(item("下一关").exists)
    press("红色圆形")
    check("下一关")
    press("下一关")
    press("蓝色三角形")
    check("下一关")
  }
}

extension IslandExperience {
  func test16Flight() throws {
    press("我的家园")
    press("海空交通")
    capture("fleet")
    press("螺旋桨飞机")
    press("原型试车")
    press("清空零件")
    for n in [2, 3, 6, 7] { press("零件\(n)，") }
    capture("planeBuild")
    press("启动")
    check("停止")
    capture("runway")
    press("起飞")
    check("降落")
    item("向右").press(forDuration: 0.9)
    capture("skies")
    press("降落")
    press("重新开始")
    press("停止")
    check("启动")
  }
  func test17LastStages() {
    for (idx, place) in ["交通小镇", "阳光农场", "森林学校", "美味厨房", "我的家园", "海底世界"]
      .enumerated()
    {
      check(place)
      press(place)
      if place == "我的家园" { press("挑战第") }
      let level = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "关，选择关卡"))
        .firstMatch
      XCTAssertTrue(level.waitForExistence(timeout: 5))
      level.tap()
      press("91–100")
      if idx == 0 { capture("picker") }
      press("第100关")
      check("第100关，选择")
      capture("stage100_\(idx)")
      if place == "我的家园" {
        for n in [2, 3, 6, 8] { press("零件\(n)，") }
        press("启动")
        check("选关")
        capture("finalBuild")
        press("停止")
      }
      press("返回小岛")
    }
  }
}
extension IslandExperience {
  func test15Classic() throws {
    press("我的家园")
    press("经典小车")
    press("原型试车")
    for label in ["装上马达", "装上齿轮", "装上小轮", "装上大轮"] { press(label) }
    capture("classic")
    press("启动")
    check("停车")
    capture("classicRun")
  }
}

extension IslandExperience {
  func test18Bonds() {
    for name in ["交通小镇", "阳光农场", "数的分解", "找规律"] { check(name) }
    for name in ["森林学校", "美味厨房", "我的家园", "海底世界"] {
      check(name)
    }
    capture("islands")
    press("数的分解")
    check("帮我数数")
    capture("two")
    press("填入3")
    check("藏起编号")
    press("填入2")
    press("填入1")
    press("填入1")
    check("下一关")
    capture("solved")
    press("下一关")
    check("第2关，选择")
    press("分解小屋")
    press("选择总数")
    capture("chooseNumber")
    XCTAssertFalse(item("总数11").exists)
    press("总数10")
    capture("afterNumber")
    check("10分成1和9")
    XCTAssertFalse(item("下一个数").isEnabled)
    capture("chart")
    press("练一练")
    capture("count10")
    press("填入10")
    press("填入1")
    press("填入9")
    check("回到闯关")
    capture("free")
    press("回到闯关")
    check("第2关，选择")
    press("第2关，选择")
    press("91–100")
    press("第100关")
    check("第100关，选择")
    capture("last")
    press("分解小屋")
    press("选择总数")
    press("总数5")
    press("5分成3和2")
    capture("five")
    press("练一练")
    capture("practice")
    press("右边，2个")
    press("填入2")
    press("填入5")
    press("填入3")
    check("回到闯关")
    press("回到闯关")
    check("第100关，选择")
    press("第100关，选择")
    press("1–10")
    check("第1关，已过关")
    XCTAssertFalse(item("第2关，已过关").exists)
    XCTAssertFalse(item("第8关，已过关").exists)
  }
}

extension IslandExperience {
  func test20Map() {
    let modules = ["交通小镇", "阳光农场", "数的分解", "找规律", "森林学校", "我的家园", "美味厨房", "海底世界"]
    let controls = ["快捷入口", "故事", "建造", "地图回正", "打开声音", "家长中心", "小火车", "动物小屋", "动物小管理员"]
    for title in modules + controls { check(title) }
    XCTAssertEqual(app.buttons.count, modules.count + controls.count)
    capture("eight")
    for title in modules {
      press(title)
      check("返回小岛")
      press("返回小岛")
      check(title)
    }
  }
}

extension IslandExperience {
  func test21FreeBench() {
    press("我的家园")
    capture("library")
    press("工程机械")
    press("挖掘机")
    press("原型试车")
    check("启动")
    capture("whole")
    press("零件1，")
    check("补齐零件")
    press("零件2，")
    press("换色")
    check("启动")
    capture("painted")
    press("清空零件")
    check("装回零件")
    capture("apart")
    press("作品库")
    press("挖掘机")
    press("原型试车")
    check("装回零件")
    press("装回零件")
    check("零件2，后越野轮，拆下")
    check("启动")
    press("随机混搭")
    press("撤销")
    press("启动")
    check("停止")
    capture("drive")
    press("停止")
    press("作品库")
    press("挖掘机")
    press("原型试车")
    check("启动")
  }
  func test22Captain() {
    press("海底世界")
    check("声呐提示")
    capture("sea")
    press("声呐提示")
    for d in ["向上", "向下", "向下", "向右", "向右"] { press(d) }
    press("出发")
    check("第3行第3列，潜艇")
    capture("fish")
    for d in ["向右", "向右", "向上"] { press(d) }
    press("继续航行")
    check("下一关")
    capture("port")
    XCTAssertTrue(app.staticTexts["珍珠已收藏"].waitForExistence(timeout: 5))
    press("第1关，选择")
    check("第1关，已过关，有珍珠")
    capture("album")
    press("关闭选关")
    press("下一关")
    check("第2关，选择")
    press("第2关，选择")
    press("91–100")
    press("第100关")
    check("声呐提示")
    capture("deep")
  }
}

extension IslandExperience {
  func test23DirectTouch() {
    press("我的家园")
    press("工程机械")
    press("挖掘机")
    press("原型试车")
    check("启动")
    capture("beforeTap")
    // The back wheel is visible on the left of the 3D preview in landscape.
    let wheel = app.coordinate(withNormalizedOffset: CGVector(dx: 0.18, dy: 0.676))
    wheel.tap()
    check("补齐零件")
    capture("removed")
    item("零件2，").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(
      forDuration: 0.16, thenDragTo: wheel)
    check("启动")
    capture("fitted")
  }
}

extension IslandExperience {
  func test24Studio() {
    press("我的家园")
    capture("newLibrary")
    press("工程机械")
    press("挖掘机")
    check("全部拆下")
    capture("studio")
    press("已装模块")
    press("选中大臂")
    press("拆下")
    capture("arm")
    press("全部拆下")
    capture("blank")
    press("撤销")
    press("恢复原样")
    press("更换零件库")
    capture("sources")
    press("取用螺旋桨飞机")
    press("添加机身")
    press("安装机身")
    press("旋转模块")
    press("缩小模块")
    capture("hybrid")
    press("展示")
    check("继续搭")
    capture("exhibit")
    press("继续搭")
    press("作品库")
    press("空白搭建")
    press("添加大臂")
    press("安装大臂")
    press("复制模块")
    press("已装模块")
    check("选中大臂")
  }
}

extension IslandExperience {
  func test25RemoveLastPartReturnsToLibrary() {
    press("我的家园")
    press("空白搭建")
    press("全部拆下")
    press("添加大臂")
    press("安装大臂")
    press("已装模块")
    press("选中大臂")
    press("拆下")
    capture("emptyTray")
    check("添加大臂")
    press("添加小臂")
    press("安装小臂")
    press("已装模块")
    check("选中小臂")
  }

  func test26ReplayCompletedStage() {
    press("森林学校")
    let chooser = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "关，选择关卡"))
      .firstMatch
    XCTAssertTrue(chooser.waitForExistence(timeout: 5))
    if !chooser.label.hasPrefix("第1关，") {
      chooser.tap()
      press("1–10")
      press("第1关")
    }
    check("第1关，选择")
    press("胡萝卜，重1")
    press("胡萝卜，重1")
    check("下一题")
    press("第1关，选择")
    press("第1关，已过关")
    capture("replay")
    check("提示")
    XCTAssertFalse(item("下一题").exists)
    press("第1关，选择")
    check("第1关，已过关")
  }

  func test27DuplicateAdjustedPart() {
    press("我的家园")
    press("空白搭建")
    press("全部拆下")
    press("添加大臂")
    press("安装大臂")
    press("旋转模块")
    press("放大模块")
    press("复制模块")
    press("作品库")
    press("空白搭建")
    capture("copies")
    press("已装模块")
    let arms = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "选中大臂"))
    XCTAssertEqual(arms.count, 2)
  }
}

extension IslandExperience {
  func test28Reference() {
    press("我的家园")
    press("空白搭建")
    press("全部拆下")
    let sample = app.descendants(matching: .any)["sampleModel"]
    XCTAssertTrue(sample.waitForExistence(timeout: 5), "Missing example")
    capture("guideFront")
    let start = sample.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.58))
    let end = sample.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.4))
    start.press(forDuration: 0.12, thenDragTo: end)
    capture("guideTurn")
    XCTAssertFalse(item("展示").isEnabled)
    press("放大示例")
    capture("guideLarge")
    press("收起示例")
    press("添加大臂")
    press("安装大臂")
    press("更换零件库")
    press("取用螺旋桨飞机")
    check("添加机身")
    XCTAssertEqual(sample.label, "螺旋桨飞机示例")
    capture("guidePlane")
    press("已装模块")
    check("选中大臂")
    press("选中大臂")
    press("拆下")
    check("添加机身")
  }
}

extension IslandExperience {
  func test29BuildHints() {
    press("我的家园")
    press("空白搭建")
    press("全部拆下")
    check("第1步，底盘")
    let tray = item("添加底盘")
    XCTAssertTrue(tray.isHittable)
    let mark = app.descendants(matching: .any)["guideTarget"]
    XCTAssertTrue(mark.waitForExistence(timeout: 3))
    capture("firstStep")
    tray.coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.6)).press(
      forDuration: 0.18,
      thenDragTo: mark.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)))
    check("第2步，驾驶室")
    capture("cabStep")
    press("添加驾驶室")
    press("安装驾驶室")
    check("第3步，车顶")
    capture("roofStep")
    press("撤销")
    check("第2步，驾驶室")
    press("自由搭")
    XCTAssertFalse(mark.exists)
    press("跟着搭")
    check("第2步，驾驶室")
    press("全部拆下")
    press("更换零件库")
    press("取用螺旋桨飞机")
    check("第1步，机身")
    capture("airStep")
  }
}

extension IslandExperience {
  private func dragToPin(_ part: String, dx: CGFloat = 0) {
    let card = item("添加" + part)
    let mark = app.descendants(matching: .any)["guideTarget"]
    XCTAssertTrue(mark.waitForExistence(timeout: 3))
    XCTAssertTrue(card.isHittable)
    let center = CGVector(dx: 0.5, dy: 0.5)
    card.coordinate(withNormalizedOffset: center).press(
      forDuration: 0.13,
      thenDragTo: mark.coordinate(withNormalizedOffset: center).withOffset(CGVector(dx: dx, dy: 0)),
      withVelocity: XCUIGestureVelocity(rawValue: 450), thenHoldForDuration: 0.12)
  }
  func test30CraneGuide() {
    press("我的家园")
    press("空白搭建")
    press("全部拆下")
    press("更换零件库")
    press("取用起重机")
    check("第1步，底盘")
    capture("craneStart")
    dragToPin("底盘")
    check("第2步，驾驶室")
    capture("craneCab")
    dragToPin("驾驶室", dx: 18)
    check("第3步，车顶")
    capture("craneRoof")
    dragToPin("车顶")
    for (n, name) in ["后轮外侧", "前轮外侧", "后轮内侧", "前轮内侧", "后保险杠", "前保险杠", "吊臂", "木箱", "警示灯"]
      .enumerated()
    {
      check("第\(n + 4)步，" + name)
      dragToPin(name)
    }
    check("起重机搭好了")
    capture("craneDone")
    press("作品库")
    press("空白搭建")
    check("起重机搭好了")
  }
  func test31CraneRepair() {
    press("我的家园")
    press("起重机")
    press("恢复原样")
    press("已装模块")
    press("选中驾驶室")
    press("拆下")
    capture("cabRemoved")
    check("第12步，驾驶室")
    dragToPin("驾驶室", dx: -20)
    check("起重机搭好了")
    capture("cabRestored")
    press("撤销")
    check("第12步，驾驶室")
    press("安装驾驶室")
    press("作品库")
    press("起重机")
    check("起重机搭好了")
  }
}

extension IslandExperience {
  func test32CraneMisplacedSave() {
    press("我的家园")
    press("工程机械")
    press("起重机")
    press("恢复原样")
    press("已装模块")
    press("选中驾驶室")
    press("旋转模块")
    press("作品库")
    press("起重机")
    check("第12步，驾驶室")
    capture("oldCab")
    let mark = app.descendants(matching: .any)["guideTarget"]
    let card = item("添加驾驶室")
    card.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.5)).press(
      forDuration: 0.12,
      thenDragTo: card.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)))
    XCTAssertTrue(mark.exists)
    check("第12步，驾驶室")
    dragToPin("驾驶室")
    check("起重机搭好了")
    press("已装模块")
    XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label == %@", "选中驾驶室")).count, 1)
    press("返回零件库")
    press("全部拆下")
    check("第1步，底盘")
    dragToPin("底盘")
    dragToPin("驾驶室")
    check("第3步，车顶")
    press("恢复原样")
  }
}

extension IslandExperience {
  func test34TrayPreview() {
    press("我的家园")
    press("工程机械")
    press("起重机")
    press("恢复原样")
    press("全部拆下")
    press("自由搭")
    press("添加吊臂")
    check("预览吊臂")
    check("安装吊臂")
    XCTAssertFalse(item("展示").isEnabled)
    press("添加后保险杠")
    check("安装后保险杠")
    XCTAssertFalse(item("安装吊臂").exists)
    press("取消预览")
    XCTAssertFalse(item("展示").isEnabled)
    press("恢复原样")
    press("已装模块")
    press("选中吊臂")
    press("拆下")
    press("自由搭")
    press("添加吊臂")
    capture("boomHint")
    check("安装吊臂")
    press("安装吊臂")
    capture("boomSeated")
    press("添加后越野轮外侧")
    check("安装后越野轮外侧")
    capture("swapHint")
    press("安装后越野轮外侧")
    press("已装模块")
    check("选中后越野轮外侧")
    XCTAssertFalse(item("选中后轮外侧").exists)
    press("撤销")
    press("已装模块")
    check("选中后轮外侧")
    press("返回零件库")
    press("添加吊臂")
    check("预览吊臂，已经装好")
    press("取消预览")
    press("撤销")
    press("添加吊臂")
    dragToPin("吊臂")
    press("已装模块")
    check("选中吊臂")
  }
}

extension IslandExperience {
  func test35OneHook() {
    press("我的家园")
    press("工程机械")
    press("起重机")
    press("恢复原样")
    press("自由搭")
    press("添加铁球")
    check("安装铁球")
    let pin = app.descendants(matching: .any)["guideTarget"]
    let start = pin.frame
    press("添加木箱")
    XCTAssertEqual(start.midX, pin.frame.midX, accuracy: 2)
    XCTAssertEqual(start.midY, pin.frame.midY, accuracy: 2)
    press("添加铁球")
    press("安装铁球")
    press("添加铁球")
    check("预览铁球，已经装好")
    press("取消预览")
    press("添加木箱")
    let offset = CGVector(dx: 0.5, dy: 0.5)
    item("添加木箱").coordinate(withNormalizedOffset: offset).press(
      forDuration: 0.15,
      thenDragTo: pin.coordinate(withNormalizedOffset: offset).withOffset(
        CGVector(dx: -175, dy: 100)))
    check("安装木箱")
    press("取消预览")
    press("作品库")
    press("起重机")
    press("已装模块")
    check("选中铁球")
    XCTAssertFalse(item("选中木箱").exists)
    press("选中吊臂")
    press("拆下")
    press("添加木箱")
    check("安装吊臂")
    XCTAssertFalse(item("安装木箱").exists)
    press("安装吊臂")
    check("安装木箱")
    press("安装木箱")
    capture("hookBox")
    press("已装模块")
    check("选中木箱")
    XCTAssertFalse(item("选中铁球").exists)
    press("撤销")
    press("已装模块")
    XCTAssertFalse(item("选中木箱").exists)
  }
}

extension IslandExperience {
  func test36Current() {
    press("海底世界")
    let level = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "关，选择关卡")).firstMatch
    XCTAssertTrue(level.waitForExistence(timeout: 5))
    level.tap()
    press("1–10")
    press("第6关")
    capture("flowStart")
    for d in ["向下", "向下", "向右", "向右", "向右"] { press(d) }
    check("第2行第4列，航线终点")
    capture("flowPlan")
    press("撤销上一步")
    check("第3行第3列，航线终点")
    for d in ["向上", "向右", "向右"] { press(d) }
    press("出发")
    check("下一关")
  }
}

extension IslandExperience {
  func test37Connected() {
    capture("atlas")
    press("建造")
    press("第1块地")
    press("建造风车")
    check("第1块地，风车")
    press("完成")
    capture("built")
    press("快捷入口")
    check("我的家园")
    press("我的小岛")
    press("故事")
    capture("tales")
    press("雨后修桥")
    capture("garage")
    press("维修挑战")
    capture("fix")
    press("维修铲斗")
    press("出发")
    capture("yard")
    press("回维修站")
    check("换抓斗")
    press("出发")
    for step in ["伸出大臂", "挖起沙土", "抬高转运", "倒入料箱"] {
      let b = item(step)
      XCTAssertTrue(b.wait(for: \.isEnabled, toEqual: true, timeout: 6))
      b.tap()
    }
    check("下一站")
    capture("result")
    press("稍后继续")
    check("继续故事")
    app.terminate()
    app.launch()
    check("继续故事")
    press("我的家园")
    check("我的起重机")
  }
}
extension IslandExperience {
  private func tripRoad(_ name: String) {
    capture(name + "Start")
    for n in [13, 14, 15, 16, 17, 18, 30, 31, 32, 33, 34, 35] { press("第\(n/12+1)行，第\(n%12+1)列") }
    press("发车")
    capture(name + "Ride")
    capture(name + "Load")
  }
  func test38Harvest() {
    press("故事")
    press("农场送餐")
    for n in [2, 4, 14, 8, 8, 8] { press("第\(n/6+1)行，第\(n%6+1)列") }
    check("下一站")
    press("下一站")
    capture("crates")
    for i in 1...3 { press("采摘第\(i)个") }
    press("右箱")
    for i in 4...6 { press("采摘第\(i)个") }
    check("下一站")
    press("下一站")
    press("海蓝")
    press("换前越野轮外侧")
    capture("van")
    press("出发")
    tripRoad("delivery")
    XCTAssertTrue(item("下一站").waitForExistence(timeout: 16))
    press("下一站")
    capture("pizza")
    for name in ["擀开面团", "拿胡萝卜", "洗胡萝卜", "切胡萝卜", "拿番茄", "切番茄", "转动烤箱旋钮", "转动烤箱旋钮", "上餐"] {
      press(name)
    }
    check("回小岛")
    press("回小岛")
    check("快捷入口")
  }
  func test39Ocean() {
    press("故事")
    press("深海救援")
    press("胡萝卜，重1")
    press("胡萝卜，重1")
    check("下一站")
    press("下一站")
    press("换快速桨")
    press("莓红")
    capture("subReady")
    press("出发")
    capture("subSea")
    for d in ["向下", "向右", "向右", "向右", "向右", "向上"] { press(d) }
    press("出发")
    check("下一站")
    press("下一站")
    capture("learn")
    press("小兔")
    press("小鱼")
    check("回小岛")
    press("回小岛")
    capture("rewards")
  }
  func test40Bridge() {
    press("故事")
    press("雨后修桥")
    for (k, names) in [["伸出大臂", "挖起沙土", "抬高转运", "倒入料箱"], ["停靠货场", "升起吊钩", "移动货物", "放上货台"]]
      .enumerated()
    {
      if k == 0 && item("我的起重机").exists { continue }
      press("借一台")
      press("出发")
      for step in names {
        let b = item(step)
        XCTAssertTrue(b.wait(for: \.isEnabled, toEqual: true, timeout: 6))
        b.tap()
      }
      check("下一站")
      capture("machine\(k)")
      press("下一站")
    }
    capture("lights")
    press("红灯")
    press("黄灯")
    check("下一站")
    press("下一站")
    tripRoad("school")
    XCTAssertTrue(item("回小岛").waitForExistence(timeout: 16))
    press("回小岛")
    capture("townSaved")
  }
}

extension IslandExperience {
  func test43PartAndReplay() {
    XCUIDevice.shared.orientation = .landscapeLeft
    press("快捷入口")
    press("我的家园")
    press("工程机械")
    press("起重机")
    press("恢复原样")
    press("已装模块")
    press("选中吊臂")
    press("拆下")
    press("自由搭")
    press("添加吊臂")
    capture("ghostBoom")
    let mark = app.descendants(matching: .any)["guideTarget"]
    XCTAssertTrue(mark.waitForExistence(timeout: 4))
    // Tap the middle of the highlighted boom, away from its pivot.
    let d = app.frame.height * 0.11
    let screen = app.frame
    app.coordinate(
      withNormalizedOffset: CGVector(
        dx: (mark.frame.midX - screen.minX + d * 0.8) / screen.width,
        dy: (mark.frame.midY - screen.minY - d) / screen.height)
    ).tap()
    capture("afterTap")
    press("已装模块")
    check("选中吊臂")
    press("返回零件库")
    press("原型试车")
    press("启动")
    press("吊起货物")
    check("放下货物")
    item("向右").press(forDuration: 1.6)
    press("放下货物")
    press("重新开始")
  }
  func test44StoryLever() {
    press("故事")
    press("雨后修桥")
    press("出发")
    let lever = app.sliders["操作杆"]
    XCTAssertTrue(lever.waitForExistence(timeout: 3))
    lever.adjust(toNormalizedSliderPosition: 0.52)
    capture("partial")
    press("伸出大臂")
    XCTAssertTrue(item("挖起沙土").wait(for: \.isEnabled, toEqual: true, timeout: 6))
    press("挖起沙土")
    press("暂停动作")
    capture("halted")
    press("挖起沙土")
    XCTAssertTrue(item("抬高转运").wait(for: \.isEnabled, toEqual: true, timeout: 6))
  }
}

extension IslandExperience {
  func test45IslandAndStreet() {
    check("交通小镇")
    let house = item("我的家园")
    let before = house.frame.midX
    let start = house.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
    start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 85, dy: 0)))
    XCTAssertFalse(item("返回小岛").exists)
    XCTAssertGreaterThan(house.frame.midX - before, 30)
    press("地图回正")
    XCTAssertEqual(house.frame.midX, before, accuracy: 2)
    press("交通小镇")
    press("全图")
    let a = item("第2行，第2列").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
    let b = item("第2行，第7列").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
    a.press(forDuration: 0.1, thenDragTo: b, withVelocity: .fast, thenHoldForDuration: 0.05)
    check("第2行，第7列，已有轨道")
    capture("streetSwipe")
    press("撤回一段轨道")
    check("第2行，第7列，可铺轨")
    press("放大地图")
    press("第2行，第7列")
    press("第3行，第7列")
    check("第3行，第7列，已有轨道")
  }
}

extension IslandExperience {
  func test46AtlasAnimals() {
    // Tap the models themselves, including the near lane below the ocean sign.
    for (title, fraction) in [
      ("数的分解", 0.39), ("找规律", 0.38), ("森林学校", 0.35), ("海底世界", 0.9),
    ] {
      check(title)
      item(title).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: fraction)).tap()
      check("返回小岛")
      press("返回小岛")
    }
    check("海底世界")
    let fish = item("海底世界")
    let before = fish.frame.midX
    let start = fish.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9))
    start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: -90, dy: 0)))
    XCTAssertFalse(item("返回小岛").exists)
    XCTAssertLessThan(fish.frame.midX, before - 30)
    press("地图回正")
    XCTAssertEqual(fish.frame.midX, before, accuracy: 2)
  }
}

extension IslandExperience {
  func test47AtlasLandmarks() {
    check("我的家园")
    let house = item("我的家园")
    let width = house.frame.width
    capture("landmarks")
    house.pinch(withScale: 2.1, velocity: 1.5)
    XCTAssertGreaterThan(house.frame.width, width * 1.25)
    capture("cottage")
    press("地图回正")
    XCTAssertEqual(house.frame.width, width, accuracy: 2)
    for title in ["交通小镇", "阳光农场", "我的家园", "美味厨房"] {
      check(title)
      item(title).coordinate(withNormalizedOffset: CGVector(dx: 0.44, dy: 0.41)).tap()
      check("返回小岛")
      press("返回小岛")
    }
    press("建造")
    press("第2块地")
    press("建造小屋")
    check("第2块地，小屋")
    capture("lot")
    press("撤销")
    press("完成")
    check("我的家园")
  }
}

extension IslandExperience {
  func test48WorkshopGallery() {
    press("我的家园")
    if item("作品库").exists { press("作品库") }
    let groups = [
      ("工程机械", ["挖掘机", "起重机", "自卸车", "推土机", "搅拌车"]),
      ("海空交通", ["螺旋桨飞机", "直升机", "火箭", "潜水艇", "明轮船"]),
      ("机械伙伴", ["机器人", "机械狗", "独角仙", "机械恐龙", "螃蟹"]),
      ("游乐设施", ["风车", "摩天轮", "旋转木马", "旋转茶杯", "灯塔"]),
    ]
    for (group, names) in groups {
      press(group)
      for name in names {
        press(name)
        check("原型试车")
        let photo = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        photo.name = "模型-" + name
        photo.lifetime = .keepAlways
        add(photo)
        press("原型试车")
        if item("装回零件").exists { press("装回零件") }
        if item("补齐零件").exists { press("补齐零件") }
        press("启动")
        check("停止")
        tryDrive(name)
        press("停止")
        press("作品库")
      }
    }
    press("经典小车")
    check("原型试车")
    capture("模型-经典小车")
    press("原型试车")
    for label in ["装上马达", "装上齿轮", "装上小轮", "装上大轮"] {
      if item(label).exists { press(label) }
    }
    press("启动")
    check("停车")
    press("加速")
    press("刹车")
    press("慢慢开")
    capture("运行-经典小车")
    press("停车")
  }

  func test49WorldGallery() {
    check("我的家园")
    capture("场景-小岛")
    for title in ["交通小镇", "阳光农场", "数的分解", "找规律", "森林学校", "美味厨房", "海底世界"] {
      press(title)
      check("返回小岛")
      capture("场景-" + title)
      press("返回小岛")
      check("我的家园")
    }
  }
}

extension IslandExperience {
  func test50CargoHarbor() {
    press("我的家园")
    press("港口起重机")
    press("码头选关")
    press("1–20")
    press("码头第1关")
    press("本关重来")
    capture("dockFirst")
    let buffer = app.buttons["dock-2"]
    let star = app.buttons["dock-1"]
    let heart = app.buttons["dock-0"]
    buffer.tap()
    heart.tap()
    check("这里满了")
    star.tap()
    check("下一关")
    capture("dockWin")
    press("本关重来")
    buffer.press(forDuration: 0.12, thenDragTo: star)
    check("下一关")
    press("下一关")
    press("本关重来")
    press("提示")
    capture("dockHint")
    press("码头选关")
    press("41–60")
    press("码头第41关")
    press("本关重来")
    check("菱形码头")
    capture("dockFour")
    let temp = app.buttons["dock-4"]
    let source = app.buttons["dock-1"]
    let previous = temp.label
    temp.tap()
    source.tap()
    check("撤销吊运")
    XCTAssertTrue(app.buttons["撤销吊运"].wait(for: \.isEnabled, toEqual: true, timeout: 5))
    XCTAssertNotEqual(temp.label, previous)
    let after = temp.label
    press("作品库")
    press("港口起重机")
    XCTAssertEqual(temp.label, after)
    press("撤销吊运")
    XCTAssertEqual(temp.label, previous)
    press("码头选关")
    press("81–100")
    press("码头第100关")
    capture("dockLast")
  }
}

extension IslandExperience {
  func test51SeaAir() {
    press("我的家园")
    if item("作品库").exists { press("作品库") }
    press("海空交通")
    capture("海空全览")
    for name in ["螺旋桨飞机", "直升机", "火箭", "潜水艇", "明轮船"] {
      press(name)
      check("原型试车")
      capture("模型-" + name)
      press("展示")
      capture("旋转-" + name)
      press("继续搭")
      press("原型试车")
      if item("装回零件").exists { press("装回零件") }
      if item("补齐零件").exists { press("补齐零件") }
      press("启动")
      check("停止")
      tryDrive(name)
      press("停止")
      press("作品库")
    }
  }
}

extension IslandExperience {
  func test52NewModels() {
    press("我的家园")
    if item("作品库").exists { press("作品库") }
    for (tab, names) in [
      ("工程机械", ["挖掘机", "起重机", "自卸车", "推土机", "搅拌车", "压路机", "叉车", "清扫车", "登高车", "隧道钻机"]),
      ("海空交通", ["螺旋桨飞机", "直升机", "火箭", "潜水艇", "明轮船", "热气球", "飞艇", "四旋翼无人机", "帆船", "气垫船"]),
    ] {
      press(tab)
      for name in names {
        check(name)
        XCTAssertTrue(item(name).isHittable, name)
      }
      capture("目录-" + tab)
      for name in names.suffix(5) {
        press(name)
        check("原型试车")
        XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 3))
        press("全部拆下")
        press("恢复原样")
        check(name + "搭好了")
        press("原型试车")
        if item("装回零件").exists { press("装回零件") }
        if item("补齐零件").exists { press("补齐零件") }
        press("清空零件，全部拆解")
        press("装回零件")
        press("启动")
        check("停止")
        tryDrive(name)
        press("停止")
        press("作品库")
      }
    }
  }
}

extension IslandExperience {
  private func waitForToolChange(_ button: XCUIElement, _ before: String) -> Bool {
    let different = NSPredicate(format: "label != %@", before)
    let signal = XCTNSPredicateExpectation(predicate: different, object: button)
    return XCTWaiter.wait(for: [signal], timeout: 3) == .completed
  }
  private func tryDrive(_ name: String) {
    let tool = app.buttons["workshop.tool"]
    XCTAssertTrue(tool.waitForExistence(timeout: 4), name)
    XCTAssertFalse(app.sliders["动作进度"].exists)
    let before = tool.label
    tool.tap()
    if name == "机械狗" {
      let landed = XCTNSPredicateExpectation(
        predicate: NSPredicate(format: "value == %@", "已跳1次"), object: tool)
      XCTAssertEqual(XCTWaiter.wait(for: [landed], timeout: 4), .completed)
      XCTAssertEqual(tool.label, before)
    } else {
      XCTAssertTrue(waitForToolChange(tool, before), name)
    }
    check("向右")
    item("向右").press(forDuration: 0.65)
    capture("操控-" + name)
    tool.tap()
    press("重新开始")
    check(before)
  }
}

extension IslandExperience {
  func test53HandsOn() {
    press("我的家园")
    if item("作品库").exists { press("作品库") }
    press("工程机械")
    press("叉车")
    press("原型试车")
    if item("装回零件").exists { press("装回零件") }
    if item("补齐零件").exists { press("补齐零件") }
    press("启动")
    check("举起货叉")
    let center = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
    let high = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.34))
    capture("操控台-起点")
    center.press(forDuration: 0.15, thenDragTo: high)
    capture("操控台-举起")
    check("放下货叉")
    center.press(
      forDuration: 0.12,
      thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.74, dy: 0.55)))
    check("放下货叉")
    capture("操控台-移动")
    press("放下货叉")
    check("举起货叉")
    press("切换视角")
    capture("操控台-转向")
    press("重新开始")
    check("举起货叉")
    press("停止")
    check("启动")
  }
}

extension IslandExperience {
  func test54TrainAndPlaymates() {
    let train = item("小火车")
    check("小火车")
    XCTAssertEqual(train.value as? String, "行驶中")
    // Wait for any car to pass a fixed spot on the lower straight.
    let target = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.648))
    let deadline = Date().addingTimeInterval(29)
    while (train.value as? String) != "已停车" && Date() < deadline {
      target.tap()
      RunLoop.current.run(until: Date().addingTimeInterval(0.18))
    }
    XCTAssertEqual(train.value as? String, "已停车")
    capture("火车停下")
    RunLoop.current.run(until: Date().addingTimeInterval(2.1))
    XCTAssertEqual(train.value as? String, "已停车")
    capture("动物继续")
    target.tap()
    let resumed = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "value == %@", "行驶中"), object: train)
    XCTAssertEqual(XCTWaiter.wait(for: [resumed], timeout: 3), .completed)
    capture("火车续行")
    let drag = app.coordinate(withNormalizedOffset: CGVector(dx: 0.52, dy: 0.55))
    drag.press(forDuration: 0.12, thenDragTo: drag.withOffset(CGVector(dx: -95, dy: 20)))
    XCTAssertEqual(train.value as? String, "行驶中")
    press("地图回正")
  }
}

extension IslandExperience {
  func test55AnimalLodge() {
    check("动物小屋")
    capture("草地上的动物小屋")
    press("动物小屋")
    check("回小岛")
    let names = ["小狐狸","小绵羊","梅花鹿","大熊猫","小猪","柯基","小恐龙","小飞龙","星火龙","月羽龙","蝴蝶"]
    capture("十一个房间")
    for name in names {
      press(name+"的房间")
      check("回小屋")
      let model = app.buttons["resident-model"]
      XCTAssertTrue(model.waitForExistence(timeout: 4))
      XCTAssertTrue(model.label.hasPrefix(name+"，"),"Expected \(name), got \(model.label)")
      XCTAssertTrue((model.value as? String)?.contains("大小100%") == true)
      capture(name+"居中")
      if name=="小恐龙" {
        app.buttons["pick-sprout"].tap()
        XCTAssertTrue(app.buttons["pick-sprout"].isSelected)
        capture("小三角龙")
        app.buttons["pick-sunny"].tap()
        XCTAssertTrue(app.buttons["pick-sunny"].isSelected)
        capture("小剑龙")
        app.buttons["pick-sprout"].tap()
      }
      if name=="小狐狸" {
        capture("狐狸原貌")
        let p=model.coordinate(withNormalizedOffset:CGVector(dx:0.5,dy:0.5))
        p.press(forDuration:0.08,thenDragTo:p.withOffset(CGVector(dx:206,dy:0)))
        XCTAssertFalse((model.value as? String)?.contains("转动0度") == true)
        press("放大模型")
        XCTAssertTrue((model.value as? String)?.contains("大小118%") == true)
        capture("旋转缩放")
        press("缩小模型")
        press("旋转模型")
        press("打开声音")
        check("关闭声音")
      }
      model.tap()
      XCTAssertTrue((model.value as? String)?.contains("互动1次") == true)
      if ["星火龙","小飞龙","小恐龙","月羽龙","蝴蝶"].contains(name) {capture(name+"互动")}
      press("回小屋")
    }
    press("星火龙的房间")
    for next in ["月羽龙","蝴蝶","小狐狸"] {
      app.buttons["lodge-next"].tap()
      check(next+"，")
    }
    app.buttons["lodge-previous"].tap()
    check("蝴蝶，")
    press("关闭声音")
    check("打开声音")
    press("回小屋")
    press("回小岛")
    check("动物小屋")
    check("建造")
    press("建造")
    press("第1块地")
    press("建造小屋")
    check("第1块地，小屋")
    capture("小屋和地块")
    press("撤销")
    press("完成")
    check("动物小屋")
  }
}
