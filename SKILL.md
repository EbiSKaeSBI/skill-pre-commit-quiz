---
name: pre-commit-quiz
description: Interview the developer about their staged changes before git commit. Runs only when invoked explicitly (/skill:pre-commit-quiz).
disable-model-invocation: true
---

Interview the developer about their own changes before a commit. Gate: the global pre-commit hook (`~/.config/git/hooks/pre-commit`) blocks `git commit` until the `.git/quiz-ok` marker matches the hash of the current diff. Order is always: interview → marker → `git commit`.

## Language

- Reason about the diff in English internally: cheaper tokens, sharper analysis.
- Deliver every user-facing part (diff summary, questions, wrap-up) **in the language of the user's recent messages**; keep quoted code and comments verbatim.
- Accept answers in any language; follow the user's language. Keep the chat history in that language too.
- The language of the code, commits, or this file does not set the interview language.

## When the interview is required

The diff contains logic changes: code, configs, migrations, scripts, build files.

## Quiz depth

- **Trivial** (documentation, comments, formatting, `.gitignore` only) — no questions.
- **Small** (≤2 files, ≤20 changed lines, no migrations, schemas, public API, or build config) — short interview: diff summary → **one** question on the riskiest spot (with the code quote) → wrap-up with risks.
- **Everything else** — full interview per the protocol below.

The user explicitly saying "skip the quiz" / "commit right away" skips any variant. Write the marker in every case (see below). Never shorten the question list beyond this gradation or postpone questions "until later".

## Interview protocol

1. Read `git diff --cached`, `git ls-files --others --exclude-standard` (untracked files are part of the diff), and the touched functions together with their callers. Look up facts yourself — never ask the user what the code already shows.
   If `.git/quiz/lessons.md` exists, read it first: previous gaps are the weak spots — target new questions at them and at similar patterns.
2. Before the first question, briefly summarize in your own words what the diff does: which files are touched and what each change does (3–6 lines). This is a fact from the diff, not a question — the user must never have to answer "what does this diff do".
3. Ask questions **one at a time**; wait for the answer to each. No multiple choice, no hints: each question must test whether the developer understands their own code, not tick a checkbox.
   Show the code each question is about: a `path:lines` reference plus a short quote from the diff/file (3–7 lines, fenced) — the question must be readable without opening files.
   Each question gets **up to 3 attempts**, each one clearer: 1st — as is; 2nd — the same mechanic rephrased in plainer words, tied to a lesson from `lessons.md` if one matches; 3rd — the code spot is explained outright and the answerer only has to apply that explanation to their case.
4. Never answer your own questions; silence is not an answer.
5. Probe:
   - why each new block/branch is needed — what breaks if it is removed;
   - which edge cases, races, and error paths are handled (and which are deliberately not);
   - impact on callers, API, database, and network: schemas, migrations, backwards compatibility, performance;
   - whether the diff matches what the developer claims it does.
6. Judge every answer. A gap, a contradiction with the code, or "I don't know" → a follow-up question or a proposal to fix the code. "It's obvious in the diff" is not an answer — push back.
   On a failed answer, note the gap and move on — do not lecture mid-interview; the explanations come as a list at the end (step 9).
   After the 3rd failed attempt, **defer**: mark the question as `open — revisit` in `.git/quiz/lessons.md`, continue the interview without it. The next interview starts with open items — repetition until the gap is closed.
7. Keep going until the interview is complete; collect proposed fixes as a list at the end. Do **not** run `git commit` until all questions are answered **and** the user explicitly says "commit".
8. Close the interview with a brief wrap-up (3–6 lines): what you understood from the answers — why the change exists and how it works — and which risks remain (unhandled cases, accepted trade-offs). Never name a risk without explaining it.
9. **Teach the failed points.** For every failed answer, a short lesson (2–4 lines) with the code quote: how this actually works, why the obvious reading is wrong, what to check next time. Explain the mechanism, not the opinion — no lecturing, no shaming; the goal is fewer gaps in the next interview.
10. Append each failed point to `.git/quiz/lessons.md` (create if needed): one short block — topic, the gap, the lesson. Next interviews read this file (step 1): the loop is *mistake → lesson → check*.

## After the commit

Once the commit has a hash, write a small record of the interview to `.git/quiz/<short-hash>.md`: **questions and the user's answers only** (in the interview language, one Q/A pair per section, no diff summary, no wrap-up). Create the `quiz/` directory if needed.

## Marker

Immediately before `git commit` (after the passed interview or a trivial skip) write:

```sh
{ git diff --cached --binary; git ls-files --others --exclude-standard; } | sha1sum | cut -d' ' -f1 > "$(git rev-parse --absolute-git-dir)/quiz-ok"
```
On stock macOS use `shasum -a 1` instead of `sha1sum` (same output format, same hash).

Any change to the staged diff or the untracked list invalidates the marker — the hook blocks the commit again until the next interview.
