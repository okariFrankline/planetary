defmodule PlanetaryWeb.Mission.Components do
  @moduledoc """
  Function components for the mission page.
  """

  use PlanetaryWeb, :html

  alias Planetary.Missions
  alias Planetary.Missions.FlightStep

  @doc "Renders the input for the weight of the equipment."
  attr :field, Phoenix.HTML.FormField, required: true
  attr :value, :string, required: true, doc: "the weight as it was typed"

  def weight_input(assigns) do
    errors = if used_input?(assigns.field), do: assigns.field.errors, else: []
    assigns = assign(assigns, :errors, Enum.map(errors, &translate_error/1))

    ~H"""
    <div>
      <label for={@field.id} class="text-base-content/75">Equipment weight, without fuel</label>
      <div class="flex max-w-64 items-baseline gap-2 border-b-2 border-primary focus-within:shadow-[0_2px_0_var(--color-primary)]">
        <input
          type="text"
          id={@field.id}
          name={@field.name}
          value={@value}
          inputmode="numeric"
          autocomplete="off"
          placeholder="e.g. 28,801"
          aria-invalid={@errors != [] && "true"}
          aria-describedby={@errors != [] && "mass-error"}
          class="w-full min-w-0 py-1.5 text-[1.75rem] font-semibold tabular-nums outline-none placeholder:font-normal placeholder:text-base-content/65"
        />
        <span>kg</span>
      </div>
      <p :if={@errors != []} id="mass-error" class="mt-1.5 text-[0.9375rem] text-error">
        The weight {Enum.join(@errors, " and ")}.
      </p>
    </div>
    """
  end

  @doc "Renders one step of the route, with its choices when it is open."
  attr :step, FlightStep, required: true
  attr :index, :integer, required: true
  attr :fuel, :integer, required: true, doc: "nil until the fuel can be calculated"
  attr :warning, :map, required: true, doc: "nil if the step follows from the one before it"
  attr :open?, :boolean, required: true
  attr :disabled, :boolean, required: true

  def step(assigns) do
    assigns = assign(assigns, :id, "step-#{assigns.index + 1}")

    ~H"""
    <li class="relative pb-3 pl-11 before:absolute before:top-11 before:bottom-0 before:left-[1.0625rem] before:w-0.5 before:-translate-x-1/2 before:bg-base-300 sm:pl-13 sm:before:left-5">
      <input type="hidden" name={"mission[steps][#{@index}][action]"} value={@step.action} />
      <input type="hidden" name={"mission[steps][#{@index}][planet]"} value={@step.planet} />

      <.marker class={marker_class(@step.action)}><.action_icon action={@step.action} /></.marker>

      <button
        type="button"
        id={@id}
        phx-click={JS.push("edit", value: %{index: @index})}
        aria-expanded={to_string(@open?)}
        disabled={@disabled}
        class="-ml-2.5 grid min-h-11 cursor-pointer grid-cols-[7.8rem_0.6875rem_3.1rem_auto] items-center gap-x-2 rounded-lg px-2.5 text-left text-[1.0625rem] font-semibold -outline-offset-2 enabled:hover:bg-base-200 disabled:cursor-not-allowed sm:grid-cols-[8.4rem_0.6875rem_3.25rem_auto] sm:text-lg"
      >
        <span class={["whitespace-nowrap", action_class(@step.action)]}>
          {action_label(@step.action)}
        </span>
        <.planet_dot planet={@step.planet} />
        <span>{Missions.planet_name(@step.planet)}</span>
        <.icon name="hero-chevron-down-micro" class={["size-4 opacity-70", @open? && "rotate-180"]} />
      </button>

      <p
        :if={@fuel}
        id={"#{@id}-fuel"}
        class="-mt-1.5 text-[0.9375rem] text-base-content/75"
      >
        <span class="font-medium text-base-content tabular-nums">{kg(@fuel)}</span>
        of fuel for this {action_noun(@step.action)}
      </p>

      <div :if={@open?} class="space-y-2 pt-3">
        <.radio_group
          legend="Change action"
          name="action"
          options={action_options()}
          selected={@step.action}
        />
        <.radio_group
          legend="Change planet"
          name="planet"
          options={planet_options()}
          selected={@step.planet}
        />
      </div>

      <button
        :if={!@disabled}
        type="button"
        id={"remove-#{@id}"}
        phx-click={JS.push("remove", value: %{index: @index}) |> JS.focus(to: "#next-step")}
        aria-label={"Remove step #{@index + 1}"}
        class="-ml-2.5 min-h-10 cursor-pointer rounded-lg px-2.5 text-[0.9375rem] text-error underline underline-offset-4 hover:bg-base-200"
      >
        Remove
      </button>

      <div
        :if={@warning}
        id={"#{@id}-warning"}
        class="mb-2 rounded-xl border border-warning-content/40 bg-warning px-3.5 pt-2.5 pb-1 text-warning-content"
      >
        <p>{@warning.message}</p>
        <button
          type="button"
          id={"fix-#{@id}"}
          phx-click={JS.push("fix", value: %{step: @warning.step}) |> JS.focus(to: "##{@id}")}
          class="min-h-10 cursor-pointer text-left font-semibold underline underline-offset-4"
        >
          {fix_label(@warning.fix)}
        </button>
      </div>
    </li>
    """
  end

  @doc "Takes the place of the next step while there is no valid weight."
  attr :started?, :boolean, required: true, doc: "whether the route has any steps"

  def route_locked(assigns) do
    ~H"""
    <p id="route-locked" class="flex min-h-11 items-center gap-3 text-base-content/75">
      <span
        aria-hidden="true"
        class="grid size-8.5 shrink-0 place-items-center rounded-full bg-base-200 sm:size-10"
      >
        <.icon name="hero-lock-closed" class="size-4.5" />
      </span>
      {if @started?,
        do: "Enter a valid equipment weight to keep planning your route.",
        else: "Enter the equipment weight first, then plan your route."}
    </p>
    """
  end

  @doc """
  Renders the end of the route, which offers the step that makes sense next.

  It goes after the list of steps, not in it, so that it keeps the keyboard focus
  when a step is added.
  """
  attr :previous, :any, required: true, doc: "the last step, or nil if there are none"
  attr :editing, :any, required: true

  def next_step(assigns) do
    ~H"""
    <div id="next-step" tabindex="-1" class="relative pl-11 outline-none sm:pl-13">
      <.marker class="border-2 border-dashed border-base-content/50 text-base-content/75">
        <.icon name="hero-plus" class="size-5" />
      </.marker>
      <.next_step_choices previous={@previous} editing={@editing} />
    </div>
    """
  end

  defp next_step_choices(%{editing: {:new, action}} = assigns) do
    assigns = assign(assigns, :action, action)

    ~H"""
    <div class="space-y-2 pt-1 pb-2">
      <.radio_group
        legend="Choose action"
        name="action"
        options={action_options()}
        selected={@action}
      />
      <.planet_to_add legend="Choose planet" action={@action} />
      <button
        type="button"
        id="cancel-step"
        phx-click={JS.push("cancel") |> JS.focus(to: "#next-step")}
        class={[choice_class(), "-ml-2.5 text-base-content/75"]}
      >
        Cancel
      </button>
    </div>
    """
  end

  defp next_step_choices(%{previous: %{action: :land}} = assigns) do
    ~H"""
    <div class="-ml-2.5 flex flex-wrap gap-1">
      <button
        type="button"
        id="suggested-step"
        phx-click={add_step(:launch, @previous.planet)}
        class={[choice_class(), "font-semibold text-primary"]}
      >
        Add launch from {Missions.planet_name_in_text(@previous.planet)}
      </button>
      <.other_step action={:land} />
    </div>
    """
  end

  defp next_step_choices(assigns) do
    ~H"""
    <.planet_to_add
      legend={if @previous, do: "Where does it land?", else: "Where does the ship launch from?"}
      legend_class="flex min-h-11 items-center font-semibold"
      action={if @previous, do: :land, else: :launch}
    />
    <div class="-ml-2.5">
      <.other_step action={if @previous, do: :launch, else: :land} />
    </div>
    """
  end

  attr :legend, :string, required: true
  attr :legend_class, :string, default: "text-[0.9375rem] text-base-content/75"
  attr :action, :any, required: true, doc: "the action of the step to add"

  # Selecting a planet adds the step. Each input has its own name, so that the
  # arrow keys can't select one, and add a step, on the way to another.
  defp planet_to_add(assigns) do
    ~H"""
    <fieldset>
      <legend class={@legend_class}>{@legend}</legend>
      <div class="flex flex-wrap gap-x-6">
        <.radio
          :for={{planet, name} <- planet_options()}
          id={"next-#{planet}"}
          name={"next-#{planet}"}
          value={planet}
          label={name}
          checked={false}
          phx-change={add_step(@action, planet)}
        />
      </div>
    </fieldset>
    """
  end

  attr :action, :atom, required: true, doc: "the action to start with"

  defp other_step(assigns) do
    ~H"""
    <button
      type="button"
      id="other-step"
      phx-click={JS.push("other", value: %{action: @action}) |> JS.focus(to: "#next-step")}
      class={[choice_class(), "text-base-content/75 underline underline-offset-4"]}
    >
      Choose different action
    </button>
    """
  end

  attr :legend, :string, required: true
  attr :name, :string, required: true
  attr :options, :list, required: true, doc: "the values to choose from, with their labels"
  attr :selected, :any, required: true

  defp radio_group(assigns) do
    ~H"""
    <fieldset>
      <legend class="text-[0.9375rem] text-base-content/75">{@legend}</legend>
      <div class="flex flex-wrap gap-x-6">
        <.radio
          :for={{value, label} <- @options}
          id={"choose-#{value}"}
          name={@name}
          value={value}
          label={label}
          checked={to_string(value) == to_string(@selected)}
          phx-change="choose"
        />
      </div>
    </fieldset>
    """
  end

  attr :id, :string, required: true
  attr :name, :string, required: true
  attr :value, :any, required: true
  attr :label, :string, required: true
  attr :checked, :boolean, required: true
  attr :rest, :global

  defp radio(assigns) do
    ~H"""
    <label class="flex min-h-11 cursor-pointer items-center gap-2">
      <input
        type="radio"
        id={@id}
        name={@name}
        value={@value}
        checked={@checked}
        class="size-4.5 cursor-pointer accent-primary"
        {@rest}
      />
      {@label}
    </label>
    """
  end

  @doc "Renders how the equipment and the fuel add up."
  attr :mass, :integer, required: true
  attr :fuel, :map, required: true, doc: "the fuel plan from `Planetary.Missions`"

  def weight_summary(assigns) do
    ~H"""
    <section
      id="summary"
      aria-label="Weight summary"
      class="bg-base-200 px-5 py-3 text-[0.9375rem] sm:px-6"
    >
      <div class="mx-auto flex max-w-[37rem] flex-col gap-1 sm:flex-row sm:items-end sm:justify-between">
        <.weight id="equipment-weight" label="Equipment weight" kg={@mass} />
        <.weight id="fuel-weight" label="Fuel weight" kg={@fuel.total} sign="+" />
        <.weight id="total-weight" label={total_label(@fuel)} kg={@mass + @fuel.total} sign="=" />
      </div>
    </section>
    """
  end

  attr :id, :string, required: true
  attr :label, :string, required: true
  attr :kg, :integer, required: true
  attr :sign, :string, default: nil

  defp weight(assigns) do
    ~H"""
    <span :if={@sign} aria-hidden="true" class="text-base-content/75 max-sm:hidden">{@sign}</span>
    <p class="flex justify-between gap-3 sm:block">
      <span class="text-base-content/75 sm:block">{@label}</span>
      <span id={@id} class="font-medium whitespace-nowrap tabular-nums">{kg(@kg)}</span>
    </p>
    """
  end

  @doc "Renders the total fuel, or what is still missing to calculate it."
  attr :fuel, :map, required: true, doc: "nil until the fuel can be calculated"
  attr :mass, :string, required: true, doc: "the weight as it was typed"
  attr :weight?, :boolean, required: true, doc: "whether the weight is valid"

  def fuel_needed(assigns) do
    ~H"""
    <section
      id="fuel-needed"
      aria-live="polite"
      class="bg-band px-5 py-3.5 text-band-content max-sm:sticky max-sm:bottom-0 sm:px-6 sm:py-4.5"
    >
      <div class="mx-auto max-w-[37rem]">
        <div class="flex flex-wrap items-center justify-between gap-x-4">
          <h2 class="text-lg leading-snug font-semibold sm:text-xl">
            Fuel needed
            <span :if={@fuel} class="block text-[0.9375rem] font-normal text-band-soft">
              {step_count(@fuel.steps)}
            </span>
          </h2>
          <p
            :if={@fuel}
            id="total-fuel"
            class="text-[2.125rem] leading-tight font-semibold tracking-tight whitespace-nowrap tabular-nums sm:text-[2.75rem]"
          >
            {kg(@fuel.total)}
          </p>
          <p :if={!@fuel} class="font-semibold text-band-warning">
            {missing(@mass, @weight?)}
          </p>
        </div>
        <p
          :if={@fuel && @fuel.warnings != []}
          id="route-problems"
          class="mt-1 font-semibold text-band-warning"
        >
          Check your route: {problem_count(@fuel.warnings)}. The fuel is still calculated.
        </p>
      </div>
    </section>
    """
  end

  attr :class, :any, required: true
  slot :inner_block, required: true

  defp marker(assigns) do
    ~H"""
    <span
      aria-hidden="true"
      class={[
        "absolute top-1.25 left-0 grid size-8.5 place-items-center rounded-full sm:top-0.5 sm:size-10",
        @class
      ]}
    >
      {render_slot(@inner_block)}
    </span>
    """
  end

  attr :planet, :atom, required: true

  defp planet_dot(assigns) do
    ~H"""
    <span class={["size-2.75 shrink-0 rounded-full", planet_class(@planet)]}></span>
    """
  end

  # Drawn here because Heroicons has no icon for a landing.
  attr :action, :atom, required: true

  defp action_icon(assigns) do
    ~H"""
    <svg
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      stroke-width="1.6"
      stroke-linecap="round"
      stroke-linejoin="round"
      class="size-5.5 sm:size-6"
    >
      <g :if={@action == :launch}>
        <path d="M12 2.5c2.6 2.2 3.8 5 3.8 8v5H8.2v-5c0-3 1.2-5.8 3.8-8z" />
        <circle cx="12" cy="9.3" r="1.5" />
        <path d="M8.2 11.5 5.5 14.5v3l2.7-2M15.8 11.5l2.7 3v3l-2.7-2M10 18.5V20M12 18.5v3M14 18.5V20" />
      </g>
      <g :if={@action == :land}>
        <path d="M12 1.5v7M9 5.7l3 3 3-3" />
        <path d="M6.8 17.5a5.2 5.2 0 0 1 10.4 0zM8.5 17.5l-1.7 4M15.5 17.5l1.7 4M3 21.5h18" />
      </g>
    </svg>
    """
  end

  defp add_step(action, planet) do
    JS.push("add", value: %{action: action, planet: planet}) |> JS.focus(to: "#next-step")
  end

  defp choice_class do
    "flex min-h-11 cursor-pointer items-center gap-1.5 rounded-lg px-2.5 whitespace-nowrap " <>
      "hover:bg-base-200"
  end

  defp marker_class(:launch), do: "bg-launch-soft text-launch"
  defp marker_class(:land), do: "bg-land-soft text-land"

  defp action_class(:launch), do: "text-launch"
  defp action_class(:land), do: "text-land"

  defp action_label(:launch), do: "Launch from"
  defp action_label(:land), do: "Land on"

  defp action_options, do: Enum.map(Missions.actions(), &{&1, action_name(&1)})
  defp planet_options, do: Enum.map(Missions.planets(), &{&1, Missions.planet_name(&1)})

  defp action_name(:launch), do: "Launch"
  defp action_name(:land), do: "Land"

  defp action_noun(:launch), do: "launch"
  defp action_noun(:land), do: "landing"

  defp planet_class(:earth), do: "bg-earth"
  defp planet_class(:moon), do: "bg-moon"
  defp planet_class(:mars), do: "bg-mars"
  defp planet_class(_planet), do: "bg-neutral"

  defp fix_label({:change_planet, planet}) do
    "Change to launch from #{Missions.planet_name_in_text(planet)}"
  end

  defp fix_label({:insert, :launch, planet}) do
    "Add a launch from #{Missions.planet_name_in_text(planet)}"
  end

  defp fix_label({:insert, :land, planet}) do
    "Add a landing on #{Missions.planet_name_in_text(planet)}"
  end

  # A route that starts with a landing has no launch to weigh the ship at.
  defp total_label(%{steps: [%{action: :launch} | _]}), do: "Total launch weight"
  defp total_label(_fuel), do: "Total starting weight"

  defp step_count([_step]), do: "for 1 step"
  defp step_count(steps), do: "for all #{length(steps)} steps"

  defp problem_count([_warning]), do: "1 problem"
  defp problem_count(warnings), do: "#{length(warnings)} problems"

  defp missing(mass, _weight?) when mass in [nil, ""], do: "Enter the equipment weight"
  defp missing(_mass, false), do: "Check the equipment weight"
  defp missing(_mass, true), do: "Add the first step"

  # Adds thousands separators, such as "28,801 kg".
  defp kg(number) do
    digits =
      number
      |> Integer.to_string()
      |> String.replace(~r/(?<=\d)(?=(\d{3})+$)/, ",")

    digits <> " kg"
  end
end
