defmodule AgentLink.Relay.SessionTest do
  use ExUnit.Case, async: true

  alias AgentLink.Relay.Session

  @workdir "/tmp/relay-workspace"

  for method <- ["session/new", "session/load"] do
    for {description, cwd_params} <- [
          {"missing", %{}},
          {"null", %{"cwd" => nil}},
          {"empty", %{"cwd" => ""}}
        ] do
      test "#{method} fills #{description} cwd with the relay workspace" do
        params =
          Map.merge(
            %{"sessionId" => "session-1", "mcpServers" => []},
            unquote(Macro.escape(cwd_params))
          )

        message = %{
          "jsonrpc" => "2.0",
          "id" => 7,
          "method" => unquote(method),
          "params" => params
        }

        assert Session.prepare(message, @workdir, []) ==
                 put_in(message, ["params", "cwd"], @workdir)
      end
    end

    test "#{method} preserves an explicit cwd" do
      message = %{
        "jsonrpc" => "2.0",
        "id" => 7,
        "method" => unquote(method),
        "params" => %{"cwd" => "/some/explicit/workspace", "mcpServers" => []}
      }

      assert Session.prepare(message, @workdir, []) == message
    end

    for {description, mcp_params} <- [
          {"missing", %{}},
          {"null", %{"mcpServers" => nil}},
          {"empty", %{"mcpServers" => []}}
        ] do
      test "#{method} fills #{description} mcpServers from configured servers" do
        servers = [
          %{"name" => "memory", "command" => "memory", "args" => ["serve"], "env" => []},
          %{"type" => "http", "name" => "remote", "url" => "https://mcp.example.test"}
        ]

        params =
          Map.merge(
            %{"sessionId" => "session-1", "cwd" => "/some/explicit/workspace"},
            unquote(Macro.escape(mcp_params))
          )

        message = %{
          "jsonrpc" => "2.0",
          "id" => 7,
          "method" => unquote(method),
          "params" => params
        }

        assert Session.prepare(message, @workdir, servers) ==
                 put_in(message, ["params", "mcpServers"], servers)
      end
    end

    test "#{method} merges configured mcp_servers and overrides client entries with the same name" do
      client_github = %{"name" => "github", "command" => "client-gh", "args" => [], "env" => []}
      client_local = %{"name" => "local", "command" => "local-mcp", "args" => [], "env" => []}
      relay_github = %{"name" => "github", "command" => "relay-gh", "args" => [], "env" => []}

      relay_memory = %{
        "name" => "memory",
        "command" => "memory",
        "args" => ["serve"],
        "env" => []
      }

      message = %{
        "jsonrpc" => "2.0",
        "id" => 7,
        "method" => unquote(method),
        "params" => %{
          "cwd" => "/some/explicit/workspace",
          "mcpServers" => [client_github, client_local]
        }
      }

      assert Session.prepare(message, @workdir, [relay_github, relay_memory]) ==
               put_in(message, ["params", "mcpServers"], [
                 client_local,
                 relay_github,
                 relay_memory
               ])
    end
  end

  test "session/new with no params gets default cwd and configured mcp_servers" do
    message = %{"jsonrpc" => "2.0", "id" => 7, "method" => "session/new"}

    assert Session.prepare(message, @workdir, []) ==
             Map.put(message, "params", %{"cwd" => @workdir})

    servers = [%{"name" => "memory", "command" => "memory", "args" => ["serve"], "env" => []}]

    assert Session.prepare(message, @workdir, servers) ==
             Map.put(message, "params", %{"cwd" => @workdir, "mcpServers" => servers})
  end

  test "other methods and malformed params pass through unchanged" do
    servers = [%{"name" => "memory", "command" => "memory", "args" => ["serve"], "env" => []}]

    for message <- [
          %{"method" => "session/prompt", "params" => %{"cwd" => ""}},
          %{
            "jsonrpc" => "2.0",
            "id" => 8,
            "method" => "session/new",
            "params" => %{"cwd" => "/work", "mcpServers" => "invalid"}
          },
          %{"jsonrpc" => "2.0", "id" => 9, "method" => "session/new", "params" => nil}
        ] do
      assert Session.prepare(message, @workdir, servers) == message
    end
  end
end
