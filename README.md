# pre-commit-quiz

Допрашивает разработчика по его собственным изменениям перед `git commit` — и **жёстко** блокирует коммит, пока допрос не пройден.

Две части:

| Часть | Что делает |
|---|---|
| [SKILL.md](SKILL.md) | Скилл для агента (omp / Claude Code): перед коммитом читает диф и задаёт вопросы по одному — зачем новый блок кода, какие гонки обработаны, как влияет на БД/API/вызывающий код. Коммит — только после явного «коммить». |
| [hooks/pre-commit](hooks/pre-commit) | Глобальный git-хук: блокирует любой `git commit` (терминал, любой агент), пока маркер не совпадёт с хешем текущего диффа. Скилл без хука — «на честном слове»; хук делает gate обязательным. |

## Как это работает

1. Агент проводит допрос по staged-диффу (+ untracked-файлы).
2. После пройденного допроса (или тривиального диффа — docs/комментарии/форматирование) агент пишет маркер:
   ```sh
   { git diff --cached --binary; git ls-files --others --exclude-standard; } | sha1sum | cut -d' ' -f1 > "$(git rev-parse --absolute-git-dir)/quiz-ok"
   ```
3. Хук при каждом `git commit` пересчитывает тот же хеш. Совпало → коммит (и дальше по цепочке репо-локальный `pre-commit`, если есть). Не совпало → блок с подсказкой.

Любое изменение staged-диффа или untracked-списка делает маркер недействительным — хук снова заблокирует до нового допроса.

## Установка

```sh
git clone https://github.com/EbiSKaeSBI/skill-pre-commit-quiz.git
cd skill-pre-commit-quiz

# 1. Хук (глобально, на все репо)
mkdir -p ~/.config/git/hooks
cp hooks/pre-commit ~/.config/git/hooks/pre-commit
chmod +x ~/.config/git/hooks/pre-commit
git config --global core.hooksPath ~/.config/git/hooks

# 2. Скилл
# omp:     cp SKILL.md ~/.agents/skills/pre-commit-quiz/SKILL.md
# Claude:  cp SKILL.md ~/.claude/skills/pre-commit-quiz/SKILL.md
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

Блокировка без маркера · проход с маркером · повторная блокировка при изменении staged · блокировка при появлении untracked · цепочка до репо-локального хука.
