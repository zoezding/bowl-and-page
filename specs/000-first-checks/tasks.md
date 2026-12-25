# 000 First checks: tasks

Plan: [plan.md](plan.md)

0.1 and 0.2 can be done in either order. The numbers go on in `001-foundation`, which starts at 0.4.

- [ ] **0.1 Can Claude read an entry?** (R1 to R5)
  - Write 50 made-up entries with the right answer for each.
  - Write `EntryReader` and the `reading-test` command.
  - Run it, and commit the report.
  - Done when: the report says how many entries were right, how many foods were unknown, how long an answer took, and which model we start with.

- [x] **0.2 Can Swift run a badge rule?** (R6 to R8, R10)
  - Write the rule for the three trial entries in Rego, with its test cases in one file.
  - Write `BadgeRules`, which loads the compiled rule and asks it for a badge.
  - Run both in CI.
  - Done when: three bowls of beef noodle soup bring Iron, Water and The route in `opa test` and in `swift test`.

- [ ] **0.3 Run the server on your own computer** (R9)
  - Build every planned library together, on Linux and on a Mac.
  - Commit `server/Package.resolved`, so everyone builds the same versions.
  - Follow the README on the owner's Mac.
  - Done when: a fresh clone runs there by following the README, and `/health` answers `200`.
