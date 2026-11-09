---
name: egm-drift-check
description: Use when the user explicitly requests an implementation drift check against a named approved and implemented spec.
disable-model-invocation: true
---

# EGM drift check

A one-off, read-only comparison checks one named approved spec against its implementation. Run only for `/skill:egm-drift-check <spec-path>` or an explicit natural-language request naming that spec. Installing this skill, mentioning EGM, or finishing implementation does not trigger it. The report starts no implementation work and adds no approval gate.

## Controller

1. Confirm the existing spec, approval, implementation scope, checkout, and selected companions. Ask for an absent or ambiguous target, a proposal with no approved implementation, or scope that cannot identify the implementation. Review a plan instead of the approved spec only on explicit request. Never infer permission to inspect another repository or a whole spec directory.
2. Use the current checkout revision unless the user explicitly selects another code revision. If the selected revision differs from the provided checkout, ask for a checkout verified at the selected revision or a verified read-only snapshot before dispatch; never read current-checkout files and label them as historical. Record both spec revision and code revision, or say when either is unavailable. Resolve the configured `general` role and thinking level using the existing role-routing instructions. Generate a new report ID and send exactly one fresh RLM child the packet below with absolute target, selected companion paths, checkout path, code revision and report ID. Do not send the parent transcript, implementation claims, private rationale or summaries, unrelated artifacts, or answers. State read-only limits: the shared filesystem does not enforce them.
3. Wait for the child's actual reply and settled status. If delegation is unavailable, the child fails or does not settle, a necessary source cannot be read, or author-only context reaches the child, the result is `Incomplete`. No controller-context substitute or automatic retry can turn that run into a clean finding. Preserve available coverage and failure details.
4. Save the completed report once under a new session/task artifact path keyed by the report ID. Do not overwrite spec, source, prior reports, or SDD ledger. Return a short summary and report link. The author and user resolve any difference through the existing review process; this check does not edit code or approve deviations.

## Reviewer packet

Send only this packet with actual paths, revisions, and a fresh report ID. The child replies through `agent_message.send(..., receiver_role="parent")`, and does not write the report to disk.

```text
Report ID: egm-drift-001
Target approved spec: /absolute/path/to/approved-spec.md
Spec revision: supplied revision or unavailable
Selected companions: none or absolute paths explicitly selected
Checkout: /absolute/path/to/checkout
Code revision: current checkout revision or explicitly selected revision

Before comparing files, verify the actual source revision matches the selected code revision; if it differs or cannot be verified, report `Incomplete` and do not claim a match or divergence from another revision. Read the named spec, companions and relevant implementation sources in the named checkout verified at the selected revision. For unclear source locations, use bounded search in this checkout, not a repository-wide scan by default. Read referenced files and relevant tests when useful, but do not run code or tests, edit files, write a report, spawn agents, or retrieve parent/sibling conversations or memory. Do not treat a missing keyword or symbol as proof of missing behavior. An equivalent implementation under another name can satisfy a requirement. Source that delegates a necessary behavior (for example to persistence.py) cannot establish that behavior if the delegate cannot be read. Mark unreadable necessary source as incomplete evidence, not as a confirmed mismatch. Cite spec and actual source/test locations for each conclusion. Reply with exactly these sections:

## Scope
State target and spec revision, checkout and code revision, selected companions, files actually read, requirements checked, and requirements not checked. State the inspected scope explicitly.

## Confirmed divergence
List each static-evidence-backed difference, its spec location, source or test location when applicable, observed behavior and the conflict. Report intentional deviations too. If none, state none confirmed; do not imply unchecked requirements match.

## Unresolved coverage
List requirements with insufficient evidence, missing/unreadable references, unclear scope, and static-inspection limits. An unknown is neither matching behavior nor confirmed divergence.

## Disposition
Write exactly one: Divergence found | No confirmed divergence in inspected scope | Incomplete. Use Incomplete when necessary source is unavailable, selected scope cannot be established, or known author-only contamination occurred. Use the clean disposition only within the stated inspected scope. Even a clean report is not proof of implementation correctness.
```

The controller also marks a failed or unsettled reviewer `Incomplete`, regardless of any partial reply. A report cannot authorize code changes or bypass tests, human review, or approval.
