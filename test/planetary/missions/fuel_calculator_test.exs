defmodule Planetary.Missions.FuelCalculatorTest do
  use ExUnit.Case, async: true

  alias Planetary.Missions.FuelCalculator

  doctest FuelCalculator

  @apollo_11 [launch: :earth, land: :moon, launch: :moon, land: :earth]

  describe "calculate/2 totals" do
    test "landing on Earth includes the fuel needed to carry the fuel" do
      assert FuelCalculator.calculate(28_801, land: :earth).total ==
               9278 + 2960 + 915 + 254 + 40
    end

    test "Apollo 11 mission" do
      assert FuelCalculator.calculate(28_801, @apollo_11).total == 51_898
    end

    test "Mars mission" do
      path = [launch: :earth, land: :mars, launch: :mars, land: :earth]

      assert FuelCalculator.calculate(14_606, path).total == 33_388
    end

    test "passenger ship mission" do
      path = [
        launch: :earth,
        land: :moon,
        launch: :moon,
        land: :mars,
        launch: :mars,
        land: :earth
      ]

      assert FuelCalculator.calculate(75_432, path).total == 212_161
    end

    test "an empty path needs no fuel" do
      assert FuelCalculator.calculate(28_801, []) == %{total: 0, steps: []}
    end

    test "a tiny mass needs no fuel" do
      assert FuelCalculator.calculate(1, @apollo_11).total == 0
    end
  end

  describe "calculate/2 step breakdown" do
    test "lists the steps in flight order" do
      %{steps: steps} = FuelCalculator.calculate(28_801, @apollo_11)

      assert Enum.map(steps, &{&1.action, &1.planet}) == @apollo_11
    end

    test "adds up to the total" do
      %{total: total, steps: steps} = FuelCalculator.calculate(28_801, @apollo_11)

      assert steps |> Enum.map(& &1.fuel) |> Enum.sum() == total
    end

    test "the last step carries only the equipment" do
      %{steps: steps} = FuelCalculator.calculate(28_801, @apollo_11)

      assert List.last(steps).fuel == 13_447
    end
  end
end
