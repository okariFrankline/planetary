defmodule PlanetaryWeb.MissionLiveTest do
  use PlanetaryWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  test "loads the fuel calculator", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "h1", "Interplanetary fuel calculator")
  end
end
