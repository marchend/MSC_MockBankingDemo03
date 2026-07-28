# Bootstrap Plan — Acme Orchestration Service

## In scope (this PR)

### Project name + tech stack decisions
- **Service name:** `acme-orchestrator`
- **Group / Artifact:** `com.acmebank` / `acme-orchestrator`
- **Runtime:** Java 21 (LTS)
- **Framework:** Spring Boot 3.3.x — Spring WebFlux (reactive)
- **Build tool:** Gradle 8 (Kotlin DSL) — `build.gradle.kts`
- **Test framework:** JUnit 5 + Spring Boot Test (WebFlux slice with `WebTestClient`)
- **Port:** `9090` (hardcoded; not an Azure App Service deployment — runs locally or in a container)
- **API contract:** `openapi-orchestration.yaml` (committed at repo root — source of truth)

### Directory structure (bootstrap only)
```
build.gradle.kts
settings.gradle.kts
gradlew / gradlew.bat / gradle/
src/
├── main/
│   ├── java/com/acmebank/orchestrator/
│   │   └── AcmeOrchestratorApplication.java   # @SpringBootApplication entry point
│   └── resources/
│       └── application.yml                    # server.port: 9090
└── test/
    └── java/com/acmebank/orchestrator/
        └── AcmeOrchestratorApplicationTests.java  # trivial smoke test
openapi-orchestration.yaml                    # API contract (committed, not modified)
bootstrap_plan.md
CLAUDE.md
AGENT.md
README.md
.gitignore
```

### Files this PR creates / updates
| File | Purpose |
|------|---------|
| `build.gradle.kts` | Gradle build: Spring Boot 3.3.x + WebFlux + Actuator + test deps |
| `settings.gradle.kts` | Root project name = `acme-orchestrator` |
| `gradlew` + `gradlew.bat` + `gradle/` | Gradle wrapper (Gradle 8.8) |
| `src/main/java/.../AcmeOrchestratorApplication.java` | `@SpringBootApplication` + `main()` |
| `src/main/resources/application.yml` | `server.port: 9090`; `management.endpoints` |
| `src/test/java/.../AcmeOrchestratorApplicationTests.java` | Spring context loads successfully |
| `openapi-orchestration.yaml` | API contract — committed verbatim, not modified |
| `CLAUDE.md` / `AGENT.md` | Project docs — full planned architecture + git workflow |
| `README.md` | Brief project readme |
| `bootstrap_plan.md` | This file |
| `.gitignore` | Java / Gradle / IDE ignores |

### How to run the project locally
```bash
./gradlew bootRun
# Service starts at http://localhost:9090
# Health: http://localhost:9090/actuator/health
```

### How to run tests
```bash
./gradlew test
```

### Definition of Hello World
The service starts, binds port 9090, and responds `200 OK` to
`GET /actuator/health` with `{"status":"UP"}`. One Spring Boot test
confirms the application context loads without error.

---

## Out of scope — deferred to future work

- **OAuth2 Resource Server / Okta JWT validation** (`SecurityConfig.java`, `spring-security-oauth2-resource-server`) — future PR
- **MockBackendClient interface + HttpMockBackendClient** (WebClient fan-out) — future PR
- **StubMockBackendClient** (develop-profile in-memory fixtures) — future PR
- **HomeController** (`GET /v1/home` aggregate — customer + accounts + recent txns) — future PR
- **AccountController** (`GET /v1/accounts`, `GET /v1/accounts/{id}/transactions`) — future PR
- **CustomerController** (`GET /v1/customer/profile`) — future PR
- **HomeService** (reactive fan-out + zip + compose) — future PR
- **AccountService** (passthrough, CIF→customerId resolution) — future PR
- **Canonical domain records** (`Customer`, `Account`, `Transaction`, `HomeData`, `AccountList`, `TransactionList`) — future PR
- **AuthenticatedCustomer** (JWT `employeeNumber` claim extractor) — future PR
- **GlobalExceptionHandler** (RFC 7807 `ProblemDetail` upstream mapping 502/504) — future PR
- **JacksonConfig** (ISO-8601 dates, BigDecimal plain, camelCase) — future PR
- **WebClientConfig** (Mock Backend WebClient + timeouts) — future PR
- **ResilienceConfig** (Resilience4j timeout, retry, circuit breaker) — future PR
- **springdoc-openapi** (Swagger UI at `/swagger-ui/index.html`, `/v3/api-docs`) — future PR
- **Per-environment application profiles** (`application-develop.yml`, `application-qa.yml`, `application-uat.yml`, `application-prod.yml`) — future PR
- **WireMock integration tests** (`HttpMockBackendClientTest`, resilience/fault paths) — future PR
- **@WebFluxTest controller tests with mock JWT** — future PR
- **Dockerfile + multi-stage container build** — future PR (CI/CD deployment phase)
- **docker-compose.yml** (local multi-service: orchestrator + mock backend + BFF) — future PR
- **≥80% test coverage** — future PRs as features land
