# Planetary

Calculates the fuel a ship needs for an interplanetary flight. Enter the mass of
the equipment and build a flight path of launches and landings. The fuel is
recalculated on every change.

Built with Phoenix LiveView. There is no database.

## Setup

You need the Elixir and Erlang versions in `.tool-versions`. With asdf, run
`asdf install`. Then:

    mix setup
    mix phx.server

Visit [localhost:4000](http://localhost:4000). To use another port, run
`PORT=4010 mix phx.server`.

### Docker

This builds a production release and needs nothing but Docker installed:

    docker build -t planetary .
    docker run --rm --init -p 4000:4000 \
      -e PHX_HOST=localhost \
      -e SECRET_KEY_BASE="$(openssl rand -base64 48)" \
      planetary

`PHX_HOST` must match the host in the browser's address bar, otherwise the
LiveView connection is rejected.

## Tests

    mix test

To also check formatting and compiler warnings:

    mix format --check-formatted
    mix compile --warnings-as-errors

## Design

| Module | Role |
|---|---|
| `Planetary.Missions` | The context, and the only module the web layer calls |
| `Planetary.Missions.FuelCalculator` | The fuel maths, as pure functions with no Ecto or Phoenix |
| `Planetary.Missions.Planet` | The single source of truth for planets and their gravity |
| `Planetary.Missions.Mission` and `FlightStep` | Embedded schemas that validate the form input |
| `PlanetaryWeb.Mission.IndexLive` | The page at `/`, with no fuel maths |
| `PlanetaryWeb.Mission.Components` | Function components for the weight, steps, summary and total |

- **Ecto is used only for validation.** Embedded schemas and changesets give the
  form its casting and errors without a Repo.
- **User input never becomes a new atom.** Actions and planets are `Ecto.Enum`
  fields, so unknown values are rejected.
- **Steps are edited with buttons and radio buttons, not `inputs_for`.** Each
  choice rewrites the steps in the form's params, so choosing and typing go
  through the same changeset. Hidden inputs keep the steps in the form when the
  weight changes.

### One folder per page

Each page has its own folder under `lib/planetary_web/live`. The LiveView is
always `index_live.ex`, and everything that only that page uses sits beside it:

    lib/planetary_web/live/
      mission/
        index_live.ex          state and events
        index_live.html.heex   markup
        components.ex          weight, steps, summary and total

- **Easy to find:** everything behind a page is in one place, so a change to the
  page rarely leads outside its folder.
- **Clear ownership:** a component in a page's folder belongs to that page.
  Components shared between pages go in `lib/planetary_web/components`.
- **Room to grow:** a new page is a new folder, and existing pages don't change.

With a single page this is more structure than the app strictly needs. It is
there so that the next page has an obvious home.

### Why the path is processed in reverse

At each step, the ship carries its equipment and the fuel for every later step.
The fuel for a step therefore can't be known until the later steps are worked
out, so the calculator starts at the last step and works back to the first.

For Apollo 11, with 28801 kg of equipment, it works from the bottom row up:

| Step | Mass carried (kg) | Fuel (kg) |
|---|---|---|
| 1. Launch Earth | 28801 + 18910 | 32988 |
| 2. Land Moon | 28801 + 16448 | 2462 |
| 3. Launch Moon | 28801 + 13447 | 3001 |
| 4. Land Earth | 28801 | 13447 |
| **Total** | | **51898** |

Fuel has mass too, so each step's fuel also includes the fuel needed to carry
that fuel. The formula is reapplied until the result is zero or negative.

## Assumptions

- **Inconsistent routes get a warning, not an error.** Launches and landings
  should alternate, and each launch should be from the planet the ship just
  landed on. Anything else is flagged under the step, with a one-click fix, and
  the fuel is still calculated. A route may start or end with either action.
- **Mass is a whole number of kilograms.** Fractions are rejected, not rounded.
  Thousands separators, such as "28,801", are accepted.
- **The page says "weight", the code says "mass".** Kilograms measure mass, but
  "weight" is the everyday word.
- **Mass is capped at 1,000,000,000 kg.** Elixir integers have no upper limit
  but floats do, so a huge mass would overflow the formula.
- **The weight comes first.** The route is locked until there is a valid weight.
  Clearing the weight later locks the route again but keeps its steps.
- **Results wait for a complete mission.** The total and any warnings are hidden
  while the mass or a step is missing or invalid.
