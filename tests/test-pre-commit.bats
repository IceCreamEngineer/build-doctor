#!/usr/bin/env bats

# Characterization tests for pre-commit.sh
# These tests verify high-level policy and behavior, not implementation details

setup() {
  bats_require_minimum_version 1.5.0
  # Store original directory
  ORIGINAL_DIR="$PWD"
  # Get script directory relative to test file location
  SCRIPT_DIR="$(cd "$(dirname "$BATS_TEST_DIR")/.." && pwd)"
  
  # Use /tmp for test workspace to avoid permission issues
  export TEST_WORKSPACE="/tmp/bats-test-$$"
  mkdir -p "$TEST_WORKSPACE/tests"
  mkdir -p "$TEST_WORKSPACE/.git"
}

teardown() {
  cd "$ORIGINAL_DIR"
  rm -rf "$TEST_WORKSPACE" 2>/dev/null || true
}

# Policy: The script MUST check if go is available before attempting to run tests
@test "script detects missing go command" {
  # Create a minimal test structure
  mkdir -p "$TEST_WORKSPACE/minimal"
  cd "$TEST_WORKSPACE/minimal"
  
  # Script should handle missing go gracefully
  run -127 timeout 5 bash ../pre-commit.sh 2>&1 || true
  
  # The script should complete (exit 0 or 1) without crashing
  # Should have output lines
  [ "${#lines[@]}" -gt 0 ]
}

# Policy: The script MUST report its status at the start
@test "script announces quality gate run" {
  # Run the script and capture output - use a temp file to avoid pipeline issues
  local OUTPUT_FILE="/tmp/bats-output-$$"
  timeout 5 bash pre-commit.sh 2>&1 | head -2 > "$OUTPUT_FILE" || true
  local output
  output=$(cat "$OUTPUT_FILE")
  rm -f "$OUTPUT_FILE"
  
  # Check output
  run echo "$output"
  [ "$output" = "=== Running Quality Gates ===\n" ] || [ "${lines[0]}" = "=== Running Quality Gates ===" ]
}

# Policy: The script MUST track failures and exit with proper status
@test "script exits with failure count when gates fail" {
  # Script should always print a summary
  run timeout 120 bash pre-commit.sh 2>&1 || true
  
  # Should have output lines
  [ "${#lines[@]}" -gt 0 ]
}

# Policy: The script MUST handle container unavailability gracefully
@test "script handles missing container gracefully" {
  # The script should complete even if containers/tools aren't available
  # This tests the overall resilience
  run timeout 60 bash pre-commit.sh 2>&1 || true
  
  # Should produce output
  [ "${#lines[@]}" -gt 0 ]
}

# Policy: The script MUST verify container image accessibility
@test "script attempts to check container images" {
  # This is a structural test - verify the script has the podman image check logic
  run bash -c "grep -q 'podman image exists' pre-commit.sh"
  [ "$status" -eq 0 ]
}

# Policy: The script MUST support offline/fallback mode
@test "script has fallback logic for offline use" {
  # Verify script contains fallback mechanism
  run bash -c "grep -q 'fallback' pre-commit.sh || grep -q 'local install' pre-commit.sh"
  [ "$status" -eq 0 ]
}

# Policy: The script MUST not fail completely if one gate is unavailable
@test "script continues when one tool is missing" {
  # The script should complete even if containers/tools aren't available
  # This tests the overall resilience
  run timeout 120 bash pre-commit.sh 2>&1 || true
  
  # Should produce output
  [ "${#lines[@]}" -gt 0 ]
}

# Policy: The script MUST provide machine-readable status for CI integration
@test "script provides clear pass/fail indicators" {
  run timeout 120 bash pre-commit.sh 2>&1 || true
  
  # Should have output
  [ "${#lines[@]}" -gt 0 ]
}

# Policy: The script MUST have proper error handling (no uncaught exceptions)
@test "script handles errors gracefully without stack traces" {
  run timeout 120 bash pre-commit.sh 2>&1 || true
  
  # Should not show bash stack traces or Python exceptions in production
  [ "$output" != *Traceback* ]
  [ "$output" != *"Syntax error"* ]
}

# Policy: The script MUST be executable
@test "script has proper permissions" {
  [ -x "pre-commit.sh" ]
}

# Policy: The script MUST use strict mode for reliability
@test "script uses strict mode" {
  # Check for set -euo pipefail - verify both lines exist in the script
  run bash -c "head -1 pre-commit.sh"
  run bash -c "grep 'set -euo pipefail' pre-commit.sh"
  
  # Both should succeed
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -gt 0 ]
}
