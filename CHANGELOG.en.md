# Changelog

[日本語](CHANGELOG.md)

This project intends to follow [Semantic Versioning](https://semver.org/) and
uses a format inspired by [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Public APIs may still change during development.

## [Unreleased]

### Added

- Ada 2022 build environment using Alire, AWS, GNATCOLL, and AUnit
- Core Snowflake, timestamp, permission, optional, and Gateway Intent types
- JSON encoding/decoding with path-aware errors
- Minimal User, Message, Channel, Guild, and Interaction models
- Abstract HTTP/WebSocket transports with AWS and Mock implementations
- Bot authentication, route normalization, rate-limit observation, 429 retry
- Core Message, Channel, Command, and Interaction REST endpoints
- Discord Gateway API v10 WSS connectivity
- Hello, heartbeat/ACK, Identify, Ready, Resume, and Invalid Session handling
- Close-code policy and reconnect backoff
- Bounded Dispatch queues, worker pools, typed handlers, and Raw handlers
- High-level `Discord.Client` API
- Chat Input / User / Message command declarations, groups, subcommands,
  typed argument access, and a command router
- Immediate, ephemeral, deferred, and follow-up Interaction responses, plus
  original-response editing
- Component/modal custom-ID routers with typed select values and modal text inputs
- Autocomplete routing and payload builders for buttons, Select Menus, and modal text inputs
- Bounded LRU User/Guild/Channel cache updated from Gateway Dispatch events
- `Discord.Client.Metrics` snapshot for Gateway, Dispatch, and cache counters
- Japanese and English OSS documentation and GitHub templates

### Known limitations

- The public API is not stable
- Gateway compression, sharding, and caching are not implemented
- Some Discord command option types, entity resolution, and component layout
  validation remain limited
- Windows has not been verified

No formal release has been tagged yet.
