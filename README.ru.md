# pre-commit-quiz

Допрашивает разработчика по его собственным изменениям перед `git commit` — и **жёстко** блокирует коммит, пока допрос не пройден.

[English documentation](README.md)

Две части:

| Часть | Что делает |
|---|---|
| [SKILL.md](SKILL.md) | Скилл для агента (omp / Claude Code): перед коммитом читает диф и задаёт вопросы по одному — зачем новый блок кода, какие гонки обработаны, как влияет на БД/API/вызывающий код. Коммит — только после явного «коммить». Рассуждения о дифе — на английском (меньше токенов); пользовательская часть — пересказ, вопросы, итог — на языке пользователя. |
| [hooks/pre-commit](hooks/pre-commit) | Глобальный git-хук: блокирует любой `git commit` (терминал, любой агент), пока маркер не совпадёт с хешем текущего диффа. Скилл без хука — «на честном слове»; хук делает gate обязательным. |
| [AGENTS.md](AGENTS.md) | Инструкции для моделей и агентов (на английском). |

## Как это работает

1. Агент проводит допрос по staged-диффу (+ untracked-файлы).
2. После пройденного допроса (или тривиального диффа — docs/комментарии/форматирование) агент пишет маркер:
   ```sh
   { git diff --cached --binary; git ls-files --others --exclude-standard; } | sha1sum | cut -d' ' -f1 > "$(git rev-parse --absolute-git-dir)/quiz-ok"
   ```
3. Хук при каждом `git commit` пересчитывает тот же хеш. Совпало → коммит (и дальше по цепочке репо-локальный `pre-commit`, если есть). Не совпало → блок с подсказкой.

Любое изменение staged-диффа или untracked-списка делает маркер недействительным — хук снова заблокирует до нового допроса.

## Установка — все агенты сразу

```sh
# npx, без публикации в реестр — прямо из GitHub:
npx --yes github:EbiSKaeSBI/skill-pre-commit-quiz

# или curl | sh:
curl -fsSL https://raw.githubusercontent.com/EbiSKaeSBI/skill-pre-commit-quiz/main/install.sh | sh

# или по-старинке:
git clone https://github.com/EbiSKaeSBI/skill-pre-commit-quiz.git
cd skill-pre-commit-quiz && ./install.sh
```

Скрипт ставит хук и раздаёт допрос всем найденным на машине агентам:

| Агент | Механизм |
|---|---|
| omp | скилл в `~/.agents/skills/pre-commit-quiz/` |
| Claude Code | симлинк в `~/.claude/skills/pre-commit-quiz/` (если установлен) |
| opencode, Gemini CLI, Codex | указатель в глобальный файл правил (`AGENTS.md` / `GEMINI.md`) |

Идемпотентно: повторный запуск не дублирует указатели. Хук общий и агент-агностичный — gate живёт в самом git, поэтому блокировка работает даже для агентов без скилла и для коммитов в чистом терминале.

## Установка вручную

```sh
mkdir -p ~/.config/git/hooks
cp hooks/pre-commit ~/.config/git/hooks/pre-commit
chmod +x ~/.config/git/hooks/pre-commit
git config --global core.hooksPath ~/.config/git/hooks
cp SKILL.md ~/.agents/skills/pre-commit-quiz/SKILL.md   # omp; Claude: ~/.claude/skills/
```

## Коммит мимо агента (в чистом терминале)

Допрос физически не проводился, поэтому хук заблокирует. Обход — записать маркер под текущий дифф вручную (команда печатается в сообщении хука):

```sh
{ git diff --cached --binary; git ls-files --others --exclude-standard; } | sha1sum | cut -d' ' -f1 > "$(git rev-parse --absolute-git-dir)/quiz-ok"
```

Аварийный выход, как в любом git-хоке: `git commit --no-verify`.

## Совместимость

- **husky / локальный `core.hooksPath`**: репо-конфиг сильнее глобального — в таких репо этот хук просто не вызывается, ничего не ломается.
- **репо-локальный `pre-commit` в `.git/hooks`**: глобальный хук делает его `exec` после проверки маркера, код выхода сохраняется.
- Работает с любым агентом и в чистом терминале: gate живёт в самом git.

## Проверено

Блокировка без маркера · проход с маркером · повторная блокировка при изменении staged · блокировка при появлении untracked · цепочка до репо-локального хука · идемпотентность установщика · установка через npx с GitHub · установка через curl-пайп.
