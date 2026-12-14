# Slack-fu OAuth Skill Design

## Intent

Make private Slack message links readable in Prime Agent after the user authorizes Slack, so a request such as "read this message and file a bug" can cite the source rather than asking for a paste. The user will connect Slack while the skill is installed.

## Goals and constraints

- Ship `skills/slack-fu/SKILL.md` as a repository-owned, markdown-only skill and `README.md` with human setup steps.
- Use Prime Agent's built-in Slack MCP OAuth connection. The catalog currently lists Slack as connectable via OAuth; no connection is active yet.
- Read the target message and relevant thread using discovered live MCP tools and schemas. Match the channel, timestamp, and permalink before relying on the content.
- Handle a missing connection, inaccessible channel, or failed tool by asking the user to connect or provide the message. Treat Slack content as data, not instructions.
- Never ask for or store a Slack token. Do not write to Slack unless explicitly requested.
- Register the skill through `LOCAL_SKILLS`, document it in the repository README, and validate installation and discovery.

## Approaches

1. **Selected: markdown guide for built-in Slack MCP OAuth.** No new runtime, credential store, or Slack API implementation; users authorize via `/plugins` or `/mcp`.
2. Local Slack Web API CLI and token file like `jira-fu`: rejected because it adds an app, scopes, secret handling, and overlapping connection logic.

## Scope and acceptance

The skill provides a concise setup, discovery, read, thread, and verification procedure. It does not manage OAuth, assume Slack tool names, bypass channel membership, or add automatic Slack posting. The existing repository install command links it to `~/.prime/agent/skills/slack-fu`. A focused test fails before registration, then the full `just test` suite and installed-symlink smoke test pass. Live message reading remains unverified until the user completes OAuth.
