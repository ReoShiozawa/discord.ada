# Contributing to Discord_Ada

[日本語](CONTRIBUTING.md)

Issues, documentation improvements, tests, bug fixes, and feature proposals
are welcome. All participants must follow the
[Code of Conduct](CODE_OF_CONDUCT.en.md).

## Before starting

1. Check existing issues and the [status document](docs/status.en.md).
2. Do not open a public issue for a vulnerability; follow
   [SECURITY.en.md](SECURITY.en.md).
3. Discuss large API changes and new dependencies in an issue before coding.

## Development environment

- Alire 2.1 or newer
- An Ada 2022-capable GNAT toolchain
- OpenSSL
- GNU Make

```sh
alr build
alr exec -- gprbuild -P tests/discord_ada_tests.gpr
alr exec -- tests/bin/test_discord_ada
alr exec -- gprbuild -P examples/examples.gpr
```

When possible, also build with the validation profile:

```sh
alr build --validation
```

## Workflow

1. Fork or clone the repository.
2. Create a short, descriptive branch.
3. Keep the change focused and update related tests and documentation.
4. Run the build and tests above.
5. Complete the pull request template and explain compatibility impact.

Do not update `alire/alire.lock` unless dependencies changed. The `config/`,
`obj/`, `lib/`, and `bin/` directories contain generated artifacts and
must not be committed.

## Coding conventions

- Use Ada 2022.
- Use three-space indentation and normally stay within 79 columns.
- Follow the existing GNAT package and file naming convention.
- Do not expose AWS or GNATCOLL types through public APIs.
- Do not perform blocking I/O or expensive work in Gateway callbacks or
  protected operations.
- Bound queues and provide a deterministic task shutdown path.
- Never include Bot Tokens, interaction tokens, or Authorization headers in
  logs or exception messages.
- Ignore unknown JSON fields by default and report missing required fields
  with a path-aware `Decode_Error`.

## Tests

A bug fix should include a regression test that failed before the fix. Test
external behavior deterministically with mocks first. Live Discord tests must
use a dedicated application and guild and run only when the required
environment variables are set.

## Documentation

Japanese documentation is authoritative. Include the corresponding English
update in the same change. Clearly distinguish implemented, planned, and
unsupported behavior.

## Pull requests

Include:

- the problem and solution;
- public API and compatibility impact;
- tests performed;
- security, concurrency, and rate-limit impact;
- related issues.

Maintainers may request additional changes. Merge strategy and release timing
remain maintainer decisions.

## License

By submitting a contribution, you confirm that you have the right to provide
it and agree that it may be distributed under this repository's
[MIT License](LICENSE).
