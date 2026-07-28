#!/usr/bin/env bash
# setup.sh — one-shot project setup for the Acme Orchestration Service.
# Run after cloning to generate the Gradle wrapper JAR and verify the build.
set -euo pipefail

echo "=== Acme Orchestration Service — Setup ==="

# ── 1. Ensure Java 21+ is available ──────────────────────────────────────────
if command -v java >/dev/null 2>&1; then
  JAVA_VER=$(java -version 2>&1 | awk -F '"' '/version/ {print $2}' | cut -d'.' -f1)
  if [ "${JAVA_VER}" -ge 21 ] 2>/dev/null; then
    echo "✓ Java ${JAVA_VER} found"
  else
    echo "⚠ Java ${JAVA_VER} found but Java 21+ is required."
    echo "  Install via SDKMAN: sdk install java 21-tem"
    exit 1
  fi
else
  echo "✗ Java not found. Install Java 21+ (e.g. via SDKMAN: sdk install java 21-tem)"
  exit 1
fi

# ── 2. Generate the Gradle wrapper JAR (required once — binary not committed) ─
if [ ! -f "gradle/wrapper/gradle-wrapper.jar" ]; then
  echo "Generating Gradle wrapper JAR…"
  if command -v gradle >/dev/null 2>&1; then
    gradle wrapper --gradle-version 8.8
    echo "✓ Gradle wrapper generated"
  else
    echo "✗ 'gradle' command not found. Install Gradle 8:"
    echo "  brew install gradle  (macOS)"
    echo "  sdk install gradle   (SDKMAN)"
    exit 1
  fi
else
  echo "✓ Gradle wrapper JAR already present"
fi

# ── 3. Run a quick build check ────────────────────────────────────────────────
echo "Running ./gradlew build…"
./gradlew build
echo ""
echo "✓ Setup complete. Start the service with: ./gradlew bootRun"
echo "  Health endpoint: http://localhost:9090/actuator/health"
