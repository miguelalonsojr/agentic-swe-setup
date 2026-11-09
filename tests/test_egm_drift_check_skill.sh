#!/usr/bin/env bash
set -uo pipefail
# shellcheck source=/dev/null
. "$REPO_ROOT/tests/lib/sandbox.sh"

skill="$REPO_ROOT/skills/egm-drift-check/SKILL.md"
readme="$REPO_ROOT/skills/egm-drift-check/README.md"
fixture="$REPO_ROOT/tests/fixtures/egm-drift-check-scenarios.md"
assert_file "$skill" 'drift skill exists'
assert_file "$readme" 'drift README exists'
assert_file "$fixture" 'drift scenarios exist'
if [ -f "$skill" ]; then
    assert_eq "$(head -n 1 "$skill")" '---' 'frontmatter opens first'
    frontmatter=$(sed -n '2,/^---$/p' "$skill")
    assert_contains "$frontmatter" 'name: egm-drift-check' 'stable invocation name'
    assert_contains "$frontmatter" 'disable-model-invocation: true' 'manual-only metadata'
    assert_contains "$frontmatter" 'description: Use when' 'request-only discovery'
    body=$(cat "$skill")
    for heading in '## Scope' '## Confirmed divergence' '## Unresolved coverage' '## Disposition'; do
        assert_contains "$body" "$heading" "report contract contains $heading"
    done
    for disposition in 'Divergence found' 'No confirmed divergence in inspected scope' 'Incomplete'; do
        assert_contains "$body" "$disposition" "report defines $disposition"
    done
    assert_contains "$body" 'persistence.py' 'missing-source scenario explains incomplete coverage'
    assert_contains "$body" 'verified at the selected revision' 'historical code cannot be labeled from current checkout'
    assert_contains "$body" 'verify the actual source revision' 'reviewer checks revision before source conclusions'
fi
if [ -f "$readme" ]; then
    body=$(cat "$readme")
    assert_contains "$body" '/skill:egm-drift-check <spec-path>' 'one-off invocation'
    assert_contains "$body" 'Incomplete' 'unreadable sources cannot be clean'
fi
exit "$ASSERT_FAILURES"
