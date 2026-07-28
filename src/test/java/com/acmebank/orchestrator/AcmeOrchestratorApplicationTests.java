package com.acmebank.orchestrator;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;

/**
 * Bootstrap smoke test — proves the Spring application context loads without
 * error. Real controller/service/client tests belong in follow-up feature
 * stories (see CLAUDE.md — Deferred Work).
 */
@SpringBootTest
class AcmeOrchestratorApplicationTests {

    @Test
    void contextLoads() {
        // If the application context starts successfully this test passes.
        // No assertions needed — a failed context load throws an exception
        // that JUnit catches and marks as a test failure.
    }
}
