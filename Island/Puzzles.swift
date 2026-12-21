import Foundation

enum Produce: Int, CaseIterable {
  case tomato, corn, broccoli, carrot, mushroom, cheese

  var name: String { ["番茄", "玉米", "西兰花", "胡萝卜", "蘑菇", "芝士"][rawValue] }
  var preparation: KitchenMove {
    switch self {
    case .tomato, .carrot, .mushroom: .slice
    case .broccoli: .separate
    case .corn: .peel
    case .cheese: .grate
    }
  }
}

enum KitchenMove: CaseIterable {
  case slice, separate, peel, grate, rinse
  case stir, bake, pour, toss, flip, shake, roll, serve

  var title: String {
    switch self {
    case .slice: "切"
    case .separate: "掰开"
    case .peel: "剥"
    case .grate: "擦"
    case .rinse: "洗"
    case .stir: "搅一搅"
    case .bake: "转动烤箱旋钮"
    case .pour: "淋上酱汁"
    case .toss: "颠一颠锅"
    case .flip: "翻个面"
    case .shake: "拌一拌"
    case .roll: "擀开面团"
    case .serve: "上餐"
    }
  }

  var symbol: String {
    switch self {
    case .slice, .peel: "arrow.down"
    case .separate, .grate, .rinse, .roll, .pour: "arrow.left.and.right"
    case .stir, .bake, .shake: "arrow.clockwise"
    case .flip, .toss: "arrow.up"
    case .serve: "arrow.left"
    }
  }

  // Taps always work. For drags accept a broad arc or a swipe along the shown axis.
  func accepts(dx: Double, dy: Double, travel: Double, minimum: Double) -> Bool {
    if travel < 10 { return true }
    switch self {
    case .slice, .peel: return dy > minimum
    case .separate, .grate, .rinse, .roll, .pour: return abs(dx) > minimum
    case .stir, .bake, .shake: return travel > minimum * 1.5
    case .flip, .toss: return dy < -minimum
    case .serve: return dx < -minimum
    }
  }
}

enum KitchenDish: Int, CaseIterable {
  case rice, pizza, salad, noodles, pancake
  var title: String { ["金黄炒饭", "彩虹披萨", "花园沙拉", "蝴蝶意面", "蔬菜煎饼"][rawValue] }

  var finish: [KitchenMove] {
    switch self {
    case .noodles: [.pour, .stir]
    case .pizza: [.bake, .bake]
    case .salad: [.pour, .shake]
    case .rice: [.stir, .toss]
    case .pancake: [.stir, .flip]
    }
  }
}

struct Lunch {
  struct Recipe: Hashable {
    let dish: KitchenDish
    let foods: [Produce]
    let ordered: Bool
    let rinse: Bool
    let garnish: Bool
    var mainCount: Int { foods.count - (garnish ? 1 : 0) }
  }
  enum Step: Equatable {
    case pick
    case prepare(Produce, KitchenMove)
    case cook(KitchenMove)
    case serve, done
    var move: KitchenMove? {
      switch self {
      case .prepare(_, let move), .cook(let move): move
      case .serve: .serve
      default: nil
      }
    }
  }

  // Each column describes one kitchen. Every five lessons revisit the dishes
  // with a different shopping list, never repeating even an unordered basket.
  // 0 tomato, 1 corn, 2 broccoli, 3 carrot, 4 mushroom, 5 cheese.
  private static let menus: [[String]] = [
    ["01", "05", "20", "13", "45"],
    ["23", "14", "31", "24", "01"],
    ["40", "23", "15", "04", "32"],
    ["12", "40", "42", "05", "14"],
    ["34", "25", "41", "30", "35"],
    ["102", "150", "031", "412", "203"],
    ["340", "243", "452", "305", "501"],
    ["124", "041", "120", "130", "342"],
    ["503", "251", "350", "251", "134"],
    ["301", "420", "312", "043", "250"],
    ["314", "345", "215", "023", "215"],
    ["230", "530", "421", "041", "103"],
    ["041", "312", "054", "235", "405"],
    ["213", "145", "410", "154", "412"],
    ["524", "341", "023", "210", "024"],
    ["3102", "1540", "2310", "3014", "0415"],
    ["4023", "2314", "4102", "2435", "2430"],
    ["2134", "0142", "1305", "0213", "1534"],
    ["0315", "1205", "3142", "4102", "0125"],
    ["1245", "2305", "4025", "3152", "2415"],
  ]
  static let recipes: [Recipe] = menus.enumerated().flatMap { row, menu in
    menu.enumerated().map { column, code in
      let foods = code.compactMap { $0.wholeNumberValue.flatMap(Produce.init(rawValue:)) }
      return Recipe(
        dish: KitchenDish.allCases[column], foods: foods, ordered: row >= 10,
        rinse: row >= 5, garnish: row >= 15)
    }
  }

  let recipe: Recipe
  private(set) var step: Step
  private(set) var prepared = [Produce]()
  private(set) var cooked = 0
  var won: Bool { step == .done }
  var remaining: [Produce] {
    recipe.foods.filter { !prepared.contains($0) }
  }
  var available: [Produce] {
    guard step == .pick else { return [] }
    return recipe.ordered ? Array(remaining.prefix(1)) : remaining
  }

  init?(dish: KitchenDish, ingredients: [Produce]) {
    guard ingredients.count == 2, ingredients.first != ingredients.last else { return nil }
    recipe = Recipe(dish: dish, foods: ingredients, ordered: false, rinse: true, garnish: false)
    step = dish == .pizza ? .cook(.roll) : .pick
  }

  init(number: Int) {
    recipe = Self.recipes[min(max(0, number), Self.recipes.count - 1)]
    step = recipe.dish == .pizza ? .cook(.roll) : .pick
  }

  @discardableResult mutating func choose(_ food: Produce) -> Bool {
    guard available.contains(food) else { return false }
    let rinse = recipe.rinse && prepared.isEmpty && food != .cheese
    step = .prepare(food, rinse ? .rinse : food.preparation)
    return true
  }

  @discardableResult mutating func perform(_ move: KitchenMove) -> Bool {
    guard move == step.move else { return false }
    switch step {
    case .prepare(let food, .rinse):
      step = .prepare(food, food.preparation)
    case .prepare(let food, _):
      prepared.append(food)
      if prepared.count == recipe.mainCount {
        step = .cook(recipe.dish.finish[0])
      } else {
        step = remaining.isEmpty ? .serve : .pick
      }
    case .cook(.roll): step = .pick
    case .cook:
      cooked += 1
      if cooked < recipe.dish.finish.count {
        step = .cook(recipe.dish.finish[cooked])
      } else {
        step = remaining.isEmpty ? .serve : .pick
      }
    case .serve: step = .done
    default: return false
    }
    return true
  }
}
