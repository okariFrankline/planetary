defmodule PlanetaryWeb.Mission.IndexLiveTest do
  use PlanetaryWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  @apollo_11 [launch: :earth, land: :moon, launch: :moon, land: :earth]

  setup %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    %{view: view}
  end

  test "starts with an empty mission", %{view: view} do
    assert has_element?(view, "h1", "Interplanetary fuel calculator")
    assert has_element?(view, "#no-steps")
    refute has_element?(view, "#total-fuel")
  end

  describe "fuel results" do
    test "show the total and the fuel for each step of Apollo 11", %{view: view} do
      enter_mission(view, "28801", @apollo_11)

      assert has_element?(view, "#total-fuel", "51898")
      assert has_element?(view, "#step-1-fuel", "Launch Earth")
      assert has_element?(view, "#step-4-fuel", "Land Earth")
      assert has_element?(view, "#step-4-fuel", "13447")
    end

    test "are hidden while a step is incomplete", %{view: view} do
      enter_mission(view, "28801", land: :earth)
      add_blank_step(view, 1)

      assert has_element?(view, "#step-2")
      assert has_element?(view, "#incomplete-mission")
      refute has_element?(view, "#total-fuel")
    end
  end

  describe "steps" do
    test "update the total when added", %{view: view} do
      enter_mission(view, "28801", launch: :earth, land: :moon, launch: :moon)
      assert has_element?(view, "#total-fuel")
      refute has_element?(view, "#total-fuel", "51898")

      add_step(view, 3, {:land, :earth})

      assert has_element?(view, "#total-fuel", "51898")
    end

    test "update the total when removed", %{view: view} do
      enter_mission(view, "28801", launch: :moon, land: :earth)
      refute has_element?(view, "#total-fuel", "13447")

      remove_step(view, 0)

      refute has_element?(view, "#step-2")
      assert has_element?(view, "#total-fuel", "13447")
    end

    test "show the empty state again when the last one is removed", %{view: view} do
      enter_mission(view, "28801", land: :earth)
      refute has_element?(view, "#no-steps")

      remove_step(view, 0)

      assert has_element?(view, "#no-steps")
      refute has_element?(view, "#total-fuel")
    end
  end

  describe "invalid mass" do
    for {mass, error} <- [
          {"", "can't be blank"},
          {"0", "must be greater than 0"},
          {"abc", "must be a whole number"},
          {"1000000001", "must be less than or equal to 1000000000"}
        ] do
      test "#{inspect(mass)} shows an error and hides the total", %{view: view} do
        enter_mission(view, "28801", land: :earth)
        assert has_element?(view, "#total-fuel")

        change_form(view, %{mass: unquote(mass)})

        assert has_element?(view, "#mission-form", unquote(error))
        refute has_element?(view, "#total-fuel")
      end
    end
  end

  describe "route warnings" do
    test "are shown with the total for an inconsistent route", %{view: view} do
      enter_mission(view, "28801", land: :moon, launch: :mars)

      assert has_element?(view, "#route-warnings", "Step 2 (launch Mars)")
      assert has_element?(view, "#total-fuel")
    end

    test "are not shown for a consistent route", %{view: view} do
      enter_mission(view, "28801", @apollo_11)

      refute has_element?(view, "#route-warnings")
    end
  end

  defp enter_mission(view, mass, path) do
    change_form(view, %{mass: mass})

    for {step, index} <- Enum.with_index(path), do: add_step(view, index, step)
  end

  defp add_step(view, index, {action, planet}) do
    add_blank_step(view, index)
    change_form(view, %{steps: %{index => %{action: action, planet: planet}}})
  end

  # The add and remove buttons change the form through JavaScript, which these
  # tests don't run. Check each button's param, then send it with the form.
  defp add_blank_step(view, index) do
    assert has_element?(view, ~s|#add-step[name="mission[steps_sort][]"][value="new"]|)

    existing = Enum.to_list(0..(index - 1)//1)
    render_change(mission_form(view), mission: %{steps_sort: existing ++ ["new"]})
  end

  defp remove_step(view, index) do
    button = "#remove-step-#{index + 1}"
    assert has_element?(view, ~s|#{button}[name="mission[steps_drop][]"][value="#{index}"]|)

    render_change(mission_form(view), mission: %{steps_drop: [index]})
  end

  # Fails if the page doesn't render the given fields.
  defp change_form(view, params), do: view |> mission_form(params) |> render_change()

  defp mission_form(view, params \\ %{}), do: form(view, "#mission-form", mission: params)
end
