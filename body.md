Closes #CURRENCY_ISSUE. Prices in five currencies are shown 10 or 100 times too large.

**The bug.** Telegram sends an amount in the smallest unit of its currency, and `currencies.json` says how many decimals that unit has. For five currencies the table disagrees with [the one in the Bot API](https://core.telegram.org/bots/payments/currencies.json):

| Currency | Amount from the server | Shown before | Shown now |
|---|---|---|---|
| Bangladeshi taka (BDT) | 12161 | ৳ 12,161 | ৳ 121.61 |
| Brunei dollar (BND) | 1316958 | $1.316.958 | $13.169,58 |
| Sri Lankan rupee (LKR) | 29837 | ₨ 29,837 | ₨ 298.37 |
| Maldivian rufiyaa (MVR) | 1541 | 154.1 MVR | 15.41 MVR |
| Mozambican metical (MZN) | 6390 | MT6,390 | MT63.90 |

This affects invoices in chats, checkout, tips, receipts, shipping prices and Premium gift prices. The amount that is charged was right, only the text was wrong.

**Also fixed in the same file**
- A currency outside the table was written as dollars. It now keeps its code: `VES 1,234.56`.
- Without the table (it is a resource of the Mac app, so other platforms do not have it) every amount stopped a debug build on an assertion, and TON and Stars amounts were treated as money with two decimals. Both now work without it.

**Checks**
- Linux, Swift 6.2.3: all 8 CurrencyFormat tests pass. The new tests compare all 94 payment currencies with the Bot API list and fail on the old table.
- The formatter became shorter, so I compared it with the old one on 69,764 amounts across the whole table, including the largest and smallest 64-bit values: no difference.
- `lint-portable`, `lint-native-ui`, `lint-libraries` and `lint-platform` pass.
- macOS: CurrencyFormat and TelegramContext compile in full with 0 errors, and the same 8 tests pass.
- Not done: the whole app was not built, and no real payment was made. The public functions did not change.
