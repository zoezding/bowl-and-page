package badges_test

import data.badges
import data.testdata

# The cases live in testdata/list.json, and the Swift tests read them too. What an entry doesn't mention
# there is empty.
empty_entry := {
	"meals": [], "kept": {}, "same_day": [], "feelings": [], "claims": [], "wrote": [],
	"came_up": [], "coloured": [],
}

test_cases[case.name] if {
	some case in testdata.cases
	entry := object.union(empty_entry, case.entry)
	found := [one | one := badges.badge with input as entry]
	found == [one | case.badge != null; one := {"badge": case.badge, "food": case.food}]
}

# Each line is about a single row, whatever else fits.
test_rows[name] if {
	some line in testdata.rows
	name := sprintf("row %d: %v", [line.row, line.entry])
	place := line.row - 1
	entry := object.union(empty_entry, line.entry)
	found := [one | one := badges.row[line.row] with input as entry]
	found == [one | some food in line.brings; one := {"badge": testdata.list[place], "food": food}]
}

# One that fits, and one that only looks like it.
test_every_row_has_two_lines if {
	all_rows := {row | some row in numbers.range(1, 51)}
	{line.row | some line in testdata.rows; count(line.brings) > 0} == all_rows
	{line.row | some line in testdata.rows; count(line.brings) == 0} == all_rows
}

test_bowls_of_beef_noodle_soup[name] if {
	some place, expected in testdata.bowls.bring
	name := sprintf("bowl %d", [place + 1])
	before := [one.badge | some earlier, one in testdata.bowls.bring; earlier < place]
	entry := object.union(empty_entry, {"meals": [testdata.bowls.meal], "came_up": before})
	found := badges.badge with input as entry
	found == expected
}

# The same number as on the page: "20 more to learn from this bowl".
test_the_bowl_fits_21_badges if {
	entry := object.union(empty_entry, {"meals": [testdata.bowls.meal]})
	found := {one.badge | some one in badges.fitting} with input as entry
	count(found) == 21
}
