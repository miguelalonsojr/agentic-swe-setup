# show-me

A compact visual explanation skill for Prime Agent. The agent-facing guide is `SKILL.md`; there is nothing to run by hand.

## Source and adaptation

Adapted from HumanLayer's [show-me skill](https://github.com/humanlayer/skills/blob/main/plugins/show-me/skills/show-me/SKILL.md), introduced in [this article](https://www.humanlayer.com/blog/show-me-skill). The upstream skill is MIT licensed; see `LICENSE`.

This version uses Prime Agent's `bash` and `attach_image` tools for optional HTML artifacts instead of the upstream `Bash(open ...)` command. The skill is available when requested, including `/skill:show-me`; it does not change the repo's default response format.
