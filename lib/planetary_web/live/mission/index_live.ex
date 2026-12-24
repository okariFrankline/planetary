defmodule PlanetaryWeb.Mission.IndexLive do
  @moduledoc """
  The mission form, with the fuel recalculated on every change.
  """

  use PlanetaryWeb, :live_view

  import PlanetaryWeb.Mission.Components

  alias Planetary.Missions

  @impl true
  def mount(_params, _session, socket) do
    {:ok, socket |> assign(:page_title, "Fuel calculator") |> assign_mission(%{})}
  end

  @impl true
  def handle_event("validate", %{"mission" => params}, socket) do
    {:noreply, assign_mission(socket, params)}
  end

  defp assign_mission(socket, params) do
    changeset = Missions.change_mission(params)

    fuel =
      case Missions.calculate_fuel(changeset) do
        {:ok, fuel} -> fuel
        {:error, _changeset} -> nil
      end

    socket
    |> assign(:form, to_form(changeset, action: :validate))
    |> assign(:no_steps?, Ecto.Changeset.get_field(changeset, :steps) == [])
    |> assign(:fuel, fuel)
  end
end
