defmodule Cldr.Number.ShortFormatter.Test do
  use ExUnit.Case, async: true

  test "Short formatter for a decimal" do
    number = Decimal.new("940038.00000000")
    assert {:ok, "940K"} = MyApp.Cldr.Number.to_string(number, format: :short)
  end

  test "Long formatter uses the plural form of the displayed decimal" do
    for {number, expected, options} <- [
          {"1000000", "1 миллион", [locale: "ru"]},
          {"4999999.9", "5 миллионов", [locale: "ru"]},
          {"1234", "1,2 tisuće", [locale: "hr", fractional_digits: 1]},
          {"1000", "mille", [locale: "fr"]},
          {"1001", "1 millier", [locale: "fr"]}
        ] do
      options = [format: :long] ++ options
      assert {:ok, ^expected} = TestBackend.Cldr.Number.to_string(Decimal.new(number), options)
    end
  end
end
