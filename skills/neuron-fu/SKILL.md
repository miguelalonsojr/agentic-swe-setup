---
name: neuron-fu
description: Use when implementing, debugging, or reviewing changes in Gambit's Neuron repository (~/Projects/gambit-dev/Neuron or a worktree), including ROS 2 nodes, MAVROS, MAVLink, flight controllers, vehicle configs, and Docker images.
---

# Neuron engineering checks

Start with the affected vehicle configuration in `config/vehicles/`. Trace the active backend, topics, and parameters before changing shared code. Resolve paths from the active checkout or installed package, not the checkout location in the description.

## Topics and protocol

Reuse an existing ROS 2 topic whenever it provides the required data. Check the message type, namespace, remappings, and quality of service. Use the typed MAVROS interface for flight controller data. Never subscribe to raw MAVLink, even as a fallback. If a field appears to be missing, check the enabled MAVROS plugins and report any remaining gap.

Do not assume MAVLink v2. Some messages fall back to v1 while others use v2. Leave protocol handling to MAVROS.

## Implementation and review

| Change | Required treatment |
|---|---|
| Flight controller | Put controller-specific behavior in a dedicated file for that controller. Create one if none exists. Keep it out of shared callbacks. |
| Robot type | Put quad, rover, or fixed-wing behavior in separate vehicle-type files. Create a file for any new type. Keep vehicle selection independent of controller selection. |
| Conditionals | Do not compare against hardcoded strings or numbers. Use configuration for tunable values and enums or named constants for fixed values. |
| File access | Resolve files from configured locations or package resources. Never rely on `pwd`, the launch directory, or a fixed absolute path. |
| Edge runtime | Reuse callbacks and limit queue sizes. Avoid redundant polling, threads, allocations, and blocking work in callbacks. |
| Dependency change | Update the applicable Dockerfile as well as the dependency manifest. Follow the vehicle's backend or custom Dockerfile selection and check the affected build and runtime stages. |
| New parameters | Add every new flight control unit (FCU) or ROS 2 parameter to each applicable `config/vehicles/*.yaml` file. Node defaults alone do not configure the vehicle. |

## Before completion

- [ ] Confirm topic reuse, no raw subscription or version assumption, and separate files for controller and vehicle behavior.
- [ ] Check conditionals, file resolution from another working directory, and CPU and memory costs on the edge device.
- [ ] Check for race conditions between callbacks, timers, and shutdown. Reproduce competing updates in a test or simulation. Cover edge cases such as boundary values and missing, stale, or out-of-order data. For example, delay an old status update until after a disconnect. Verify that the late callback cannot mark stale data as current.
- [ ] Verify changed dependencies in the target image and check the effective FCU and ROS 2 parameters for affected vehicles. Report any checks not run.
