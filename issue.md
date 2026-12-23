Telegram sends an amount in the smallest unit of its currency, and `Resources/data/currencies.json` says how many decimals that unit has. For five currencies the table disagrees with the list in the Bot API (https://core.telegram.org/bots/payments/currencies.json), so prices are shown 10 or 100 times too large.

`CurrencyFormat` is portable code. I reproduced this with its formatter on Linux.

**Files:** `Resources/data/currencies.json`, `packages/CurrencyFormat/Sources/CurrencyFormat/CurrencyFormat.swift`

**Steps to reproduce**

1. Format one of the amounts below with `formatCurrencyAmount`.
2. Compare the text with the amount in the currency's smallest unit.

| Currency | Amount from the server | Shown now | Expected |
| --- | --- | --- | --- |
| Bangladeshi taka (BDT) | 12161 | ৳ 12,161 | ৳ 121.61 |
| Brunei dollar (BND) | 1316958 | $1.316.958 | $13.169,58 |
| Sri Lankan rupee (LKR) | 29837 | ₨ 29,837 | ₨ 298.37 |
| Maldivian rufiyaa (MVR) | 1541 | 154.1 MVR | 15.41 MVR |
| Mozambican metical (MZN) | 6390 | MT6,390 | MT63.90 |

Two related problems in the same file:

- A currency that isn't in the table is written as dollars.
- The table is a resource of the Mac app. Where it's missing, as on Linux and Windows, every amount stops a debug build on an assertion, and TON and Stars amounts are written like money with two decimals.

**Acceptance criteria**

- [ ] All payment currencies in the Bot API list have the same number of decimals in the table.
- [ ] A currency outside the table keeps its own code.
- [ ] TON and Stars amounts are right without the table.
- [ ] Other amounts are written as before.
- [ ] Tests that run on Linux cover this.
