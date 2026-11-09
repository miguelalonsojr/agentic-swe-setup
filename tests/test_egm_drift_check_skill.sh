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
# Drift install refuses foreign destinations before settings or link writes.
. "$REPO_ROOT/scripts/lib.sh"
stub_cmd prime-agent
stub_cmd git
stub_superpowers
for case_name in absent owned foreign-file foreign-link; do
    export PRIME_AGENT_CODING_AGENT_DIR="$SANDBOX/$case_name/prime"
    mkdir -p "$(prime_dir)/skills" "$(prime_dir)/harness"
    printf '{"userSetting":"keep"}\n' > "$(prime_dir)/settings.json"
    printf '{"userHarness":"keep"}\n' > "$(prime_dir)/harness/harness_state.json"
    dest="$(prime_dir)/skills/egm-drift-check"
    case "$case_name" in
        owned) ln -s "$REPO_ROOT/skills/egm-drift-check" "$dest" ;;
        foreign-file) printf 'foreign drift\n' > "$dest" ;;
        foreign-link) ln -s "$SANDBOX/missing-drift" "$dest" ;;
    esac
    for entry in skills full; do
        before=$(cksum "$(prime_dir)/settings.json" "$(prime_dir)/harness/harness_state.json")
        if [ "$entry" = skills ]; then command="$REPO_ROOT/scripts/install-skills.sh"; else command="$REPO_ROOT/scripts/install-prime.sh"; fi
        output=$(bash "$command" 2>&1); status=$?
        case "$case_name" in
            foreign-*)
                [ "$status" -ne 0 ] || fail "$case_name $entry must refuse foreign drift"
                assert_contains "$output" "$dest" "$case_name $entry refusal names drift destination"
                assert_eq "$(cksum "$(prime_dir)/settings.json" "$(prime_dir)/harness/harness_state.json")" "$before" "$case_name $entry preserves config bytes"
                [ ! -e "$(prime_dir)/.agentic-swe-setup.json" ] || fail "$case_name $entry wrote manifest"
                [ ! -L "$(prime_dir)/skills/egm-design-check" ] || fail "$case_name $entry wrote design skill link"
                backups=$(find "$(prime_dir)" -name 'egm-drift-check.bak.*' -o -name 'settings.json.bak.*')
                assert_eq "$backups" '' "$case_name $entry made no backup"
                if [ "$case_name" = foreign-file ]; then assert_eq "$(cat "$dest")" 'foreign drift' 'foreign file stays intact'; else assert_eq "$(readlink "$dest")" "$SANDBOX/missing-drift" 'foreign link stays intact'; fi
                ;;
            *)
                assert_eq "$status" 0 "$case_name $entry installs drift: $output"
                assert_symlink_to "$dest" "$REPO_ROOT/skills/egm-drift-check" "$case_name $entry owns drift"
                ;;
        esac
    done
    output=$(bash "$REPO_ROOT/scripts/uninstall.sh" 2>&1); status=$?
    assert_eq "$status" 0 "$case_name uninstall: $output"
    case "$case_name" in
        foreign-file) assert_eq "$(cat "$dest")" 'foreign drift' 'uninstall retains foreign drift file' ;;
        foreign-link) assert_eq "$(readlink "$dest")" "$SANDBOX/missing-drift" 'uninstall retains foreign drift link' ;;
        *) [ ! -L "$dest" ] || fail "$case_name uninstall left owned drift link" ;;
    esac
done

for provider in anthropic openai; do
    render_agents_md prime "$provider" >/dev/null || fail "render instructions for $provider"
done
for source in "$REPO_ROOT/AGENTS.md" "$(rendered_agents_md prime anthropic)" "$(rendered_agents_md prime openai)"; do
    policy=$(cat "$source")
    assert_contains "$policy" 'For an explicit natural-language drift check of a named implemented spec, use `egm-drift-check` once; do not run it from a mention, installation, or feature completion.' "manual drift routing in $source"
done
exit "$ASSERT_FAILURES"
