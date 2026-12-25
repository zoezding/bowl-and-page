package badges_test

import data.badges

# The cases live in testdata/trial.json, and the Swift tests read them too.
test_trial_cases[case.name] if {
	some case in data.testdata.trial_cases
	found := [badge | badge := badges.trial_badge with input as case.input]
	found == [badge | badge := case.badge; badge != null]
}

test_every_badge_in_the_trial_is_covered if {
	{row.badge | some row in badges.trial} == {case.badge | some case in data.testdata.trial_cases; case.badge != null}
}
