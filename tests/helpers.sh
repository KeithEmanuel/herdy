#!/usr/bin/env bash
# Shared test infrastructure. Sourced by each tests/test_*.sh — never run
# directly. Each test file is its own standalone, isolated process (run via
# `bash test_file.sh`, not sourced into a shared shell) so one test's state
# (PATH overrides, sourced modules, HOME) can never leak into another's —
# exactly the class of bug that bit the fd/fdfind test during development.
#
# GOTCHA every test_*.sh must handle: every production module starts with
# `set -euo pipefail`, and *sourcing* a module re-applies that to the
# CALLING script's own shell — silently overriding this file's deliberate
# `set +e` below. Any test file that sources a module must add `set +e`
# again immediately after its last `source` line, or an assertion on a
# command that legitimately returns non-zero (e.g. checking a "fails
# safely" path) will silently abort the entire test file instead of
# recording a pass/fail and continuing. This bit tests/test_remote.sh
# during development: an unreachable-SSH-target check that returns 1 by
# design killed the rest of the file with no error message at all.

set -uo pipefail  # deliberately no -e: one failed assertion should be
                  # reported and the rest of the file should still run

HERDY_TEST_PASS=0
HERDY_TEST_FAIL=0

assert_eq() {
    local desc="$1" expected="$2" actual="$3"
    if [[ "$expected" == "$actual" ]]; then
        echo "  ok - $desc"
        HERDY_TEST_PASS=$((HERDY_TEST_PASS + 1))
    else
        echo "  FAIL - $desc"
        echo "         expected: $expected"
        echo "         actual:   $actual"
        HERDY_TEST_FAIL=$((HERDY_TEST_FAIL + 1))
    fi
}

assert_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if [[ "$haystack" == *"$needle"* ]]; then
        echo "  ok - $desc"
        HERDY_TEST_PASS=$((HERDY_TEST_PASS + 1))
    else
        echo "  FAIL - $desc"
        echo "         expected to contain: $needle"
        echo "         actual: $haystack"
        HERDY_TEST_FAIL=$((HERDY_TEST_FAIL + 1))
    fi
}

assert_file_contains() {
    local desc="$1" file="$2" needle="$3"
    if [[ -f "$file" ]] && grep -qF -- "$needle" "$file"; then
        echo "  ok - $desc"
        HERDY_TEST_PASS=$((HERDY_TEST_PASS + 1))
    else
        echo "  FAIL - $desc ($file missing or doesn't contain: $needle)"
        HERDY_TEST_FAIL=$((HERDY_TEST_FAIL + 1))
    fi
}

assert_file_not_contains() {
    local desc="$1" file="$2" needle="$3"
    if [[ -f "$file" ]] && grep -qF -- "$needle" "$file"; then
        echo "  FAIL - $desc ($file unexpectedly contains: $needle)"
        HERDY_TEST_FAIL=$((HERDY_TEST_FAIL + 1))
    else
        echo "  ok - $desc"
        HERDY_TEST_PASS=$((HERDY_TEST_PASS + 1))
    fi
}

assert_line_count() {
    local desc="$1" file="$2" pattern="$3" expected="$4" actual
    actual="$(grep -c -- "$pattern" "$file" 2>/dev/null || true)"
    assert_eq "$desc" "$expected" "$actual"
}

assert_success() {
    local desc="$1"; shift
    if "$@" >/dev/null 2>&1; then
        echo "  ok - $desc"
        HERDY_TEST_PASS=$((HERDY_TEST_PASS + 1))
    else
        echo "  FAIL - $desc (command failed: $*)"
        HERDY_TEST_FAIL=$((HERDY_TEST_FAIL + 1))
    fi
}

assert_failure() {
    local desc="$1"; shift
    if ! "$@" >/dev/null 2>&1; then
        echo "  ok - $desc"
        HERDY_TEST_PASS=$((HERDY_TEST_PASS + 1))
    else
        echo "  FAIL - $desc (expected failure, command succeeded: $*)"
        HERDY_TEST_FAIL=$((HERDY_TEST_FAIL + 1))
    fi
}

# Silent stand-ins for the gum-backed UI functions, so modules can be
# sourced and exercised without a real terminal or gum installed.
herdy_ok()   { :; }
herdy_skip() { :; }
herdy_warn() { :; }
herdy_step() { :; }

herdy_test_tmpdir() {
    mktemp -d "${TMPDIR:-/tmp}/herdy-test.XXXXXX"
}

herdy_test_summary_and_exit() {
    echo "  --- $HERDY_TEST_PASS passed, $HERDY_TEST_FAIL failed ---"
    [[ $HERDY_TEST_FAIL -eq 0 ]]
}
