# Acme Orchestration Service — Seed Architecture

> **Purpose:** Authoritative seed spec for agentic build-out of the **Acme
> Orchestration Service** — the aggregation layer the
> [BFF](../MockBankingBFF/acme-bff.md) calls. It fans out to the
> [Mock Backend](../MockBankingMockBackend/acme-mock-backend.md) and composes
> screen-shaped aggregates (notably `GET /v1/home`). API contract:
> [`openapi-orchestration.yaml`](openapi-orchestration.yaml) — paste it into the
> API-implementation stories. System map: [mock-banking-system.md](../mock-banking-system.md).

---

## 0. Where it sits

```
Acme BFF ──Okta JWT (forwarded)──▶ Orchestration Service ──internal──▶ Mock Backend
                                    aggregates per screen              Accounts + Transactions
                                    returns CANONICAL json
```

The orchestrator's job is **composition**: turn one client-facing request
(`/v1/home`) into the several backend calls it needs and assemble the result. It
returns **canonical** domain JSON (camelCase) — it does **not** re-shape for iOS;
that's the BFF's job. It is the natural home for "get accounts *and* recent
transactions for the Home screen" logic.

---

## 1. Project Overview

| Item | Value |
|---|---|
| Runtime | Java 21 (LTS) |
| Framework | Spring Boot 3.3.x |
| Web stack | Spring WebFlux (reactive) — non-blocking fan-out to the Mock Backend |
| Build tool | Gradle 8 (Kotlin DSL) — `build.gradle.kts` is the source of truth |
| HTTP client | Spring `WebClient` |
| Resilience | Resilience4j (timeout, retry, circuit breaker) |
| Auth | Spring Security **OAuth2 Resource Server** — validates the forwarded Okta JWT |
| JSON | Jackson — **canonical camelCase** (no naming override), ISO-8601 dates, `BigDecimal` plain |
| Observability | Spring Boot Actuator (`/actuator/health`, `/actuator/prometheus`) |
| Container | Temurin JRE 21, multi-stage Docker build |
| Group / Artifact | `com.acmebank` / `acme-orchestrator` |
| Service name | `acme-orchestrator` |
| Port | **`9090`** — `server.port: 9090` so it binds 9090 directly (run manually or in a container). Distinct from the Mock Backend (`9091`) and BFF (`7071`) so all three run locally at once. The BFF calls it here; matches the OpenAPI server URL. |

Generated via [Spring Initializr](https://start.spring.io) with `webflux`,
`oauth2-resource-server`, `actuator`, `validation`; Resilience4j + WireMock +
`org.springdoc:springdoc-openapi-starter-webflux-ui` (springdoc-openapi 2.x — the
Spring Boot 3 / WebFlux UI starter) added in `build.gradle.kts`. springdoc
auto-generates `GET /v3/api-docs` + `/swagger-ui/index.html` from the
controllers/records — no hand-written spec.

---

## 2. Folder Structure

```
acme-orchestrator/
├── build.gradle.kts · settings.gradle.kts · gradlew · gradle/
├── Dockerfile · deploy/                     # deployment phase emits these
│
├── src/main/java/com/acmebank/orchestrator/
│   ├── AcmeOrchestratorApplication.java
│   ├── config/
│   │   ├── SecurityConfig.java               # OAuth2 resource server (Okta JWT)
│   │   ├── WebClientConfig.java              # Mock Backend WebClient + timeouts
│   │   ├── JacksonConfig.java                # ISO-8601 + BigDecimal-plain (canonical camelCase)
│   │   └── ResilienceConfig.java
│   ├── web/
│   │   ├── HomeController.java               # GET /v1/home
│   │   ├── AccountController.java            # GET /v1/accounts, /v1/accounts/{id}/transactions
│   │   ├── CustomerController.java           # GET /v1/customer/profile
│   │   └── error/GlobalExceptionHandler.java # RFC 7807; upstream → 502/504
│   ├── service/
│   │   ├── HomeService.java                  # the fan-out + compose
│   │   └── AccountService.java
│   ├── backend/                             # the Mock Backend boundary
│   │   ├── MockBackendClient.java            # interface (protocol-only)
│   │   ├── HttpMockBackendClient.java        # real WebClient impl
│   │   └── StubMockBackendClient.java        # fixtures — run without the mock backend
│   ├── model/                               # canonical domain records
│   │   ├── Account.java · Transaction.java · Customer.java · HomeData.java
│   └── security/
│       └── AuthenticatedCustomer.java        # derived from the JWT
│
├── src/main/resources/
│   ├── application.yml · application-develop.yml
│   ├── application-qa.yml · application-uat.yml · application-prod.yml
│
└── src/test/java/com/acmebank/orchestrator/
    ├── web/HomeControllerTest.java           # @WebFluxTest + mock JWT
    ├── service/HomeServiceTest.java
    └── backend/HttpMockBackendClientTest.java # WireMock-stubbed
```

---

## 3. Authentication — Okta OIDC (Resource Server)

The BFF **forwards** the user's Okta access token (`Authorization: Bearer …`).
The orchestrator validates it independently — it's a network-reachable service,
so it doesn't trust the caller blindly.

```yaml
# application.yml — same Okta tenant the iOS app + BFF use
server:
  port: 9090          # bind 9090 directly — coexists with the Mock Backend
                      # (9091) and BFF (7071) locally, manually or in a container
spring:
  security:
    oauth2:
      resourceserver:
        jwt:
          issuer-uri: https://integrator-2745601.okta.com/oauth2/default
```

```java
@Bean
SecurityWebFilterChain chain(ServerHttpSecurity http) {
  return http
    .authorizeExchange(ex -> ex
        .pathMatchers(
            "/actuator/health/**", "/actuator/prometheus",
            "/swagger-ui.html", "/swagger-ui/**", "/v3/api-docs/**", "/webjars/**")
          .permitAll()
        .anyExchange().authenticated())
    .oauth2ResourceServer(o -> o.jwt(Customizer.withDefaults()))
    .csrf(ServerHttpSecurity.CsrfSpec::disable)
    .build();
}
```

The springdoc doc paths are `permitAll` so the **API docs are public**: springdoc
serves `/v3/api-docs` (canonical camelCase) and `/swagger-ui/index.html`
**without** an Okta token. `.anyExchange().authenticated()` is unchanged, so every
**data** endpoint (`/v1/home`, `/v1/accounts`, …) still requires a valid Okta
token (`401` without one). Only the API docs become public here — public docs are
a **demo convenience**; a real service might keep its docs behind auth or disable
them in prod. The deploy tile's Swagger link (`SWAGGER PATH =
/swagger-ui/index.html`, the spring-boot default) then resolves to the live docs.

### Deriving the customer

The customer is **no longer built from the JWT `sub`**. The token now carries the
customer's **CIF** (the external customer reference) in the `employeeNumber`
claim, shape `cif-NNNNNN`. The cascade:

1. Extract `cif` from the validated JWT `employeeNumber` claim (e.g. `cif-002345`).
2. Call the Mock Backend **`GET /customers/{cif}`** to fetch the
   `CustomerProfile`. That profile carries the internal **`customerId`**
   (shape `cust-NNNN`) used to key every downstream call.

So the **identity** on the Home card now comes from the **backend profile**, not
the token. Accounts and transactions are scoped by the internal `customerId`
returned from the profile — **not** the CIF and **not** the Okta `sub`. Keep `sub`
only as the token subject for logging / defence-in-depth (correlate the
authenticated principal to the resolved CIF in audit logs).

> **Okta prerequisite:** the Okta authorization server (`/oauth2/default`) must
> add a custom claim `employeeNumber` → `user.employeeNumber` to the **access**
> token (the token the BFF forwards and the orchestrator validates). The three
> demo users already have `employeeNumber` set on their Okta profiles. Without
> this claim mapping the cascade has no CIF to resolve.

---

## 4. The Mock Backend boundary

`service/` depends only on the `MockBackendClient` interface — never the HTTP
client directly (the same protocol-first boundary convention the BFF uses for
its orchestration client).

```java
public interface MockBackendClient {
  Mono<Customer> fetchCustomer(String cif);           // GET /customers/{cif} — resolves customerId
  Flux<Account> fetchAccounts(String customerId);
  Mono<Account> fetchAccount(String accountId);
  Flux<Transaction> fetchRecentTransactions(String customerId, int limit);
  Flux<Transaction> fetchAccountTransactions(String accountId, int limit, int offset);
}
```

`fetchCustomer(cif)` maps to the Mock Backend's new **`GET /customers/{cif}`**
endpoint and returns the `CustomerProfile` (which carries the internal
`customerId`). It runs **first** in every flow — the resolved `customerId` is what
keys `fetchAccounts` / `fetchRecentTransactions`.

- **`HttpMockBackendClient`** — `WebClient` against `mock-backend.base-url`
  ([`openapi-mock-backend.yaml`](../MockBankingMockBackend/openapi-mock-backend.yaml)
  is the contract). Wrapped in Resilience4j: per-call **timeout** (~2s),
  bounded **retry** on idempotent GETs, and a **circuit breaker** that fails fast
  (→ 502/504 upstream) when the mock backend is unhealthy. The Mock Backend is
  internal and unauthenticated, so no token is sent downstream.
- **`StubMockBackendClient`** — returns the same Home-screen fixtures; active
  under the `develop` profile (and in tests) so the orchestrator runs **before
  the Mock Backend exists**. Flip to `http` via config when it's up. Its
  `fetchCustomer` returns the **correct per-CIF customer** so the standalone run
  still shows per-user data: `cif-002345` → Demo User (`cust-1001`),
  `cif-008901` → Bankuser One (`cust-1002`), `cif-009012` → Norm User
  (`cust-1003`).

```yaml
# application-develop.yml
mock-backend:
  client: stub          # flip to `http` once the Mock Backend is running
  base-url: http://localhost:9091
```

---

## 5. API — the orchestration

Contract: [`openapi-orchestration.yaml`](openapi-orchestration.yaml). Endpoints:

| Endpoint | Returns | Notes |
|---|---|---|
| `GET /v1/home` | `HomeData` | **the aggregate** — customer (from the backend profile) + accounts + recent transactions |
| `GET /v1/accounts` | `AccountList` | passthrough — resolves CIF→customerId, then keys by `customerId` |
| `GET /v1/accounts/{id}/transactions` | `TransactionList` | passthrough by `accountId` (no CIF resolution needed) |
| `GET /v1/customer/profile` | `Customer` | passthrough — resolves CIF→the backend profile and returns it |

The customer is always the signed-in user — identity is sourced from the backend:
extract `cif` from the JWT `employeeNumber` claim and resolve it to the backend
profile (carrying the internal `customerId`) via `fetchCustomer(cif)`. Endpoints
take **no** `customerId` parameter. `GET /v1/accounts` and `GET /v1/customer/profile`
resolve CIF→profile first — `/v1/accounts` then keys `fetchAccounts` by the internal
`customerId`, and `/v1/customer/profile` returns the resolved profile.
`GET /v1/accounts/{id}/transactions` is a **straight passthrough by `accountId`**:
the Mock Backend's per-account transactions endpoint is keyed by `accountId`, so no
CIF resolution is needed there.

### `GET /v1/home` — the headline method

Resolve the customer **first** (`fetchCustomer(cif)` → internal `customerId`),
then fan out concurrently keyed by that `customerId`, and compose one `HomeData`:

```java
public Mono<HomeData> home(AuthenticatedCustomer me) {
  String cif = me.cif();                                   // JWT employeeNumber claim
  return mockBackend.fetchCustomer(cif).flatMap(customer -> {
    Flux<Account> accounts =
        mockBackend.fetchAccounts(customer.customerId());
    Flux<Transaction> recent =
        mockBackend.fetchRecentTransactions(customer.customerId(), 20);
    return Mono.zip(accounts.collectList(), recent.collectList())
        .map(t -> new HomeData(customer, t.getT1(), t.getT2()));
  });
}
```

The `Customer` returned by `fetchCustomer` is the **canonical profile** record
(the identity that lands on the Home card), carrying the internal `customerId`
plus the external `cif`:

```java
public record Customer(
    String customerId,      // internal core-banking key — cust-NNNN (keys accounts + txns)
    String cif,             // external reference from the token — cif-NNNNNN
    String firstName,
    String lastName,
    String email,
    String phoneNumber,
    String segment) {}      // RETAIL | PREMIER | PRIVATE | BUSINESS
```

Returns **canonical** JSON. The BFF's `GET /v1/home` calls this and re-shapes to
iOS `snake_case` — see the
[canonical→iOS transform table](../mock-banking-system.md#who-shapes-what--the-layered-contract).

---

## 6. Error Handling — RFC 7807

Spring 6 `ProblemDetail`, `application/problem+json`:

| Condition | HTTP |
|---|---|
| Missing/invalid/expired token | 401 |
| Mock Backend 5xx / timeout | 502 / 504 |
| Circuit breaker open | 503 |
| Unknown account | 404 |

Never leak a Mock Backend stack trace upstream — map to a clean problem document.

---

## 7. Configuration — per environment

Profile selected by `SPRING_PROFILES_ACTIVE` (mapped from the deploy branch).

| Profile | Branch | `mock-backend` | Notes |
|---|---|---|---|
| `develop` | `develop` | `stub` (or `http://localhost:9091`) | Local on your Mac |
| `qa` / `uat` / `prod` | `qa` / `uat` / `main` | real Mock Backend per env | Cloud |

No secrets in source — the Okta issuer + mock-backend URL come from
profile-scoped config / env vars.

---

## 8. Testing Conventions

JUnit 5 + Spring Boot Test + Reactor Test + **WireMock**, ≥80% coverage.

- `@WebFluxTest` + `WebTestClient` + `spring-security-test` (mock JWT) for
  controllers — assert routing, auth (401 without a token), and the **canonical
  wire shape**.
- `HomeService` unit tests with a mocked `MockBackendClient` + `StepVerifier`
  (assert the zip/compose, e.g. 3 accounts + N recent txns).
- `HttpMockBackendClient` against **WireMock** — never a live Mock Backend.
- Resilience: a WireMock fault/timeout → circuit-breaker/timeout path → 502/504.

---

## 9. Deployment

Containerized Spring Boot — the MothershipCode **CI/CD deployment phase** emits
the `Dockerfile`, `deploy.yml`, and local `docker-compose.yml` on **Add CI/CD**.
Since the app binds `server.port: 9090`, set the deployment editor's
**container port + develop host port to `9090`** (override the synthesised
`8080` so the container mapping + health check match the app). The BFF reaches
it at `http://localhost:9090`. See
[the system doc's deployment section](../mock-banking-system.md#local-auto-deployment--yes-the-platform-supports-this-now).
**To just run it by hand** (no pipeline/runner): `./gradlew bootRun` → it comes
up on `:9090`. Build **after** the Mock Backend, **before** the BFF.

---

## 10. Story Implementation Checklist

**Story order:** build the **Foundation** story first (Okta security, the `MockBackendClient` + stub, canonical models, `ProblemDetail`, public springdoc). Then the **`GET /v1/home` aggregate** and the **passthrough endpoints** in parallel (both consume the foundation's client + models).

- [ ] Compiles clean: `./gradlew build`
- [ ] Endpoints match [`openapi-orchestration.yaml`](openapi-orchestration.yaml)
- [ ] Validates the forwarded Okta JWT (same tenant); extracts `cif` from the `employeeNumber` claim and resolves the customer via `GET /customers/{cif}` (→ internal `customerId`); `sub` kept only for logging
- [ ] springdoc serves `/v3/api-docs` + `/swagger-ui`; doc paths permitted, data endpoints stay authenticated
- [ ] `GET /v1/home` fans out to the Mock Backend and composes `HomeData`
- [ ] Returns **canonical** camelCase JSON — no iOS shaping here
- [ ] Mock Backend calls go through `MockBackendClient` with timeout + circuit breaker
- [ ] `develop` profile runs standalone against `StubMockBackendClient`
- [ ] Upstream failures map to RFC 7807 (502/504); tests cover it via WireMock
- [ ] No secrets in source; per-env config via profiles/env