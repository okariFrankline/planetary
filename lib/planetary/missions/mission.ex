defmodule Planetary.Missions.Mission do
  @moduledoc """
  The equipment mass of a ship, in kg, and the steps it flies.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias Planetary.Missions.FlightStep

  @type t :: %__MODULE__{mass: pos_integer() | nil, steps: [FlightStep.t()]}

  # Integers have no upper bound but floats do, so an unlimited mass could
  # overflow the fuel formula.
  @max_mass 1_000_000_000

  @primary_key false
  embedded_schema do
    field :mass, :integer
    embeds_many :steps, FlightStep
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(mission, attrs) do
    mission
    |> cast(attrs, [:mass], message: fn _field, _meta -> "must be a whole number" end)
    |> validate_required([:mass])
    |> validate_number(:mass, greater_than: 0, less_than_or_equal_to: @max_mass)
    |> cast_embed(:steps, sort_param: :steps_sort, drop_param: :steps_drop)
  end
end
