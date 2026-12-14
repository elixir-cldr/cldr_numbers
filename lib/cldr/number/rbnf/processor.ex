defmodule Cldr.Rbnf.Processor do
  @moduledoc """
  Macro to define the interpreter for the compiled RBNF rules specific to a rule group (Ordinal,
  Spellout, NumberingSystem)

  """
  defmacro __using__(opts) do
    backend = opts[:backend]
    ordinal_module = Module.concat(backend, Number.Ordinal)
    cardinal_module = Module.concat(backend, Number.Cardinal)
    spellout_module = Module.concat(backend, Rbnf.Spellout)

    quote location: :keep, generated: true do
      alias Cldr.Number
      alias Cldr.Digits
      import Cldr.Rbnf.Processor
      Module.put_attribute(__MODULE__, :backend, unquote(backend))

      defp do_rule(number, locale, function, rule, parsed) do
        results =
          Enum.map(parsed, fn {operation, argument} ->
            do_operation(operation, number, locale, function, rule, argument)
          end)

        # A substitution that cannot be formatted returns its
        # {:error, {exception, message}} unchanged, so the error
        # keeps the shape Cldr.Number.to_string/3 returns.
        error = Enum.find(results, &match?({:error, _}, &1))

        if is_nil(error) do
          :erlang.iolist_to_binary(results)
        else
          error
        end
      end

      defp do_operation(:literal, _number, _locale, _function, _rule, string) do
        string
      end

      # When a rule is specified in a -x rule
      defp do_operation(:modulo, number, locale, _function, rule, {:rule, rule_name})
           when is_number(number) and number < 0 do
        apply(__MODULE__, rule_name, [abs(number), locale])
      end

      # When a rule is not specifieid in a -x rule
      defp do_operation(:modulo, number, locale, function, rule, nil)
           when is_number(number) and number < 0 do
        apply(__MODULE__, function, [abs(number), locale])
      end

      defp do_operation(:modulo, number, locale, function, rule, {:format, format})
           when is_number(number) and number < 0 do
        Cldr.Number.to_string!(abs(number), unquote(backend), locale: locale, format: format)
      end

      defp do_operation(:modulo, number, locale, function, rule, nil)
           when is_integer(number) do
        mod = number - div(number, rule.divisor) * rule.divisor
        apply(__MODULE__, function, [mod, locale])
      end

      # For Fractional rules we format the integral part
      defp do_operation(:modulo, number, locale, function, _rule, nil)
           when is_float(number) do
        format_fraction(number, locale)
      end

      # In a fraction rule >%rule> formats the fractional part with
      # the named rule set, which is a fraction rule set (see
      # fraction_rule_set/5).
      defp do_operation(:modulo, number, locale, _function, _rule, {:rule, rule_name})
           when is_float(number) do
        apply(__MODULE__, rule_name, [number - trunc(number), locale])
      end

      defp do_operation(:modulo, number, locale, _function, rule, {:rule, rule_name}) do
        mod = number - div(number, rule.divisor) * rule.divisor
        apply(__MODULE__, rule_name, [mod, locale])
      end

      defp do_operation(:modulo, number, locale, function, rule, {:format, format}) do
        mod = number - div(number, rule.divisor) * rule.divisor
        Cldr.Number.to_string!(mod, unquote(backend), locale: locale, format: format)
      end

      # For Fractional rules we format the fraction as individual digits.
      defp do_operation(:quotient, number, locale, function, rule, nil)
           when is_float(number) do
        apply(__MODULE__, function, [trunc(number), locale])
      end

      defp do_operation(:quotient, number, locale, function, rule, nil) do
        divisor = div(number, rule.divisor)
        apply(__MODULE__, function, [divisor, locale])
      end

      # In a fraction rule <%rule< formats the integral part with
      # the named rule set, as ICU does.
      defp do_operation(:quotient, number, locale, _function, _rule, {:rule, rule_name})
           when is_float(number) do
        apply(__MODULE__, rule_name, [trunc(number), locale])
      end

      defp do_operation(:quotient, number, locale, _function, rule, {:rule, rule_name}) do
        divisor = div(number, rule.divisor)
        apply(__MODULE__, rule_name, [divisor, locale])
      end

      # <0< or <#,##0< formats the quotient with a decimal format.
      defp do_operation(:quotient, number, locale, _function, rule, {:format, format}) do
        number
        |> quotient(rule)
        |> Cldr.Number.to_string!(unquote(backend), locale: locale, format: format)
      end

      # <%rule<< in a fraction rule set spells out the leading zeros
      # of a numerator with fewer digits than the denominator, as
      # ICU's NumeratorSubstitution does: 0.05 in hundredths is
      # "zero five", not "five".
      defp do_operation(
             :quotient_with_zeros,
             number,
             locale,
             _function,
             %{denominator: denominator},
             {:rule, rule_name}
           )
           when is_integer(number) and number > 0 do
        with zero when is_binary(zero) <- apply(__MODULE__, rule_name, [0, locale]),
             numerator when is_binary(numerator) <-
               apply(__MODULE__, rule_name, [number, locale]) do
          String.duplicate(zero <> " ", leading_zeros(number, denominator)) <> numerator
        end
      end

      defp do_operation(:quotient_with_zeros, number, locale, function, rule, argument) do
        do_operation(:quotient, number, locale, function, rule, argument)
      end

      defp do_operation(:call, number, locale, _function, _rule, {:format, format}) do
        Cldr.Number.to_string!(number, unquote(backend), locale: locale, format: format)
      end

      defp do_operation(:call, number, locale, _function, _rule, {:rule, rule_name}) do
        apply(__MODULE__, rule_name, [number, locale])
      end

      # The plural category is chosen for the number divided by the
      # rule's divisor, like ICU: in "1000: $(cardinal,one{тысяча}few{тысячи}other{тысяч})$"
      # 1000 and 1002 select "one" (1) and 5000 selects "many" (5).
      defp do_operation(:ordinal, number, locale, _function, rule, plurals) do
        plural = unquote(ordinal_module).plural_rule(plural_operand(number, rule), locale)
        Map.get(plurals, plural) || Map.get(plurals, :other)
      end

      defp do_operation(:cardinal, number, locale, _function, rule, plurals) do
        plural = unquote(cardinal_module).plural_rule(plural_operand(number, rule), locale)
        Map.get(plurals, plural) || Map.get(plurals, :other)
      end

      # A fraction rule with bracketed text is two rules in ICU: the
      # text is kept for a number of at least one and left out below
      # one ("x.x: [<< and ]>>" and "0.x: >>").
      defp do_operation(:conditional, number, locale, function, rule, argument)
           when is_float(number) do
        if number >= 1 do
          do_rule(number, locale, function, rule, argument)
        else
          ""
        end
      end

      defp do_operation(:conditional, number, locale, function, rule, argument) do
        mod = number - div(number, rule.divisor) * rule.divisor

        if mod > 0 do
          do_rule(mod, locale, function, rule, argument)
        else
          ""
        end
      end

      defp plural_operand(number, %{divisor: divisor})
           when is_integer(number) and is_integer(divisor) and divisor > 0 do
        div(number, divisor)
      end

      # A fraction rule takes the plural form of the integral part,
      # or of the number rounded when it is below one, as ICU does:
      # "1.25: одна целая", "2.5: две целых".
      defp plural_operand(number, _rule) when is_float(number) and number < 1 do
        round(number)
      end

      defp plural_operand(number, _rule) when is_float(number) do
        trunc(number)
      end

      defp plural_operand(number, _rule) do
        number
      end

      defp quotient(number, _rule) when is_float(number) do
        trunc(number)
      end

      defp quotient(number, rule) do
        div(number, rule.divisor)
      end

      # A rule set named by >%rule> in a fraction rule formats the
      # fractional part as a fraction, as ICU's fraction rule sets do:
      # the rule is chosen for its base value as the denominator (see
      # fraction_rule/3) and its substitutions and plurals take the
      # numerator, so 0.25 is "twenty-five hundredths".
      defp fraction_rule_set(fraction, locale, function, rules, least_common_multiple) do
        {rule, parsed} = fraction_rule(fraction, rules, least_common_multiple)
        numerator = round(fraction * rule.base_value)

        rule =
          rule
          |> Map.put(:divisor, 1)
          |> Map.put(:denominator, rule.base_value)

        do_rule(numerator, locale, function, rule, parsed)
      end

      # The zeros ICU writes before a numerator of the denominator:
      # one for 5 in hundredths, two for 5 in thousandths.
      defp leading_zeros(numerator, denominator) do
        next = numerator * 10

        if next < denominator do
          1 + leading_zeros(next, denominator)
        else
          0
        end
      end

      defp format_fraction(number, locale) do
        fraction =
          number
          |> Digits.fraction_as_integer()
          |> Integer.to_string()
          |> String.split("", trim: true)
          |> Enum.map(&String.to_integer/1)
          |> Enum.map(&unquote(spellout_module).spellout_numbering(&1, locale))
          |> Enum.join(" ")
      end

      @before_compile Cldr.Rbnf.Processor
    end
  end

  @public_rulesets :public_rulesets
  def define_rules(rule_group_name, backend, env) do
    Module.register_attribute(env.module, @public_rulesets, [])

    enumerate_rules(rule_group_name, backend, fn
      rule_group, locale, "public", :error, _previous ->
        define_rule(:error, nil, rule_group, locale, nil)
        |> Code.eval_quoted([], env)

      _rule_group, _locale, "private", :error, _previous ->
        nil

      rule_group, locale, "public", :redirect, _previous ->
        define_rule(:redirect, backend, rule_group, locale, nil)
        |> Code.eval_quoted([], env)

      _rule_group, _locale, "private", :redirect, _previous ->
        nil

      rule_group, locale, _access, {:fraction_rule_set, rules}, _previous ->
        define_fraction_rule_set(rule_group, locale, rules)
        |> Code.eval_quoted([], env)

      rule_group, locale, access, rule, previous ->
        function_name = Cldr.Rbnf.force_valid_function_name(rule_group)
        {:ok, parsed} = Cldr.Rbnf.Rule.parse(rule.definition)

        function_body = rule_body(locale, rule_group, rule, parsed, backend)

        if rollback?(rule, parsed, previous) do
          {:ok, previous_parsed} = Cldr.Rbnf.Rule.parse(previous.definition)
          previous_body = rule_body(locale, rule_group, previous, previous_parsed, backend)

          rule
          |> define_rollback_rule(function_name, locale, previous_body)
          |> Code.eval_quoted([], env)
        end

        rule.base_value
        |> define_rule(rule.range, function_name, locale, function_body)
        |> add_function_to_exports(access, env.module, locale)
        |> Code.eval_quoted([], env)
    end)
  end

  defp enumerate_rules(rule_group_type, backend, fun) do
    all_rules = Cldr.Rbnf.for_all_locales(backend)[rule_group_type]

    unless is_nil(all_rules) do
      for {locale_name, _rule_group} <- all_rules do
        fraction_rule_sets = fraction_rule_sets(all_rules[locale_name])

        for {rule_group, %{access: access, rules: rules}} <- all_rules[locale_name] do
          function_name = Cldr.Rbnf.force_valid_function_name(rule_group)

          if MapSet.member?(fraction_rule_sets, function_name) do
            fun.(rule_group, locale_name, access, {:fraction_rule_set, rules}, nil)
          end

          Enum.reduce(rules, nil, fn rule, previous ->
            fun.(rule_group, locale_name, access, rule, previous)

            if is_integer(rule.base_value) do
              rule
            else
              previous
            end
          end)

          fun.(rule_group, locale_name, access, :redirect, nil)
          fun.(rule_group, locale_name, access, :error, nil)
        end
      end
    end
  end

  # The rule sets a locale's fraction rules name with >%rule>. ICU
  # makes each of them a fraction rule set (fraction_rule/3).
  defp fraction_rule_sets(rule_groups) do
    for {_rule_group, %{rules: rules}} <- rule_groups,
        %{base_value: base_value, definition: definition} <- rules,
        base_value in ["x.x", "x,x"],
        {:ok, parsed} <- [Cldr.Rbnf.Rule.parse(definition)],
        rule_set <- modulo_rule_sets(parsed),
        into: MapSet.new() do
      rule_set
    end
  end

  defp modulo_rule_sets(parsed) do
    Enum.flat_map(parsed, fn
      {:modulo, {:rule, rule_set}} -> [rule_set]
      {:conditional, parsed} -> modulo_rule_sets(parsed)
      _other -> []
    end)
  end

  # The clause that formats a float with a fraction rule set. It
  # comes before the rule set's own rules, which take integers.
  defp define_fraction_rule_set(rule_group, locale_name, rules) do
    function_name = Cldr.Rbnf.force_valid_function_name(rule_group)
    locale = Map.get(Cldr.Config.all_language_tags(), locale_name)

    fraction_rules =
      for %{base_value: base_value} = rule <- rules, is_integer(base_value) and base_value > 0 do
        {:ok, parsed} = Cldr.Rbnf.Rule.parse(rule.definition)
        {rule, parsed}
      end

    least_common_multiple =
      Enum.reduce(fraction_rules, 1, fn {%{base_value: base_value}, _parsed}, multiple ->
        div(multiple * base_value, Integer.gcd(multiple, base_value))
      end)

    quote location: :keep, generated: true do
      def unquote(function_name)(
            number,
            %Cldr.LanguageTag{rbnf_locale_name: unquote(locale_name)}
          )
          when is_float(number) do
        fraction_rule_set(
          number,
          unquote(Macro.escape(locale)),
          unquote(function_name),
          unquote(Macro.escape(fraction_rules)),
          unquote(least_common_multiple)
        )
      end
    end
  end

  # A Decimal is formatted by the integer or float rules for its value;
  # see decimal_to_number/1.
  defp define_rule(:error, _range, rule_group, locale_name, _body) do
    quote location: :keep, generated: true do
      def unquote(rule_group)(
            %Decimal{} = decimal,
            %Cldr.LanguageTag{rbnf_locale_name: unquote(locale_name)} = locale
          ) do
        case decimal_to_number(decimal) do
          {:ok, number} ->
            unquote(rule_group)(number, locale)

          :error ->
            {:error, rbnf_rule_error(decimal, unquote(rule_group), unquote(locale_name))}
        end
      end

      def unquote(rule_group)(number, %Cldr.LanguageTag{rbnf_locale_name: unquote(locale_name)}) do
        {:error, rbnf_rule_error(number, unquote(rule_group), unquote(locale_name))}
      end
    end
  end

  defp define_rule(:redirect, backend, rule_group, locale_name, _body) do
    quote location: :keep, generated: true do
      def unquote(rule_group)(number, unquote(locale_name)) do
        with {:ok, locale} <- Module.concat(unquote(backend), Locale).new(unquote(locale_name)) do
          unquote(rule_group)(number, locale)
        end
      end
    end
  end

  defp define_rule("-x", _range, rule_group, locale_name, body) do
    quote location: :keep, generated: true do
      def unquote(rule_group)(number, %Cldr.LanguageTag{rbnf_locale_name: unquote(locale_name)})
          when Kernel.and(is_number(number), number < 0),
          do: unquote(body)
    end
  end

  # Improper fraction rule
  defp define_rule("x.x", _range, rule_group, locale_name, body) do
    quote location: :keep, generated: true do
      def unquote(rule_group)(number, %Cldr.LanguageTag{rbnf_locale_name: unquote(locale_name)})
          when is_float(number),
          do: unquote(body)
    end
  end

  defp define_rule("x,x", range, rule_group, locale, body) do
    define_rule("x.x", range, rule_group, locale, body)
  end

  defp define_rule(0, "undefined", rule_group, locale_name, body) do
    quote location: :keep, generated: true do
      def unquote(rule_group)(number, %Cldr.LanguageTag{rbnf_locale_name: unquote(locale_name)})
          when is_integer(number),
          do: unquote(body)
    end
  end

  defp define_rule(base_value, "undefined", rule_group, locale_name, body)
       when is_integer(base_value) do
    quote location: :keep, generated: true do
      def unquote(rule_group)(number, %Cldr.LanguageTag{rbnf_locale_name: unquote(locale_name)})
          when Kernel.and(is_integer(number), number >= unquote(base_value)),
          do: unquote(body)
    end
  end

  defp define_rule(base_value, range, rule_group, locale_name, body)
       when is_integer(range) and is_integer(base_value) do
    quote location: :keep, generated: true do
      def unquote(rule_group)(number, %Cldr.LanguageTag{rbnf_locale_name: unquote(locale_name)})
          when Kernel.and(
                 is_integer(number),
                 Kernel.and(number >= unquote(base_value), number < unquote(range))
               ),
          do: unquote(body)
    end
  end

  defp define_rule("Inf", _range, _rule_group, _locale_name, _body) do
    {:error, "Infinite rule sets are not implemented"}
  end

  defp define_rule("NaN", _range, _rule_group, _locale_name, _body) do
    {:error, "NaN rule sets are not implemented"}
  end

  defp define_rule("0.x", _range, _rule_group, _locale_name, _body) do
    {:error, "Proper Fraction rule sets are not implemented"}
  end

  defp define_rule("x.0", _range, _rule_group, _locale_name, _body) do
    {:error, "Master rule sets are not implemented"}
  end

  # The ICU "rollback rule": when a rule has a modulo (>>) substitution and
  # its base value is not a multiple of its divisor, a number that is a
  # multiple of the divisor is formatted with the previous rule instead.
  # For example in Bulgarian "20: и ←←йсет; 21: ←←йсет →→;" formats 30
  # with the rule at 20 ("и трийсет"), not "трийсет и нула".
  defp rollback?(%{base_value: base, divisor: divisor}, parsed, %{base_value: previous})
       when is_integer(base) and is_integer(divisor) and divisor > 0 and is_integer(previous) do
    rem(base, divisor) != 0 and has_modulo?(parsed)
  end

  defp rollback?(_rule, _parsed, _previous) do
    false
  end

  defp has_modulo?(parsed) do
    Enum.any?(parsed, fn
      {:modulo, _} -> true
      {:conditional, parsed} -> has_modulo?(parsed)
      _other -> false
    end)
  end

  defp define_rollback_rule(
         %{base_value: base, range: "undefined", divisor: divisor},
         rule_group,
         locale_name,
         body
       ) do
    quote location: :keep, generated: true do
      def unquote(rule_group)(number, %Cldr.LanguageTag{rbnf_locale_name: unquote(locale_name)})
          when Kernel.and(
                 is_integer(number),
                 Kernel.and(number >= unquote(base), rem(number, unquote(divisor)) == 0)
               ),
          do: unquote(body)
    end
  end

  defp define_rollback_rule(
         %{base_value: base, range: range, divisor: divisor},
         rule_group,
         locale_name,
         body
       )
       when is_integer(range) do
    quote location: :keep, generated: true do
      def unquote(rule_group)(number, %Cldr.LanguageTag{rbnf_locale_name: unquote(locale_name)})
          when Kernel.and(
                 is_integer(number),
                 Kernel.and(
                   Kernel.and(number >= unquote(base), number < unquote(range)),
                   rem(number, unquote(divisor)) == 0
                 )
               ),
          do: unquote(body)
    end
  end

  # Get the AST of the rule body
  defp rule_body(locale_name, rule_group, rule, parsed, _backend) do
    locale =
      Cldr.Config.all_language_tags()
      |> Map.get(locale_name)

    quote location: :keep, generated: true do
      do_rule(
        number,
        unquote(Macro.escape(locale)),
        unquote(rule_group),
        unquote(Macro.escape(rule)),
        unquote(Macro.escape(parsed))
      )
    end
  end

  # Keep track of the public rulesets per locale so we can introspect the
  # public interface
  defp add_function_to_exports(
         {:def, _aliases, [{:when, _, [{name, _, _} | _]} | _]} = function,
         "public",
         module,
         locale
       ) do
    public_rulesets = Module.get_attribute(module, @public_rulesets) || %{}
    locale_public_rulesets = [name | Map.get(public_rulesets, locale) || []]

    Module.put_attribute(
      module,
      @public_rulesets,
      Map.put(public_rulesets, locale, Enum.uniq(locale_public_rulesets))
    )

    function
  end

  defp add_function_to_exports(other, _access, _module, _locale) do
    other
  end

  def rbnf_rule_error(number, rule_group, locale_name) do
    {
      Cldr.Rbnf.NoRuleForNumber,
      "rule group #{inspect(rule_group)} for locale #{inspect(locale_name)} does not " <>
        "know how to process #{inspect(number)}"
    }
  end

  # A Decimal is formatted by the integer and float rules, as Localize
  # does: a whole value as an integer, with its sign and whatever its
  # exponent, and a fraction as a float. With its trailing zeros removed
  # a Decimal is whole when its exponent is not negative. NaN, infinity
  # and a fraction beyond the range of a float have no number to format.
  @doc false
  def decimal_to_number(%Decimal{coef: coef} = decimal) when is_integer(coef) do
    decimal
    |> Cldr.Decimal.reduce()
    |> reduced_decimal_to_number()
  end

  def decimal_to_number(%Decimal{}) do
    :error
  end

  # ICU's choice of rule in a fraction rule set (NFRuleSet
  # findFractionRuleSetRule): the rule whose base value, as the
  # denominator, gives the fraction the nearest whole numerator.
  # The fraction is scaled by the least common multiple of the base
  # values so that the rest is integer arithmetic. Of two rules with
  # the same base value the first is for a numerator of one and the
  # second for any other.
  @doc false
  def fraction_rule(fraction, rules, least_common_multiple) do
    numerator = round(fraction * least_common_multiple)

    {winner, index} =
      rules
      |> Enum.with_index()
      |> Enum.min_by(fn {{rule, _parsed}, _index} ->
        distance_to_whole(numerator * rule.base_value, least_common_multiple)
      end)

    one_or_other(winner, Enum.at(rules, index + 1), fraction)
  end

  defp distance_to_whole(scaled, least_common_multiple) do
    remainder = rem(scaled, least_common_multiple)
    min(remainder, least_common_multiple - remainder)
  end

  defp one_or_other({%{base_value: base}, _} = winner, {%{base_value: base}, _} = next, fraction) do
    if round(fraction * base) == 1 do
      winner
    else
      next
    end
  end

  defp one_or_other(winner, _next, _fraction) do
    winner
  end

  defp reduced_decimal_to_number(%Decimal{sign: sign, coef: coef, exp: exp}) when exp >= 0 do
    {:ok, sign * coef * Integer.pow(10, exp)}
  end

  defp reduced_decimal_to_number(%Decimal{coef: coef, exp: exp} = decimal) do
    adjusted_exponent = exp + length(Integer.digits(coef)) - 1

    if adjusted_exponent in -307..307 do
      {:ok, Decimal.to_float(decimal)}
    else
      :error
    end
  end

  defmacro __before_compile__(env) do
    module = env.module

    backend =
      module
      |> Module.get_attribute(:backend)

    rule_sets =
      module
      |> Module.get_attribute(:public_rulesets)

    all_rule_sets =
      rule_sets
      |> Map.values()
      |> Elixir.List.flatten()
      |> Enum.uniq()
      |> Enum.sort()

    rule_sets = Macro.escape(rule_sets)

    quote location: :keep,
          generated: true,
          bind_quoted: [
            rule_sets: rule_sets,
            all_rule_sets: all_rule_sets,
            backend: backend,
            module: module
          ] do
      # A map of rule sets by locale
      def rule_sets do
        unquote(Macro.escape(rule_sets))
      end

      # All rule sets for a locale
      def rule_sets(%Cldr.LanguageTag{rbnf_locale_name: rbnf_locale_name}) do
        rule_sets(rbnf_locale_name)
      end

      def rule_sets(rbnf_locale_name) when is_atom(rbnf_locale_name) do
        Map.get(rule_sets(), rbnf_locale_name)
      end

      def rule_sets(rbnf_locale_name) when is_binary(rbnf_locale_name) do
        rbnf_locale_name
        |> String.to_existing_atom()
        |> rule_sets
      rescue
        ArgumentError ->
          nil
      end

      # All rule sets for all locales
      def all_rule_sets do
        unquote(all_rule_sets)
      end

      # Return an error for a valid rule set which
      # is not supported for either the locale or
      # the number

      for rule_group <- all_rule_sets do
        @dialyzer {:nowarn_function, [{rule_group, 2}]}
        def unquote(rule_group)(number, locale_name)
            when is_atom(locale_name) or is_binary(locale_name) do
          with {:ok, locale} <- unquote(backend).validate_locale(locale_name) do
            unquote(rule_group)(number, locale)
          end
        end

        def unquote(rule_group)(number, %Cldr.LanguageTag{rbnf_locale_name: rbnf_locale_name}) do
          {:error, rbnf_rule_error(number, unquote(rule_group), rbnf_locale_name)}
        end

        # NumberSystem rules are only in the root locale so
        # lets make it easier to use them by defaulting the locale
        if hd(Enum.reverse(Module.split(module))) == "NumberSystem" do
          def unquote(rule_group)(number) do
            unquote(rule_group)(number, unquote(Cldr.Config.root_locale_name()))
          end
        end
      end
    end
  end
end
