#!/usr/bin/env bash
# Runs every tests/test_*.sh and prints a pass/fail summary.
# Fast, offline, no sudo, no docker, doesn't touch the real $HOME or
# system state — every test uses its own isolated tmpdir. Safe to run
# anytime.
#
# Each test file runs as its own subprocess (`bash test_file.sh`, not
# sourced) so PATH overrides, sourced modules, and function redefinitions
# in one file can never leak into another.
#
# Usage: tests/run.sh
#
# Not covered here — see tests/docker/fedora.sh instead:
#   - Live Fedora package-manager verification (needs Docker + network,
#     takes a few minutes)
#   - macOS anything (no Mac available at all, see README "Known gaps")
#   - The actual gum-driven interactive TUI (no real keyboard into a
#     subprocess or a Docker container from here — see README's note on
#     how the Fedora verification works around this)

set -uo pipefail

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

total_pass=0
total_fail=0
failed_files=()

for test_file in "$TESTS_DIR"/test_*.sh; do
    name="$(basename "$test_file")"
    echo "=== $name ==="
    output="$(timeout 30 bash "$test_file" 2>&1)"
    status=$?
    echo "$output"
    file_pass="$(echo "$output" | sed -n 's/.*--- \([0-9]*\) passed.*/\1/p' | tail -1)"
    file_fail="$(echo "$output" | sed -n 's/.*, \([0-9]*\) failed.*/\1/p' | tail -1)"
    total_pass=$((total_pass + ${file_pass:-0}))
    total_fail=$((total_fail + ${file_fail:-0}))
    if [[ $status -ne 0 ]]; then
        failed_files+=("$name")
        [[ $status -eq 124 ]] && echo "  !! TIMED OUT after 30s"
    fi
    echo
done

echo "======================================"
echo "$total_pass passed, $total_fail failed"
if [[ ${#failed_files[@]} -gt 0 ]]; then
    echo "Failing files: ${failed_files[*]}"
    exit 1
fi
exit 0
