#!/bin/sh
# Установка pre-commit-quiz: глобальный git-хук + скилл каждому найденному агенту.
set -e
cd "$(dirname "$0")" 2>/dev/null || cd "$HOME"

# curl|sh: при пайпе файлов репо нет — клонируем в кэш.
if [ ! -f hooks/pre-commit ]; then
	dest="$HOME/.cache/skill-pre-commit-quiz"
	git clone --depth 1 https://github.com/EbiSKaeSBI/skill-pre-commit-quiz.git "$dest" 2>/dev/null || git -C "$dest" pull -q
	cd "$dest"
fi

# 1. Git-хук — агент-агностичен: gate работает в терминале и для любого агента.
mkdir -p ~/.config/git/hooks
cp hooks/pre-commit ~/.config/git/hooks/pre-commit
chmod +x ~/.config/git/hooks/pre-commit
git config --global core.hooksPath ~/.config/git/hooks
echo "✓ git hook → ~/.config/git/hooks/pre-commit (+ core.hooksPath)"

# 2. Канонический скилл (omp читает ~/.agents/skills).
mkdir -p ~/.agents/skills/pre-commit-quiz
cp SKILL.md ~/.agents/skills/pre-commit-quiz/SKILL.md
echo "✓ omp skill → ~/.agents/skills/pre-commit-quiz/"

# 3. Агенты с каталогом skills (формат SKILL.md) — только если установлены.
if [ -d "$HOME/.claude" ]; then
	mkdir -p ~/.claude/skills/pre-commit-quiz
	ln -sf "$PWD/SKILL.md" ~/.claude/skills/pre-commit-quiz/SKILL.md
	echo "✓ claude skill → ~/.claude/skills/pre-commit-quiz/ (symlink)"
fi

# 4. Агенты без каталога skills — указатель в глобальный файл правил.
POINTER='## pre-commit-quiz
Перед любым `git commit` следуй инструкции в ~/.agents/skills/pre-commit-quiz/SKILL.md: допрос по staged-изменениям (вопросы по одному, без подсказок), после допроса записать маркер .git/quiz-ok (команда в скилле) и только потом коммитить.'

for pair in \
	"$HOME/.config/opencode|AGENTS.md" \
	"$HOME/.gemini|GEMINI.md" \
	"$HOME/.codex|AGENTS.md"; do
	dir=${pair%|*}; file=$dir/${pair#*|}
	[ -d "$dir" ] || continue
	if grep -qF 'pre-commit-quiz' "$file" 2>/dev/null; then
		echo "• $file уже содержит указатель"
		continue
	fi
	printf '\n%s\n' "$POINTER" >> "$file"
	echo "✓ указатель → $file"
done

echo "Готово. Коммит теперь заблокирован до допроса в любом репо."
