defmodule PlanetaryWeb.Mission.IndexLiveTest do
  use PlanetaryWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  @apollo_11 [launch: :earth, land: :moon, launch: :moon, land: :earth]

  setup %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    %{view: view}
  end

  describe "an empty mission" do
    test "asks for the weight before the route", %{view: view} do
      assert has_element?(view, "h1", "How much fuel does your mission need?")
      assert has_element?(view, "#fuel-needed", "Enter the equipment weight")
      assert has_element?(view, "#route-locked", "Enter the equipment weight first")
      refute has_element?(view, "#next-step")
      refute has_element?(view, "#total-fuel")
      refute has_element?(view, "#summary")
    end
  end

  describe "fuel" do
    test "is shown for each step and in total", %{view: view} do
      enter_mission(view, "28801", @apollo_11)

      assert has_element?(view, "#step-1-fuel", "32,988 kg of fuel for this launch")
      assert has_element?(view, "#step-2-fuel", "2,462 kg of fuel for this landing")
      assert has_element?(view, "#step-3-fuel", "3,001 kg of fuel for this launch")
      assert has_element?(view, "#step-4-fuel", "13,447 kg of fuel for this landing")
      assert has_element?(view, "#fuel-needed", "for all 4 steps")
      assert has_element?(view, "#total-fuel", "51,898 kg")
    end

    test "is added to the equipment in the summary", %{view: view} do
      enter_mission(view, "28801", @apollo_11)

      assert has_element?(view, "#equipment-weight", "28,801 kg")
      assert has_element?(view, "#fuel-weight", "51,898 kg")
      assert has_element?(view, "#total-weight", "80,699 kg")
      assert has_element?(view, "#summary", "Total launch weight")
    end

    test "is calculated for a landing on its own", %{view: view} do
      enter_mission(view, "28801", land: :earth)

      assert has_element?(view, "#total-fuel", "13,447 kg")
      assert has_element?(view, "#fuel-needed", "for 1 step")
      assert has_element?(view, "#summary", "Total starting weight")
    end

    test "waits for a step", %{view: view} do
      enter_weight(view, "28801")

      assert has_element?(view, "#fuel-needed", "Add the first step")
      refute has_element?(view, "#total-fuel")
    end
  end

  describe "the weight" do
    test "can have thousands separators, which stay as typed", %{view: view} do
      enter_mission(view, "28,801", land: :earth)

      assert has_element?(view, "#total-fuel", "13,447 kg")
      assert has_element?(view, ~s|input[name="mission[mass]"][value="28,801"]|)
    end

    test "shows no error until it is typed", %{view: view} do
      refute has_element?(view, "#mass-error")
    end

    for {mass, error} <- [
          {"", "can't be blank"},
          {"0", "must be greater than 0"},
          {"abc", "must be a whole number"},
          {"28,80", "must be a whole number"},
          {"1.5", "must be a whole number"},
          {"1000000001", "must be less than or equal to 1000000000"}
        ] do
      test "#{inspect(mass)} shows an error and hides the total", %{view: view} do
        enter_mission(view, "28801", land: :earth)
        assert has_element?(view, "#total-fuel")

        enter_weight(view, unquote(mass))

        assert has_element?(view, "#mass-error", unquote(error))
        refute has_element?(view, "#total-fuel")
        assert path(view) == [land: :earth]
      end
    end
  end

  describe "the route" do
    test "opens once there is a valid weight", %{view: view} do
      enter_weight(view, "0")
      assert has_element?(view, "#route-locked")

      enter_weight(view, "28801")
      refute has_element?(view, "#route-locked")
      assert has_element?(view, "#next-step", "Where does the ship launch from?")
    end

    test "is kept but locked while the weight is invalid", %{view: view} do
      enter_mission(view, "28801", @apollo_11)
      click(view, "#step-2")

      enter_weight(view, "")

      assert path(view) == @apollo_11
      assert has_element?(view, "#step-2[disabled]")
      assert has_element?(view, "#route-locked", "to keep planning your route")
      refute has_element?(view, "#remove-step-2")

      enter_weight(view, "28801")

      assert path(view) == @apollo_11
      refute has_element?(view, "#step-2[disabled]")
      assert has_element?(view, "#total-fuel", "51,898 kg")
    end

    test "can't be changed without a weight by a client that skips the page", %{view: view} do
      render_click(view, "add", %{"action" => "launch", "planet" => "earth"})

      assert path(view) == []
    end
  end

  describe "adding a step" do
    setup %{view: view} do
      enter_weight(view, "28801")
      :ok
    end

    test "asks where to land after a launch", %{view: view} do
      add_planet(view, :earth)
      assert has_element?(view, "#next-step", "Where does it land?")

      add_planet(view, :moon)
      assert path(view) == [launch: :earth, land: :moon]
    end

    test "suggests a launch from the same planet after a landing", %{view: view} do
      add_step(view, {:land, :moon})
      assert has_element?(view, "#suggested-step", "Add launch from the Moon")

      click(view, "#suggested-step")
      assert path(view) == [land: :moon, launch: :moon]
    end

    test "can be cancelled", %{view: view} do
      assert has_element?(view, "#other-step", "Choose different action")

      click(view, "#other-step")
      click(view, "#cancel-step")

      assert path(view) == []
      assert has_element?(view, "#other-step")
    end
  end

  describe "editing a step" do
    setup %{view: view} do
      enter_mission(view, "28801", @apollo_11)
    end

    test "changes its planet and keeps it open", %{view: view} do
      click(view, "#step-2")
      assert has_element?(view, ~s|#step-2[aria-expanded="true"]|)

      assert has_element?(view, "legend", "Change planet")
      assert has_element?(view, "#choose-moon[checked]")

      choose(view, "planet", :mars)

      assert path(view) == [launch: :earth, land: :mars, launch: :moon, land: :earth]
      assert has_element?(view, ~s|#step-2[aria-expanded="true"]|)
      assert has_element?(view, "#choose-mars[checked]")
      refute has_element?(view, "#choose-moon[checked]")
    end

    test "changes its action and keeps it open", %{view: view} do
      click(view, "#step-1")
      assert has_element?(view, "legend", "Change action")
      assert has_element?(view, "#choose-launch[checked]")

      choose(view, "action", :land)

      assert path(view) == [land: :earth, land: :moon, launch: :moon, land: :earth]
      assert has_element?(view, ~s|#step-1[aria-expanded="true"]|)
      assert has_element?(view, "#choose-land[checked]")
      refute has_element?(view, "#choose-launch[checked]")
    end

    test "opens one step at a time, and closes it when selected again", %{view: view} do
      click(view, "#step-1")
      click(view, "#step-2")
      assert has_element?(view, ~s|#step-1[aria-expanded="false"]|)
      assert has_element?(view, ~s|#step-2[aria-expanded="true"]|)

      click(view, "#step-2")
      refute has_element?(view, ~s|[aria-expanded="true"]|)
    end

    test "removes it and checks the route again", %{view: view} do
      click(view, "#remove-step-2")

      assert path(view) == [launch: :earth, launch: :moon, land: :earth]
      assert has_element?(view, "#step-2-warning")
    end
  end

  test "removing the last step leaves an empty route", %{view: view} do
    enter_mission(view, "28801", land: :earth)

    click(view, "#remove-step-1")
    enter_weight(view, "28802")

    assert path(view) == []
    assert has_element?(view, "#fuel-needed", "Add the first step")
  end

  describe "route warnings" do
    test "are not shown for a consistent route", %{view: view} do
      enter_mission(view, "28801", @apollo_11)

      refute has_element?(view, "[id$=-warning]")
      refute has_element?(view, "#route-problems")
    end

    test "are shown under the step, with the fuel", %{view: view} do
      enter_mission(view, "28801", land: :moon, launch: :mars)

      assert has_element?(view, "#step-2-warning", "so it can't launch from Mars")
      assert has_element?(view, "#route-problems", "1 problem.")
      assert has_element?(view, "#total-fuel")
    end

    test "are counted", %{view: view} do
      enter_mission(view, "28801", land: :moon, launch: :mars, launch: :earth)

      assert has_element?(view, "#route-problems", "2 problems.")
    end

    for {name, path, label, fixed} <- [
          {"a launch from another planet", [land: :moon, launch: :mars],
           "Change to launch from the Moon", [land: :moon, launch: :moon]},
          {"two landings in a row", [land: :moon, land: :mars], "Add a launch from the Moon",
           [land: :moon, launch: :moon, land: :mars]},
          {"two launches in a row", [launch: :earth, launch: :mars], "Add a landing on Mars",
           [launch: :earth, land: :mars, launch: :mars]}
        ] do
      test "offer a fix for #{name}", %{view: view} do
        enter_mission(view, "28801", unquote(path))
        assert has_element?(view, "#fix-step-2", unquote(label))

        click(view, "#fix-step-2")

        assert path(view) == unquote(fixed)
        refute has_element?(view, "[id$=-warning]")
      end
    end
  end

  test "ignores a planet that doesn't exist", %{view: view} do
    enter_mission(view, "28801", land: :earth)

    render_click(view, "add", %{"action" => "launch", "planet" => "pluto"})

    assert path(view) == [land: :earth]
  end

  defp enter_mission(view, mass, path) do
    enter_weight(view, mass)
    Enum.each(path, &add_step(view, &1))
  end

  defp enter_weight(view, mass) do
    view
    |> form("#mission-form", mission: %{mass: mass})
    |> render_change()
  end

  # Adds any step, including one that makes the route inconsistent.
  defp add_step(view, {action, planet}) do
    click(view, "#other-step")
    choose(view, "action", action)
    add_planet(view, planet)
  end

  defp add_planet(view, planet) do
    view
    |> element("#next-#{planet}")
    |> render_change()
  end

  defp choose(view, name, value) do
    view
    |> element("#choose-#{value}")
    |> render_change(%{name => to_string(value)})
  end

  defp click(view, selector) do
    view
    |> element(selector)
    |> render_click()
  end

  # Reads the route from the hidden inputs, which are what the form sends.
  defp path(view) do
    html =
      view
      |> render()
      |> LazyHTML.from_fragment()

    Enum.zip(hidden_values(html, "action"), hidden_values(html, "planet"))
  end

  defp hidden_values(html, field) do
    html
    |> LazyHTML.query(~s|input[type="hidden"][name$="[#{field}]"]|)
    |> LazyHTML.attribute("value")
    |> Enum.map(&String.to_existing_atom/1)
  end
end
