defmodule Planetary.Missions.PlanetTest do
  use ExUnit.Case, async: true

  alias Planetary.Missions.Planet

  test "lists the supported planets" do
    assert Planet.all() == [:earth, :moon, :mars]
  end

  test "knows each planet's gravity" do
    assert Planet.gravity(:earth) == 9.807
    assert Planet.gravity(:moon) == 1.62
    assert Planet.gravity(:mars) == 3.711
  end

  test "knows each planet's display name" do
    assert Enum.map(Planet.all(), &Planet.name/1) == ["Earth", "Moon", "Mars"]
  end

  test "knows how each planet's name reads in a sentence" do
    assert Enum.map(Planet.all(), &Planet.name_in_text/1) == ["Earth", "the Moon", "Mars"]
  end
end
