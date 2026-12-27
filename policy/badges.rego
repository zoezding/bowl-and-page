# Which knowledge badge does an entry bring?
#
# The list is in product/badge-rules.md, and the numbers here are its numbers. What each section needs
# from a meal is in content/food-almanac/foods.md.
package badges

# The badge, and the food that brought it. Undefined when everything that fits is coloured in.
#
# The input:
#   meals      for each meal in the entry, the ids of its foods. A food we don't recognise is null
#   kept       for the foods they wrote with one of these words: frozen, canned or dried
#   same_day   ids of the foods in other entries about the same day
#   feelings   for each one its kind, whether it was light like a walk, and the minutes since a meal
#   claims     for each thing they heard about food, whether it has a percentage in it
#   wrote      which of these words are in it: ingredients, leftovers, multigrain, no added sugar,
#              superfood, whole wheat
#   came_up    badges they have, or that an entry of theirs already brought
#   coloured   badges they have
#
# METADATA
# entrypoint: true
badge := new[0]

# When everything that fits has come up, the first one that is still in pencil comes back.
badge := in_pencil[0] if count(new) == 0

new := [one | some one in fitting; not one.badge in input.came_up]

in_pencil := [one | some one in fitting; not one.badge in input.coloured]

# Everything that fits, from top to bottom, coloured in or not. Two rows can bring the same badge.
#
# METADATA
# entrypoint: true
fitting := [row[number] | some number in numbers.range(1, 51)]

# First, nine that surprise. Every one of them can be learned without knowing another one.

row[1] := without_food("hunger-has-many-causes") if felt({"hungry", "slept_badly", "stressed"})

row[2] := without_food("what-keeps-you-full") if felt({"full"})

row[3] := without_food("link-or-cause") if count(input.claims) > 0

row[4] := with_food("iron", named(iron_first))

row[5] := with_food("water", named(drinks | water_first))

row[6] := with_food("fats", named(fats_first))

row[7] := with_food("bones", named(bones_first))

row[8] := with_food("colours", named(colours_first))

# A food we don't recognise counts too. But "lunch" doesn't say yet what it was.
row[9] := without_food("the-route") if {
	some meal in input.meals
	some food in meal
	food != "beer-or-wine"
}

# Then what people rarely write.

row[10] := without_food("moving-after-a-meal") if {
	some feeling in input.feelings
	feeling.kind == "moved"
	feeling.minutes_after_a_meal >= 0
	feeling.minutes_after_a_meal <= 120
}

row[11] := without_food("food-safety") if "leftovers" in input.wrote

row[12] := with_food("supplements", named({"supplement"}))

row[13] := with_food_or_word(
	"patterns-over-superfoods",
	[food | some food in eaten; food.superfood],
	{"superfood"},
)

row[14] := with_food_or_word(
	"front-of-package-claims",
	named({"multigrain-bread", "whole-wheat-bread"}),
	{"multigrain", "no added sugar", "whole wheat"},
)

row[15] := without_food("ingredient-order") if "ingredients" in input.wrote

row[16] := with_food("processing", [food | some food in eaten; input.kept[food.id]; keeps_well(food)])

row[17] := without_food("big-or-small-risk") if {
	some claim in input.claims
	claim.has_percentage
}

# A second claim, because the first one brings Link or cause. And then a third.
row[18] := without_food("kinds-of-studies") if count(input.claims) > 0

row[19] := without_food("who-was-studied") if count(input.claims) > 0

row[20] := without_food("needs-change") if {
	some feeling in input.feelings
	feeling.kind == "moved"
	not feeling.is_light
}

# Then the everyday ones.

row[21] := with_food("grain-foods", grouped("grains"))

row[22] := with_food("protein-foods", grouped("protein foods"))

row[23] := without_food("taking-a-dish-apart") if {
	some dish in dishes
	count({group_of(food) | some food in dish}) > 1
}

row[24] := with_food("vegetables-and-fruits", grouped("vegetables and fruits"))

row[25] := without_food("the-plate-picture") if {
	some dish in dishes
	every group in {"grains", "protein foods", "vegetables and fruits"} {
		some food in dish
		is_in(food, group)
	}
}

# Not one that hides something. A coffee can have milk in it, and a smoothie anything.
row[26] := with_food("drinks-count", [food | some food in grouped("drinks"); not hides_something(food)])

row[27] := with_food("oils-sauces-and-spreads", grouped("oils, sauces and spreads"))

row[28] := with_food("fats", [food | some food in eaten; food.fat])

row[29] := with_food("kinds-of-fat", [food | some food in eaten; food.mostly])

row[30] := with_food("carbohydrates", a_lot_of({"starch"}, eaten))

row[31] := with_food("whole-and-refined-grains", [food | some food in eaten; food.grain])

row[32] := with_food("bones", a_lot_of({"calcium"}, eaten))

row[33] := with_food("protein", a_lot_of({"protein"}, eaten))

row[34] := with_food("plant-proteins", [food | some food in eaten; food.countsAs == "bean"]) if ate_a_grain

row[35] := with_food("colours", [food | some food in eaten; food.colour])

# Here a little counts too. Then vegetables and fruits come before noodles or bread.
row[36] := with_food(
	"fibre",
	array.flatten([
		a_lot_of({"fibre"}, eaten),
		a_little_of("fibre", grouped("vegetables and fruits")),
		a_little_of("fibre", eaten),
	]),
)

row[37] := with_food("carbs-become-glucose", a_lot_of({"starch"}, eaten))

row[38] := with_food("vitamin-c-helps-iron", [pair.one |
	some pair in pairs
	"vitamin C" in pair.one.aLot
	has(pair.other, "nonheme iron")
])

row[39] := with_food("insulin", a_lot_of({"starch"}, eaten))

row[40] := with_food("small-but-needed", a_lot_of({"iodine", "zinc"}, eaten))

row[41] := with_food("glycemic-index", [food |
	some dish in dishes
	count(dish) > 2
	some food in a_lot_of({"starch"}, dish)
])

# Beans have a lot of starch and are a protein food too, but they only count once.
row[42] := without_food("eating-foods-together") if {
	some dish in dishes
	some staple in a_lot_of({"starch"}, dish)
	some protein in dish
	is_in(protein, "protein foods")
	protein.id != staple.id
	some vegetable in dish
	vegetable.group == "vegetables"
	vegetable.id != staple.id
}

row[43] := with_food("energy-helpers", a_lot_of({"B vitamins", "B12", "folate"}, eaten))

row[44] := with_food("sodium-and-potassium", a_lot_of({"sodium"}, eaten))

row[45] := with_food("two-kinds-of-vitamins", [pair.one |
	some pair in pairs
	pair.one.group == "vegetables"
	count(a_lot_of({"vitamin A", "vitamin E", "vitamin K"}, [pair.one])) > 0
	"fat" in pair.other.aLot
])

row[46] := with_food("iron", a_lot_of({"heme iron", "nonheme iron"}, eaten))

row[47] := with_food("water", array.concat(named(drinks | soups), a_lot_of({"water"}, eaten)))

# The last four need a packaged food.

row[48] := with_food("serving-size", packaged)

row[49] := with_food("daily-value", packaged)

# Milk, yogurt and cheese usually don't have to show it, and canned beans and frozen peas neither.
row[50] := with_food("the-high-in-symbol", [food |
	some food in packaged
	count({"calcium", "how many ingredients"} & food.lines) == 0
])

row[51] := with_food("sugars-other-names", [food | some food in packaged; "sugars" in food.lines])

iron_first := {"beef", "beans", "chickpeas", "edamame", "hummus", "lentils", "tempeh", "tofu"}

water_first := soups | {"cucumber", "orange"}

fats_first := {
	"avocado", "butter", "coconut-oil", "margarine", "nuts", "olive-oil",
	"peanut-butter", "salmon", "sesame-oil", "vegetable-oil",
}

bones_first := {"cheese", "cottage-cheese", "flavoured-yogurt", "milk", "yogurt"}

colours_first := {"carrots", "kale", "spinach", "squash", "sweet-potato"}

soups := {"broth", "canned-soup"}

# Alcohol is written down like anything else, but it never brings a badge.
drinks := {food.id | some food in data.foods; food.group == "drinks"} - {"beer-or-wine"}

# A feeling, a claim or the whole meal brought it.
without_food(name) := {"badge": name, "food": null}

# The first of these foods brought it. Undefined when there are none.
with_food(name, foods) := {"badge": name, "food": foods[0].id}

# Without such a food, one of the words is enough.
with_food_or_word(name, foods, _) := with_food(name, foods)

with_food_or_word(name, foods, words) := without_food(name) if {
	count(foods) == 0
	some word in words
	word in input.wrote
}

table := {food.id: food | some food in data.foods}

# Every meal of the entry, with the foods we know.
dishes := [[table[id] | some id in meal] | some meal in input.meals]

eaten := [food | some dish in dishes; some food in dish]

# Any two foods of the same meal.
pairs := [{"one": one, "other": other} |
	some dish in dishes
	some one in dish
	some other in dish
	one.id != other.id
]

# With the lines of the label that are worth a look.
packaged := [{"id": food.id, "lines": {line | some line in label_of(food)}} |
	some food in eaten
	label_of(food)
]

label_of(food) := food.label

label_of(food) := food.labelWhen[input.kept[food.id]]

# Vegetables, fruit, beans and fish.
keeps_well(food) if group_of(food) == "vegetables and fruits"

keeps_well(food) if food.countsAs == "bean"

keeps_well(food) if food.badge == "fish"

named(ids) := [food | some food in eaten; food.id in ids]

grouped(group) := [food | some food in eaten; is_in(food, group)]

# A lot of at least one of these nutrients.
a_lot_of(nutrients, foods) := [food | some food in foods; count({n | some n in food.aLot} & nutrients) > 0]

a_little_of(nutrient, foods) := [food | some food in foods; nutrient in food["some"]]

hides_something(food) if "nutrients" in food.unsure

# A lot of it or a little.
has(food, nutrient) if nutrient in food.aLot

has(food, nutrient) if nutrient in food["some"]

felt(kinds) if {
	some feeling in input.feelings
	feeling.kind in kinds
}

ate_a_grain if count(grouped("grains")) > 0

ate_a_grain if {
	some id in input.same_day
	table[id].group == "grains"
}

is_in(food, group) if group_of(food) == group

is_in(food, "protein foods") if food.countsAs == "protein food"

# Vegetables and fruits are one group. Broth, garlic and sweets have none.
group_of(food) := "vegetables and fruits" if food.group in {"fruits", "vegetables"}

group_of(food) := food.group if food.group in {"drinks", "grains", "oils, sauces and spreads", "protein foods"}
