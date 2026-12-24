defmodule Planetary.Missions.FuelCalculator do
  @moduledoc """
  Calculates the fuel a ship needs to fly a path of launches and landings.
  """

  alias Planetary.Missions.Planet

  @typedoc "What the ship does at a planet."
  @type action :: :launch | :land

  @typedoc "The launches and landings of a mission, in flight order."
  @type path :: [{action(), Planet.t()}]

  @typedoc """
  A step of the path with the fuel it burns, in kg. This includes the fuel
  needed to carry that fuel, but not the fuel for any other step.
  """
  @type step :: %{action: action(), planet: Planet.t(), fuel: non_neg_integer()}

  @typedoc "The fuel for the whole path, in kg, and its steps in flight order."
  @type result :: %{total: non_neg_integer(), steps: [step()]}

  @doc """
  Returns the total fuel for `path` and the fuel for each step, in flight order.

  The path is processed from the last step to the first, because at each step
  the ship also carries the fuel for every later step.

  ## Examples

      iex> FuelCalculator.calculate(28_801, land: :earth)
      %{total: 13_447, steps: [%{action: :land, planet: :earth, fuel: 13_447}]}

  """
  @spec calculate(pos_integer(), path()) :: result()
  def calculate(equipment_mass, path) do
    List.foldr(path, %{total: 0, steps: []}, fn {action, planet}, acc ->
      fuel = fuel_for(action, equipment_mass + acc.total, Planet.gravity(planet))
      step = %{action: action, planet: planet, fuel: fuel}

      %{total: acc.total + fuel, steps: [step | acc.steps]}
    end)
  end

  # Fuel has mass too, so it needs fuel of its own until the extra is negligible.
  defp fuel_for(action, mass, gravity) do
    case base_fuel(action, mass, gravity) do
      fuel when fuel > 0 -> fuel + fuel_for(action, fuel, gravity)
      _none -> 0
    end
  end

  defp base_fuel(:launch, mass, gravity), do: floor(mass * gravity * 0.042 - 33)
  defp base_fuel(:land, mass, gravity), do: floor(mass * gravity * 0.033 - 42)
end
