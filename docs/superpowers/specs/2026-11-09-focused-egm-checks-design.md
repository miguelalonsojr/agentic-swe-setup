# Focused EGM checks for design assumptions and implementation drift

## Intent

The current `egm-design-check` is an optional fresh-reader comprehension review. It runs once at the existing full-path pre-approval builder-check point when selected for that feature, or once against a named existing document on request. It does not check code against an approved design after implementation.

Extend this narrow arrangement to catch material assumptions and failure cases before approval, and to identify divergence between one approved, implemented design and current source on request. The existing Superpowers path selection, design authority, human approval, implementation plan, tests, code review, and SDD ledger remain unchanged. EGM here means an EGM-inspired review, not the complete upstream Elephant-Goldfish Model plugin.

## Goals and exclusions

- A selected full-path feature gets one stronger fresh-reader design check at the existing pre-approval point, instead of a second review stage. The one-off design command gets the same review contract.
- A user can request one read-only drift report for a named implemented spec after implementation. The report makes each confirmed difference checkable against the spec and source.
- Neither check runs from installing a skill, merely mentioning EGM, or completing a feature. Each check returns a unique report artifact, with coverage and failures stated.
- No new spec format, design directory, general EGM authoring mode, multi-reviewer swarm, automatic loop, weekly scan, automatic edit, policy change to fast/bounded/full selection, global EGM preference, or new approval gate.
- A clean check is not proof that the design is right or implementation is correct. It does not waive human review, tests, or manual verification.

A failure would be an unrequested review, a claim of no drift based on unchecked requirements, or an upstream plugin workflow overriding the existing approval flow.

## Approaches

- Selected: strengthen the existing `egm-design-check` packet and add a separate manual-only `egm-drift-check` skill for one named spec. Both reuse the current `general` role and session artifact conventions. This keeps the two user intents explicit and their reports small.
- Rejected: add drift questions and source comparisons to `egm-design-check`. That conflates a pre-implementation proposal with a post-implementation contract and invites an unnecessary code scan at design approval.
- Rejected: install upstream `/egm-review` and `/egm-drift-report`. Their multi-stage reviews, document layout, review loops, and directory-wide scans duplicate the current Superpowers process and increase cost and state to maintain.

## Design check

Keep the existing activation rules and controller. A full-path feature explicitly selected for EGM uses the same one fresh `general` child in place of the ordinary builder check. A direct `/skill:egm-design-check <document-path>` or explicit natural-language request checks only the named existing document and selected companions. A fast or bounded task does not acquire a design doc or a new gate.

Extend only the child's material-gap instructions within the existing report. After reconstructing the design from the document and referenced source, the child asks whether critical assumptions are supported, likely failure or recovery cases are specified where they change the design, and acceptance evidence can distinguish success from a partial or incorrect implementation. It reports only gaps that would change the design or prevent sound planning, ranks them, cites the exact document and any source read, says why each matters, and identifies where each answer belongs. It must not invent requirements or ask for routine implementation choices. Keep Understanding, Material gaps, Coverage and limitations, and Disposition with the existing three dispositions. Preserve neutral inputs, fresh-child isolation limits, read-only instruction, failure-as-`Incomplete` behavior, and the existing authoring and human-approval loop. Do not add a second child, checkpoint, or automatic rewrite.

## Drift check

Add a separate manual-only `/skill:egm-drift-check <spec-path>` for a named existing spec. An explicit natural-language request with a named spec may select it. If the target is absent, ambiguous, still a proposal, or lacks an identifiable implementation scope, ask for the target or scope before dispatch. The user may explicitly name companion documents and a code revision; otherwise use the current checkout revision and state that choice. Do not infer permission to inspect other repositories, run arbitrary code, or scan a whole spec directory. Checking a plan instead of its approved spec requires an explicit request and is not the default.

The controller resolves the configured `general` model and thinking level, then sends one fresh child the target's absolute path, explicitly selected companion paths, checkout location and revision, read-only instructions, and a unique report ID. It does not pass the parent conversation, implementation claims, private summaries, unrelated artifacts, or other author-only context. The child reads the spec and linked source. For requirements with unclear source locations, it may use bounded code search in the named checkout. It may inspect relevant tests as evidence but does not run code or tests, edit files, spawn agents, or read family conversation or memory. File access is cooperative, not sandbox-enforced.

The report contains:

1. Scope: spec and revision, checkout and code revision, companions, files read, requirements checked, and any requirements that could not be checked.
2. Confirmed divergence: each claimed mismatch or missing behavior, with spec location, source or test location when applicable, observed behavior from static evidence, and why it conflicts. Intentional deviations are still reported as differences, not silently approved. Do not mark a mismatch confirmed from a missing keyword alone.
3. Unresolved coverage: requirements without enough evidence, unreadable or missing references, unclear scope, and limits of static inspection. These are not counted as matching behavior or as confirmed divergence.
4. Disposition: exactly `Divergence found`, `No confirmed divergence in inspected scope`, or `Incomplete`. Use `Incomplete` if necessary sources could not be read, coverage cannot establish the selected scope, reviewer failed or did not settle, or author-only context reached the child. The clean disposition states its inspected scope; it never says the whole implementation is correct.

The controller waits for a child reply and settled status. No same-context substitution or automatic retry can turn a failed review into a clean one. Save a new report under the session/task artifact directory using the unique report ID, without changing the spec, code, earlier reports, or SDD ledger. Return the report link and a short summary. The author and user decide whether to update code, document an approved change in the spec, or accept a known difference through their existing review process. A drift report neither starts that work nor blocks an unrelated workflow.

## Integration and ownership

`AGENTS.md` owns the explicit opt-in and existing design-check replacement. Add only narrow routing for the separate manual drift request. Each EGM skill owns its own reviewer packet and report contract. Reuse `scripts/lib.sh` skill distribution and existing provider renders; guard the new installed skill destination before full or skill-only installation writes, preserving the existing EGM collision safety. No new runtime, model role, setting, state database, or upstream plugin. Update the skills list and human README for the new command and its limits. The pre-existing user-owned PDF in the worktree is not part of this feature.

The prior optional-EGM spec remains history, not a second source of current skill behavior. The new spec records the extension; existing approved design and plan files remain the design and execution authorities for their features.

## Verification

The existing project suite is `just test`; its pre-edit baseline was 22/22 test files passing on 2026-11-09. Before changing a skill, run a baseline agent scenario with the present skill to show where the design check misses a decision-changing assumption or failure/acceptance condition. Before writing the drift skill, run a no-skill scenario to show where a fresh agent overstates an unsupported no-drift conclusion; then test both with the instructions in place, including missing source and failed child cases. Use the writing-skills test-first discipline for each skill separately.

Check explicit opt-in, unselected ordinary workflows, single pre-approval dispatch, named-target scope, report dispositions, failed/missing reads, and unchanged files. Run sandbox installer and provider-render checks; the full `just test` suite; `git diff --check`; and one manual one-off review per command against safe, realistic fixtures. Validate the report links and that no document, code, configuration, or SDD ledger is rewritten. Source comparison reports are static evidence, not substitutes for tests or a user running the implementation.

## Decision left to implementation

Choose the smallest existing artifact-path convention that gives unique per-review reports. Use the existing role-routing instructions and keep each skill's packet self-contained. Exact reviewer wording and test fixture details belong in the implementation plan, provided they preserve these behavior and safety boundaries.

## Reference

[EGM](https://egm.dev/) and the [upstream source](https://github.com/google/elephant-goldfish-model/tree/e9e1f06aa4e26e95cd4ed37210a0632202c429e9) describe upstream brainstorm, design review, and drift reporting. This design adopts only a focused review prompt and named-spec drift report. It does not install or claim compatibility with the upstream plugin.
