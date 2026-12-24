defmodule PlanetaryWeb.Mission.Components do
  @moduledoc """
  Function components for the mission page.
  """

  use PlanetaryWeb, :html

  alias Planetary.Missions

  @doc "Invites the user to add the first step."
  def no_steps(assigns) do
    ~H"""
    <p
      id="no-steps"
      class="rounded-box border border-dashed border-base-300 p-6 text-center text-base-content/70"
    >
      No steps yet. Add a launch or a landing to start planning your flight.
    </p>
    """
  end

  @doc "Renders the inputs for one step of the flight path."
  attr :step, Phoenix.HTML.Form, required: true
  attr :sort_name, :string, required: true, doc: "the name of the form's sort param"
  attr :drop_name, :string, required: true, doc: "the name of the form's drop param"

  def step_row(assigns) do
    assigns = assign(assigns, :number, assigns.step.index + 1)

    ~H"""
    <fieldset id={"step-#{@number}"} class="rounded-box border border-base-300 px-4 pb-2">
      <legend class="px-2 text-sm font-medium">Step {@number}</legend>
      <input type="hidden" name={@sort_name} value={@step.index} />

      <div class="grid gap-x-4 sm:grid-cols-[1fr_1fr_auto]">
        <.input
          field={@step[:action]}
          type="select"
          label="Action"
          prompt="Choose an action"
          options={Enum.map(Missions.actions(), &{action_label(&1), &1})}
        />
        <.input
          field={@step[:planet]}
          type="select"
          label="Planet"
          prompt="Choose a planet"
          options={Enum.map(Missions.planets(), &{Missions.planet_name(&1), &1})}
        />
        <.button
          id={"remove-step-#{@number}"}
          type="button"
          name={@drop_name}
          value={@step.index}
          phx-click={JS.dispatch("change")}
          aria-label={"Remove step #{@number}"}
          class="btn btn-ghost mb-2 sm:mt-7"
        >
          <.icon name="hero-trash" class="size-4" /> Remove
        </.button>
      </div>
    </fieldset>
    """
  end

  @doc "Renders the total fuel, any route warnings and the fuel for each step."
  attr :fuel, :map, required: true, doc: "the fuel plan from `Planetary.Missions`"

  def fuel_results(assigns) do
    ~H"""
    <section class="space-y-4" aria-labelledby="results-title">
      <div class="rounded-box bg-base-200 p-6 text-center">
        <h2 id="results-title" class="font-semibold">Total fuel</h2>
        <p id="total-fuel" class="text-4xl font-bold">{@fuel.total} kg</p>
      </div>

      <div :if={@fuel.warnings != []} id="route-warnings" class="alert alert-warning">
        <.icon name="hero-exclamation-triangle" class="size-5" />
        <div>
          <p class="font-semibold">Check your route</p>
          <p :for={warning <- @fuel.warnings}>{warning}</p>
        </div>
      </div>

      <ol id="step-fuel" class="divide-y divide-base-300">
        <li
          :for={{step, number} <- Enum.with_index(@fuel.steps, 1)}
          id={"step-#{number}-fuel"}
          class="flex justify-between py-2"
        >
          <span>{number}. {action_label(step.action)} {Missions.planet_name(step.planet)}</span>
          <span class="font-medium">{step.fuel} kg</span>
        </li>
      </ol>
    </section>
    """
  end

  defp action_label(action), do: Phoenix.Naming.humanize(action)
end
