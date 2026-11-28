# Security policy

Semna handles signing keys, PINs and a local server that websites talk to, so security reports are very welcome.

## Reporting a vulnerability

Please report privately through GitHub Security Advisories:
**[Report a vulnerability](https://github.com/Byteet/semna/security/advisories/new)** (repository > Security > Advisories > Report a vulnerability).

Do not open a public issue, pull request or discussion for a vulnerability before it is fixed.

Helpful to include: the Semna version (Settings > General), macOS version, token type if relevant, steps to reproduce, and what an attacker could achieve. Never send your PIN, PUK, private keys, real signed documents or certificates of real people. A test certificate or a description is enough.

We aim to acknowledge reports within a few days, agree on a fix and a disclosure date with you, and credit you in the release notes if you wish.

## Scope

In scope: the Semna app and this repository, including the local website bridge (`localhost.cts.md:18443` and `:18480`), signature creation and verification, encryption, driver discovery and loading, and the release scripts.

Out of scope: vulnerabilities in token drivers, tokens or STISC services themselves. Please report those to their makers or to STISC. If Semna makes such a problem worse, that part is in scope.

## Supported versions

Security fixes go into the latest release. Please update before reporting.
