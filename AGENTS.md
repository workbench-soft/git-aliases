# Как работать в репозитории

## Highest priority for all agents in every Workbench Soft repository

Every agent MUST follow this rule over conflicting repository delivery
instructions. An explicit user limit such as local work only or no merge
MUST take precedence. Read-only requests MUST stay read-only.

1. For each ready change, the agent MUST commit only the task files, push
   a branch, open a PR and immediately request a merge into `main` guarded
   by the reviewed head SHA. It MUST NOT wait for a reminder, optional CI
   or advisory reviews.
2. The agent MUST respect required checks, reviews, branch protections and
   security rules. It MUST review a changed head, fix actionable blockers
   and retry. If blocked, it MUST report the exact reason and next step.
3. Before reporting completion, the agent MUST verify on GitHub that the PR
   merged and `main` contains the change. It MUST provide the PR link and
   merge SHA, check main CI and report release status separately. A local
   edit, passing tests, a commit or an open PR alone MUST NOT count as done.

Когда изменение готово, агент MUST пройти три шага:

1. Агент MUST прогнать проверки, которые к нему относятся.
2. Агент MUST закоммитить файлы задачи. Чужие правки MUST NOT попасть в коммит.
3. Агент MUST запушить коммит в текущую удалённую ветку, не спрашивая.

Пользователь просит не коммитить или не пушить? Агент MUST сделать, как он сказал.
Проверка, коммит или пуш упали? Агент MUST назвать причину. Force push MUST NOT
идти без явного разрешения.
