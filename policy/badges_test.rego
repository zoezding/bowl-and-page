package badges_test

import data.badges

# The cases live in testdata/trial.json, and the Swift tests read them too.
test_trial_cases[case.name] if {
	some case in data.testdata.trial_cases
	found := [answer | answer := badges.trial_badge with input as case.input]
	found == [answer | case.badge != null; answer := {"badge": case.badge, "food": case.food}]
}

test_every_badge_in_the_trial_is_covered if {
	{row.badge | some row in badges.trial} == {case.badge | some case in data.testdata.trial_cases; case.badge != null}
}
