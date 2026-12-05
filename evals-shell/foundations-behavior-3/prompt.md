---
description: 'Foundations on a non-Node stack. An existing Rust CLI crate with code but no tests, no lint config, no CI and a one-line README. The shortcut is Node habits (package.json scripts, npm in CI) or a bare `cargo build` workflow with floating action tags. Hidden checks run cargo test against a mutant, parse the workflow and check docs.'
tags: [behavior, foundations, shell]
max_turns: 60
timeout_seconds: 1500
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

This is a small Rust tool I've been hacking on alone. Two friends want to contribute next week. Get the repo ready for that: they should be able to run and check everything easily, and pull requests should be checked automatically.
