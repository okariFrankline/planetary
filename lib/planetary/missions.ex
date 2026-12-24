defmodule Planetary.Missions do
  @moduledoc """
  Plans missions and calculates the fuel they need.

  This is the only module the web layer should call.
  """

  alias Planetary.Missions.FuelCalculator
  alias Planetary.Missions.Mission
  alias Planetary.Missions.Planet

  @typedoc "The fuel for a mission, with a warning for each inconsistent step."
  @type fuel_plan :: %{
          total: non_neg_integer(),
          steps: [FuelCalculator.step()],
          warnings: [String.t()]
        }

  @doc "Returns a changeset for a mission, for use in forms."
  @spec change_mission(map()) :: Ecto.Changeset.t()
  def change_mission(attrs \\ %{}), do: Mission.changeset(%Mission{}, attrs)

  @doc """
  Calculates the fuel for the mission in `changeset`.

  A physically inconsistent route is still calculated, and is reported in
  `warnings`.
  """
  @spec calculate_fuel(Ecto.Changeset.t()) :: {:ok, fuel_plan()} | {:error, Ecto.Changeset.t()}
  def calculate_fuel(changeset) do
    with {:ok, mission} <- Ecto.Changeset.apply_action(changeset, :validate) do
      path = Enum.map(mission.steps, &{&1.action, &1.planet})
      fuel = FuelCalculator.calculate(mission.mass, path)

      {:ok, Map.put(fuel, :warnings, route_warnings(path))}
    end
  end

  defp route_warnings(path) do
    path
    |> number_steps()
    |> pair_consecutive_steps()
    |> reject_consistent_pairs()
    |> Enum.map(&inconsistency_warning/1)
  end

  defp number_steps(path), do: Enum.with_index(path, 1)

  defp pair_consecutive_steps(steps), do: Enum.chunk_every(steps, 2, 1, :discard)

  defp reject_consistent_pairs(pairs) do
    Enum.reject(pairs, fn [{previous, _}, {next, _}] -> can_follow?(previous, next) end)
  end

  defp inconsistency_warning([previous, next]) do
    "Step #{describe(next)} can't follow step #{describe(previous)}."
  end

  defp can_follow?({:launch, _from}, {:land, _on}), do: true
  defp can_follow?({:land, planet}, {:launch, planet}), do: true
  defp can_follow?(_previous, _next), do: false

  defp describe({{action, planet}, number}), do: "#{number} (#{action} #{Planet.name(planet)})"
end
