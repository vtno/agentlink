defmodule AgentLink.Relay.Session do
  @moduledoc """
  Prepares inbound ACP session requests before `AgentLink.Relay.Agent` writes
  them to the agent. This module starts no process, reads no application
  config, and defines no Elixir behaviour. `AgentLink.Relay.Agent` calls
  `prepare/3`.
  """

  @doc """
  Fill default `cwd` and merge configured `mcp_servers` on `session/new` and
  `session/load` messages.

  For `session/new` and `session/load` with a map `params` (or no `params`
  key):
  - a missing, `nil`, or `""` `cwd` is set to `cwd`; an explicit `cwd` stays
  - when `mcp_servers` is non-empty, a missing or `nil` `mcpServers` is set to
    `mcp_servers`; a list `mcpServers` keeps non-colliding client entries and
    replaces any client entry whose binary `name` matches a configured entry
  - a non-list `mcpServers` is left unchanged

  Other methods and non-map `params` pass through unchanged.
  """
  @spec prepare(message :: map(), cwd :: String.t(), mcp_servers :: [map()]) :: map()
  def prepare(%{"method" => method} = message, cwd, mcp_servers)
      when method in ["session/new", "session/load"] and is_binary(cwd) and is_list(mcp_servers) do
    params = Map.get(message, "params", %{})

    if is_map(params) do
      updated =
        params
        |> default_cwd(cwd)
        |> merge_mcp_servers(mcp_servers)

      if updated == params and Map.has_key?(message, "params") do
        message
      else
        Map.put(message, "params", updated)
      end
    else
      message
    end
  end

  def prepare(message, _cwd, _mcp_servers) when is_map(message), do: message

  defp default_cwd(params, cwd) do
    if Map.get(params, "cwd") in [nil, ""] do
      Map.put(params, "cwd", cwd)
    else
      params
    end
  end

  defp merge_mcp_servers(params, []), do: params

  defp merge_mcp_servers(params, mcp_servers) do
    case Map.get(params, "mcpServers") do
      nil ->
        Map.put(params, "mcpServers", mcp_servers)

      existing when is_list(existing) ->
        relay_names = server_names(mcp_servers)

        kept =
          Enum.reject(existing, fn
            %{"name" => name} when is_binary(name) -> MapSet.member?(relay_names, name)
            _ -> false
          end)

        Map.put(params, "mcpServers", kept ++ mcp_servers)

      _other ->
        params
    end
  end

  defp server_names(servers) do
    servers
    |> Enum.flat_map(fn
      %{"name" => name} when is_binary(name) -> [name]
      _ -> []
    end)
    |> MapSet.new()
  end
end
