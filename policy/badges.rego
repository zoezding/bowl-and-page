# Which knowledge badge does an entry bring?
#
# For now this only knows the trial: someone without an account writes three
# entries, and each one should bring a badge that surprises them.
package badges

# First match wins, so the order matters. Every badge here can be learned
# without knowing another one first.
trial := [
	{
		"badge": "hunger-has-many-causes",
		"feelings": {"hungry", "slept_badly", "stressed"},
	},
	{
		"badge": "what-keeps-you-full",
		"feelings": {"full"},
	},
	{
		"badge": "link-or-cause",
		"any_claim": true,
	},
	{
		"badge": "iron",
		"foods": {"beef", "beans", "chickpeas", "edamame", "hummus", "lentils", "tempeh", "tofu"},
	},
	{
		"badge": "water",
		"foods": (drinks | {"broth", "canned-soup", "cucumber", "orange"}),
	},
	{
		"badge": "fats",
		"foods": {
			"avocado", "butter", "coconut-oil", "margarine", "nuts", "olive-oil",
			"peanut-butter", "salmon", "sesame-oil", "vegetable-oil",
		},
	},
	{
		"badge": "bones",
		"foods": {"cheese", "cottage-cheese", "flavoured-yogurt", "milk", "yogurt"},
	},
	{
		"badge": "colours",
		"foods": {"carrots", "kale", "spinach", "squash", "sweet-potato"},
	},
	{
		"badge": "the-route",
		"any_meal": true,
	},
]

# Alcohol is written down like anything else, but it never brings a badge.
drinks := {
	"almond-milk", "black-coffee", "bubble-tea", "chocolate-milk", "coffee", "juice", "latte",
	"matcha", "milk", "oat-milk", "pop", "smoothie", "soy-milk", "sports-drink", "tea", "water",
}

# The badge for a trial entry, and the food that brought it. Undefined when nothing new fits.
#
# The input:
#   foods      ids from content/foods.json. A food we don't recognise is null
#   feelings   the kinds of feeling in the entry
#   has_claim  whether they wrote something they heard about food
#   found      badges an entry of theirs already brought
#
# METADATA
# entrypoint: true
trial_badge := {"badge": row.badge, "food": food_for(row)} if {
	row := new_rows[0]
}

new_rows := [row |
	some row in trial
	fits(row)
	not row.badge in input.found
]

# The first food they wrote that fits the row. Null when a feeling, a claim or the whole meal did.
default food_for(_) := null

food_for(row) := [food | some food in input.foods; food in row.foods][0]

fits(row) if {
	some feeling in input.feelings
	feeling in row.feelings
}

fits(row) if {
	some food in input.foods
	food in row.foods
}

fits(row) if {
	row.any_claim
	input.has_claim
}

# Anything eaten counts as a meal, even a food we don't recognise.
fits(row) if {
	row.any_meal
	some food in input.foods
	food != "beer-or-wine"
}
