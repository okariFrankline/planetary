defmodule Planetary.Missions.Planet do
  @moduledoc """
  The planets a mission can visit. The Moon counts as one here.

  This is the single source of truth: support a new planet by adding it to
  `@planets`.
  """

  @type t :: :earth | :moon | :mars

  @planets [
    earth: %{name: "Earth", gravity: 9.807},
    moon: %{name: "Moon", gravity: 1.62},
    mars: %{name: "Mars", gravity: 3.711}
  ]

  @spec all() :: [t()]
  def all, do: Keyword.keys(@planets)

  @spec name(t()) :: String.t()
  def name(planet), do: Keyword.fetch!(@planets, planet).name

  @doc "Surface gravity in m/s²."
  @spec gravity(t()) :: float()
  def gravity(planet), do: Keyword.fetch!(@planets, planet).gravity
end
