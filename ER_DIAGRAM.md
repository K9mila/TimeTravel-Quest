# ER диаграма — TimeTravel Quest („Счупеният архив“)

База данни: Supabase (PostgreSQL). Пълната структура е в [`schema.sql`](schema.sql).

```mermaid
erDiagram
  PLAYERS ||--o{ PROGRESS : "има напредък"
  MISSIONS ||--o{ PROGRESS : "е решена в"

  PLAYERS {
    uuid id PK
    text name "1–20 знака"
    text lang "bg или en"
    timestamptz created_at
  }
  MISSIONS {
    text id PK "напр. egypt-1"
    text chapter "egypt, antiq, timeline"
    int position
    text type "odd, quiz, chrono"
    text objects "3D обекти"
    int correct_index
    text reward "артефакт"
    jsonb content "текстове BG и EN"
  }
  PROGRESS {
    bigint id PK
    uuid player_id FK
    text mission_id FK
    int points "0–200"
    int hints_used
    int wrong_answers
    timestamptz completed_at
  }
```

## Връзки

| Връзка | Тип | Обяснение |
|---|---|---|
| players → progress | 1 : N | Един играч може да има много решени мисии. |
| missions → progress | 1 : N | Една мисия може да бъде решена от много играчи. |
| progress (player_id, mission_id) | уникална двойка | Всяка мисия дава точки на играча само веднъж. |

## Правила за достъп (RLS)

| Таблица | Публичният ключ (anon) може да | Не може да |
|---|---|---|
| missions | чете | добавя, променя, трие |
| players | чете, добавя | променя, трие |
| progress | чете, добавя | променя, трие |
