import Foundation
import Testing

@testable import App
@testable import EntryReader

/// Which question comes with a badge, against the real `content/`.
@Suite
struct QuestionTests {
    private let picker: QuestionPicker

    init() throws {
        picker = try QuestionPicker(folder: contentFolder, book: Book(folder: contentFolder))
    }

    // MARK: About their own words

    @Test
    func ironInBeefNoodleSoup() throws {
        let soup = entry(
            "Beef noodle soup with an egg and bok choy", dish: "Beef noodle soup",
            ("Beef", "beef"), ("noodle", "noodles"), ("soup", "broth"), ("egg", "egg"), ("bok choy", "bok-choy")
        )
        let question = try #require(picker.first(for: "iron", broughtBy: "beef", in: soup))
        #expect(question.id == "iron-own")
        #expect(question.text == "In your beef noodle soup, most of the iron came from the ____.")
        // Noodles have a little, and the others are in the soup.
        #expect(question.choices.map(\.words) == ["Beef", "egg", "bok choy"])
        #expect(question.choices.map(\.startsAt) == [0, 25, 33])
        #expect(question.choices.map(\.isRight) == [true, false, false])
        #expect(question.choices[0].says == nil)
        #expect(question.choices[1].says == "Meat, beans and tofu bring a lot of iron. Look for one of those.")
    }

    @Test
    func waterInACucumberSalad() throws {
        let lunch = entry(
            "Cucumber with walnuts and olive oil",
            ("Cucumber", "cucumber"), ("walnuts", "nuts"), ("olive oil", "olive-oil")
        )
        let question = try #require(picker.first(for: "water", in: lunch))
        #expect(question.text == "In this meal, the food that brought the most water was the ____.")
        #expect(question.right == ["Cucumber"])
        #expect(
            question.wrong == [
                "walnuts": "Walnuts are mostly fat and hold very little water.",
                "olive oil": "Olive oil is mostly fat and holds very little water.",
            ])
    }

    @Test
    func fatsInAvocadoToast() throws {
        let toast = entry("Avocado toast", dish: "Avocado toast", ("Avocado", "avocado"), ("toast", "bread"))
        let question = try #require(picker.first(for: "fats", in: toast))
        #expect(question.text == "In your avocado toast, the food with fat tucked inside was the ____.")
        #expect(question.right == ["Avocado"])
        #expect(
            question.wrong["toast"]
                == "Toast has almost no fat. Think of nuts, seeds, eggs, cheese, oily fish or avocado."
        )
    }

    @Test
    func bonesInYogurt() throws {
        let breakfast = entry("Yogurt with blueberries", ("Yogurt", "yogurt"), ("blueberries", "blueberries"))
        let question = try #require(picker.first(for: "bones", in: breakfast))
        #expect(question.text == "In this meal, the food that brought the most calcium was the ____.")
        #expect(question.right == ["Yogurt"] && Array(question.wrong.keys) == ["blueberries"])
    }

    @Test
    func coloursInTheirDiary() throws {
        let dinner = entry(
            "Chicken, kale and carrots",
            ("Chicken", "chicken"), ("kale", "kale"), ("carrots", "carrots")
        )
        let question = try #require(picker.first(for: "colours", in: dinner))
        #expect(question.text == "One food in your diary that your body can get vitamin A from is ____.")
        // Carrots can be purple.
        #expect(question.right == ["kale"] && Array(question.wrong.keys) == ["Chicken"])
    }

    @Test
    func theRouteOfAnyMeal() throws {
        let dinner = entry("Chicken and eggs with rice", ("Chicken", "chicken"), ("eggs", "egg"), ("rice", "rice"))
        let question = try #require(picker.first(for: "the-route", in: dinner))
        #expect(
            question.text == "In this meal, one food with fibre that travels on to the large intestine was the ____."
        )
        #expect(question.right == ["rice"])
        #expect(
            question.wrong == [
                "Chicken": "Fibre comes from plants. Chicken doesn’t bring any.",
                "eggs": "Fibre comes from plants. Eggs don’t bring any.",
            ])
    }

    /// About the meal they were full after, and not another one in the same entry.
    @Test
    func whatKeptThemFull() throws {
        let words = "Eggs with pop, then walnuts with honey and black tea, still full"
        var day = entry(words, ("Eggs", "egg"), ("pop", "pop"))
        day.meals.append(meal(in: words, ("walnuts", "nuts"), ("honey", "honey"), ("black tea", "tea")))
        day.feelings = [.init(words: "still full", kind: .full, feltAt: .now, meal: .inThisEntry(1))]

        let question = try #require(picker.first(for: "what-keeps-you-full", in: day))
        #expect(question.text == "In this meal, one food that may have slowed your stomach down was the ____.")
        #expect(question.right == ["walnuts"])
        #expect(
            question.wrong == [
                "honey":
                    "Honey is mostly sugars and tends to leave the stomach sooner. Look for protein, fat or fibre.",
                "black tea":
                    "Black tea is mostly water and tends to leave the stomach sooner. Look for protein, fat or fibre.",
            ])

        // The feeling belongs to a meal from before, or to none.
        day.feelings[0].meal = nil
        #expect(picker.first(for: "what-keeps-you-full", in: day)?.id == "what-keeps-you-full-book")
    }

    /// Three buttons, and all of them are right.
    @Test(arguments: [
        ("Read that green tea helps you live longer", "tea", "green tea"),
        ("An apple a day keeps the doctor away", "apple", "apples"),
        ("Oats lower cholesterol", "oatmeal", "oats"),
    ])
    func linkOrCauseAsksAboutTheirClaim(_ words: String, _ food: String, _ called: String) throws {
        var claim = CheckedReading()
        claim.claims = [.init(words: words, food: food, saysAvoid: false, aboutDieting: false)]
        let question = try #require(picker.first(for: "link-or-cause", in: claim))
        #expect(question.id == "link-or-cause-own")
        #expect(question.text == "People who often have \(called) may also ____.")
        #expect(question.choices.map(\.words) == ["move more", "smoke less", "have more money"])
        #expect(question.choices.allSatisfy { $0.isRight && $0.startsAt == nil })
        #expect(question.choices[0].says?.contains("The \(called) could be the reason") == true)

        claim.claims[0].aboutDieting = true
        #expect(picker.first(for: "link-or-cause", in: claim)?.id == "link-or-cause-book")
    }

    /// The badge flew out of the beans, so its question is about them.
    @Test
    func theMealThatBroughtTheBadgeComesFirst() throws {
        let words = "Beef with broccoli, then beans with corn"
        var day = entry(words, ("Beef", "beef"), ("broccoli", "broccoli"))
        day.meals.append(meal(in: words, ("beans", "beans"), ("corn", "corn")))
        #expect(picker.first(for: "iron", broughtBy: "beans", in: day)?.right == ["beans"])
        #expect(picker.first(for: "iron", broughtBy: "beef", in: day)?.right == ["Beef"])
    }

    @Test(arguments: [
        ("Beef noodle soup", "your beef noodle soup"),
        ("Grilled cheese", "your grilled cheese"),
        ("Caesar salad", "your Caesar salad"),
        ("my mom's congee", "your mom's congee"),
        ("the leftovers", "your leftovers"),
        ("", "this meal"),
    ])
    func namesTheMealAsTheyDid(_ dish: String, _ expected: String) throws {
        let meal = entry("Chicken with rice", dish: dish, ("Chicken", "chicken"), ("rice", "rice"))
        let question = try #require(picker.first(for: "the-route", in: meal))
        #expect(question.text.hasPrefix("In \(expected), one food with fibre"))
    }

    // MARK: When only the question of the book will do

    @Test(arguments: [
        // Nothing to choose between.
        ("iron", "Beef", [("Beef", "beef")]),
        // Two foods with a lot, so nobody knows which brought the most.
        ("iron", "Beef with beans and corn", [("Beef", "beef"), ("beans", "beans"), ("corn", "corn")]),
        // Something we don't know, and something that could hold anything.
        ("iron", "Beef with corn and zebra", [("Beef", "beef"), ("corn", "corn"), ("zebra", "unknown")]),
        ("iron", "Beef with corn and dumplings", [("Beef", "beef"), ("corn", "corn"), ("dumplings", "dumplings")]),
        // Flour has iron added back.
        ("iron", "Beef with corn and cereal", [("Beef", "beef"), ("corn", "corn"), ("cereal", "cereal")]),
        // Words that aren't in the entry can't be tapped.
        ("iron", "Steak with corn", [("beef", "beef"), ("corn", "corn")]),
        // The beef is in the stew.
        ("iron", "Beef stew with corn", [("Beef stew", "beef"), ("corn", "corn")]),
        // Tea brings more water than any food.
        ("water", "Cucumber with walnuts and tea", [("Cucumber", "cucumber"), ("walnuts", "nuts"), ("tea", "tea")]),
        // Fries aren't without fat.
        ("fats", "Eggs with fries", [("Eggs", "egg"), ("fries", "potato")]),
        ("fats", "Eggs with walnuts and toast", [("Eggs", "egg"), ("walnuts", "nuts"), ("toast", "bread")]),
        ("bones", "Oat latte with toast", [("Oat latte", "latte"), ("toast", "bread")]),
        ("bones", "Cheese with spinach and toast", [("Cheese", "cheese"), ("spinach", "spinach"), ("toast", "bread")]),
        // The hint would point at the orange.
        ("colours", "Kale with orange", [("Kale", "kale"), ("orange", "orange")]),
        // A smoothie can have fibre.
        ("the-route", "Rice and a smoothie", [("Rice", "rice"), ("smoothie", "smoothie")]),
        ("hunger-has-many-causes", "Chicken with rice", [("Chicken", "chicken"), ("rice", "rice")]),
        // One of the 38 that come in step 2.
        ("fibre", "Chicken with rice", [("Chicken", "chicken"), ("rice", "rice")]),
    ] as [(String, String, [(String, String)])])
    func theBookAsksInstead(_ badge: String, _ words: String, _ foods: [(String, String)]) throws {
        var entry = CheckedReading()
        entry.meals = [meal(in: words, foods)]
        entry.feelings = [.init(words: "", kind: .hungry, feltAt: .now, meal: .inThisEntry(0))]
        let question = try #require(picker.first(for: badge, in: entry))
        #expect(question.id == "\(badge)-book")
        #expect(question.choices.allSatisfy { $0.startsAt == nil })
        #expect(question.choices.count { $0.isRight } == 1)
    }

    // MARK: What they copied from a package

    /// The first one weighs the most.
    @Test(arguments: [
        (
            "Granola bar. Ingredients: Oats, sugars (honey, cane sugar), almonds, salt. Contains almonds.",
            "Oats, sugars (honey, cane sugar), almonds…", "oats", ["sugars", "almonds"]
        ),
        ("Granola bar: oats, sugars (honey), and salt", "Oats, sugars (honey), salt.", "oats", ["sugars", "salt"]),
        (
            "INGREDIENTS: WHEAT FLOUR, PALM OIL, SALT", "WHEAT FLOUR, PALM OIL, SALT.", "wheat flour",
            ["palm oil", "salt"]
        ),
    ])
    func whatComesFirstInTheirList(_ words: String, _ list: String, _ first: String, _ others: [String]) throws {
        let question = try #require(picker.first(for: "ingredient-order", in: CheckedReading(), words))
        #expect(question.id == "ingredient-order-own")
        #expect(question.text == "“\(list)” There’s more ____ than anything else.")
        #expect(question.right == [first])
        #expect(question.wrong.keys.sorted() == others.sorted())
        // They are buttons, so none has a place in the entry.
        #expect(question.choices.allSatisfy { $0.startsAt == nil })
    }

    @Test(arguments: [
        ("Oat bar: oats, sugars (honey, cane sugar), salt", "Sugars (honey, cane sugar)", "two kinds of"),
        ("Ingredients: milk, Sugar (cane sugar)", "Sugar (cane sugar)", "one kind of"),
        ("Ingredients: flour, sugars (molasses, sugar and honey)", "Sugars (molasses, sugar and honey)", "three kinds of"),
    ])
    func howManySugarsAreInTheBrackets(_ words: String, _ list: String, _ answer: String) throws {
        let question = try #require(picker.first(for: "sugars-other-names", in: CheckedReading(), words))
        #expect(question.text == "“\(list).” This food has ____ added sugars.")
        #expect(question.right == [answer] && question.choices.count == 3)
    }

    @Test(arguments: [
        ("Instant noodles, sodium 52%", "Sodium 52%", "a lot"), ("Soup with Sodium 660 mg 28 %", "Sodium 28%", "a lot"),
        ("Cereal, fibre: 4%", "Fibre 4%", "a little"), ("Crackers, iron 15%", "Iron 15%", "a lot"),
    ])
    func whetherTheirPercentageIsALot(_ words: String, _ label: String, _ answer: String) throws {
        let question = try #require(picker.first(for: "daily-value", in: CheckedReading(), words))
        #expect(question.text == "\(label). In one serving, that’s ____.")
        #expect(question.right == [answer] && question.choices.count == 3)
    }

    /// Then the question of the book comes.
    @Test(arguments: [
        ("ingredient-order", "Bought the ingredients, then cooked"), ("ingredient-order", "Ingredients: oats, honey"),
        ("ingredient-order", "Lunch: rice, eggs, spinach"), ("ingredient-order", "Ingredients: 2% milk*, oats, salt"),
        ("ingredient-order", "Ingredients: oats, oats, salt"),
        // Only one added sugar needs no brackets, so nobody knows how many there are.
        ("sugars-other-names", "Ingredients: oats, sugar, salt"),
        ("sugars-other-names", "Ingredients: oats, sugars (), salt"),
        // Between a little and a lot.
        ("daily-value", "Soup, sodium 10%"),
        ("daily-value", "Chips with sodium 28% less"), ("daily-value", "A glass of 2% milk"),
        ("daily-value", "Milk, fat 2%"), ("daily-value", "Instant noodles"),
    ])
    func whatIsNotClearIsNotAsked(_ badge: String, _ words: String) {
        #expect(picker.first(for: badge, in: CheckedReading(), words)?.id == "\(badge)-book")
    }

    /// Eight of the nine have a question of their own for this entry. An entry that isn't in English gets
    /// the one of the book, see `BadgesTests`.
    @Test(arguments: [
        "hunger-has-many-causes", "what-keeps-you-full", "link-or-cause", "iron", "water", "fats", "bones", "colours",
        "the-route",
    ])
    func allButOneOfTheNineCanAskAboutTheirWords(_ badge: String) throws {
        let canAskItsOwn = badge != "hunger-has-many-causes"
        #expect((picker.own(for: badge, broughtBy: nil, in: everything(), "") != nil) == canAskItsOwn)
        #expect(picker.fromBook(for: badge)?.id == "\(badge)-book")
    }

    /// Someone who takes a blood thinner has to watch their vitamin K, so we don't ask about their greens.
    @Test
    func aHealthNoteKeepsTheQuestionOnTheExample() {
        let entry = everything()
        #expect(picker.first(for: "colours", in: entry, healthNotes: [.bloodThinner])?.id == "colours-book")
        #expect(picker.first(for: "the-route", in: entry, healthNotes: [.bloodThinner])?.id == "the-route-own")
        #expect(picker.first(for: "iron", in: entry, healthNotes: [.pregnancy, .allergy])?.id == "iron-book")
    }

    // MARK: Coming back

    @Test
    func whoeverLeftAQuestionGetsAnotherOne() {
        func next(_ left: String...) -> String? { picker.next(for: "iron", after: left)?.id }
        #expect(next("iron-own") == "iron-1")
        #expect(next("iron-book") == "iron-1")
        #expect(next("iron-own", "iron-1") == "iron-2")
        #expect(next("iron-own", "iron-1", "iron-2") == "iron-book")
        // They have seen all of them, so the one from longest ago.
        #expect(next("iron-book", "iron-1", "iron-2") == "iron-book")
        #expect(next("iron-own", "iron-1", "iron-2", "iron-book") == "iron-1")
    }

    /// The server gets the id back with the answer.
    @Test
    func findsEachQuestionByItsID() {
        let own = Question(id: "iron-own", text: "", choices: [])
        for id in ["iron-own", "iron-book", "iron-1", "iron-2"] {
            #expect(picker.question(id, for: "iron", own: own)?.id == id)
        }
        #expect(picker.question("iron-own", for: "iron") == nil)
        #expect(picker.question("water-1", for: "iron", own: own) == nil)
    }

    @Test
    func aBadgeThatIsNotThereHasNoQuestion() {
        #expect(picker.first(for: "zebra", in: everything()) == nil)
        #expect(picker.next(for: "zebra", after: []) == nil)
    }

    // MARK: All foods

    /// Every food next to a few others. Whatever comes out has to be a whole question.
    @Test
    func noQuestionIsHalfFinished() throws {
        let foods = try readContent("foods.json", in: contentFolder, as: [FoodFacts].self)
        let others = ["Beef", "Rice", "Kale", "Cheese", "Olive oil", "Honey", "Nuts", "Tea"].compactMap { name in
            foods.first { $0.name == name }
        }
        #expect(others.count == 8)
        var asked = 0
        for food in foods {
            for other in others where other.id != food.id {
                let words = "\(food.name) with \(other.name)"
                var entry = CheckedReading()
                entry.meals = [meal(in: words, [(food.name, food.id), (other.name, other.id)])]
                entry.feelings = [.init(words: "", kind: .full, feltAt: .now, meal: .inThisEntry(0))]
                for badge in ["iron", "water", "fats", "bones", "colours", "the-route", "what-keeps-you-full"] {
                    let question = try #require(picker.first(for: badge, in: entry))
                    guard question.id == "\(badge)-own" else { continue }
                    asked += 1
                    let texts = [question.text] + question.choices.compactMap(\.says)
                    #expect(texts.allSatisfy { !$0.contains("{") && !$0.contains("  ") }, "\(badge): \(words)")
                    #expect(question.choices.count { $0.isRight } == 1, "\(badge): \(words)")
                    #expect(question.choices.count == 2, "\(badge): \(words)")
                }
            }
        }
        #expect(asked > 1000)
    }

    // MARK: Helpers

    /// An entry where eight of the nine can ask about their own words.
    private func everything() -> CheckedReading {
        let words = "Beef and corn, cucumber and walnuts, yogurt, berries and jam, kale and chicken, so full"
        var entry = CheckedReading()
        entry.meals = [
            meal(in: words, ("Beef", "beef"), ("corn", "corn")),
            meal(in: words, ("cucumber", "cucumber"), ("walnuts", "nuts")),
            meal(in: words, ("yogurt", "yogurt"), ("berries", "blueberries"), ("jam", "jam")),
            meal(in: words, ("kale", "kale"), ("chicken", "chicken")),
        ]
        entry.feelings = [.init(words: "so full", kind: .full, feltAt: .now, meal: .inThisEntry(2))]
        entry.claims = [.init(words: "Green tea helps", food: "tea", saysAvoid: false, aboutDieting: false)]
        return entry
    }

    private func entry(_ words: String, dish: String = "", _ foods: (String, String)...) -> CheckedReading {
        var entry = CheckedReading()
        entry.meals = [meal(in: words, dish: dish, foods)]
        return entry
    }

    private func meal(in words: String, _ foods: (String, String)...) -> CheckedReading.Meal {
        meal(in: words, foods)
    }

    private func meal(in words: String, dish: String = "", _ foods: [(String, String)]) -> CheckedReading.Meal {
        CheckedReading.Meal(
            dish: dish,
            dishIsPlural: false,
            eatenAt: .now,
            foods: foods.map { called, food in
                let place = words.range(of: called)
                return CheckedReading.Food(
                    food: food == "unknown" ? nil : food,
                    words: called,
                    startsAt: place.map { words.utf16.distance(from: words.startIndex, to: $0.lowerBound) }
                )
            }
        )
    }
}

extension QuestionPicker {
    /// What an entry that just brought this badge asks.
    fileprivate func first(
        for badge: String, broughtBy food: String? = nil, in entry: CheckedReading,
        _ words: String = "", healthNotes: Set<EntryReading.HealthNote> = []
    ) -> Question? {
        if !staysOnExample(badge, with: healthNotes),
            let question = own(for: badge, broughtBy: food, in: entry, words)
        {
            return question
        }
        return fromBook(for: badge)
    }
}

extension Question {
    fileprivate var right: [String] {
        choices.filter(\.isRight).map(\.words)
    }

    /// Each wrong choice, with what it says.
    fileprivate var wrong: [String: String] {
        Dictionary(uniqueKeysWithValues: choices.filter { !$0.isRight }.map { ($0.words, $0.says ?? "") })
    }
}
