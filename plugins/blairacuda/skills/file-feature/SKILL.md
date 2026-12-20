---
name: file-feature
description: File a feature request as a GitHub issue in the right studio repo, investigated first. A read-only investigator searches a clean checkout for where the feature fits (the files, endpoints, screens and tables involved, related tests), proposes the change with an implementation sketch and checkable acceptance criteria, names the engineering skill to run, and checks for duplicates; the bot then files the issue with labels. Use when the user types /blairacuda:file-feature <what you want> [--repo owner/name], or asks to file, log or open an issue for a feature, enhancement or idea in a wigglewing or blairacuda repo.
argument-hint: "<what you want, in your words>  [--repo owner/name]"
---

# /blairacuda:file-feature: investigate → file as the bot

1. `KIND` = `feature`.
2. Read `$(blairacuda-root)/flow/issue.md` and run it exactly, with the argument as the report.
