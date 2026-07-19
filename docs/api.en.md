# API Guide

[日本語](api.md)

This document introduces the main public packages and usage flow. Declarations
in `src/*.ads` are authoritative.

## Packages

| Package | Responsibility |
|---|---|
| `Discord.Client` | High-level transport, REST, Gateway, and Dispatch API |
| `Discord.REST` | HTTP client, auth, rate limits, error classification |
| `Discord.REST.*` | User, Channel, Message, Command, Interaction endpoints |
| `Discord.Gateway.Session` | Connection state, heartbeat, resume, shutdown |
| `Discord.Gateway.Dispatch` | Typed/Raw handlers and worker pool |
| `Discord.Gateway.Intents` | Intent bit set used by Identify |
| `Discord.Models.*` | User, Message, Channel, Guild, Interaction models |
| `Discord.Types.*` | Snowflake, timestamp, permission, optional values |
| `Discord.JSON` | Backend-independent JSON values |
| `Discord.Transport.*` | HTTP/WebSocket interfaces, AWS, and mocks |

## Client lifecycle

```text
Configure
   |
   v
Start ----> Wait_Until_Ready
   |              |
   |              v
   +-----------> Ready
                    |
                    v
                  Stop
```

`Run` starts the client, waits for READY, and blocks until shutdown or a fatal
error. Applications with their own main loop should call `Start`,
`Wait_Until_Ready`, and `Stop` separately.

The default Client owns its transports. Tests can use the `Configure` overload
that accepts Mock transports.

## Handlers

Register handlers before `Start` when possible:

```ada
procedure On_Message
  (Event_Name : String;
   Item       : Discord.Models.Messages.Message);

Discord.Client.On_Message (App, On_Message'Access);
```

Registration procedures are `On_Message`, `On_Guild`, `On_Channel`,
`On_Interaction`, `On_Ready`, `On_Resumed`, `On_Raw`, and `On_Error`.

Typed and Raw handlers both run for the same event. Each invocation has an
independent exception boundary and failures are sent to `On_Error`. Ordering
is not guaranteed with two or more workers. Use `Worker_Count => 1` or
coordinate with sequence numbers when ordering is required.

## Raw events

The Raw handler receives the event name, `d`, sequence presence, and sequence
value. Use it for unimplemented events and new fields. Avoid mutable sharing of
the Raw JSON value outside the handler.

## REST API

Use `Discord.Client.REST_API` for the lower-level REST client:

```ada
App : aliased Discord.Client.Client;

declare
   API : constant Discord.Client.REST_Client_Access :=
     Discord.Client.REST_API (App);
   Result : constant Discord.REST.Messages.Message_Result :=
     Discord.REST.Messages.Create_Message
       (API.all, Channel_Id => 123, Content => "hello");
begin
   if not Result.Success then
      --  Result.Error.Kind / Status / Discord_Code / Message
      null;
   end if;
end;
```

Use `Discord.Types.Snowflakes.Parse` and `Image` at text boundaries.

## Errors

REST operations return discriminated success/error results. Configuration and
fatal Gateway lifecycle failures use exceptions from `Discord.Errors`.
Tokens are excluded from library error text; applications must also avoid
logging request payloads and Authorization headers.

## Shutdown

`Discord.Client.Stop` stops the Gateway session first, drains the Dispatch
queue, and then stops workers. Client is controlled and also shuts down when
leaving scope, but explicit `Stop` is preferred on normal paths.
