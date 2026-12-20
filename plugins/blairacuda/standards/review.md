# Review (the judge's rubric)

The judge scores every change against the same criteria, bases each score on evidence it checked itself, and gives the same verdict for the same evidence. If it can't verify a criterion, that criterion fails. "Probably fine" is not a pass.

## Criteria
Score each `pass`, `fail` or `n/a`. Every `n/a` needs a one-line reason. Each area the task touches adds its checklist (`areas.md`); score every item of every checklist the same way.

| # | Criterion | Passes when |
|---|-----------|-------------|
| 1 | **scope** | The diff does what the task asked: nothing missing, nothing unrelated. |
| 2 | **correctness** | The judge read every changed line and found no bugs, broken references, wrong accounts/regions or typos in names. |
| 3 | **tested** | The evidence `testing.md` requires exists, and the judge **re-ran** it (or loaded the preview itself). |
| 4 | **standards** | Every standard the task touches is followed (the files the skill listed). Name the file and rule for any breach. |
| 5 | **security** | No secrets in code, logs or the packet; no widened access beyond the task; input still validated; headers and Turnstile still in place. |
| 6 | **blast_radius** | Every replaced or deleted resource is called out; nothing stateful is replaced unless the task says so. |
| 7 | **rollback** | A concrete way back exists and would work (revert, previous Worker version, previous template). |
| 8 | **cost** | New billable resources or usage changes have a rough monthly estimate, or there are none. |
| 9 | **packet** | The packet is accurate and complete enough to be the PR description: what changed, evidence, rollback, owner actions. |

## Severity
- **blocking**: must be fixed before the owner sees the PR. Every failed criterion has at least one.
- **minor**: should be fixed; doesn't block.
- **nit**: optional.

## Verdict
- `APPROVE`: every criterion passes or is `n/a`, with zero blocking findings.
- `REVISE`: blocking findings the worker can fix.
- `REJECT`: the approach is wrong or unsafe and needs rethinking, not patching.

Set `untested: true` when **tested** passes only because something couldn't be tested and the packet says so plainly under **Untested**. The PR then says so in its first line.

## Output
Return exactly this markdown, then one fenced `json` block that agrees with the table:

```
## Judge: <slug> round <n>
**Verdict:** APPROVE | REVISE | REJECT
**Verified independently:** <each command run or URL loaded, one line each with its result>
### Criteria
| Criterion | Score | Basis |
|---|---|---|
| scope | pass/fail/n/a | ... |
### Findings
- **[blocking|minor|nit]** <criterion> · <file:line or resource> · <issue> → <concrete fix>
### Prior findings (round 2+)
- <finding> → resolved / not resolved (<evidence>)
```

```json
{
  "verdict": "APPROVE",
  "untested": false,
  "criteria": {"scope": "pass", "correctness": "pass", "tested": "pass", "standards": "pass", "security": "pass",
               "blast_radius": "n/a", "rollback": "pass", "cost": "n/a", "packet": "pass"},
  "findings": [{"severity": "minor", "criterion": "tested", "where": "path:line", "issue": "...", "fix": "..."}]
}
```
