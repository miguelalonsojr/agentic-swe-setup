# Focused EGM Checks Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Strengthen the optional EGM design check for decision-changing assumptions and add a read-only, opt-in drift check for one implemented spec.

**Architecture:** Keep the existing pre-approval builder-check replacement and extend only its reviewer packet. Add a separate manual-only drift skill with one fresh child, then register its link and narrow natural-language routing in the existing installer and instructions. Both checks return unique reports using session/task artifacts; neither edits documents or adds an approval gate.

**Tech Stack:** Markdown Prime Agent skills and instructions, Bash installer/tests, Prime Agent RLM subagents.

**Spec:** `docs/superpowers/specs/2026-11-09-focused-egm-checks-design.md`

## Global Constraints

- The project uses `just test` as its documented test suite; the 2026-11-09 pre-edit baseline passed 22/22 test files. Keep the user-owned untracked PDF untouched.
- No automatic EGM activation, second design review, new spec format, multi-reviewer loop, new runtime, model role, global EGM preference, or extra approval gate. Do not install the upstream plugin.
- Retain `egm-design-check` activation, report dispositions and cold-reader limits. Both checks use the configured `general` role; OpenAI currently resolves to `openai-codex/gpt-6-sol` at `medium`.
- A fresh child gets named inputs and source it needs, not parent transcript, private rationale, or memory. Read-only is an instruction, not enforced filesystem isolation. Unavailable delegation, failed reads or contamination cannot produce a clean finding.
- Do not touch Prime live settings or issue a full install in development. Test installer changes in sandbox. Do not rewrite original docs, code, reports, or the SDD ledger when checking.
- Skill edits follow `writing-skills` RED/GREEN with a baseline pressure scenario before each skill change, followed by one realistic live scenario; both failures and non-events must be reported honestly.

## Review Focus

- A vague acceptance statement and missing recovery behavior in a draft: the design child identifies a material gap without inventing a requirement (Task 1).
- An explicit opt-in against a fast/bounded task: existing classification persists and the check does not create a design doc or gate (Task 1).
- A named approved spec with incomplete source support: drift results show unresolved coverage, not a claim of matching behavior (Task 2).
- A source file that happens not to contain a spec keyword: the drift child reads behavior before asserting confirmed divergence (Task 2).
- An occupied foreign drift-skill destination: install refuses it before settings or links change, and uninstall leaves it alone (Task 3).

---

## File responsibilities

| File | Role |
|---|---|
| `skills/egm-design-check/SKILL.md`, `README.md` | Existing fresh-reader design-review packet and human usage. |
| `skills/egm-drift-check/SKILL.md`, `README.md` | New named-spec drift review and human usage. |
| `AGENTS.md`, `build/prime/{anthropic,openai}/AGENTS.md` | Narrow opt-in routing source and generated provider renders. |
| `scripts/lib.sh`, `scripts/install-prime.sh`, `scripts/uninstall.sh` | New skill registration and exact owned-link protection. |
| `README.md` | List new skill and distinguish manual drift from automatic workflow. |
| `tests/test_egm_design_check_skill.sh`, `tests/fixtures/egm-design-check-scenarios.md` | Focused design-check contract and scenario input. |
| `tests/test_egm_drift_check_skill.sh`, `tests/fixtures/egm-drift-check-scenarios.md`, `tests/test_readme.sh` | Drift review, sandbox installation/ownership, and public documentation assertions. |

Generated provider renders are updated only by the existing renderer; no manual edits. Tests remain shell-based and use the existing sandbox. New scenario files are kept small and free of reviewer-only answers.

### Task 1: Stronger design check, same activation

**Files:** Modify `skills/egm-design-check/SKILL.md`, `skills/egm-design-check/README.md`, `tests/test_egm_design_check_skill.sh`, and `tests/fixtures/egm-design-check-scenarios.md` if the existing scenario needs a targeted addition. Do not change `AGENTS.md` or the existing activation rules in this task.

**Interfaces:** Consumes current `/skill:egm-design-check <document-path>` and existing `general` role. Produces the existing Understanding, Material gaps, Coverage and limitations, Disposition report with the same three dispositions and one fresh child.

- [ ] Step 1: Load `writing-skills`, `test-driven-development`, and `clean-coding`. Run the current skill against the incomplete intake fixture as a pressure scenario; record the actual missing assumption/recovery/acceptance detail, if any, without pretending an existing skill failed when it did not. Inspect `tests/fixtures/egm-design-check-scenarios.md` for input and keep the author-only oracle out of child context.
- [ ] Step 2: Add a failing focused assertion/scenario to `tests/test_egm_design_check_skill.sh` for a decision-changing assumption, failure/recovery case and acceptance evidence in `## Material gaps`; run `REPO_ROOT="$PWD" bash tests/test_egm_design_check_skill.sh`, confirm the intended RED, and fix the test if it fails for setup rather than behavior.
- [ ] Step 3: Extend only the existing packet's material-gap instructions, retaining severity filter, citations, no invented answers, three dispositions, child reply and settled-state rule; update its README for the stronger review.
- [ ] Step 4: Run the focused test GREEN and a realistic one-off fresh-child check against incomplete and complete fixture inputs. Confirm existing full-path replacement and fast/bounded nonactivation still hold. Run `just test`, inspect the diff and commit only this task's files when tests pass.

### Task 2: Named-spec drift review

**Files:** Create `skills/egm-drift-check/SKILL.md`, `skills/egm-drift-check/README.md`, `tests/test_egm_drift_check_skill.sh`, and `tests/fixtures/egm-drift-check-scenarios.md`.

**Interfaces:** Consumes an explicit `/skill:egm-drift-check <spec-path>` or a clearly named natural-language request, optional explicit companions and code revision; resolves one `general` child; produces Scope, Confirmed divergence, Unresolved coverage, and Disposition (`Divergence found` | `No confirmed divergence in inspected scope` | `Incomplete`). Output is a unique read-only session/task report link; it has no implementation action.

- [ ] Step 1: Load `writing-skills`, `test-driven-development`, `clean-coding`, and `pragmatic-engineer`. Build a small approved-spec/current-source fixture with one confirmed difference, one equivalent implementation under a different symbol, and one insufficiently sourced requirement. Run a no-skill fresh-child review to establish an observed baseline before writing the new skill; record whether it overclaims no drift or conflates unknown with divergence.
- [ ] Step 2: Add the focused shell test for manual-only metadata, named target, single fresh-child input, three dispositions, source-grounded divergence, unanswered coverage, no writes, unique report path, no unrequested auto-run. Confirm intended RED with `REPO_ROOT="$PWD" bash tests/test_egm_drift_check_skill.sh`.
- [ ] Step 3: Write the minimal Markdown skill and README: confirm target and checkout, use current checkout revision unless explicitly selected, request missing approval/scope information, read source and bounded search, optionally inspect tests, never execute code or spawn nested agents, wait for child reply plus settled status, mark missing/failed/contaminated runs `Incomplete`, save report once and link it. Avoid duplicating the design skill or importing upstream document-format requirements.
- [ ] Step 4: Run focused test GREEN and one realistic explicit one-off child check. Inspect the actual sources cited and distinguish confirmed difference from unknown and same behavior under another name. Run `just test`, inspect the diff and commit only this task's files when green.

### Task 3: Narrow routing, guarded installation and documentation

**Files:** Modify `AGENTS.md`, `scripts/lib.sh`, `scripts/install-prime.sh`, `scripts/uninstall.sh`, `README.md`, `tests/test_egm_drift_check_skill.sh`, `tests/test_readme.sh`; regenerate `build/prime/anthropic/AGENTS.md` and `build/prime/openai/AGENTS.md` through `render_agents_md`. Preserve the original design-check policy sentences.

**Interfaces:** Consumes Task 2's manual skill name and files. Produces opt-in natural-language routing only for a named implemented spec, guarded symlink lifecycle, and provider renders with unchanged role/model settings.

- [ ] Step 1: Load `test-driven-development`, `clean-coding`, and `pragmatic-engineer`. Extend tests for absent/owned/foreign drift destination in sandbox: both `install-skills.sh` and `install-prime.sh` refuse foreign before changing settings/links; uninstall removes only its owned link. Add README assertions for the 26-skill count and both opt-in commands, and provider-render policy assertions. Run focused tests and record intended RED.
- [ ] Step 2: Add `egm-drift-check` to `LOCAL_SKILLS`; guard its destination alongside the existing EGM name before settings writes and skill-only linking; skip foreign same-name upstream linking without changing other skill ownership; preserve foreign link on uninstall. Add one narrow `AGENTS.md` sentence for explicit drift routing and update README. Do not alter the existing design opt-in policy.
- [ ] Step 3: Regenerate both provider renders, run focused and full `just test`, check `git diff --check` and the final file list. In a sandbox exercise one install, foreign refusal and uninstall; confirm protected configuration, original documents, previous reports and SDD ledger have unchanged bytes. Commit only these files after verification.

## Finish

Run `agentic-manual-testing` for the user-visible one-off skill commands and `verification-before-completion` for completion claims. Request one independent whole-change review using `requesting-code-review` and its craft guides. Resolve findings through `receiving-code-review` without expanding the approved scope. Use `finishing-a-development-branch` and `compound-step` at the normal branch end; do not merge, install to live Prime, or modify the user PDF without separate authorization.
