# Discord_Ada

[日本語](README.md)

Discord_Ada is an unofficial Ada 2022 client library for the Discord API v10
HTTP API and Gateway.

> [!IMPORTANT]
> The project is currently a `0.1.0-dev` preview. Its public API is not yet
> stable and breaking changes may occur. Pin the version and review the
> changelog before using it in production.

## Features

- Types for Snowflakes, RFC 3339 timestamps, permissions, and Gateway Intents
- Optional values that distinguish Missing, Null, and Present
- A JSON boundary that keeps GNATCOLL types out of the public API
- HTTPS and WSS transports backed by AWS and OpenSSL
- Replaceable HTTP/WebSocket interfaces and deterministic mocks
- Bot authentication, error classification, token masking, and route rate limits
- Core REST operations for messages, channels, commands, and interactions
- Gateway Hello, heartbeat/ACK, Identify, Ready, Resume, and reconnect handling
- Bounded queues and worker pools for typed and Raw event dispatch
- Per-handler exception isolation and a high-level `Discord.Client` API
- Slash Command declarations, groups/subcommands, typed arguments, and a router
- Immediate, ephemeral, deferred, and follow-up Interaction responses
- Component/modal custom-ID routers with typed select values and text inputs
- Autocomplete router and payload builders for buttons, Select Menus, and modal text inputs
- Bounded LRU User/Guild/Channel cache updated from Gateway events

See the [implementation status](docs/status.en.md) for current coverage and
known limitations.

## Requirements

- macOS or Linux
- Alire 2.1 or newer
- An Ada 2022-capable GNAT toolchain
- OpenSSL and GNU Make

Compatible dependency ranges are managed in `alire.toml` and resolved by
Alire on each platform. The generated `alire/alire.lock` contains
platform-specific information and is not tracked. TLS certificate
verification is enabled and uses `SSL_CERT_FILE` or a known system CA bundle.

## Build

```sh
alr build
```

To build with the validation profile:

```sh
alr build --validation
```

## Use from another Alire project

Before the crate is available from the Alire Index, pin a local checkout or
Git URL:

```sh
alr with discord_ada --use=../discord.ada
```

After publication, the intended command is:

```sh
alr with discord_ada
```

## Minimal setup

```ada
with Discord.Client;
with Discord.Gateway.Intents;

procedure Bot is
   use type Discord.Gateway.Intents.Intent_Set;
   App : Discord.Client.Client;
begin
   Discord.Client.Configure
     (App,
      Token      => Discord.Client.Token_From_Environment,
      Intents    =>
        Discord.Gateway.Intents.Guilds
        or Discord.Gateway.Intents.Guild_Messages,
      User_Agent => "my-bot/0.1");

   Discord.Client.Run (App);
end Bot;
```

See [minimal_bot.adb](examples/minimal_bot.adb) and
[minimal_bot_handlers.adb](examples/minimal_bot_handlers.adb) for a typed
Message Create handler.

To receive message content, request the `Message_Content` intent and enable it
in the Discord Developer Portal when required. Requesting an unauthorized
privileged intent causes the Gateway connection to close.

## Slash Commands and Interactions

Build command payloads with `Discord.Commands` and bulk-register them in a
development guild with `Register_Guild`. Invoke `Router` from an
`On_Interaction` handler.

```ada
Ping : Discord.Commands.Definition :=
  Discord.Commands.Chat_Input_Command ("ping", "Reply with pong");
Router : Discord.Commands.Router;

Discord.Commands.Register (Router, "ping", Handle_Ping'Access);
--  Inside On_Interaction:
Handled := Discord.Commands.Dispatch (Router, API.all, Interaction);
```

`String_Argument_Of`, `Integer_Argument_Of`, and `Boolean_Argument_Of`
distinguish `Argument_Missing`, `Argument_Invalid`, and `Argument_Present`.
Use `Discord.Interactions.Reply_Invalid_Arguments` for an ephemeral invalid
input response. For long work, call `Defer` first and `Edit_Original` later.
Register custom IDs on `Component_Router` or `Modal_Router` and call their
`Dispatch` operation. Use `Selected_Values` for components and
`Text_Input_Of` for modal payloads.

## Test

```sh
alr exec -- gprbuild -P tests/discord_ada_tests.gpr
alr exec -- tests/bin/test_discord_ada
```

The test suite covers REST behavior, 429 retries, Gateway READY and Resume,
missing heartbeat ACKs, typed dispatch, Raw events, and handler isolation.

Unauthenticated Gateway probe:

```sh
alr exec -- gprbuild -P examples/examples.gpr
alr exec -- examples/bin/gateway_transport_probe
```

Authenticated READY probe:

```sh
DISCORD_BOT_TOKEN='...' alr exec -- examples/bin/gateway_session_probe
```

Run the example bot:

```sh
DISCORD_BOT_TOKEN='...' alr exec -- examples/bin/minimal_bot
```

## Tokens and security

- Never store a Bot Token in source code, logs, issues, or test fixtures.
- Pass tokens through an environment variable such as `DISCORD_BOT_TOKEN`.
- If a token is exposed, regenerate it in the Developer Portal immediately;
  removing it from repository history is not sufficient.
- Report vulnerabilities privately according to [SECURITY.en.md](SECURITY.en.md).

## Documentation

| Document | Purpose |
|---|---|
| [Status](docs/status.en.md) | Implemented features, missing features, stability |
| [API guide](docs/api.en.md) | Main packages and usage flow |
| [Architecture](docs/architecture.en.md) | Tasks, queues, transports, state |
| [Dependencies](docs/dependencies.en.md) | Components and license handling |
| [Design document (Japanese)](discord_ada_design.md) | Full design and phases |
| [Changelog](CHANGELOG.en.md) | Changes by release |
| [Contributing](CONTRIBUTING.en.md) | Development and pull requests |
| [Release guide](docs/releasing.en.md) | Publication and Alire checklist |
| [Documentation index](docs/index.en.md) | All Japanese and English documents |

## Support policy

CI runs on Linux and the primary development environment is macOS. Windows,
Gateway compression, sharding, and a complete Discord object model are not
currently guaranteed. See the [status document](docs/status.en.md).

## Contributing

Issues and pull requests are welcome. Read [CONTRIBUTING.en.md](CONTRIBUTING.en.md)
and [CODE_OF_CONDUCT.en.md](CODE_OF_CONDUCT.en.md) first.

## License

Copyright (c) 2026 ReoShiozawa

Released under the MIT License. See [LICENSE](LICENSE).

## Unofficial project

Discord_Ada is not an official Discord Inc. product and is not affiliated with
or endorsed by Discord Inc. Discord and related names and marks belong to their
respective owners.
