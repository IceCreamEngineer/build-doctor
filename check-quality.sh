#!/usr/bin/env bash
set -euo pipefail

# Quality gates script using podman containers
# Run this locally before pushing to catch issues early

FAILURES=0
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== Running Quality Gates ==="
echo ""

# 1. Run Go tests
echo "1. Running Go tests..."
if go test ./tests/...; then
  echo "✅ Tests passed"
else
  echo "❌ Tests failed"
  FAILURES=$((FAILURES + 1))
fi
echo ""

# 2. Run SCA scan with Semgrep in podman container
echo "2. Running Semgrep SCA scan..."

# Check if container can be pulled or already exists
PULL_SUCCESS=false
if podman image exists docker.io/semgrep/semgrep:latest; then
  echo "   Using existing semgrep container"
  PULL_SUCCESS=true
else
  echo "   Pulling semgrep container..."
  if podman pull docker.io/semgrep/semgrep:latest 2>/dev/null; then
    PULL_SUCCESS=true
  else
    echo "⚠️  Could not pull semgrep container - attempting local install fallback"
    if ! command -v semgrep &> /dev/null; then
      echo "   Install semgrep with: pip install semgrep"
      echo "   Attempting to continue with local scan if available..."
    else
      PULL_SUCCESS=true
    fi
  fi
fi

if [ "$PULL_SUCCESS" = true ]; then
  # Use container if available, otherwise fall back to local semgrep
  if podman image exists docker.io/semgrep/semgrep:latest; then
    if podman run --runtime=crun --cgroups=disabled --rm -v "$SCRIPT_DIR:/workspace:Z" docker.io/semgrep/semgrep:latest semgrep --config auto /workspace; then
      echo "✅ SCA scan passed"
    else
      echo "❌ SCA scan found issues"
      FAILURES=$((FAILURES + 1))
    fi
  elif command -v semgrep &> /dev/null; then
    if semgrep --config auto .; then
      echo "✅ SCA scan passed"
    else
      echo "❌ SCA scan found issues"
      FAILURES=$((FAILURES + 1))
    fi
  fi
else
  # Try local semgrep if available
  if command -v semgrep &> /dev/null; then
    if semgrep --config auto .; then
      echo "✅ SCA scan passed"
    else
      echo "❌ SCA scan found issues"
      FAILURES=$((FAILURES + 1))
    fi
  else
    echo "⚠️  Skipping SCA scan - semgrep not available"
  fi
fi
echo ""

# 3. Run TruffleHog secret scan in podman container
echo "3. Running TruffleHog secret scan..."

# Check if container can be pulled or already exists
if podman image exists docker.io/trufflesecurity/trufflehog:latest; then
  echo "   Using existing trufflehog container"
  TROUBLESHOG_AVAILABLE=true
else
  echo "   Pulling trufflehog container..."
  if podman pull docker.io/trufflesecurity/trufflehog:latest 2>/dev/null; then
    TROUBLESHOG_AVAILABLE=true
  else
    echo "⚠️  Could not pull trufflehog container - skipping secret scan"
    TROUBLESHOG_AVAILABLE=false
  fi
fi

if [ "$TROUBLESHOG_AVAILABLE" = true ]; then
  if podman run --runtime=crun --cgroups=disabled --rm -v "$SCRIPT_DIR:/workspace:Z" docker.io/trufflesecurity/trufflehog:latest git file:///workspace --only-verified --no-entropy; then
    echo "✅ Secret scan passed"
  else
    echo "❌ Secret scan found potential secrets"
    FAILURES=$((FAILURES + 1))
  fi
else
  echo "⚠️  Skipping secret scan - trufflehog not available"
fi
echo ""

echo "=== Summary ==="
if [ $FAILURES -eq 0 ]; then
  echo "✅ All quality gates passed!"
  exit 0
else
  echo "❌ $FAILURES quality gate(s) failed"
  exit 1
fi
