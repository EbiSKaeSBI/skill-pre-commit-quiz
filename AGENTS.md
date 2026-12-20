# AGENTS.md — instructions for models

This repository is the source of the **pre-commit-quiz** system: an interview gate before `git commit`, enforced by a global git hook. If you are an agent working in a repository where this system is installed, follow the protocol below.

Authoritative full protocol (Russian, models read it fine): [`SKILL.md`](SKILL.md). Hold the quiz itself **in the user's language**.

## When the quiz fires

Before **any** `git commit` you are about to execute — requested by the user or initiated by you.

## When to skip without questions

- Trivial diff: documentation, comments, formatting, `.gitignore` only.
- The user explicitly says "без допроса" / "сразу коммить" (skip the quiz, commit right away).

Never shorten the question list on your own or postpone questions "until later".

## Quiz protocol

1. Read `git diff --cached`, `git ls-files --others --exclude-standard` (untracked files are part of the diff), and the touched functions together with their callers. Look up facts yourself — never ask the user what the code already shows.
2. Ask questions **one at a time**; wait for the answer to each. No multiple choice, no hints: each question must test whether the developer understands their own code, not tick a checkbox.
   Show the code each question is about: a `path:lines` reference plus a short quote from the diff/file (3–7 lines, fenced) — the question must be readable without opening files.
3. Never answer your own questions; silence is not an answer.
4. Probe:
   - why each new block/branch is needed — what breaks if it is removed;
   - which edge cases, races, and error paths are handled (and which are deliberately not);
   - impact on callers, API, database, and network: schemas, migrations, backwards compatibility, performance;
   - whether the diff matches what the developer claims it does.
5. Judge every answer. A gap, a contradiction with the code, or "I don't know" → a follow-up question or a proposal to fix the code. "It's obvious in the diff" is not an answer — push back.
6. Keep going until the quiz is complete; collect proposed fixes as a list at the end. Do **not** run `git commit` until all questions are answered **and** the user explicitly says "коммить" (commit).

## Before you commit

Write the gate marker (immediately before `git commit`, after the quiz or a trivial skip):

```sh
{ git diff --cached --binary; git ls-files --others --exclude-standard; } | sha1sum | cut -d' ' -f1 > "$(git rev-parse --absolute-git-dir)/quiz-ok"
```

The hook recomputes this hash on commit; any staged or untracked change invalidates the marker and blocks the commit again.
