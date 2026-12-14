# TODO

Known defects and parked work in `ex_cldr_numbers`. The library is in maintenance mode (see `STATUS.md`): defects users report are fixed and released, while defects found in review are recorded here and deferred, because development time goes to Localize. An item is revived when someone reports it.

## Deferred

* [ ] **RBNF drops the sign and exponent of a Decimal** — the `:error` clause of `Cldr.Rbnf.Processor` matches `%Decimal{exp: 0, coef: number}` and ignores `:sign`, so `Decimal.new(-130)` spells "one hundred thirty" in `en` (the integer gives "minus one hundred thirty"), and an integral Decimal with another exponent (`Decimal.new("130.0")`, `Decimal.new("1.3E2")`) returns `NoRuleForNumber`. Localize keeps the sign. Found 2026-12-14 with PR #71, not reported.

* [ ] **RBNF raises on an error from a nested rule** — `collect_errors/1` in `Cldr.Rbnf.Processor` joins a nested `{:error, {module, message}}` as a string, so `-130.5` or `-0.5` with `format: :spellout` in `en` raises `Protocol.UndefinedError` instead of returning `{:error, _}` (positive 130.5 returns `NoRuleForNumber`). Found 2026-12-14 with PR #71, not reported.

* [ ] **Parse currency amounts formatted with currency separators** — since v2.38.4 `fr-CH` and `de-AT` format currency amounts with CLDR's currency separators, but `Cldr.Number.Parser.parse/2` and `scan/2` read only the plain-number ones: `parse/2` fails on `de-AT` "1.234,56" and `scan/2` splits both locales' amounts. ex_money 5.24's `Money.parse` fails on `de-AT` for the same reason. Localize's parser takes a `:currency` option for this. Found 2026-11-08 with PR #66, not reported.

* [ ] **ECMA-402 number options for MF2** — separate minimum and maximum fraction digits (not only `:fractional_digits`), significant digits, compact notation, `signDisplay` and `notation`, so MF2 number functions map onto the formatter. Functional work, parked by maintenance mode; Localize carries it.

## Done

* [x] **Scientific format of a Decimal raises** — fixed in `cldr_utils` 2.29.8, which is now required; zero in a scientific format no longer raises either. 2026-11-14, v2.38.5.

* [x] **Format with a quoted literal hangs** — the lexer no longer loops on a quoted literal or an unterminated quote, and quoted strings are literals. 2026-11-14, v2.38.5.
