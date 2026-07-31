#!/usr/bin/env bash
# Regression test for a real bug found this session: every module function
# using bare `return 1` as an intentional "warn and continue" signal was
# being called bare in install.sh under `set -euo pipefail` — meaning
# hitting that documented soft-failure path (e.g. any Fedora/macOS run,
# since herdr has no install path on either) silently killed the entire
# script right there, skipping every step after it. Fixed by guarding each
# call site with `|| true`. This test has two parts: a static check that
# install.sh's actual known soft-failing call sites stay guarded, and a
# minimal repro of the failure pattern itself so the *shape* of the bug is
# documented for whoever adds the next module.
set -uo pipefail
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HERDY_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
source "$TESTS_DIR/helpers.sh"

# --- part 1: minimal repro of the bug pattern, so the shape stays documented ---
repro_unguarded() {
    bash -c '
        set -euo pipefail
        f() { return 1; }
        f
        echo "REACHED"
    ' 2>/dev/null
}
out="$(repro_unguarded)"
assert_eq "repro: an unguarded soft-failing call under set -e aborts before the next line" "" "$out"

repro_guarded() {
    bash -c '
        set -euo pipefail
        f() { return 1; }
        f || true
        echo "REACHED"
    '
}
out="$(repro_guarded)"
assert_eq "repro: the same call guarded with || true does not abort" "REACHED" "$out"

# --- part 2: install.sh's real, known soft-failing call sites stay guarded ---
# Every one of these functions has a documented `return 1` path. If a
# future edit calls one of them bare (no `|| true`), this catches it.
for fn in herdy_install_terminal herdy_install_herdr herdy_install_virtual_display herdy_offer_clone; do
    call_line="$(grep -n "^\s*${fn}\b" "$HERDY_ROOT/install.sh" | grep -v "^\s*[0-9]*:#" | head -1)"
    if [[ -z "$call_line" ]]; then
        echo "  FAIL - $fn: no call site found in install.sh at all (test itself may be stale)"
        HERDY_TEST_FAIL=$((HERDY_TEST_FAIL + 1))
        continue
    fi
    assert_contains "install.sh: $fn call site is guarded with || true" "$call_line" "|| true"
done

herdy_test_summary_and_exit
