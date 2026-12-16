# neuron-fu

`neuron-fu` records the project maintainer's Neuron engineering practices for implementation, debugging, and code review. The [agent guide](SKILL.md) covers ROS 2 and MAVROS subscriptions, controller and vehicle boundaries, race conditions, edge resource use, and deployment configuration.

Run `just install-skills` from `agentic-swe-setup`. In an existing Prime Agent session, run `/reload`. New sessions discover the skill at startup.

In a Neuron checkout or worktree, invoke `/skill:neuron-fu` directly or ask for a Neuron review. For example: “Review this Neuron change for stale callbacks and missing vehicle parameters.”
