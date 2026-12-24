# Planetary

Calculates the fuel needed for interplanetary flights.

## Setup

Requires the Elixir and Erlang versions in `.tool-versions`.

    mix setup
    mix phx.server

Then visit [localhost:4000](http://localhost:4000). Set `PORT` to use another port.

## Docker

Builds a production release and needs nothing but Docker installed:

    docker build -t planetary .
    docker run --rm --init -p 4000:4000 \
      -e PHX_HOST=localhost \
      -e SECRET_KEY_BASE="$(openssl rand -base64 48)" \
      planetary

`PHX_HOST` must match the host in the browser's address bar, otherwise the
LiveView connection is rejected.

## Tests

    mix test
