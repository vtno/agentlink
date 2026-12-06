# Structs

Use a struct when the shape is ours and more than one function relies on it. GenServer and WebSock state is a struct. `AgentLink.Link` is a struct because `Uplink` reads it. `AgentLink.Agent.Launch` is the struct built from `command`, `args`, and optional `mcp_servers` in the link file. `command`, `args`, and `mcp_servers` are not fields of `AgentLink.Link`.

Keep a map at a boundary we do not own. Build our struct from the fields we need. ACP messages, `mcp_servers` entries, a pending call, and a fan-out answer stay maps: they are built in one place, or the other side defines the keys.
