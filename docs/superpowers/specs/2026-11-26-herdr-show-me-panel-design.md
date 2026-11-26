# Herdr Show me panel design

## Intent

Prime Agent users running inside Herdr can invoke `show-me` and see each visualization in a dedicated, tabbed panel without copying terminal output. The layout keeps Herdr's existing terminal, spaces, agents, Files, and Changes surfaces. The user has approved a static in-panel preview and an external-browser action for HTML. The first release targets a local Prime Agent session in Herdr, not other coding agents or remote machines.

## Goals and limits

- Automatically publish a visualization when Prime Agent invokes the `show-me` skill in a Herdr terminal. Keep the ordinary concise chat explanation.
- Show pseudocode, call trees, component trees, file trees, code, types, and diffs as selectable text. Show Mermaid as a static image with its source available. Show HTML as a static image with an explicit Open in browser action. Include a supplied PNG/JPEG/SVG visual as an image.
- Group visualizations by the Herdr space that hosted the invoking agent. Show one inner tab per published visualization and select new items in the active space.
- Keep original source files, including Mermaid and HTML, beside any preview. Show a readable failure and source when preview conversion fails. Do not silently render an HTML file as text or claim a failed conversion succeeded.
- Preserve shipped Herdr files and the existing default layout. Do not change Herdr core, add an embedded browser, enable remote publishing, infer visualizations from arbitrary terminal text, or auto-open HTML in a browser.

The browser mockup at the temporary design companion showed the panel next to the terminal; the user approved its placement and inner tabs. The panel is resizable and can be closed without stopping the terminal.

## Approaches

1. Artifact bundle (selected): Prime Agent writes a small manifest, source, and preview asset. A personal Herdr mod reads the manifest and presents each entry. This separates generation from UI rendering, keeps the original formats, and requires no HTML execution in the mod.
2. Conversion inside the panel (rejected): The mod takes raw Mermaid and HTML and invokes renderers. This couples UI lifecycle and dependency failures to conversion, and a native Herdr mod still cannot display interactive HTML.
3. Screenshot-only (rejected): Rasterizing all content loses selectable text, diff semantics, and readable source when rendering fails.

## User experience

Clone the shipped `main` layout to a personal layout. The new layout keeps the same sidebar, terminal tab bar, active tab, status bar, and right-side Files/Changes stack. Add a Show me child to that stack and a control in a clone of the shipped `tabs` mod. The control shows, hides, and selects the Show me panel in the same manner as Files and Changes. Do not edit shipped layout or mod files: Herdr replaces them at startup.

The Show me mod displays the active space's visualization tabs. Each tab has a short title, a format indicator, a visual or text view, and a source/view-original action. HTML additionally has Open in browser. Selecting another Herdr space replaces the list with that space's items. A space with no items shows a brief empty state. Keep the panel size and its selected child under the cloned layout, not in the producer's manifest.

## Publication contract

The producer runs only when `show-me` is invoked. It checks for `HC_TERMINAL_ID`, uses `hc get <id> --json` to read the terminal's `herdr.space` label, and publishes only if the terminal is local and the label is present and valid. Outside Herdr it returns the usual chat answer without creating a panel artifact. Do not silently bind output to whichever space the app currently shows; an agent may finish while another space is selected. A subagent without a verifiable originating terminal does not publish directly; its parent may publish the final visualization.

A bundle lives under `~/.config/herdr-app/mods/show-me/` in a dedicated personal mod directory. For each visualization, the producer creates a unique, immutable entry directory under `assets/<space-id>/<entry-id>/`. The manifest names a short title, format (`text`, `mermaid`, `html`, or `image`), source filename, optional preview filename, and optional caption. The source and preview are sibling files in that entry directory, not arbitrary paths. The producer writes source and preview first, then publishes the manifest as the last atomic write. The consumer enumerates only manifests inside the current local space directory. The mod resolves only basenames within that entry directory, not URLs or absolute paths from the manifest. Keep each file bounded in size and the visible list bounded; no automatic deletion in the first release.

Source text for code, diff, pseudocode, trees, and Mermaid is UTF-8. Image assets are PNG, JPEG, or full-color SVG. The panel displays text with a read-only code or Markdown view as appropriate, and image assets with Herdr's `image()` (which resolves paths relative to app home). Preview assets therefore stay under the mod directory rather than an arbitrary `/tmp` path. HTML remains source plus a static PNG image; its explicit browser action opens only the validated local HTML source file. The manifest is data, never an executable instruction.

For Mermaid and HTML, Prime Agent invokes a locally available renderer to generate static previews and records a clear conversion error if rendering fails. The implementation must qualify the exact renderer and command before settling a dependency or browser-sandbox method. Do not fetch remote scripts or allow untrusted HTML network access as an incidental preview side effect. Any bundled renderer or new dependency requires its own test and documented installation path. If rendering is unavailable, retain source and show Preview unavailable rather than claiming visual parity. The acceptance check for the supported local setup requires successful previews for one Mermaid and one HTML example, not only the error state.

## Integration and verification

The Herdr mod loads the active space's bundle index on startup and on relevant file changes. It watches only its own local `assets` directory, cancels the watch on close, and offers a manual Refresh or gentle poll if watch registration fails. It does not run converters in `init()`: `herdr-app check` runs `init()` for real. On changes, a manifest that is not fully readable is ignored or shown as invalid without a crash; publication ordering prevents partial normal entries.

Before editing either existing project, run its documented test suite and record the result. Test manifest validation and per-space filtering with representative fixtures. Test text, image, Mermaid and HTML rendering in the mod; missing preview, malformed manifest, and missing source must leave a readable panel. Check the mod with `herdr-app check`, inspect `herdr-app status` for errors, switch to the cloned layout, and inspect a `herdr-app shot` screenshot. Exercise one real Prime Agent invocation inside a Herdr terminal and verify its output appears in the correct space, while an invocation outside Herdr still answers normally. Run the relevant repository tests and inspect diffs. Preserve existing uncommitted changes in both projects.

## Builder decisions

Use the repository's existing link mechanism for the `show-me` skill. Keep the bundle convention with the skill (a short reference file if the format exceeds the skill's discovery budget). A small publisher helper may reduce repeated manifest mistakes if it is necessary for reliable atomic publication; do not add a service or a general visualization framework. Decide exact validation bounds and preview renderer after probing the available Herdr version and local tools. Changes to the app's installed user configuration remain personal; no modification of the Herdr source checkout is expected.
