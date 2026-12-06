if String.to_integer(System.otp_release()) < 29 do
  Mix.raise("AgentLink requires Erlang/OTP 29+")
end

defmodule AgentLink.MixProject do
  use Mix.Project

  def project do
    [
      app: :agent_link,
      version: "0.1.0-beta.2",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      elixirc_paths: elixirc_paths(Mix.env()),
      deps: deps(),
      releases: releases(),
      package: package()
    ]
  end

  def application do
    extras = [extra_applications: [:logger]]

    if Mix.env() == :test do
      extras
    else
      Keyword.put(extras, :mod, {AgentLink.Application, []})
    end
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp deps do
    [
      {:bandit, "~> 1.14.1"},
      {:websock_adapter, "~> 0.5"},
      {:jason, "~> 1.4"},
      {:plug, "~> 1.20.4"},
      {:mint, "~> 1.6"},
      {:mint_web_socket, "~> 1.0"},
      {:floki, "~> 0.37", only: :test},
      {:mix_audit, "~> 2.1.5", only: [:dev, :test], runtime: false}
    ]
  end

  defp releases do
    [
      agentlink: [
        steps: [:assemble, &AgentLink.Release.forward_start_args/1]
      ]
    ]
  end

  defp package do
    [
      licenses: ["Apache-2.0"]
    ]
  end
end
