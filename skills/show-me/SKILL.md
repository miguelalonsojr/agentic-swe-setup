---
name: show-me
description: Use when the user asks to see, visualize, sketch, or simplify a codebase, design, diff, algorithm, or current discussion; also when invoked as /show-me.
---

# Show Me

Explain the current topic visually, with the smallest view that makes the point clear. Skip the preamble. Put a short explanation beside each view. Use only the calls, files, states, and boundaries relevant to the question. Ground sketches of existing code in the files or diff; label proposed code as proposed.

Choose the shape that fits:

- Algorithm or state transition: pseudocode.

```text
on(save)
  if content is unchanged
    return cached result
  write new content
```

- Runtime flow: an indented call tree.

```text
submitForm
  expandSkillMention
  launchAgent
  navigateToSession
    subscribeToEvents
```

- UI: a component tree with the relevant state and module boundaries.

```tsx
<SessionPage> (apps/example/src/routes/session.tsx)
  useSessionEvents()
  <SessionToolbar>
    <RunSkillButton> (packages/ui)
```

- File ownership or refactor scope: a shallow file tree with one responsibility per entry.

```text
src/
├── commands/       # parses user actions
├── sessions/       # owns session state
└── transport/      # sends API requests
```

- Component interaction or data flow: Mermaid when the chat client renders it. Otherwise use a text diagram.

```mermaid
sequenceDiagram
    participant UI
    participant Daemon
    UI->>Daemon: send expanded prompt
    Daemon-->>UI: stream result
```

- A change to an existing shape: a `diff` block. Keep enough unchanged context to show ownership and order.

```diff
 submitForm
+  expandSkillMention
   launchAgent
   navigateToSession
+    subscribeToEvents
```

Show the whole block instead when most of it is new or a copyable target is useful. Types and signatures can be the clearest view when the question is about a proposed interface. A request to restate a question or answer can use one compact visual and a sentence, without redoing the investigation.

## HTML artifacts in Prime Agent

For a visual UI, layout comparison, or concept too dense for a text diagram, create one focused, self-contained HTML file. Use real labels and data, and make it readable on desktop and mobile. Put a temporary explainer outside the repository unless the user asks to keep it. Return its absolute path so the user can open it. If a graphical browser is available and the user wants it opened, use Prime Agent's `bash("xdg-open /absolute/path/to/show-me-topic.html")` on Linux or the available browser interface, then check the result. Do not assume that `Bash(open ...)` or an HTML-rendering chat client exists. Use `attach_image` to inspect a screenshot if visual verification is needed.

Use one or several of these forms, not all of them. A diagram is a companion to the explanation, not a substitute for evidence or a required output in every reply.
