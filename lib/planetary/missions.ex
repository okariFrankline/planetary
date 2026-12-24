defmodule Planetary.Missions do
  @moduledoc """
  Plans missions and calculates the fuel they need.

  This is the only module the web layer should call.
  """

  alias Planetary.Missions.FlightStep
  alias Planetary.Missions.FuelCalculator
  alias Planetary.Missions.Mission
  alias Planetary.Missions.Planet

  @typedoc "A change that makes an inconsistent step follow from the one before it."
  @type fix ::
          {:change_planet, Planet.t()}
          | {:insert, FuelCalculator.action(), Planet.t()}

  @typedoc "Why a step can't follow the one before it. Steps are numbered from 1."
  @type warning :: %{step: pos_integer(), message: String.t(), fix: fix()}

  @typedoc "The fuel for a mission, with a warning for each inconsistent step."
  @type fuel_plan :: %{
          total: non_neg_integer(),
          steps: [FuelCalculator.step()],
          warnings: [warning()]
        }

  @doc "Lists the actions a step can take."
  @spec actions() :: [FuelCalculator.action()]
  def actions, do: Ecto.Enum.values(FlightStep, :action)

  @doc "Lists the planets a step can visit."
  @spec planets() :: [Planet.t()]
  defdelegate planets, to: Planet, as: :all

  @doc "Returns the display name of a planet."
  @spec planet_name(Planet.t()) :: String.t()
  defdelegate planet_name(planet), to: Planet, as: :name

  @doc "Returns a planet's name as it reads in a sentence, such as \"the Moon\"."
  @spec planet_name_in_text(Planet.t()) :: String.t()
  defdelegate planet_name_in_text(planet), to: Planet, as: :name_in_text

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

  defp can_follow?({:launch, _from}, {:land, _on}), do: true
  defp can_follow?({:land, planet}, {:launch, planet}), do: true
  defp can_follow?(_previous, _next), do: false

  defp inconsistency_warning([{previous, _}, {next, number}]) do
    {message, fix} = explain(previous, next)

    %{step: number, message: message, fix: fix}
  end

  defp explain({:land, current}, {:launch, other}) do
    {"The ship is on #{planet_name_in_text(current)}, " <>
       "so it can't launch from #{planet_name_in_text(other)}.", {:change_planet, current}}
  end

  defp explain({:land, current}, {:land, next}) do
    {"The ship is already on #{planet_name_in_text(current)}. " <>
       "It has to launch before it can land on #{planet_name_in_text(next)}.",
     {:insert, :launch, current}}
  end

  defp explain({:launch, previous}, {:launch, next}) do
    {"The ship has already launched from #{planet_name_in_text(previous)}. " <>
       "It has to land before it can launch from #{planet_name_in_text(next)}.",
     {:insert, :land, next}}
  end
end
