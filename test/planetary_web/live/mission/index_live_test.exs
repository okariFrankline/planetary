defmodule PlanetaryWeb.Mission.IndexLiveTest do
  use PlanetaryWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  test "loads an empty mission", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "h1", "Interplanetary fuel calculator")
    assert has_element?(view, "#mission-form")
    assert has_element?(view, "#no-steps")
    refute has_element?(view, "#total-fuel")
  end
end
