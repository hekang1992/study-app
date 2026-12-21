import Foundation

@main enum SceneChecks {
  static func main() {
    precondition(Lunch.recipes.count == 100 && Set(Lunch.recipes).count == 100)
    precondition(Lunch(number: -1).recipe == Lunch.recipes.first)
    precondition(Lunch(number: 100).recipe == Lunch.recipes.last)
    for dish in KitchenDish.allCases {
      for a in Produce.allCases {
        for b in Produce.allCases {
          let trial = Lunch(dish: dish, ingredients: [a,b])
          if a == b { precondition(trial == nil); continue }
          var meal = trial!
          for _ in 0..<13 where !meal.won {
            if let move = meal.step.move { precondition(meal.perform(move)) }
            else { precondition(meal.choose(meal.available.first!)) }
          }
          precondition(meal.won && meal.prepared == [a,b])
        }
      }
    }
    print("PASS 150 ordered ingredient selections and duplicate rejection")
    var baskets = Set<[Int]>()
    var moves = Set<KitchenMove>()
    var routes = 0
    for i in Lunch.recipes.indices {
      let initial = Lunch(number: i)
      let recipe = initial.recipe
      let unique = Set(recipe.foods)
      precondition(unique.count == recipe.foods.count && (2...4).contains(unique.count))
      let key = [recipe.dish.rawValue] + recipe.foods.map(\.rawValue).sorted()
      precondition(baskets.insert(key).inserted, "Repeated shopping list for one dish")
      precondition((i >= 50) == recipe.ordered && (i >= 75) == recipe.garnish)
      func explore(_ game: Lunch, _ steps: Int) {
        precondition(steps <= 16)
        let done = game.prepared
        precondition(Set(done).count == done.count && Set(done).isSubset(of: unique))
        if recipe.ordered { precondition(done == Array(recipe.foods.prefix(done.count))) }
        for food in Produce.allCases {
          let expected =
            game.step == .pick
            && (recipe.ordered
              ? recipe.foods[done.count] == food : unique.contains(food) && !done.contains(food))
          var next = game
          precondition(next.choose(food) == expected)
          if expected {
            precondition(next.prepared == done)
            precondition(
              next.step
                == .prepare(
                  food,
                  recipe.rinse && done.isEmpty && food != .cheese
                    ? .rinse : food.preparation))
            explore(next, steps + 1)
          } else {
            precondition(next.step == game.step && next.prepared == done)
          }
        }
        for move in KitchenMove.allCases {
          var next = game
          if move != game.step.move {
            precondition(!next.perform(move) && next.step == game.step && next.prepared == done)
          } else {
            moves.insert(move)
            precondition(next.perform(move))
            if case .cook = game.step, move != .roll {
              precondition(
                done.count == recipe.mainCount && recipe.dish.finish[game.cooked] == move)
            }
            if move == .serve {
              precondition(next.won && Set(done) == unique && next.cooked == 2)
            }
            explore(next, steps + 1)
          }
        }
        if game.won {
          routes += 1
        } else {
          precondition(game.step.move != nil || !game.available.isEmpty)
        }
      }
      let before = routes
      explore(initial, 0)
      precondition(routes - before == (recipe.ordered ? 1 : recipe.foods.count == 2 ? 2 : 6))
    }
    precondition(moves == Set(KitchenMove.allCases))
    for move in moves { precondition(move.accepts(dx: 0, dy: 0, travel: 0, minimum: 20)) }
    precondition(KitchenMove.stir.accepts(dx: 0, dy: 0, travel: 80, minimum: 20))
    precondition(!KitchenMove.slice.accepts(dx: 60, dy: 2, travel: 60, minimum: 20))
    precondition(KitchenMove.flip.accepts(dx: 10, dy: -40, travel: 50, minimum: 20))
    precondition(!KitchenMove.serve.accepts(dx: 40, dy: 0, travel: 40, minimum: 20))
    var first = Lunch(number: 0)
    precondition(first.choose(.tomato) && first.perform(.slice))
    precondition(first.choose(.corn) && first.perform(.peel))
    precondition(first.perform(.stir) && first.perform(.toss))
    precondition(first.perform(.serve) && !first.perform(.serve))
    print(
      "PASS kitchen: 100 distinct orders, \(routes) cooking paths, every invalid choice, serving, gestures"
    )
  }
}
