#!/usr/bin/env bash
set -uo pipefail
# shellcheck source=/dev/null
. "$REPO_ROOT/tests/lib/sandbox.sh"
# shellcheck source=/dev/null
. "$REPO_ROOT/scripts/lib.sh"

IP="$REPO_ROOT/scripts/install-prime.sh"
assert_contains "$(cat "$REPO_ROOT/justfile")" "install: install-prime" "only Prime installed"
PDIR="$(prime_dir)"
SETTINGS="$PDIR/settings.json"
HARNESS="$PDIR/harness/harness_state.json"
MANIFEST="$PDIR/.agentic-swe-setup.json"

# --- absent harness: warn, skip, exit 0 ---
out=$("$IP" 2>&1); assert_eq "$?" 0 "install-prime exits 0 without prime-agent"
assert_contains "$out" "prime-agent not on PATH" "warned about missing prime-agent"
[ -e "$SETTINGS" ] && fail "install-prime wrote despite no prime-agent"

# --- missing jq: warn and skip, still exit 0 ---
stub_cmd prime-agent
out=$(PATH="$(path_without jq)" "$IP" 2>&1)
assert_eq "$?" 0 "install-prime exits 0 without jq"
assert_contains "$out" "jq not on PATH" "warned about missing jq"
[ -e "$SETTINGS" ] && fail "install-prime wrote a config without jq"

# --- full install ---
stub_cmd git
stub_superpowers
mkdir -p "$SUPERPOWERS_DIR/skills/de-slop"
printf '%s\n' '---' 'name: de-slop' 'description: collision stub' '---' > "$SUPERPOWERS_DIR/skills/de-slop/SKILL.md"
[ ! -e "$SWE_SKILLS_DIR" ] || fail "shared checkout exists before install"
"$IP" >/dev/null 2>&1 || fail "install-prime failed"
[ ! -e "$SWE_SKILLS_DIR" ] || fail "install created a shared checkout"
[ -f "$SANDBOX/git.log" ] || fail "git stub was not called for Superpowers"
assert_not_contains "$(cat "$SANDBOX/git.log")" 'swe-skills' "install git never uses the shared URL or path"

# Settings carry the model defaults.
assert_eq "$(jq -r '.defaultProvider' "$SETTINGS")" "anthropic" "default provider"
assert_eq "$(jq -r '.defaultModel' "$SETTINGS")" "claude-opus-5" "default model"
assert_eq "$(jq -r '.defaultThinkingLevel' "$SETTINGS")" "high" "default thinking"
assert_eq "$(jq -r '.compaction.reserveTokens' "$SETTINGS")" 16384 \
    "compaction settings merged into settings.json"

# Every role became a harness subagent spec, keyed with underscores.
for a in "${PRIME_AGENTS[@]}"; do
    key=${a//-/_}
    assert_eq "$(jq -r --arg k "$key" '.entries.subagent[$k].kind' "$HARNESS")" \
        "subagent" "spec $a is a subagent entry"
    assert_eq "$(jq -r --arg k "$key" '.entries.subagent[$k].metadata.managed_by' \
        "$HARNESS")" "agentic-swe-setup" "spec $a is marked managed"
    model=$(jq -r --arg k "$key" '.entries.subagent[$k].metadata.model' "$HARNESS")
    assert_eq "$model" "$(jq -r --arg a "$a" '.agent[$a].model' \
        "$REPO_ROOT/prime/anthropic.json")" "spec $a records its model"
    # The spec text must name the model, or a dispatch cannot use it.
    assert_contains "$(jq -r --arg k "$key" '.entries.subagent[$k].content' \
        "$HARNESS")" "$model" "spec $a content names its model"
done

# Prime Agent renders a spec's content through compactText() at 180 chars
# (refinement.js:14). Before this was fixed, all eight specs overran and the
# truncated tail was always the dispatch form, so the roster named roles
# without showing a usable dispatch for any of them. Both ladders install
# through the same generator, so this is asserted for whichever provider is
# currently installed — the anthropic and openai selectors differ in length,
# and only checking one leaves the other's cap unguarded.
assert_render_cap_and_read_only() {
    local provider=$1
    local cfg="$REPO_ROOT/prime/$provider.json"
    local a key content model thinking want read_only hint
    for a in "${PRIME_AGENTS[@]}"; do
        key=${a//-/_}
        content=$(jq -r --arg k "$key" '.entries.subagent[$k].content' "$HARNESS")
        [ "${#content}" -le 180 ] || \
            fail "$provider spec $a content is ${#content} chars; the render cap is 180"

        # The dispatch form leads, so truncation can only ever cost the hint.
        model=$(jq -r --arg a "$a" '.agent[$a].model' "$cfg")
        thinking=$(jq -r --arg a "$a" '.agent[$a].thinking' "$cfg")
        want="await rlm(task, name=\"$a\", model=\"$model\", thinking=\"$thinking\")"
        case "$content" in
            "$want"*) ;;
            *) fail "$provider spec $a does not lead with its dispatch form: [$content]" ;;
        esac

        assert_eq "$(jq -r --arg k "$key" '.entries.subagent[$k].metadata.thinking' \
            "$HARNESS")" "$thinking" "spec $a records its thinking"

        # Read-only intent must show up as the " | read-only" marker that
        # merge-prime.sh emits, not merely as prose — `explore`'s hint says
        # "read-only exploration" without `explore` itself being read-only,
        # so a bare substring match on "read-only" can pass for the wrong
        # reason.
        read_only=$(jq -r --arg a "$a" '.agent[$a].readOnly // false' "$cfg")
        if [ "$read_only" = "true" ]; then
            assert_contains "$content" " | read-only" \
                "$provider spec $a content marks read-only"
        else
            assert_not_contains "$content" " | read-only" \
                "$provider spec $a content does not falsely claim read-only"
        fi

        # The hint is the only part of the spec the ladder file supplies; the
        # dispatch form and the read-only marker are both derived from fields
        # the assertions above already read. Without this, dropping the hint
        # from the generator satisfies every other check here, and the 93-char
        # hint budget in test_prime_configs.sh guards data nothing consumes.
        hint=$(jq -r --arg a "$a" '.agent[$a].hint' "$cfg")
        assert_contains "$content" "$hint" \
            "$provider spec $a content carries its hint from $provider.json"
    done
}
assert_render_cap_and_read_only anthropic

# Superpowers links first; the ten repository-owned guides win collisions.
assert_symlink_to "$PDIR/skills/brainstorming" \
    "$SUPERPOWERS_DIR/skills/brainstorming" "superpowers skill linked"
for s in confluence-diagrams de-slop generating-design-doc low-level-design \
         clean-architecture clean-coding ddd-expert design-patterns-expert \
         pragmatic-engineer system-designing; do
    assert_symlink_to "$PDIR/skills/$s" \
        "$REPO_ROOT/skills/$s" "repository-owned skill $s linked"
done
assert_symlink_to "$PDIR/skills/de-slop" "$REPO_ROOT/skills/de-slop" \
    "repository-owned skill wins Superpowers collision"
assert_symlink_to "$PDIR/skills/using-superpowers" \
    "$REPO_ROOT/skills/using-superpowers" "local usage guide wins Superpowers collision"
assert_contains "$(cat "$PDIR/skills/using-superpowers/SKILL.md")" \
    'If another skill prescribes an exact first-message format, follow that format instead of adding an announcement.' \
    "usage guide respects a skill's exact first-message format"
assert_symlink_to "$PDIR/skills/jira-fu" \
    "$REPO_ROOT/skills/jira-fu" "existing local skill linked"
for s in dispatching-parallel-agents routing-model-tiers \
         subagent-driven-development using-git-worktrees; do
    assert_symlink_to "$PDIR/skills/$s" \
        "$REPO_ROOT/skills/$s" "local skill $s overrides Superpowers for Prime"
done
[ -e "$PDIR/skills/not-a-skill" ] && fail "linked a directory with no SKILL.md"

assert_symlink_to "$PDIR/AGENTS.md" "$(rendered_agents_md prime anthropic)" "instructions linked"
installed=$(cat "$PDIR/AGENTS.md")
assert_contains "$installed" "$(harness_heading prime)" "Prime Agent section installed"
assert_not_contains "$installed" "#### When running under OpenCode" "OpenCode section not installed"
assert_eq "$(jq -r '.provider' "$MANIFEST")" "anthropic" "manifest records provider"

# --- idempotent, and created_at is preserved across re-runs ---
first=$(jq -r '.entries.subagent.reviewer.created_at' "$HARNESS")
sleep 1
"$IP" >/dev/null 2>&1 || fail "second install-prime failed"
assert_eq "$(jq -r '.entries.subagent.reviewer.created_at' "$HARNESS")" "$first" \
    "created_at preserved on re-run"
n=$(find "$PDIR" -name 'AGENTS.md.bak.*' | wc -l)
assert_eq "$n" 0 "no spurious backup on re-run"

# --- explicit provider ---
"$IP" openai >/dev/null 2>&1 || fail "install-prime openai failed"
assert_eq "$(jq -r '.defaultProvider' "$SETTINGS")" "openai-codex" "explicit provider honoured"
assert_eq "$(jq -r '.defaultModel' "$SETTINGS")" "gpt-6.2-sol" \
    "Prime session defaults to the OpenAI Sol tier"
assert_eq "$(jq -r '.entries.subagent.reviewer.metadata.model' "$HARNESS")" \
    "openai-codex/gpt-6.2-sol" "reviewer uses the OpenAI Sol tier"
assert_eq "$(jq -r '.entries.subagent.implementer_light.metadata.model' "$HARNESS")" \
    "openai-codex/gpt-6.1-terra" "implementer-light uses the OpenAI Terra tier"
assert_eq "$(jq -r '.entries.subagent.reviewer_final.metadata.model' "$HARNESS")" \
    "openai-codex/gpt-6.3-astra" "reviewer-final uses the OpenAI Astra tier"
assert_render_cap_and_read_only openai
assert_symlink_to "$PDIR/AGENTS.md" "$(rendered_agents_md prime openai)" \
    "Prime instructions use the OpenAI render"
installed=$(cat "$PDIR/AGENTS.md")
assert_contains "$installed" 'openai-codex/gpt-6.2-sol' "OpenAI Prime instructions use selected model"
assert_not_contains "$installed" 'anthropic' "OpenAI Prime instructions have no Anthropic selector"
assert_not_contains "$installed" 'claude' "OpenAI Prime instructions have no Claude model name"
"$IP" anthropic >/dev/null 2>&1 || fail "reinstall-prime anthropic failed"
assert_symlink_to "$PDIR/AGENTS.md" "$(rendered_agents_md prime anthropic)" \
    "Prime instructions use the Anthropic render"
installed=$(cat "$PDIR/AGENTS.md")
assert_not_contains "$installed" 'openai' "Anthropic Prime instructions have no OpenAI selector"

# --- update preserves the installed OpenAI provider ---
bash "$REPO_ROOT/scripts/update.sh" >/dev/null 2>&1 || fail "update failed"
assert_eq "$(jq -r .provider "$MANIFEST")" "anthropic" "update kept current provider"
"$IP" openai >/dev/null 2>&1 || fail "reinstall-prime openai failed"
bash "$REPO_ROOT/scripts/update.sh" >/dev/null 2>&1 || fail "OpenAI update failed"
assert_eq "$(jq -r .provider "$MANIFEST")" "openai" "update kept OpenAI provider"
assert_symlink_to "$PDIR/AGENTS.md" "$(rendered_agents_md prime openai)" "update kept OpenAI render"
for s in confluence-diagrams de-slop generating-design-doc low-level-design \
         clean-architecture clean-coding ddd-expert design-patterns-expert \
         pragmatic-engineer system-designing; do
    assert_symlink_to "$PDIR/skills/$s" "$REPO_ROOT/skills/$s" \
        "OpenAI update keeps repository-owned $s"
done
[ ! -e "$SWE_SKILLS_DIR" ] || fail "update created a shared checkout"
assert_not_contains "$(cat "$SANDBOX/git.log")" 'swe-skills' \
    "install and update git never use the shared URL or path"

# --- skipped updates report missing prerequisites and preserve installed state ---
installed_before=$(cksum "$SETTINGS" "$MANIFEST" "$HARNESS")
for missing in prime-agent jq; do
    [ "$missing" != prime-agent ] || rm -f "$SANDBOX/bin/prime-agent"
    out=$(PATH="$(path_without "$missing")" bash "$REPO_ROOT/scripts/update.sh" 2>&1)
    assert_eq "$?" 0 "update skips without $missing"
    assert_contains "$out" "$missing not on PATH" "update identifies missing $missing"
    assert_contains "$out" "skipping update" "update reports skip without $missing"
    assert_not_contains "$out" "update complete" "skipped update is not complete"
    assert_eq "$(cksum "$SETTINGS" "$MANIFEST" "$HARNESS")" "$installed_before" \
        "update without $missing leaves installed state untouched"
    [ "$missing" != prime-agent ] || stub_cmd prime-agent
done

# --- unmanaged state survives a merge ---
tmp=$(mktemp)
jq '.theme = "tokyonight"' "$SETTINGS" > "$tmp" && mv "$tmp" "$SETTINGS"
jq '.entries.subagent.my_own = {id:"my_own",kind:"subagent",title:"mine",
    content:"mine",metadata:{}}' "$HARNESS" > "$tmp" && mv "$tmp" "$HARNESS"
"$IP" anthropic >/dev/null 2>&1 || fail "third install-prime failed"
assert_eq "$(jq -r '.theme' "$SETTINGS")" "tokyonight" "unmanaged setting survived"
assert_eq "$(jq -r '.entries.subagent.my_own.title' "$HARNESS")" "mine" \
    "unmanaged subagent spec survived"

# --- missing or invalid thinking rejects spec generation ---
malformed_provider="test-malformed-thinking-$$"
malformed_config="$REPO_ROOT/prime/$malformed_provider.json"
for a in "${PRIME_AGENTS[@]}"; do
    for mutation in missing null empty nonstring; do
        case "$mutation" in
            missing) jq --arg a "$a" 'del(.agent[$a].thinking)' "$REPO_ROOT/prime/anthropic.json" \
                > "$malformed_config" ;;
            null) jq --arg a "$a" '.agent[$a].thinking = null' "$REPO_ROOT/prime/anthropic.json" \
                > "$malformed_config" ;;
            empty) jq --arg a "$a" '.agent[$a].thinking = ""' "$REPO_ROOT/prime/anthropic.json" \
                > "$malformed_config" ;;
            nonstring) jq --arg a "$a" '.agent[$a].thinking = 1' "$REPO_ROOT/prime/anthropic.json" \
                > "$malformed_config" ;;
        esac
        assert_status 1 "$REPO_ROOT/scripts/merge-prime.sh" "$malformed_provider"
    done
done
rm -f "$malformed_config"

# --- comment guard aborts the whole install ---
rm -f "$PDIR/AGENTS.md"
cat > "$SETTINGS" <<'EOF'
{
  // hand-annotated
  "theme": "tokyonight"
}
EOF
assert_status 2 "$IP" anthropic
[ -e "$PDIR/AGENTS.md" ] && fail "install continued past the comment guard"

exit "$ASSERT_FAILURES"
