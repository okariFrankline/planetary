defmodule Planetary.Missions.MissionTest do
  use ExUnit.Case, async: true

  alias Planetary.Missions.FlightStep
  alias Planetary.Missions.Mission

  describe "mass" do
    test "accepts whole numbers up to the limit" do
      for mass <- ["1", "28801", "1000000000"] do
        assert errors_on(%{"mass" => mass}) == %{}
      end
    end

    test "is required" do
      assert errors_on(%{"mass" => ""}) == %{mass: ["can't be blank"]}
    end

    test "must be greater than zero" do
      for mass <- ["0", "-1"] do
        assert errors_on(%{"mass" => mass}) == %{mass: ["must be greater than 0"]}
      end
    end

    test "must be a whole number" do
      for mass <- ["abc", "12kg", "1.5"] do
        assert errors_on(%{"mass" => mass}) == %{mass: ["must be a whole number"]}
      end
    end

    test "must not exceed the limit" do
      assert errors_on(%{"mass" => "1000000001"}) ==
               %{mass: ["must be less than or equal to 1000000000"]}
    end

    test "is rejected when it has too many digits for Ecto to cast" do
      assert errors_on(%{"mass" => String.duplicate("9", 400)}) ==
               %{mass: ["must be a whole number"]}
    end
  end

  describe "steps" do
    test "accept known actions and planets" do
      changeset = changeset_with_step(%{"action" => "launch", "planet" => "earth"})

      assert %Mission{steps: [%FlightStep{action: :launch, planet: :earth}]} =
               Ecto.Changeset.apply_action!(changeset, :validate)
    end

    test "require an action and a planet" do
      assert step_errors(%{}) == %{action: ["can't be blank"], planet: ["can't be blank"]}
    end

    test "reject an unknown action" do
      assert step_errors(%{"action" => "orbit", "planet" => "earth"}) ==
               %{action: ["is invalid"]}
    end

    test "reject an unknown planet" do
      assert step_errors(%{"action" => "land", "planet" => "pluto"}) ==
               %{planet: ["is invalid"]}
    end
  end

  defp changeset_with_step(step) do
    Mission.changeset(%Mission{}, %{"mass" => "28801", "steps" => %{"0" => step}})
  end

  defp step_errors(step) do
    %{steps: [errors]} = step |> changeset_with_step() |> interpolate_errors()
    errors
  end

  defp errors_on(attrs), do: %Mission{} |> Mission.changeset(attrs) |> interpolate_errors()

  defp interpolate_errors(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {message, opts} ->
      Enum.reduce(opts, message, fn {key, value}, acc ->
        String.replace(acc, "%{#{key}}", fn _ -> to_string(value) end)
      end)
    end)
  end
end
