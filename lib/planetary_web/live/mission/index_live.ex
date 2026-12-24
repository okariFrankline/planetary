defmodule PlanetaryWeb.Mission.IndexLive do
  @moduledoc """
  The mission form, with the fuel recalculated on every change.

  The route can only be planned once there is a valid weight.

  The form's params are the source of truth. Typing sends them, and clicking a
  step rewrites the steps in them, so both go through the same validation.
  """

  use PlanetaryWeb, :live_view

  import PlanetaryWeb.Mission.Components

  alias Planetary.Missions

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Fuel calculator")
     |> assign(:editing, nil)
     |> assign_mission(%{})}
  end

  @impl true
  def handle_event("validate", %{"mission" => params}, socket) do
    {:noreply, assign_mission(socket, params)}
  end

  def handle_event("edit", %{"index" => index}, socket) do
    editing = if socket.assigns.editing != {:step, index}, do: {:step, index}

    {:noreply, assign(socket, :editing, editing)}
  end

  def handle_event("other", %{"action" => action}, socket) do
    {:noreply, assign(socket, :editing, {:new, action})}
  end

  def handle_event("cancel", _params, socket) do
    {:noreply, assign(socket, :editing, nil)}
  end

  def handle_event("choose", choice, socket) do
    {:noreply, choose(socket, socket.assigns.editing, choice)}
  end

  def handle_event("add", %{"action" => action, "planet" => planet}, socket) do
    {:noreply,
     socket
     |> assign(:editing, nil)
     |> add_step({action, planet})}
  end

  def handle_event("remove", %{"index" => index}, socket) do
    {:noreply,
     socket
     |> assign(:editing, nil)
     |> update_steps(&List.delete_at(&1, index))}
  end

  def handle_event("fix", %{"step" => number}, socket) do
    warning = Enum.find(socket.assigns.warnings, &(&1.step == number))

    {:noreply,
     socket
     |> assign(:editing, nil)
     |> update_steps(&apply_fix(&1, warning))}
  end

  defp choose(socket, {:step, index}, %{"action" => action}) do
    update_steps(socket, &List.update_at(&1, index, fn {_, planet} -> {action, planet} end))
  end

  defp choose(socket, {:step, index}, %{"planet" => planet}) do
    socket
    |> assign(:editing, nil)
    |> update_steps(&List.update_at(&1, index, fn {action, _} -> {action, planet} end))
  end

  defp choose(socket, {:new, _action}, %{"action" => action}) do
    assign(socket, :editing, {:new, action})
  end

  defp choose(socket, {:new, action}, %{"planet" => planet}) do
    socket
    |> assign(:editing, nil)
    |> add_step({action, planet})
  end

  # A second click can arrive after the first one has closed the choices.
  defp choose(socket, nil, _choice), do: socket

  defp apply_fix(steps, %{step: number, fix: {:change_planet, planet}}) do
    List.update_at(steps, number - 1, fn {action, _} -> {action, planet} end)
  end

  defp apply_fix(steps, %{step: number, fix: {:insert, action, planet}}) do
    List.insert_at(steps, number - 1, {action, planet})
  end

  # The warning may already be gone if the button was clicked twice.
  defp apply_fix(steps, nil), do: steps

  defp add_step(socket, step), do: update_steps(socket, &(&1 ++ [step]))

  # The page disables the route without a weight, but a client can still send it.
  defp update_steps(%{assigns: %{weight?: false}} = socket, _fun), do: socket

  defp update_steps(socket, fun) do
    steps =
      socket.assigns.steps
      |> Enum.map(&{&1.action, &1.planet})
      |> fun.()

    assign_mission(socket, Map.put(socket.assigns.params, "steps", step_params(steps)))
  end

  defp step_params(steps) do
    for {action, planet} <- steps, do: %{"action" => action, "planet" => planet}
  end

  defp assign_mission(socket, params) do
    changeset =
      params
      |> remove_separators()
      |> Missions.change_mission()

    steps = known_steps(changeset)

    fuel =
      case Missions.calculate_fuel(changeset) do
        {:ok, fuel} -> fuel
        {:error, _changeset} -> nil
      end

    socket
    |> assign(:params, params)
    |> assign(:form, to_form(changeset, action: :validate))
    |> assign(:weight?, not Keyword.has_key?(changeset.errors, :mass))
    |> assign(:mass, Ecto.Changeset.get_field(changeset, :mass))
    |> assign(:steps, steps)
    |> assign(:fuel, if(steps != [], do: fuel))
    |> assign(:warnings, if(fuel, do: fuel.warnings, else: []))
  end

  # Only accepts commas between thousands, so that a typo such as "28,80" is an
  # error and not a different weight.
  defp remove_separators(%{"mass" => mass} = params) when is_binary(mass) do
    mass = String.trim(mass)

    if mass =~ ~r/\A\d{1,3}(,\d{3})+\z/ do
      %{params | "mass" => String.replace(mass, ",", "")}
    else
      %{params | "mass" => mass}
    end
  end

  defp remove_separators(params), do: params

  # The page only offers known actions and planets, but a client can send others.
  defp known_steps(changeset) do
    changeset
    |> Ecto.Changeset.get_field(:steps)
    |> Enum.filter(&(&1.action && &1.planet))
  end
end
