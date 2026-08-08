# Implementation Status

[日本語](status.md)

Last updated: 2026-07-21

## Maturity

`0.1.0-dev` is a development preview. The main REST and Gateway foundation
works, but public API compatibility is not guaranteed. Pin a version or commit
and validate it with a dedicated Discord application before production use.

## Implemented

| Area | Status |
|---|---|
| Core types | Snowflakes, timestamps, permissions, optional values, Intents |
| JSON | Encode/decode, field-path errors, unknown field tolerance |
| HTTP | AWS/OpenSSL, abstract interface, Mock |
| REST | Bot auth, User-Agent, core Message/Channel/Command/Interaction calls |
| Rate limits | Route normalization, bucket observation, waits, 429 retry |
| WebSocket | AWS WSS, abstract interface, Mock, bounded queues |
| Gateway session | Hello, heartbeat/ACK, Identify, Ready, Resume, reconnect |
| Dispatch | 256-event queue, 1–8 workers, typed/Raw handlers, isolation |
| Client | Configure, Start, Run, Stop, handlers, REST accessor |
| Resource cache | Thread-safe bounded LRU User/Guild/Channel cache with Client accessor |
| Metrics | Read-only Gateway, Dispatch, and cache snapshot |
| Commands / Interactions | Command definitions, groups, subcommands, autocomplete, button/select/modal builders, typed arguments, routing, response editing |
| Tests | AUnit, HTTP/Gateway mocks, live Gateway Hello probe |

## Typed Gateway events

- `READY`
- `RESUMED`
- `MESSAGE_CREATE`
- `GUILD_CREATE` / `GUILD_UPDATE` / `GUILD_DELETE`
- `CHANNEL_CREATE` / `CHANNEL_UPDATE` / `CHANNEL_DELETE`
- `INTERACTION_CREATE`

All other Dispatch events are available through the Raw handler.

## Missing or limited

- Some Discord command option types, entity resolution, and high-level
  component layout validation remain limited
- Gateway compression
- Sharding and Identify concurrency coordination
- The cache covers Users, Guilds, and Channels only; Message caching, entity
  resolution, and cache persistence are not implemented
- Complete REST endpoint coverage, including audit log operations
- Complete Discord object fields
- Voice Gateway
- Webhook server
- Metrics/logging backend
- Windows build and runtime verification

## Platforms

| Platform | Status |
|---|---|
| Linux x86-64 | Built and tested in GitHub Actions |
| macOS aarch64 | Primary development and live Hello verification |
| macOS x86-64 | Not verified |
| Windows | Currently unsupported |

## API stability

Package names, record fields, and handler signatures may change during the
`0.x` series. Changes are recorded in
[CHANGELOG.en.md](../CHANGELOG.en.md). Semantic Versioning will apply after
stabilization.

## Next boundary

The Phase 9 MVP is complete. Next is Phase 10: caching, Gateway compression,
sharding, and Identify concurrency coordination.
