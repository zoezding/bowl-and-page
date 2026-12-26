# 000 Live site

Status: ready for review

## Why

bowlandpage.com is bought, and shows nothing. We put the real server online now, with the one page that is ready for strangers. From then on every merge into `main` is live, so each feature reaches the site the day it is finished.

## What people can do

1. **Open the site.** At bowlandpage.com they look down on a table of food around an empty plate. After two seconds they sit down: the table lies flat and the foods stand up.
2. **Pick a food.** They tap one, or drag it onto the plate. The plate tells one small fact about it. Tapping it again puts it back.
3. **Peek.** When the plate is empty and they lift a food, a small card where it stood asks a question. The fact is the answer.

They can't write anything, and nothing about them is kept.

## How it looks

| State | Picture |
| --- | --- |
| Nothing picked | [web](../../design/screens/home/no-invite-web.webp), [phone](../../design/screens/home/no-invite-phone.webp) |
| A food picked | [web](../../design/screens/home/no-invite-food-web.webp), [phone](../../design/screens/home/no-invite-food-phone.webp) |

The links in those pictures are left out until their pages exist: Almanac, Week, Sign in, Privacy policy, Your health data and Read an example page. The two web pictures were taken halfway through sitting down, so their foods stand a little further out.

## Rules

- **R1.** It is the home page of someone without an invite, as in the pictures. There is no box to write in.
- **R2.** A fact is only used once someone has opened its source and compared them. The list is in [facts.md](facts.md).
- **R3.** The light follows the visitor's own clock. After dark there is a lamp, and on a computer it follows the pointer.
- **R4.** With reduced motion turned on, the page opens already seated, and every movement goes straight to its end.
- **R5.** Every food can be picked from the keyboard.
- **R6.** Everything the page loads comes from our own address. There are no cookies and no trackers.
- **R7.** Merging into `main` changes the live site without anyone doing anything else.

## When things go wrong

| What happens | What they see |
| --- | --- |
| The browser can't draw the light | The same page, without window light or lamp |
| JavaScript is off | One line that says the page needs it |
| An address that doesn't exist | The browser's own page for that |
| A build fails | The version before stays online, and Zoe gets an email |

## Not included

- A database, accounts, invites and anything to write. Those are `001-foundation`.
- [`000-first-badge`](https://github.com/zoezding/bowl-and-page/pull/17). It can't recognise signs of a hard time yet, so it must not go live. If it is merged, its page needs an address that the live site doesn't answer.

## Done when

- [ ] https://bowlandpage.com shows the table, on a computer and on Zoe's own phone.
- [ ] https://www.bowlandpage.com shows it too.
- [ ] A small change merged into `main` is live without anyone doing anything else.

## Open questions

- The plate says “We’re testing with a few friends right now.” That becomes true with the first invite. Keep it until then, or write something else?
