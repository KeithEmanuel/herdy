#!/usr/bin/env bash
set -uo pipefail
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HERDY_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
source "$TESTS_DIR/helpers.sh"

for f in "$HERDY_ROOT/install.sh" "$HERDY_ROOT"/lib/*.sh "$HERDY_ROOT"/modules/*.sh; do
    assert_success "syntax: $(basename "$f")" bash -n "$f"
done

herdy_test_summary_and_exit
