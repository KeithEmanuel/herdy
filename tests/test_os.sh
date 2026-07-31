#!/usr/bin/env bash
set -uo pipefail
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HERDY_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
source "$TESTS_DIR/helpers.sh"
source "$HERDY_ROOT/lib/os.sh"
set +e  # os.sh sets -e when sourced; undo it, see helpers.sh header

case "$HERDY_OS" in
    arch|debian|fedora|macos) assert_eq "HERDY_OS is a known platform" "known" "known" ;;
    *) assert_eq "HERDY_OS is a known platform" "known" "unknown ($HERDY_OS)" ;;
esac

case "$HERDY_OS:$HERDY_PKG_MANAGER" in
    arch:pacman|debian:apt|fedora:dnf|macos:brew)
        assert_eq "HERDY_PKG_MANAGER matches HERDY_OS" "matched" "matched" ;;
    *)
        assert_eq "HERDY_PKG_MANAGER matches HERDY_OS" "matched" "mismatch ($HERDY_OS:$HERDY_PKG_MANAGER)" ;;
esac

assert_success "pkg_have finds a binary that genuinely exists (bash)" pkg_have bash
assert_failure "pkg_have correctly fails for a binary that doesn't exist" pkg_have definitely-not-a-real-binary-xyz123

herdy_test_summary_and_exit
