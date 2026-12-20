---
name: file-bug
description: File a bug as a GitHub issue in the right studio repo, investigated first. A read-only investigator searches a clean checkout for clues (the files and lines involved, recent commits that touched them, covering tests, error logs), names the likely cause, proposes a concrete fix and the engineering skill to run, and checks for duplicates; the bot then files the issue with labels. Use when the user types /blairacuda:file-bug <what's broken> [--repo owner/name], or asks to file, log, report or open an issue for a bug, crash, error or regression in a wigglewing or blairacuda repo.
argument-hint: "<what's broken, in your words>  [--repo owner/name]"
---

# /blairacuda:file-bug: investigate → file as the bot

1. `KIND` = `bug`.
2. Read `$(blairacuda-root)/flow/issue.md` and run it exactly, with the argument as the report.
