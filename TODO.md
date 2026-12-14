# TODO

Known defects and parked work in `ex_cldr_numbers`. The library is in maintenance mode (see `STATUS.md`): defects users report are fixed and released, while defects found in review are recorded here and deferred, because development time goes to Localize. An item is revived when someone reports it.

## Deferred

* [ ] **Short and long formats raise on a NaN or infinite Decimal** — `Cldr.Number.to_string(Decimal.new("NaN"), format: :short)` raises `ArgumentError`, and `Decimal.new("Inf")` with `:short` or `:currency_short` raises `Decimal.Error`, with every Decimal version. Found 2026-12-14 in the 2.38.6 release review, not reported.

* [ ] **RBNF drops the leading zeros of a fraction spelled digit by digit** — `format_fraction/2` reads the fraction with `Cldr.Digits.fraction_as_integer/1`, so `en` 1.05 with `:spellout_cardinal` is "one point five" (ICU: "one point zero five") in every locale whose `x.x` rule uses `>>`. Found 2026-12-14 comparing with ICU4J 78.2, not reported.

* [ ] **RBNF prints the raw `[…|…]` alternation** — ICU's `|` in brackets (the text after it when the remainder is zero) is not implemented, so `pl` ordinals of 130 read "sto trzydziestego|setnego" (ICU: "sto trzydziestego"); 56 of the matrix's 114 integer differences from ICU. Found 2026-12-14 comparing with ICU4J 78.2, not reported.

* [ ] **RBNF spells fraction digits with `spellout_numbering`** — ICU uses the rule set being formatted, so case and gender reach the digits: `pl` `:spellout_cardinal_feminine_dative` 1.5 is "jednej przecinek pięć" (ICU: "…pięciu"), and `he` masculine digits come out feminine. Found 2026-12-14 comparing with ICU4J 78.2, not reported.

* [ ] **RBNF `>>>` joins fraction digits with spaces** — the parser reads `>>>` as `>>`; in a fraction rule ICU joins the digits without spaces: `zh` 1.25 with `:spellout` is "一点二 五" (ICU: "一点二五"), also `ja`, `ko`, `th`, `lo`, `km`, `yue` and `und`. In year-digit rules `>>>` uses the preceding rule, so `ja` 3000 as a year is "三〇" (ICU: "三〇〇〇"). Found 2026-12-14 comparing with ICU4J 78.2, not reported.

* [ ] **Other RBNF integer differences from ICU** — apostrophes in `az` digit ordinals ("7inci", ICU: "7'inci") and `sr-Latn` ordinals (a stray "‘"), and grouping in `bg` and `es` digit ordinals of 3000 ("3000.º", ICU: "3.000.º"). Not investigated. Found 2026-12-14 comparing with ICU4J 78.2, not reported.

* [ ] **RBNF formats an integral float with the fraction rule** — 2.0 with `:spellout_cardinal` is "two point zero" where ICU gives "two"; Localize agrees with this library. Found 2026-12-14 comparing with ICU4J 78.2, not reported.

* [ ] **Parse currency amounts formatted with currency separators** — since v2.38.4 `fr-CH` and `de-AT` format currency amounts with CLDR's currency separators, but `Cldr.Number.Parser.parse/2` and `scan/2` read only the plain-number ones: `parse/2` fails on `de-AT` "1.234,56" and `scan/2` splits both locales' amounts. ex_money 5.24's `Money.parse` fails on `de-AT` for the same reason. Localize's parser takes a `:currency` option for this. Found 2026-11-08 with PR #66, not reported.

* [ ] **ECMA-402 number options for MF2** — separate minimum and maximum fraction digits (not only `:fractional_digits`), significant digits, compact notation, `signDisplay` and `notation`, so MF2 number functions map onto the formatter. Functional work, parked by maintenance mode; Localize carries it.

## Done

* [x] **RBNF raises on a fraction rule that names a rule set** — fraction rule sets, `<%rule<` and `[…]` in fraction rules and `<%rule<<` leading zeros work as in ICU; all 500 raising cases in the ICU comparison now format, 325 identical to ICU and the rest differing only through the Deferred items above. 2026-12-14, unreleased.

* [x] **RBNF raises on an error from a nested rule** — `do_rule/5` returns a substitution's `{:error, {module, message}}` unchanged instead of joining it as a string. 2026-12-14, unreleased.

* [x] **RBNF drops the sign and exponent of a Decimal** — a Decimal is formatted by its value: whole values as integers with their sign and any exponent, fractions as floats. 2026-12-14, unreleased.

* [x] **Scientific format of a Decimal raises** — fixed in `cldr_utils` 2.29.8, which is now required; zero in a scientific format no longer raises either. 2026-11-14, v2.38.5.

* [x] **Format with a quoted literal hangs** — the lexer no longer loops on a quoted literal or an unterminated quote, and quoted strings are literals. 2026-11-14, v2.38.5.
