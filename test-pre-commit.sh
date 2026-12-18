#!/usr/bin/env bash
set -euo pipefail

test_precommit() {
  podman run --runtime=crun --cgroups=disabled -it --rm -v $PWD:/code:Z bats/bats:latest /code/tests/test-pre-commit.bats
}

test_precommit
