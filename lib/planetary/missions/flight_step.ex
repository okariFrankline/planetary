defmodule Planetary.Missions.FlightStep do
  @moduledoc """
  A single launch from, or landing on, a planet.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias Planetary.Missions.FuelCalculator
  alias Planetary.Missions.Planet

  @type t :: %__MODULE__{action: FuelCalculator.action() | nil, planet: Planet.t() | nil}

  @primary_key false
  embedded_schema do
    field :action, Ecto.Enum, values: [:launch, :land]
    field :planet, Ecto.Enum, values: Planet.all()
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(step, attrs) do
    step
    |> cast(attrs, [:action, :planet])
    |> validate_required([:action, :planet])
  end
end
