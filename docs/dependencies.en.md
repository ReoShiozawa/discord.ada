# Dependencies and Licenses

[日本語](dependencies.md)

Discord_Ada itself is MIT-licensed. Dependencies remain subject to their own
licenses. `alire.toml` is authoritative for compatible version ranges; Alire
resolves exact versions on each platform. The generated `alire/alire.lock` is
platform-specific and is not tracked.

| Component | Purpose | License source |
|---|---|---|
| AWS | HTTP, WebSocket, TLS integration | Upstream package/repository |
| GNATCOLL | JSON backend | Upstream package/repository |
| AUnit | Test framework | Upstream package/repository |
| OpenSSL | TLS backend | Installed package/upstream |
| GNAT / Ada runtime | Compiler/runtime | Selected toolchain |

This repository does not replace third-party copyright or license terms.
Binary distributors must review the licenses, notices, and source obligations
of linked components.

Dependency update pull requests must update `alire.toml`, verify the resolved
set through the build and tests, and disclose any license change.
