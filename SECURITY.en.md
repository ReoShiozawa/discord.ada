# Security Policy

[日本語](SECURITY.md)

## Supported versions

Before the first stable release, only the latest default branch is supported.
This table will be updated after formal releases.

| Version | Supported |
|---|---|
| `0.1.0-dev` / default branch | Yes |
| Older commits and forks | No |

## Reporting a vulnerability

Do not open a public issue for vulnerabilities, token exposure, TLS validation
defects, authentication bypass, rate-limit bypass, or task/queue denial of
service risks.

Use **Security → Report a vulnerability** in the GitHub repository to create a
private security advisory. If that feature is unavailable, open an issue that
only asks for a private contact channel and contains no vulnerability details.

Include when possible:

- affected version or commit;
- reproduction steps or minimal code;
- expected impact;
- known mitigations;
- whether public reporter credit is permitted.

The project aims to acknowledge a report within 7 days and provide an initial
assessment within 14 days. Limit disclosure until a coordinated fix is ready.

## Token exposure

If a Discord Bot Token is exposed, regenerate it in the Discord Developer
Portal before reporting it here. Removing the token from Git history does not
invalidate it.

## Out of scope

- Discord or dependency vulnerabilities with no repository-specific fix
- Already invalidated test credentials
- Social engineering, spam, and physical attacks
