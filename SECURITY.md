# Security Policy

## Status and supported versions

Piton is pre-1.0 beta software intended for local-first CAD review and authoring. Security fixes are applied to the current `main` branch and shipped in subsequent releases.

## Safety and authority boundaries

- **Browser-local authority:** Authored CAD feature source (`browser-typescript/v1`) and immutable revisions are owned locally by the browser application and its loopback workspace service.
- **Review-only by default:** Every committed revision starts with `review_state = needs_human_review`, `fabrication_release = false`, and `machine_actuation = false`.
- **Exports are review artifacts:** STEP, STL, 3MF print plates, and 2D drawings never grant engineering approval, fabrication release, or machine actuation.
- **Local loopback relay:** `piton start` binds to loopback (`127.0.0.1`) by default; exposing the workbench beyond loopback requires an authenticated transport boundary (such as Tailscale or a reverse proxy).

## Reporting a vulnerability

Do not disclose suspected vulnerabilities in a public issue, pull request, discussion, or chat log.

Use GitHub private vulnerability reporting from this repository's **Security** tab when enabled. If private vulnerability reporting is not enabled, contact the repository maintainer privately before sharing exploit details, reproduction payloads, or credentials. Never include live credentials or tokens in any report.

Please include:

- Affected release version or commit SHA (`piton version`)
- OS, architecture, and browser version (`piton doctor`)
- Impact, prerequisites, and minimal reproduction steps
