defmodule Planetary.MissionsTest do
  use ExUnit.Case, async: true

  alias Planetary.Missions

  @apollo_11 [launch: :earth, land: :moon, launch: :moon, land: :earth]

  test "actions/0 lists what a step can do" do
    assert Missions.actions() == [:launch, :land]
  end

  test "planets/0 lists the planets a step can visit" do
    assert Missions.planets() == [:earth, :moon, :mars]
  end

  test "planet_name/1 returns a planet's display name" do
    assert Missions.planet_name(:mars) == "Mars"
  end

  describe "change_mission/1" do
    test "adds and drops steps through the sort and drop params" do
      attrs = %{
        "mass" => "28801",
        "steps" => %{
          "0" => %{"action" => "launch", "planet" => "earth"},
          "1" => %{"action" => "land", "planet" => "moon"}
        },
        "steps_sort" => ["0", "1", "new"],
        "steps_drop" => ["0"]
      }

      steps = attrs |> Missions.change_mission() |> Ecto.Changeset.get_embed(:steps)

      assert [%{changes: %{action: :land, planet: :moon}}, %{changes: added}] = steps
      assert added == %{}
    end
  end

  describe "calculate_fuel/1" do
    test "returns the total and the fuel for each step" do
      assert {:ok, %{total: 51_898, steps: steps}} = calculate_fuel(@apollo_11)
      assert Enum.map(steps, &{&1.action, &1.planet}) == @apollo_11
    end

    test "returns no fuel for a mission without steps" do
      assert calculate_fuel([]) == {:ok, %{total: 0, steps: [], warnings: []}}
    end

    test "returns the changeset when the mission is invalid" do
      changeset = Missions.change_mission(%{"mass" => "0"})

      assert {:error, %Ecto.Changeset{valid?: false}} = Missions.calculate_fuel(changeset)
    end
  end

  describe "calculate_fuel/1 route warnings" do
    test "are empty for a consistent route" do
      assert warnings(@apollo_11) == []
    end

    test "allow a route to start with a landing and return to the same planet" do
      assert warnings(land: :mars, launch: :mars, land: :mars) == []
    end

    test "flag a launch from a planet the ship is not on, and still calculate" do
      assert {:ok, %{total: total, warnings: warnings}} =
               calculate_fuel(launch: :earth, land: :moon, launch: :mars)

      assert total > 0
      assert warnings == ["Step 3 (launch Mars) can't follow step 2 (land Moon)."]
    end

    test "flag two launches in a row" do
      assert warnings(launch: :earth, launch: :earth) ==
               ["Step 2 (launch Earth) can't follow step 1 (launch Earth)."]
    end

    test "flag two landings in a row" do
      assert warnings(land: :moon, land: :mars) ==
               ["Step 2 (land Mars) can't follow step 1 (land Moon)."]
    end
  end

  defp warnings(path) do
    {:ok, %{warnings: warnings}} = calculate_fuel(path)
    warnings
  end

  defp calculate_fuel(path) do
    steps = for {action, planet} <- path, do: %{action: action, planet: planet}

    %{mass: 28_801, steps: steps} |> Missions.change_mission() |> Missions.calculate_fuel()
  end
end
