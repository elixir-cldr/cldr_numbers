defmodule Rbnf.Test do
  use ExUnit.Case, async: true

  alias TestBackend.Cldr

  test "rbnf spellout" do
    assert {:ok, "twenty-five thousand three hundred forty"} =
             Cldr.Number.to_string(25_340, format: :spellout)
  end

  test "rbnf spellout in german" do
    assert {:ok, "fünf­und­zwanzig­tausend­drei­hundert­vierzig"} =
             Cldr.Number.to_string(25_340, format: :spellout, locale: "de")
  end

  test "rbnf spellout in french" do
    assert {:ok, "vingt-cinq mille trois cent quarante"} =
             Cldr.Number.to_string(25_340, format: :spellout, locale: "fr")
  end

  test "rbnf spellout in spanish" do
    assert {:ok, "veinticinco mil trescientos cuarenta"} =
             Cldr.Number.to_string(25_340, format: :spellout, locale: "es")
  end

  test "rbnf spellout in mandarin" do
    assert {:ok, "二万五千三百四十"} = Cldr.Number.to_string(25_340, format: :spellout, locale: "zh")
  end

  test "rbnf spellout in hebrew" do
    assert {:ok, "עשרים וחמישה אלף שלוש מאות ארבעים"} =
             Cldr.Number.to_string(25_340, format: :spellout, locale: "he")
  end

  test "rbnf spellout plural forms use the quotient of the rule" do
    assert {:ok, "одна тысяча"} = Cldr.Number.to_string(1000, format: :spellout, locale: "ru")
    assert {:ok, "одна тысяча два"} = Cldr.Number.to_string(1002, format: :spellout, locale: "ru")
    assert {:ok, "пять тысяч"} = Cldr.Number.to_string(5000, format: :spellout, locale: "ru")

    assert {:ok, "два миллиона"} =
             Cldr.Number.to_string(2_000_000, format: :spellout, locale: "ru")

    assert {:ok, "dwa tysiące"} = Cldr.Number.to_string(2000, format: :spellout, locale: "pl")

    assert {:ok, "siedem tysięcy pięćset"} =
             Cldr.Number.to_string(7500, format: :spellout, locale: "pl")

    assert {:ok, "одна тисяча"} = Cldr.Number.to_string(1000, format: :spellout, locale: "uk")
  end

  test "rbnf rolls back to the previous rule for a multiple of the divisor" do
    assert {:ok, "сто и трийсет"} = Cldr.Number.to_string(130, format: :spellout, locale: "bg")

    assert {:ok, "хиляда сто и осемдесет"} =
             Cldr.Number.to_string(1180, format: :spellout, locale: "bg")

    assert {:ok, "сто трийсет и едно"} =
             Cldr.Number.to_string(131, format: :spellout, locale: "bg")

    assert {:ok, "трехтысячный"} =
             Cldr.Number.to_string(3000, format: :spellout_ordinal_masculine, locale: "ru")

    assert {:ok, "три тысячи первый"} =
             Cldr.Number.to_string(3001, format: :spellout_ordinal_masculine, locale: "ru")
  end

  test "rbnf formats a Decimal by its value, with its sign and exponent" do
    assert {:ok, "minus one hundred thirty"} =
             Cldr.Number.to_string(Decimal.new(-130), format: :spellout, locale: "en")

    assert {:ok, "минус сто и трийсет"} =
             Cldr.Number.to_string(Decimal.new(-130), format: :spellout, locale: "bg")

    assert {:ok, "one hundred thirty"} =
             Cldr.Number.to_string(Decimal.new("130.000"), format: :spellout, locale: "en")

    assert {:ok, "minus one hundred thirty"} =
             Cldr.Number.to_string(Decimal.new("-1.3E2"), format: :spellout, locale: "en")

    assert {:ok, "one hundred thirtieth"} =
             Cldr.Number.to_string(Decimal.new("1.3E2"), format: :spellout_ordinal, locale: "en")

    assert {:ok, "minus one hundred thirty point five"} =
             Cldr.Number.to_string(Decimal.new("-130.5"),
               format: :spellout_cardinal,
               locale: "en"
             )

    assert {:ok, "12,345,678,901,234,567,890"} =
             Cldr.Number.to_string(Decimal.new("12345678901234567890"),
               format: :spellout,
               locale: "en"
             )

    assert {:ok, "CXXX"} = Cldr.Number.to_string(Decimal.new("130.0"), format: :roman)

    assert "minus one hundred thirty" =
             TestBackend.Cldr.Rbnf.Spellout.spellout_numbering(Decimal.new(-130), :en)

    assert "zero" = TestBackend.Cldr.Rbnf.Spellout.spellout_numbering(Decimal.new("-0"), :en)
  end

  # Expected values are ICU4J 78.2 output (CLDR 48)
  test "rbnf formats a fraction with a fraction rule set, as ICU does" do
    assert {:ok, "одна целая двадцать пять сотых"} =
             Cldr.Number.to_string(1.25, format: :spellout_cardinal_feminine, locale: "ru")

    assert {:ok, "двадцать одна целая семьдесят пять сотых"} =
             Cldr.Number.to_string(21.75, format: :spellout_cardinal_feminine, locale: "ru")

    assert {:ok, "пять десятых"} =
             Cldr.Number.to_string(0.5, format: :spellout_cardinal_feminine, locale: "ru")

    assert {:ok, "одна тысячная"} =
             Cldr.Number.to_string(0.001, format: :spellout_cardinal_feminine, locale: "ru")

    assert {:ok, "бір бүтін оннан бес"} =
             Cldr.Number.to_string(1.5, format: :spellout_cardinal, locale: "kk")

    assert {:ok, "үч бүтүн жүз миңден он төрт миң бир жүз элүү тогуз"} =
             Cldr.Number.to_string(3.14159, format: :spellout_cardinal, locale: "ky")

    assert {:ok, "šimtas trisdešimt ir penkiomis dešimtosiomis"} =
             Cldr.Number.to_string(130.5,
               format: :spellout_cardinal_feminine_instrumental,
               locale: "lt"
             )

    assert {:ok, "одна целая двадцать пять сотых"} =
             Cldr.Number.to_string(Decimal.new("1.25"),
               format: :spellout_cardinal_feminine,
               locale: "ru"
             )
  end

  test "rbnf spells the leading zeros of a numerator in a fraction rule set" do
    assert {:ok, "dwie przecinek zero pięć"} =
             Cldr.Number.to_string(2.05, format: :spellout_cardinal_feminine, locale: "pl")

    assert {:ok, "zero przecinek zero zero jeden"} =
             Cldr.Number.to_string(0.001, format: :spellout_cardinal_feminine, locale: "pl")

    assert {:ok, "trzy przecinek jeden cztery jeden pięć dziewięć"} =
             Cldr.Number.to_string(3.14159, format: :spellout_cardinal_feminine, locale: "pl")
  end

  test "rbnf formats the integral part of a fraction with a named rule set" do
    assert {:ok, "一百三十點五"} = Cldr.Number.to_string(130.5, format: :spellout, locale: "zh-Hant")

    assert {:ok, "واحد فاصل خمسة "} =
             Cldr.Number.to_string(1.5, format: :spellout_cardinal_masculine, locale: "ar")
  end

  test "rbnf chooses the fraction rule for the nearest denominator, one before other" do
    rules = [
      {%{base_value: 10}, :tenths},
      {%{base_value: 100}, :hundredths},
      {%{base_value: 3}, :third},
      {%{base_value: 3}, :thirds}
    ]

    assert {%{base_value: 10}, :tenths} =
             Elixir.Cldr.Rbnf.Processor.fraction_rule(0.5, rules, 300)

    assert {%{base_value: 100}, :hundredths} =
             Elixir.Cldr.Rbnf.Processor.fraction_rule(0.25, rules, 300)

    assert {%{base_value: 3}, :third} =
             Elixir.Cldr.Rbnf.Processor.fraction_rule(1 / 3, rules, 300)

    assert {%{base_value: 3}, :thirds} =
             Elixir.Cldr.Rbnf.Processor.fraction_rule(2 / 3, rules, 300)
  end

  test "rbnf returns the error of a substitution that cannot be formatted" do
    assert {:error,
            {Elixir.Cldr.Rbnf.NoRuleForNumber,
             "rule group :spellout_numbering for locale :en does not know how to process 130.5"}} =
             Cldr.Number.to_string(-130.5, format: :spellout, locale: "en")

    assert {:error, {Elixir.Cldr.Rbnf.NoRuleForNumber, _message}} =
             Cldr.Number.to_string(-130,
               format: :spellout_ordinal_feminine_plural_accusative,
               locale: "lt"
             )

    assert_raise Elixir.Cldr.Rbnf.NoRuleForNumber, fn ->
      Cldr.Number.to_string!(-0.5, format: :spellout, locale: "en")
    end
  end

  test "rbnf returns an error for a Decimal with no number to format" do
    for decimal <- ["NaN", "Inf", "-Inf", "1.5E-400"] do
      assert {:error, {Elixir.Cldr.Rbnf.NoRuleForNumber, _message}} =
               Cldr.Number.to_string(Decimal.new(decimal),
                 format: :spellout_cardinal,
                 locale: "en"
               )
    end
  end

  test "rbnf spellout ordinal in de" do
    assert {:ok, "fünf­und­zwanzig­tausend­drei­hundert­vierzigste"} =
             Cldr.Number.to_string(25_340, format: :spellout_ordinal, locale: "de")
  end

  test "rbnf spellout ordinal in ar" do
    assert {:ok, "خمسة وعشرون ألف وثلاثة مائة وأربعون"} =
             Cldr.Number.to_string(25_340, format: :spellout_ordinal_feminine, locale: "ar")

    assert {:ok, "خمسة وعشرون ألف وثلاثة مائة وأربعون"} =
             Cldr.Number.to_string(25_340, format: :spellout_ordinal_masculine, locale: "ar")
  end

  test "rbnf spellout in thai" do
    assert {:ok, "สอง​หมื่น​ห้า​พัน​สาม​ร้อย​สี่​สิบ"} =
             Cldr.Number.to_string(25_340, format: :spellout, locale: "th")
  end

  test "rbnf spellout ordinal verbose" do
    assert {:ok, "one hundred and twenty-three thousand, four hundred and fifty-sixth"} =
             Cldr.Number.to_string(123_456, format: :spellout_ordinal_verbose)
  end

  test "rbnf ordinal" do
    assert {:ok, "123,456th"} = Cldr.Number.to_string(123_456, format: :ordinal)

    assert {:ok, "123 456e"} = Cldr.Number.to_string(123_456, format: :ordinal, locale: "fr")
  end

  test "rbnf improper fraction" do
    assert Cldr.Rbnf.Spellout.spellout_cardinal_verbose(123.456, "en") ==
             "one hundred and twenty-three point four five six"

    assert Cldr.Rbnf.Spellout.spellout_cardinal_verbose(-123.456, "en") ==
             "minus one hundred and twenty-three point four five six"

    assert Cldr.Rbnf.Spellout.spellout_cardinal_verbose(-0.456, "en") ==
             "minus zero point four five six"

    assert Cldr.Rbnf.Spellout.spellout_cardinal_verbose(0.456, "en") == "zero point four five six"

    assert Cldr.Rbnf.Spellout.spellout_cardinal(0.456, "en") == "zero point four five six"

    assert Cldr.Rbnf.Spellout.spellout_cardinal(0, "en") == "zero"
    assert Cldr.Rbnf.Spellout.spellout_ordinal(0, "en") == "zeroth"
    assert Cldr.Rbnf.Spellout.spellout_ordinal(0.0, "en") == "0"
    assert Cldr.Rbnf.Spellout.spellout_ordinal(0.1, "en") == "0.1"
  end

  test "decimal rbnf for decimal integers" do
    assert {:ok, "123,456th"} = Cldr.Number.to_string(Decimal.new(123_456), format: :ordinal)

    assert {:ok, "123 456e"} =
             Cldr.Number.to_string(
               Decimal.new(123_456),
               format: :ordinal,
               locale: "fr"
             )

    assert {:ok, "one hundred and twenty-three thousand, four hundred and fifty-sixth"} =
             Cldr.Number.to_string(Decimal.new(123_456), format: :spellout_ordinal_verbose)

    assert {:ok, "twenty-five thousand three hundred forty"} =
             Cldr.Number.to_string(Decimal.new(25_340), format: :spellout)

    assert Cldr.Rbnf.Spellout.spellout_cardinal(Decimal.new(0), "en") == "zero"
    assert Cldr.Rbnf.Spellout.spellout_ordinal(Decimal.new(0), "en") == "zeroth"
  end

  test "roman numerals" do
    assert Cldr.Number.to_string(1, format: :roman) == {:ok, "I"}
    assert Cldr.Number.to_string(2, format: :roman) == {:ok, "II"}
    assert Cldr.Number.to_string(3, format: :roman) == {:ok, "III"}
    assert Cldr.Number.to_string(4, format: :roman) == {:ok, "IV"}
    assert Cldr.Number.to_string(5, format: :roman) == {:ok, "V"}
    assert Cldr.Number.to_string(6, format: :roman) == {:ok, "VI"}
    assert Cldr.Number.to_string(7, format: :roman) == {:ok, "VII"}
    assert Cldr.Number.to_string(8, format: :roman) == {:ok, "VIII"}
    assert Cldr.Number.to_string(9, format: :roman) == {:ok, "IX"}
    assert Cldr.Number.to_string(10, format: :roman) == {:ok, "X"}
    assert Cldr.Number.to_string(11, format: :roman) == {:ok, "XI"}
    assert Cldr.Number.to_string(20, format: :roman) == {:ok, "XX"}
    assert Cldr.Number.to_string(50, format: :roman) == {:ok, "L"}
    assert Cldr.Number.to_string(90, format: :roman) == {:ok, "XC"}
    assert Cldr.Number.to_string(100, format: :roman) == {:ok, "C"}
    assert Cldr.Number.to_string(1000, format: :roman) == {:ok, "M"}
    assert Cldr.Number.to_string(123, format: :roman) == {:ok, "CXXIII"}
  end

  test "no rule is available for number" do
    assert Cldr.Rbnf.Spellout.spellout_numbering_year(-24, "zh-Hant") ==
             {
               :error,
               {
                 Elixir.Cldr.Rbnf.NoRuleForNumber,
                 "rule group :spellout_numbering_year for locale :\"zh-Hant\" does not know how to process -24"
               }
             }
  end

  test "that rbnf rules lookup fall back to the root locale (und)" do
    # implemented in und locale
    assert Cldr.Number.to_string(123, format: :digits_ordinal, locale: "de") ==
             {:ok, "123."}

    # implemented in en locale
    assert Cldr.Number.to_string(123, format: :digits_ordinal, locale: "en") ==
             {:ok, "123rd"}
  end

  test "RBNF Spellout for spanish" do
    assert TestBackend.Cldr.Number.to_string(123.456,
             format: :spellout_cardinal_masculine,
             locale: :es
           ) ==
             {:ok, "ciento veintitrés punto cuatro cinco seis"}

    assert TestBackend.Cldr.Number.to_string(123.456,
             format: :spellout_cardinal_feminine,
             locale: :es
           ) ==
             {:ok, "ciento veintitrés punto cuatro cinco seis"}
  end

  test "RBNF formatting with :gender" do
    assert {:ok, "123-я"} =
             Cldr.Number.to_string(123, format: :ordinal, gender: :feminine, locale: :ru)

    assert {:ok, "123-й"} =
             Cldr.Number.to_string(123, format: :ordinal, gender: :masculine, locale: :ru)

    assert {:ok, "123-e"} =
             Cldr.Number.to_string(123, format: :ordinal, gender: :plural, locale: :ru)
  end

  test "RBNF formatting with :gender and :grammatical_case" do
    assert {:ok, "123-й"} =
             Cldr.Number.to_string(123,
               format: :ordinal,
               gender: :feminine,
               grammatical_case: :genitive,
               locale: :ru
             )

    assert {:ok, "123-ю"} =
             Cldr.Number.to_string(123,
               format: :ordinal,
               gender: :feminine,
               grammatical_case: :accusative,
               locale: :ru
             )

    assert {:ok, "123-й"} =
             Cldr.Number.to_string(123,
               format: :ordinal,
               gender: :feminine,
               grammatical_case: :instrumental,
               locale: :ru
             )
  end

  test "RBNF formatting with :grammatical_case alone (which is ignored)" do
    assert {:ok, "123"} =
             Cldr.Number.to_string(123,
               format: :ordinal,
               grammatical_case: :instrumental,
               locale: :ru
             )
  end

  test "Invalid gender or grammatical case" do
    assert Cldr.Number.to_string(123,
             format: :ordinal_invalid,
             grammatical_case: :instrumental,
             locale: :ru
           ) ==
             {:error,
              {Elixir.Cldr.Rbnf.NoRule, "RBNF rule :ordinal_invalid is unknown to locale \"ru\""}}

    assert Cldr.Number.to_string(123,
             format: :ordinal,
             gender: :invalid_gender,
             grammatical_case: :instrumental,
             locale: :ru
           ) ==
             {:error,
              {Elixir.Cldr.Number.UnknownGenderError,
               "The grammatical gender :invalid_gender is not known"}}

    assert Cldr.Number.to_string(123,
             format: :ordinal,
             gender: :masculine,
             grammatical_case: :invalid,
             locale: :ru
           )

    {:error,
     {Elixir.Cldr.Number.UnknownGrammaticalCaseError,
      "The grammatical case :invalid is not known"}}
  end

  Elixir.Cldr.Rbnf.TestSupport.rbnf_tests(fn name, tests, module, function, locale ->
    test name do
      Enum.each(unquote(Macro.escape(tests)), fn {test_data, test_result} ->
        if apply(unquote(module), unquote(function), [
             String.to_integer(test_data),
             unquote(Macro.escape(locale))
           ]) != test_result do
          IO.puts(
            "Test is failing on locale #{unquote(locale.requested_locale_name)} for value #{test_data}"
          )
        end

        assert apply(unquote(module), unquote(function), [
                 String.to_integer(test_data),
                 unquote(Macro.escape(locale))
               ]) == test_result
      end)
    end
  end)
end
