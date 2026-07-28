# Acme Orchestration Service — Project Guide

## Overview
The Acme Orchestration Service is the aggregation layer in the Acme Banking demo.
It fans out to the Mock Backend (Accounts + Transactions), composes screen-shaped
aggregates (notably `GET /v1/home`), and returns canonical camelCase JSON. The BFF
calls this service and re-shapes the response for iOS clients.

## Tech Stack
| Item | Value |
|------|-------|
| Runtime | Java 21 (LTS) |
| Framework | Spring Boot 3.3.x — Spring WebFlux (reactive) |
| Build tool | Gradle 8 (Kotlin DSL) — `build.gradle.kts` |
| HTTP client | Spring `WebClient` (deferred) |
| Resilience | Resilience4j — timeout, retry, circuit breaker (deferred) |
| Auth | Spring Security OAuth2 Resource Server — validates forwarded Okta JWT (deferred) |
| JSON | Jackson — canonical camelCase, ISO-8601 dates, `BigDecimal` plain (deferred) |
| Observability | Spring Boot Actuator (`/actuator/health`) |
| Port | `9090` — coexists with Mock Backend (9091) and BFF (7071) locally |
| Group / Artifact | `com.acmebank` / `acme-orchestrator` |
| Test framework | JUnit 5 + Spring Boot Test + Reactor Test + WireMock (deferred) |

## API Contract
**[`openapi-orchestration.yaml`](openapi-orchestration.yaml)** — the authoritative
OpenAPI 3.0 contract for this service. Committed at the repo root. Never delete or
`.gitignore` this file. All endpoint implementations MUST match it exactly.

## How to Run Locally
```bash
# Requires Java 21+
./gradlew bootRun
# Service starts at http://localhost:9090
# Health: http://localhost:9090/actuator/health
```

## How to Run Tests
```bash
./gradlew test
```

## Key Directory Structure
```
build.gradle.kts            # Gradle build (Kotlin DSL)
settings.gradle.kts         # rootProject.name = "acme-orchestrator"
openapi-orchestration.yaml  # API contract (source of truth — do not modify)
src/
├── main/
│   ├── java/com/acmebank/orchestrator/
│   │   ├── AcmeOrchestratorApplication.java   # @SpringBootApplication (implemented)
│   │   ├── config/                            # SecurityConfig, WebClientConfig, etc. (deferred)
│   │   ├── web/                               # Controllers (deferred)
│   │   ├── service/                           # HomeService, AccountService (deferred)
│   │   ├── backend/                           # MockBackendClient + impls (deferred)
│   │   ├── model/                             # Canonical domain records (deferred)
│   │   └── security/                          # AuthenticatedCustomer (deferred)
│   └── resources/
│       └── application.yml                    # server.port: 9090 (implemented)
└── test/
    └── java/com/acmebank/orchestrator/
        └── AcmeOrchestratorApplicationTests.java  # context-load smoke test (implemented)
```

## Planned Architecture

### Request Flow
```
Acme BFF ──Okta JWT (forwarded)──▶ Orchestration Service ──internal──▶ Mock Backend
                                    aggregates per screen              Accounts + Transactions
                                    returns CANONICAL json
```

### OAuth2 Resource Server — Okta JWT *(deferred — future PR)*
- Validates the forwarded Okta access token (`Authorization: Bearer …`)
- Extracts the `cif` from the JWT `employeeNumber` claim (e.g. `cif-002345`)
- Calls Mock Backend `GET /customers/{cif}` to resolve the internal `customerId`
- Keeps JWT `sub` for logging/audit only
- `SecurityConfig`: permits `/actuator/**`, `/swagger-ui/**`, `/v3/api-docs/**`; authenticates all other requests

### MockBackendClient Boundary *(deferred — future PR)*
```java
public interface MockBackendClient {
  Mono<Customer> fetchCustomer(String cif);           // GET /customers/{cif}
  Flux<Account> fetchAccounts(String customerId);
  Mono<Account> fetchAccount(String accountId);
  Flux<Transaction> fetchRecentTransactions(String customerId, int limit);
  Flux<Transaction> fetchAccountTransactions(String accountId, int limit, int offset);
}
```
- `HttpMockBackendClient` — WebClient against `mock-backend.base-url` with Resilience4j (timeout ~2s, bounded retry, circuit breaker)
- `StubMockBackendClient` — in-memory fixtures for `develop` profile; maps CIF to demo users

### Endpoints (from `openapi-orchestration.yaml`) *(deferred — future PR)*
| Endpoint | Returns | Notes |
|---|---|---|
| `GET /v1/home` | `HomeData` | Cascade: CIF → customerId → fan-out accounts + recent txns |
| `GET /v1/accounts` | `AccountList` | Resolves CIF → customerId, then lists accounts |
| `GET /v1/accounts/{id}/transactions` | `TransactionList` | Straight passthrough by accountId |
| `GET /v1/customer/profile` | `Customer` | Resolves CIF → backend profile |

### Canonical Domain Records *(deferred — future PR)*
`Customer`, `Account`, `Transaction`, `HomeData`, `AccountList`, `TransactionList` — Java records in `model/`

### Error Handling — RFC 7807 *(deferred — future PR)*
Spring 6 `ProblemDetail` + `GlobalExceptionHandler`:
- 401 — missing/invalid/expired token
- 404 — unknown account
- 502 — Mock Backend 5xx or timeout
- 503 — circuit breaker open
- 504 — Mock Backend timeout

### Jackson Config *(deferred — future PR)*
Canonical camelCase (no naming override), ISO-8601 dates, `BigDecimal` plain (no scientific notation)

### springdoc / Swagger UI *(deferred — future PR)*
`GET /v3/api-docs` and `/swagger-ui/index.html` — doc paths `permitAll`, data endpoints stay authenticated

### Testing Conventions *(deferred — future PR)*
- `@WebFluxTest` + `WebTestClient` + mock JWT for controllers
- `StepVerifier` for reactive service unit tests
- WireMock for `HttpMockBackendClient` integration tests
- Target ≥ 80% line coverage on `web/`, `service/`, `backend/`

## Deferred Work
- OAuth2 Resource Server / Okta JWT validation (`SecurityConfig`, `spring-security-oauth2-resource-server`)
- MockBackendClient interface + `HttpMockBackendClient` (WebClient + Resilience4j)
- `StubMockBackendClient` (develop-profile in-memory fixtures with per-CIF demo users)
- `HomeController` (`GET /v1/home` aggregate)
- `AccountController` (`GET /v1/accounts`, `GET /v1/accounts/{id}/transactions`)
- `CustomerController` (`GET /v1/customer/profile`)
- `HomeService` (reactive fan-out + zip + compose)
- `AccountService` (passthrough, CIF → customerId resolution)
- Canonical domain records (`Customer`, `Account`, `Transaction`, `HomeData`, etc.)
- `AuthenticatedCustomer` (JWT `employeeNumber` claim extractor)
- `GlobalExceptionHandler` (RFC 7807 ProblemDetail, 502/504 upstream mapping)
- `JacksonConfig` (ISO-8601, BigDecimal plain, camelCase)
- `WebClientConfig` (Mock Backend WebClient + timeouts)
- `ResilienceConfig` (Resilience4j timeout, retry, circuit breaker)
- springdoc-openapi (Swagger UI at `/swagger-ui/index.html`, `/v3/api-docs`)
- Per-environment profiles (`application-develop.yml`, `application-qa.yml`, `application-uat.yml`, `application-prod.yml`)
- WireMock integration tests + Resilience fault-path tests
- `@WebFluxTest` controller tests with mock JWT
- Dockerfile + multi-stage container build (Temurin JRE 21)
- docker-compose.yml (local: orchestrator + mock backend + BFF)
- ≥ 80% test coverage (as features land)

## Git Workflow

> **Default PR target branch: `develop`.** Every feature/refactor/docs PR
> opens against `develop`. PRs are only opened against `qa`, `uat`, or
> `main` for explicit promotion PRs.

**Branch model (`develop` → `qa` → `uat` → `main`):**

| Branch  | Role                                 | Receives PRs from              | Promotes to |
|---------|--------------------------------------|--------------------------------|-------------|
| develop | Default integration branch           | feature branches               | qa          |
| qa      | First quality gate                   | develop (promotion PR)         | uat         |
| uat     | Pre-prod acceptance                  | qa (promotion PR)              | main        |
| main    | Production / release tags            | uat (promotion PR)             | tagged only |

All feature PRs MUST target `develop`. Never open a feature PR against
`qa`, `uat`, or `main`. Promotions happen via dedicated promotion PRs.
