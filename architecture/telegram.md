# Telegram

The bot arrives in step 4. What it says and when it asks is in [Telegram bot](../product/telegram.md). Its API is ordinary HTTP, and Swift calls it directly.

- **Is it really Telegram?** When we register the webhook we set [a secret](https://core.telegram.org/bots/api), and check it on every message.
- **Answer first, work later.** We say that a message arrived and then sort it. If we take too long, Telegram sends it again.
- **Its id is `update_id`,** so a message that comes twice is [saved once](entry-flow.md#rules).
- **Questions have three buttons.** Nobody can tap their own words in a chat.
- **Badges need a PNG copy.** Telegram doesn't take SVG as a picture. `npm --prefix web run pictures` makes one of all 47 outlines and all 100 coloured drawings, with the paper behind them, next to the built page. The image does the same. Telegram gets only the address, such as `https://bowlandpage.com/badges/colour/iron.png`, and fetches the picture itself.
- **There are two bots:** one for testing, and one for friends. The test bot already works from step 0. It only sends, and tells Zoe about [errors](deployment.md#hearing-about-errors) and new guests.
