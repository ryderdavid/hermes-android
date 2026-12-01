#!/usr/bin/env bash
# Run the private ARM64 recipe regressions from any fresh worktree.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
read -r python_version < .python-version
exec uv run --isolated --no-project --python "$python_version" \
  python -B -m unittest -v scripts.test_build_private_arm64_release
