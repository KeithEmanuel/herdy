#!/usr/bin/env bash
# The workshop is static markdown (no install.sh logic to test), so this
# just guards structural integrity: every file exists, every internal
# link resolves to a real file, and the numbered chain is complete and
# in order. Catches link rot / renamed files, not content accuracy.
set -uo pipefail
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HERDY_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
source "$TESTS_DIR/helpers.sh"

WORKSHOP_DIR="$HERDY_ROOT/workshop"

assert_success "workshop directory exists" test -d "$WORKSHOP_DIR"
assert_success "workshop README exists" test -f "$WORKSHOP_DIR/README.md"

for n in 01-herdr-basics 02-yazi-basics 03-editing-and-git 04-remote-and-clone 05-working-with-agents; do
    assert_success "module $n exists" test -f "$WORKSHOP_DIR/$n.md"
done

# Every [text](file.md) link in every workshop file must resolve to a
# real file in the same directory.
broken=0
for f in "$WORKSHOP_DIR"/*.md; do
    while IFS= read -r link; do
        [[ -z "$link" ]] && continue
        if [[ ! -f "$WORKSHOP_DIR/$link" ]]; then
            echo "  FAIL - broken link in $(basename "$f"): $link"
            broken=$((broken + 1))
        fi
    done < <(grep -oE '\]\([^)]*\.md[^)]*\)' "$f" | sed -E 's/^\]\(([^)]*)\)$/\1/')
done
if [[ $broken -eq 0 ]]; then
    echo "  ok - every internal markdown link resolves to a real file"
    HERDY_TEST_PASS=$((HERDY_TEST_PASS + 1))
else
    HERDY_TEST_FAIL=$((HERDY_TEST_FAIL + broken))
fi

herdy_test_summary_and_exit
