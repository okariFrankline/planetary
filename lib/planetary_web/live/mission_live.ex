defmodule PlanetaryWeb.MissionLive do
  use PlanetaryWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, :page_title, "Fuel calculator")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.header>Interplanetary fuel calculator</.header>
    </Layouts.app>
    """
  end
end
