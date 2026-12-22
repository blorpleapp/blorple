# MCP servers that run as programs

Many MCP servers are not websites. They are programs that read requests on
standard input and answer on standard output (the stdio transport). Android does
not let an app start such a program, so Blorple asks the bridge on a paired
device to do it. The device can be Termux on the same phone, the Android Linux
terminal, or a computer reached through a tunnel.

## Add one

1. Connect a device in Code, if you have not done it yet.
2. Open Settings › Connectors › Connect a service › Program on your device.
3. Paste the command, for example `npx -y @modelcontextprotocol/server-memory`.
   You can also paste the `mcpServers` JSON from the server's own instructions.
4. Add variables such as API keys, one `NAME=value` on each line.
5. Check the command on the next screen and tap **Approve and run**.

The program needs whatever it is written in. In Termux, `pkg install nodejs`
covers servers started with `npx`, and `pkg install python uv` covers `uvx`.
The first start can take a few minutes, because `npx` and `uvx` download the
server then.

## How a call travels

```
model → Blorple → bridge on 127.0.0.1 → program (stdin / stdout)
```

The bridge starts the program at the first call, keeps it running, and stops it
after 10 minutes without one. If it crashes, the last line it printed is shown,
and the next call starts it again.

## What is trusted with what

| Part | Can | Cannot |
|---|---|---|
| The model | Ask to use a tool | Add a server, change its command or approve a call |
| Blorple | Save a command after you approve it, and call its tools | Read the variable values back: it keeps only their names |
| The bridge | Start saved commands, for requests that carry the pairing token | Be reached from the network: it listens on 127.0.0.1 only |
| The program | Do what your user on that device can do: read files, go online | See the bridge's token, or keys set for the bridge or the coding agents |

The last row matters most. **A program is not in a sandbox.** Approving one is
the same as typing the command into that terminal yourself, so run only programs
you trust.

## The rules in detail

- **The command you see is the command that runs.** Every argument is listed on
  its own line before you approve it. There is no shell in between, so `;`, `|`
  and `$HOME` are plain text.
- **Changing the command needs a new approval.**
- **A changed tool does not run.** Blorple compares each tool with the one you
  approved, before every call. If its description or its arguments changed, the
  call stops until you approve the server again.
- **Tools ask first.** Each call shows the tool and what is sent. You can let
  tools marked as read-only run without asking. That mark comes from the server
  and is not proof.
- **Few variables are passed on.** The program gets `PATH`, `HOME`, the language
  and what Termux itself needs, plus the variables you typed.
- **Values stay on the device.** They are saved in `mcp-servers.json` in the
  bridge's config folder, readable by your user only. They are not in Blorple's
  backups. Removing the server removes them.
- **Strict Offline blocks all of it,** including programs that work without a
  network, because Blorple cannot check what a program does.
- **The network log shows each call** as "Local program (stdio)".
- A server cannot ask Blorple for your folders or use your model. Those MCP
  features are refused.

## Limits

- At most 8 programs on each device.
- A call can take up to 60 seconds, and a first start up to 3 minutes.
- The bridge has to be new enough. If it is not, Blorple asks you to update it.
