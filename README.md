# Acme Orchestration Service

Aggregation layer for the Acme Banking demo. Fans out to the Mock Backend
(Accounts + Transactions) and composes screen-shaped aggregates — notably
`GET /v1/home`. Returns **canonical** camelCase JSON; re-shaping for iOS
clients is the BFF's responsibility.

## Prerequisites

- Java 21+ (e.g. Temurin 21 via `sdk install java 21-tem` with SDKMAN)
- Gradle 8 (only needed for the one-time wrapper setup — see below)

## First-time Setup

The `gradle-wrapper.jar` is not committed (it is a binary). Generate it
once after cloning:

```bash
# If you have Gradle installed:
gradle wrapper --gradle-version 8.8

# Or run the setup helper (installs via SDKMAN if needed):
./setup.sh
```

## Quick Start

```bash
./gradlew bootRun
# Service starts at http://localhost:9090
# Health: http://localhost:9090/actuator/health
```

## Run Tests

```bash
./gradlew test
```

## API Contract

[`openapi-orchestration.yaml`](openapi-orchestration.yaml) — the authoritative
OpenAPI 3.0 contract for this service. Do not modify without a corresponding
story.

## Full Documentation

See [CLAUDE.md](CLAUDE.md) for planned architecture, deferred work, and the
git workflow.
