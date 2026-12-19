---
name: session-handoff
description: Write or read a HANDOFF.md so work survives usage limits, a cleared chat, or a switch between AI tools. Use when the user says "handoff", "wrap up", "save progress", when nearing a usage limit, before clearing the chat, at any natural breakpoint in long work (milestone done, tests green, new phase, chat grown large), or at the start of a session when a HANDOFF.md exists in the project. Also when the user says "catch me up" on a project.
---

# Session handoff

Context windows and usage limits run out. A short handoff file lets a fresh session (any AI tool reading the folder) pick up without re-explaining.

## When (proactively, without being asked)
Pick a breakpoint where the work is in a clean, resumable state: a milestone finished, tests passing, before a new phase, or when the chat has grown large or a usage limit is near. Never mid-edit with broken code. Then write the handoff, save it, and tell the user in one line: "Saved to HANDOFF.md, safe to clear the chat."

## Writing a handoff
Create or overwrite `HANDOFF.md` in the project root:

```markdown
# Handoff: <project> (<date>)
## Goal
## Done (with proof: commands run, results)
## In progress / next 3 steps
## Gotchas learned (things that wasted time)
## Files touched
## Don't do
```

Keep it under about 60 lines. Facts, not narrative. Never put secrets in it. Save it so it survives the machine: if the project is a git repo, commit with message `handoff: <one line>`. With no repo, keep it in the project folder, never only in the chat.

If a gotcha is a lasting fact about the project, add it to the project's AGENTS.md too, so it is never relearned.

## Reading a handoff
At the start of a session, if `HANDOFF.md` exists, read it first, confirm the next step with the user in one line, then continue.

## "Catch me up" (on a project)
For the user, not for a new agent: get them back into a project fast. Read-only unless they say go.
1. Read HANDOFF.md, AGENTS.md (and anything it says to read at session start), `git status -s`, `git log --oneline -10`, unmerged branches, stray worktrees.
2. Check the handoff is still true: next steps already done in later commits? Work obsolete?
3. Reply in 4 lines, plain English, no commit logs:
   - **What this is:** one sentence.
   - **Where it's at:** what works, last change (date), anything uncommitted or stale.
   - **What's left:** 1-3 bullets.
   - **Next step:** one action or decision, recommendation first.
If something looks dead (stale branch, finished work in progress), suggest dropping it; don't delete without the user's OK.
