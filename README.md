# pre-commit-quiz

Quizzes the developer about their own changes before `git commit` — and **hard-blocks** the commit until the quiz is passed.

[Документация на русском](README.ru.md)

Two parts:

| Part | What it does |
|---|---|
| [SKILL.md](SKILL.md) | Skill for the agent (omp / Claude Code): before a commit it reads the diff and asks questions one at a time — why each new block exists, which races are handled, how it affects the DB/API/callers. The commit happens only after an explicit "commit". Internal reasoning runs in English (fewer tokens); user-facing parts — summary, questions, wrap-up — are delivered in the user's language. |
| [hooks/pre-commit](hooks/pre-commit) | Global git hook: blocks any `git commit` (terminal, any agent) until a marker matches the hash of the current diff. A skill without the hook relies on the agent's honesty; the hook makes the gate mandatory. |
| [AGENTS.md](AGENTS.md) | English instructions for models/agents visiting this repo. |

## How it works

1. The agent quizzes the developer on the staged diff (+ untracked files).
2. After the quiz is passed (or for a trivial diff — docs/comments/formatting) the agent writes a marker:
   ```sh
   { git diff --cached --binary; git ls-files --others --exclude-standard; } | sha1sum | cut -d' ' -f1 > "$(git rev-parse --absolute-git-dir)/quiz-ok"
   ```
3. On every `git commit` the hook recomputes the same hash. Match → the commit goes through (then chained to the repo-local `pre-commit` if present). No match → blocked, with instructions.

Any change to the staged diff or the untracked list invalidates the marker — the hook blocks again until the next quiz.

## Install — all agents at once

```sh
# npx, no registry needed — straight from GitHub:
npx --yes github:EbiSKaeSBI/skill-pre-commit-quiz

# or curl | sh:
curl -fsSL https://raw.githubusercontent.com/EbiSKaeSBI/skill-pre-commit-quiz/main/install.sh | sh

# or the classic way:
git clone https://github.com/EbiSKaeSBI/skill-pre-commit-quiz.git
cd skill-pre-commit-quiz && ./install.sh
```

The script installs the hook and delivers the quiz to every agent found on the machine:

| Agent | Mechanism |
|---|---|
| omp | skill at `~/.agents/skills/pre-commit-quiz/` |
| Claude Code | symlink at `~/.claude/skills/pre-commit-quiz/` (if installed) |
| opencode, Gemini CLI, Codex | pointer in the global rules file (`AGENTS.md` / `GEMINI.md`) |

Invoked manually: type `/skill:pre-commit-quiz` (omp) or `pre-commit-quiz` in the chat, then ask the agent to commit — it runs the interview and writes the marker. Note the hook alone still blocks every commit: without the interview (or a trivial-skip marker) a commit goes through only via the manual marker command or `--no-verify`.

Idempotent: re-running does not duplicate pointers. The hook is shared and agent-agnostic — the gate lives in git itself, so blocking works even for agents without the skill and for commits in a plain terminal.

## Manual install

```sh
mkdir -p ~/.config/git/hooks
cp hooks/pre-commit ~/.config/git/hooks/pre-commit
chmod +x ~/.config/git/hooks/pre-commit
git config --global core.hooksPath ~/.config/git/hooks
cp SKILL.md ~/.agents/skills/pre-commit-quiz/SKILL.md   # omp; Claude: ~/.claude/skills/
```

## Committing without an agent (plain terminal)

No quiz physically happened, so the hook blocks. Escape hatch — write the marker for the current diff manually (the hook prints this command):

```sh
{ git diff --cached --binary; git ls-files --others --exclude-standard; } | sha1sum | cut -d' ' -f1 > "$(git rev-parse --absolute-git-dir)/quiz-ok"
```

Emergency bypass, as with any git hook: `git commit --no-verify`.

## OS support

| OS | Status |
|---|---|
| Linux | works out of the box (verified) |
| macOS | works — the hook falls back from `sha1sum` to `shasum -a 1` (stock macOS has no `sha1sum`; both produce the same hash) |
| Windows | hook runs via Git for Windows' bundled `sh` (present for any git user); run the installer (`npx`/`curl`/`./install.sh`) from Git Bash or WSL, not from cmd/PowerShell |

## Compatibility

- **husky / repo-local `core.hooksPath`**: repo config wins over global — in such repos this hook is simply not invoked, nothing breaks.
- **repo-local `pre-commit` in `.git/hooks`**: the global hook `exec`s it after the marker check, exit code preserved.
- Works with any agent and in a plain terminal: the gate lives in git itself.

## Verified

Blocked without marker · passes with marker · blocked again after staged change · blocked when untracked appears · chain to repo-local hook · installer idempotency · npx install from GitHub · curl-piped install.
