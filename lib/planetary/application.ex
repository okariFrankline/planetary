defmodule Planetary.Application do
  # See https://elixir.hexdocs.pm/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      PlanetaryWeb.Telemetry,
      {DNSCluster, query: Application.get_env(:planetary, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Planetary.PubSub},
      # Start a worker by calling: Planetary.Worker.start_link(arg)
      # {Planetary.Worker, arg},
      # Start to serve requests, typically the last entry
      PlanetaryWeb.Endpoint
    ]

    # See https://elixir.hexdocs.pm/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Planetary.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    PlanetaryWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
