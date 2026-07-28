package com.acmebank.orchestrator;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

/**
 * Acme Orchestration Service — aggregation layer that fans out to the Mock
 * Backend and composes screen-shaped aggregates (notably GET /v1/home).
 *
 * <p>Binds port 9090. Coexists with the Mock Backend (9091) and BFF (7071)
 * when running all three services locally.
 *
 * <p>Bootstrap entry point. Full feature implementation (WebFlux controllers,
 * MockBackendClient, OAuth2 resource server, Resilience4j) is deferred to
 * follow-up stories — see CLAUDE.md for the planned architecture.
 */
@SpringBootApplication
public class AcmeOrchestratorApplication {

    public static void main(String[] args) {
        SpringApplication.run(AcmeOrchestratorApplication.class, args);
    }
}
