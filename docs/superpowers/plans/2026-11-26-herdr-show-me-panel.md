# Herdr Show me Panel Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Prime Agent `show-me` invocations inside a local Herdr terminal publish visualizations automatically to a tabbed, native panel in a personal clone of Herdr's main layout.

**Architecture:** The producer writes immutable per-space visualization bundles under the personal Herdr mod directory and publishes their manifests last. The Herdr mod reads and validates those bundles, renders source text or supplied images, and offers an explicit external-open action for HTML. A cloned layout and tabs mod add the Show me panel without changing shipped files.

**Tech Stack:** Prime Agent Markdown skill, Python standard library publisher, Herdr GPUI JavaScript mods, JSON layout, Mermaid CLI + headless Chromium where available.

**Spec:** `docs/superpowers/specs/2026-11-26-herdr-show-me-panel-design.md`

## Global Constraints

- Do not modify Herdr's shipped `main` layout or mods; the app overwrites them at startup. Do not modify the Herdr source checkout.
- Scope publication to local Prime Agent in Herdr. Resolve the terminal's `herdr.space` label through `hc get "$HC_TERMINAL_ID" --json`, not the app's focused space.
- Preserve source text for every visualization. HTML is a static image in the panel and only opens in an external browser on explicit action; no embedded browser and no auto-open.
- Preserve unrelated dirty files in agentic-swe-setup and Herdr config. All file modifications to existing files use exact-match `edit`.
- Before any implementation edit, run the existing `just test` suite (23 test files at the prior baseline) and record current results. For Herdr config use `herdr-app check`, `herdr-app status`, and a visual `herdr-app shot`; no standalone Herdr source change is planned.
- Preview rendering is optional where the renderer is unavailable, but the installed local setup must demonstrate a successful Mermaid and HTML preview before completion. Never load untrusted HTML into the mod as executable content.
- Plan the GUI controls with the existing `mods/tabs/main.js` and `layouts/main.json` patterns. Show-me mod may load data from personal app home only.

## Review Focus

- An agent finishes while another Herdr space is selected: its bundle appears in the originating space, never the currently focused one. Task 1 test.
- A malformed manifest tries `../` or an absolute source/preview path: the panel does not read or open outside its entry directory. Task 2 test.
- A missing renderer or failed conversion leaves a source view and a visible "Preview unavailable" message. Task 3 test.
- An HTML source embeds external network calls or scripts: preview generation does not silently execute those with normal browser privileges. Task 3 test/probe; if isolated rendering cannot be demonstrated, pause and revise this design rather than disable Chromium's sandbox.
- A tab or layout switch happens while a bundle is being published: the mod ignores incomplete entries and updates after a complete manifest arrives, without losing the active space filter. Tasks 1 and 2 tests.

---

### Task 1: Producer contract and publishing helper

**Files:**
- Create: `skills/show-me/scripts/publish.py` in agentic-swe-setup.
- Create: `tests/test_show_me_publish.py` (Python standard-library unittest, run with the project interpreter from repo root).
- Modify: `skills/show-me/README.md` only if publication usage changes its existing description.

**Interfaces:**
- Consumes: an explicit visualization title, kind (`text|mermaid|html|image`), UTF-8 source or an existing source file, optional preview file, caption; the Herdr terminal ID from `HC_TERMINAL_ID`.
- Produces: `publish(title, kind, source, preview=None, caption='', *, terminal_id=None, app_home=None) -> Path | None`. Reads `hc get <id> --json`, validates a local `labels['herdr.space']`, writes `assets/<space-id>/<unique-id>/source.<ext>`, optional `preview.<ext>`, and a final atomic `manifest.json` under `<app_home>/mods/show-me/`. The manifest fields are `version: 1`, `title`, `kind`, `caption`, `source`, `preview` (nullable). The CLI accepts `--title`, `--kind`, `--source-file`, optional `--preview-file`, `--caption` and prints the manifest path only on success. Outside Herdr it exits 0 with no bundle and leaves the ordinary chat answer to the agent.

- [ ] **Step 1: Load `clean-coding` and write failing publisher tests.** Cover labeled local terminal, missing `HC_TERMINAL_ID`, missing/remote/invalid space label, selected-app-space mismatch, and atomic-last manifest publication. Stub `hc get` in a temporary PATH. Assert sources are immutable copies and preview/source are sibling basenames.
- [ ] **Step 2: Run `python3 -m unittest tests/test_show_me_publish.py -v` from agentic-swe-setup.** Expected: tests fail because the publisher is missing.
- [ ] **Step 3: Implement the smallest publisher helper and its CLI.** Use standard library, `Path` and `os.replace` for final manifest. Validate kind and bounded title/caption/source and preview size. Never accept a producer-provided space ID as a substitute for a validated `hc get` label. Document the exact CLI in the skill's README if needed.
- [ ] **Step 4: Rerun focused tests and `just test`.** Both must pass; report test counts and inspect `git diff --check`. Exercise CLI against a fake `hc` and temp app home without touching live Herdr state.

### Task 2: Personal Herdr mod and cloned layout

**Files:**
- Create: `~/.config/herdr-app/mods/show-me/mod.json`, `main.js`, and a small `bundle.js` (manifest validation / per-space filtering) with its test file under the same personal mod directory.
- Clone with Herdr's command: `layouts/main.json` -> `layouts/main-show-me.json`, `mods/tabs` -> `mods/show-me-tabs`; edit only the clones.

**Interfaces:**
- Consumes: Task 1's `version:1` manifest with source/preview sibling basenames under `mods/show-me/assets/<local-space-id>/<entry-id>/`.
- Produces: a native mod with tabs for current-space entries, selected source or preview, refresh and safe Open in browser for validated local HTML; a cloned layout whose right-side stack contains Files, Changes, Show me and whose top bar references cloned `show-me-tabs` mod. Reuses `layout.select {stack:'panel-body',child:'show-me'}` and the cloned tabs mod's existing per-space panel persistence.

- [ ] **Step 1: Load `clean-coding`, `clean-architecture` and write failing bundle-parser tests.** Assert fixed version and format, filtered space, no traversal/absolute filenames or symlink escape, no partial manifest, missing preview/source gives a readable status; test the same parser used by `main.js` rather than duplicating a test-only validator. Use a node runtime consistent with Herdr's mod loader for the pure parser test; check what the loader supports before choosing an import style.
- [ ] **Step 2: Run the parser tests before implementation.** Expected: failure due to missing `bundle.js` or missing behavior.
- [ ] **Step 3: Implement the personal mod with read-only text/code views (`TextView.markdown(...).raw_html(false)` or `EditorState`), `image()` for app-home SVG/PNG/JPEG, per-space tab buttons, and a source toggle.** Use `readTextFile`, a scoped `watchFolder`, a clear Refresh button, and graceful missing-preview state. Keep Herdr's no-DOM/no-HTML constraint. For Open in browser, validate the path via the parser and use an explicit `exec` action only on click; no URL from manifest is executable.
- [ ] **Step 4: Clone the main layout and tabs mod through `herdr-app do layout.clone` and `mod.clone`, then edit only the clones.** Preserve sidebar, terminal, status, Files, Changes, existing per-space panel logic. Add Show me stack child and a top-bar button; restrict the change to the personal layout. Verify the clone's mod references and the new third panel child.
- [ ] **Step 5: Run parser tests, `herdr-app check` on each new personal mod, and inspect `herdr-app status`.** Create sample entries in a temporary `HERDR_APP_HOME` for isolated checks. Switch to the cloned layout, inspect `herdr-app shot` with `attach_image`, then return to the previous layout if the user has not asked to switch permanently. No `.error` or app status errors may remain.

### Task 3: Prime Agent skill routing and preview generation

**Files:**
- Modify: `skills/show-me/SKILL.md` and `skills/show-me/README.md`.
- Create: `skills/show-me/references/herdr-artifact-bundles.md` only if the publication contract is too long for the main skill.
- Create or modify: focused test under `tests/` to assert Herdr detection, publication instruction, and no auto-browser opening (avoid mere magic-string tests; a small skill-application probe is preferred).

**Interfaces:**
- Consumes: Task 1's publisher CLI and the local Herdr panel from Task 2.
- Produces: on a `show-me` invocation inside a verified Herdr terminal, write source and preview through the helper while still replying concisely in chat; outside Herdr keep the present chat-only behavior.

- [ ] **Step 1: Load `writing-skills`, its TDD background, `clean-coding`, and `plain-technical-prose`; write a failing skill-use scenario.** A fresh-context agent asked for a short code tree in Herdr should not publish without new guidance. Record baseline. A separate plain terminal request must retain chat-only output.
- [ ] **Step 2: Qualify the actual local preview commands in isolated scratch directories.** Mermaid CLI must convert one valid graph to SVG/PNG. Headless Chromium must render one local HTML example to PNG with no unrestricted network or unsandboxed JS; inspect the output. Prefer a local pinned Mermaid CLI/Chromium path, not an invisible `npx` download. If safe HTML rendering cannot be qualified, report the blocker and obtain a design revision instead of bypassing safety.
- [ ] **Step 3: Add concise routing to `SKILL.md` and the optional reference.** Explain kind-to-file selection, `HC_TERMINAL_ID` check, helper CLI, preview conversion and fallback, and that publication is automatic only for verified local Herdr invocations. Keep original upstream shapes and attribution intact. Do not auto-open browser. Add setup instructions for any pinned preview tool/dependency.
- [ ] **Step 4: Rerun the scenario with the updated skill and probe a real Herdr-hosted Prime Agent invocation.** Confirm correct space receives a new tab and text remains in the agent reply; generate both a Mermaid and HTML preview, inspect via `herdr-app shot` and `attach_image`, and verify Open in browser is explicit. Simulate unavailable renderer and malformed file; source and error remain readable.
- [ ] **Step 5: Run `just test`, focused publisher/parser tests, `herdr-app check`, `herdr-app status`, `git diff --check`, and inspect the complete diff.** Preserve unrelated user files. Report documented assumptions and any formats whose preview remains unsupported.

## Self-review

The producer is independently testable without Herdr; the consumer validates what it reads; the skill connects them and qualifies the conversion boundary. Task 2 depends only on Task 1's manifest contract. Task 3 depends on the publisher and the mod for end-to-end confirmation. The five Review Focus conditions are assigned to tests or isolated probes. No task edits Herdr core or a shipped layout/mod. The planned helper and optional reference remain smaller than a general visualization service.
