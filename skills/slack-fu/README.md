# slack-fu

Read Slack messages and threads in Prime Agent through its existing Slack MCP plugin. This skill does not install a Slack app, create a bot token, or accept an API token file.

## Install the skill

From this repository, run `just install-skills`. This links `skills/slack-fu` into `~/.prime/agent/skills/slack-fu`. In an existing Prime Agent session, run `/reload` to discover the new skill; new sessions load it on startup.

## Connect Slack

1. In Prime Agent, open `/plugins` (or `/mcp`) and select **Slack**.
2. Sign in to the correct Slack workspace and approve the OAuth connection. If the workspace requires app approval, ask its Slack admin to approve the connection. Use an account with access to the channels you want read, including membership in private channels.
3. Confirm Slack is connected in `/plugins`; ask Prime Agent to read a message permalink as a live check. The agent can check `await mcp.list_connections()` and discover available Slack tools after the connection activates.

Do not paste Slack credentials into chat or configure an API token, `~/.slack-token`, environment variable, or repository secret for this skill. If the connection cannot read a channel, grant the account appropriate channel access or provide the message text to the agent; the skill does not bypass Slack permissions.

The agent uses discovered MCP tool schemas to read and verify a message and its thread before making claims or filing a ticket. It does not post to Slack unless you ask it to. Jira access remains separate from Slack access.
