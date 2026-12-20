# ER диаграма — TimeTravel Quest („Счупеният архив“)

База данни: Supabase (PostgreSQL). Пълната структура е в [`schema.sql`](schema.sql).

## Етап 4: акаунти, роли и цялата игра

```mermaid
erDiagram
  AUTH_USERS ||--|| PROFILES : "има профил"
  PROFILES ||--o{ USER_PROGRESS : "има напредък"
  MISSIONS ||--o{ USER_PROGRESS : "е решена в"

  AUTH_USERS {
    uuid id PK
    text email "вход с имейл и парола"
  }
  PROFILES {
    uuid id PK "= auth.users.id"
    text display_name "1–20 знака"
    text role "player или admin"
    text lang "bg или en"
    timestamptz created_at
  }
  MISSIONS {
    text id PK "напр. egypt-1"
    text chapter "egypt, antiq, med, ren, ind, timeline, finale, thrace, otto, secret, otto-secret"
    int position
    text type "odd, quiz, chrono, map, cipher, hidden, machine, match, case, boss, page, echo, clue"
    text objects "3D обекти"
    int correct_index
    text reward "артефакт"
    jsonb content "текстове BG и EN"
  }
  USER_PROGRESS {
    bigint id PK
    uuid user_id FK
    text mission_id FK
    int points "0–200"
    int hints_used
    int wrong_answers
    timestamptz completed_at
  }
```

`auth.users` е вградената таблица на Supabase Auth (имейл и парола). Основните три таблици на приложението са **profiles**, **missions** и **user_progress**.

## Как се пази цялата игра в 3 таблици

Не създадохме отделна таблица за всяка тайна или бос. Всичко, което играчът може да „постигне“, е ред в **missions**, а постигнатото е ред в **user_progress**. Така напредъкът се възстановява на всяко устройство и админ панелът вижда всичко.

| Глава (`chapter`) | Какво съдържа | Пример за `id` |
|---|---|---|
| egypt, antiq, med, ren, ind | 16 задачи в 5-те епохи | `egypt-1`, `ren-2` |
| timeline | хронологията | `chrono-1` |
| finale | разследването (`case`) и битката със Зурван (`boss`) | `case-1`, `boss-1` |
| secret | 5 тайни страници (`page`) и спомена на Ехо (`echo`) | `page-egypt`, `echo-1` |
| thrace | 3 задачи + изпитанието на Херос | `thrace-1`, `thrace-boss` |
| otto-secret | стъпките на Османската тайна (`clue`): знамение, монета, свитък, код, стая, дедукция, и битката с Мехмед II | `otto-omen`, `otto-door`, `otto-boss` |
| otto | 4 задачи от Османската епоха | `otto-1` |

Общо **40 мисии** (вижте края на `schema.sql`).

## Връзки

| Връзка | Тип | Обяснение |
|---|---|---|
| auth.users → profiles | 1 : 1 | Всеки акаунт получава профил автоматично (тригер `on_auth_user_created`). |
| profiles → user_progress | 1 : N | Един играч може да има много решени мисии. |
| missions → user_progress | 1 : N | Една мисия може да бъде решена от много играчи. |
| user_progress (user_id, mission_id) | уникална двойка | Всяка мисия дава точки на играча само веднъж. |
| user_progress.mission_id | `on delete restrict` | Мисия с вече записани резултати не може да бъде изтрита. |

## Роли и правила за достъп (RLS)

| Таблица | Посетител (без вход) | Играч | Администратор |
|---|---|---|---|
| missions | чете | чете | чете, добавя, редактира, трие |
| profiles | — | вижда и редактира само своя профил; не може да смени ролята си | вижда и редактира всички |
| user_progress | — | вижда и записва само своя напредък | вижда напредъка на всички |

Проверката за администратор е функцията `private.is_admin()`. Тя е в схема `private`, която не е достъпна през API.

## Стари таблици от Етап 3

`players` и `progress` (вход само с име) остават, докато учителят провери Етап 3, след което ще бъдат премахнати.
