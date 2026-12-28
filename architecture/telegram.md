# Telegram

What the bot says and when it asks is in [Telegram bot](../product/telegram.md). Its API is ordinary HTTP, and Swift calls it directly.

- **The server sets up the webhook by itself** when it starts: it asks Telegram for the name of the bot, and says where to send messages. It tries again every minute until both have worked. Until then, and without a token, nothing on the site mentions the bot.
- **Is it really Telegram?** With the webhook we set [a secret](https://core.telegram.org/bots/api#setwebhook), and check it on every message. It is made from the token of the bot. So there is one value less to set, and during a deploy both servers have the same secret.
- **The link** is `https://t.me/<bot>?start=<code>`. The code looks like the one of an invite, and here too only its hash is saved. It works for ten minutes, and a new link takes the place of the one before. While the page is open, it gets a new one by itself.
- **The page draws the QR code itself,** in `web/src/settings/qr.ts`. All our links fit one size of code, so that takes 90 lines and no package. A test compares it with the code that macOS draws for the same link.
- **What the bot does first is our answer to the webhook.** Telegram [takes a call of its API there](https://core.telegram.org/bots/api#making-requests-when-getting-updates), so we don't make one ourselves. We never hear whether it arrived. That is enough for a fixed reply, and for "typing…".
- **Answer first, work later.** For an entry, the server saves the words and answers with "typing…". Then Claude sorts it, and what came of it is a message of its own. Telegram can hold the next message back until we have answered this one, so otherwise someone in danger could wait until Claude has read their lunch. If we take too long, Telegram also sends the same one again.
- **The id of an entry is made from the person and the `update_id`,** so a message that comes twice is [saved once](entry-flow.md#rules).
- **If the server stops in between,** the next one says what came of the entry. Until the bot has said it, the number of their message [stays in the entry](data.md#the-bot-in-telegram).
- **“Did you eat this?” has two buttons, and we keep nothing until they press one.** Telegram then sends our question and the message it is about, so "yes" saves the words from there. The id is made from that message, so pressing twice saves it once.
- **When an answer of ours fails,** the server tries once more, and then logs what kind of error it was. When a friend has blocked the bot, that is no error.
- **Only the weekly summary comes without a message of theirs before it.** First the server writes down that it's sent, and only then sends it. When Telegram says that it's busy (429, or 500 and above), it takes that back and tries again ten minutes later. After any other problem it doesn't, because nobody knows whether the message arrived, and two would be worse than none.
- **Questions have three buttons.** Nobody can tap their own words in a chat.
- **Badges need a PNG copy.** Telegram doesn't take SVG as a picture. `npm --prefix web run pictures` makes one of all 47 outlines and all 100 coloured drawings, with the paper behind them, next to the built page. The image does the same. Telegram gets only the address, such as `https://bowlandpage.com/badges/colour/iron.png`, and fetches the picture itself.
- **There are two bots:** one for testing, and one for friends. The test bot works since step 0. It only sends, and tells Zoe about [errors](deployment.md#hearing-about-errors) and new guests.
