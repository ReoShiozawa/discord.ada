# Architecture

[日本語](architecture.md)

## Goals

- Separate Discord session behavior from transport implementations.
- Keep AWS and GNATCOLL types out of public APIs.
- Return quickly from Gateway callbacks and run user handlers on other tasks.
- Bound queues, payloads, and retries.
- Enable deterministic network-independent tests with mocks.
- Keep tokens out of errors and logs.

## Layers

```text
Application
    |
Discord.Client
    +-- Discord.REST.* -------- Discord.Transport.HTTP
    |                               +-- AWS
    |                               +-- Mock
    |
    +-- Discord.Gateway.Session - Discord.Transport.WebSocket
    |                               +-- AWS
    |                               +-- Mock
    |
    +-- Discord.Gateway.Dispatch
            +-- Discord.Models.*
            +-- typed handlers
            +-- Raw handler
```

`Discord.JSON` is the backend boundary. GNATCOLL.JSON remains private and is
not referenced by models or applications.

## REST

`Discord.REST.Client` owns the Bot Token, User-Agent, base URL, and rate-limit
registry. Requests are normalized to route keys and response headers update
bucket state. The current conservative scheduler serializes requests and
retries 429 responses with bounded attempts using Discord-provided delays.

Endpoint packages construct requests and decode typed results. AWS and Mock
HTTP transports implement the same interface.

## Gateway transport

AWS WebSocket callbacks only update connection state and attempt insertion into
a 128-event queue. A separate Poll task owns `AWS.Net.WebSocket.Poll` and the
outbound queue. Gateway payloads larger than Discord's 4096-byte limit are
rejected.

AWS 25.2 can leave the first frame in the HTTP-upgrade read buffer.
`AWS.Net.WebSocket.Discord_Ada_Bridge` transfers only already-buffered input
at upgrade time, after which normal AWS polling continues.

## Gateway session

```text
Stopped
   |
Connecting --> Awaiting_Hello
                    |
             +------+------+
             |             |
         Identifying    Resuming
             |             |
             +------> Ready
                        |
                   Reconnecting
                        |
                    Connecting

any state --> Stopping --> Stopped
```

One Session worker serializes Hello, heartbeat jitter and ACK supervision,
Identify/Resume selection, sequence/session persistence, reconnect events,
Invalid Session, close-code policy, and bounded exponential backoff.

If an ACK does not arrive before the next heartbeat deadline, the connection is
treated as a zombie and reconnected. `Stop` interrupts polling and backoff in
short slices and waits for worker termination.

## Dispatch

Session submits opcode 0 events to an `Event_Sinks.Sink` without running user
code. Dispatch owns a bounded 256-event queue and one to eight worker tasks.

```text
Gateway Session
      |
      v
bounded Dispatch queue
      |
      +--> Worker 1 --> typed handler --> Raw handler
      +--> Worker 2 --> typed handler --> Raw handler
      +--> ...
```

Typed decoding and user callback exceptions are isolated per event and sent to
the Error handler. The Raw handler receives every known and unknown Dispatch.
Completion order is not guaranteed with multiple workers.

A full queue drops the event and increments a counter without blocking the
Gateway task. Applications must size worker count for their workload.

## Shutdown order

`Discord.Client.Stop`:

1. requests Gateway Session shutdown;
2. closes WebSocket and joins the Session worker;
3. appends one shutdown item per Dispatch worker;
4. drains existing events and joins Dispatch workers.

Controlled finalization attempts the same cleanup. Externally injected
transports must outlive Client.

## Shared state

Connection state, queues, handler registry, and rate-limit registry are
protected objects. Protected operations never perform network I/O, delay, or
run user code.

## Errors and secrets

- REST failures use discriminated results.
- Configuration and fatal Gateway failures use `Discord.Errors` exceptions.
- Token masking replaces every occurrence.
- Raw Interactions may contain interaction tokens and must not be logged.
- TLS certificate verification is enabled by default.

## Tests

- Core type and JSON unit tests
- REST, header, and 429 tests with HTTP Mock
- READY, Resume, missing ACK, and Stop tests with WebSocket Mock
- Typed/Raw dispatch and callback isolation tests
- Unauthenticated live Gateway Hello probe

Authenticated live tests run manually only when a token is provided through the
environment.

## Current trade-offs

- REST correctness is prioritized through serialization.
- Worker pools can prioritize throughput over callback order.
- Uncompressed JSON keeps the initial Gateway implementation simple.
- No resource cache is maintained.

See [status](status.en.md) and the
[design document](../discord_ada_design.md) for planned work.
