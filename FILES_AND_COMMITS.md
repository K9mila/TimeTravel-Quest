# Файлове и разпределение
Това е предложено разпределение за преглед и реална работа. Файловете са подготвени с ИИ; не доказват самостоятелен принос.

## Мила
- index.html, pages/mission.html, css/style.css
- js/app.js, js/translations.js
- assets/fonts/Nunito.ttf и OFL.txt (съществуващият шрифт, копиран като ресурс на играта)
- README_2.md и снимките на интерфейса след проверка
Примерно commit съобщение след собствен преглед и корекции: `Добавям двата екрана и BG/EN за Етап 2`.

## Дениз
- js/config.js, js/supabase-client.js, js/game.js, js/state.js, js/demo-data.js
- database/schema.sql, database/seed.sql, database/SETUP.md
- docs/DATABASE_DESIGN_2.md, docs/ER_DIAGRAM_2.svg, docs/ER_DIAGRAM_2.mmd
- docs/ALGORITHM_PLAN_2.md, docs/TESTS_2.md, tests/game.test.js, tests/database-check.mjs, package.json
Примерно commit съобщение след собствен преглед и проверки: `Добавям схема, RLS и запис на резултат за Етап 2`.

## Общи — качва един, всеки допълва своята част
- docs/PROJECT_PLAN_2.md, docs/AI_USAGE_2.md, docs/SOURCES_2.md
- docs/CLASSROOM_CHECKLIST_2.md, docs/VERIFICATION.md, docs/WEEK_2_REPORT.md
- START_HERE.md, FILES_AND_COMMITS.md, .gitignore_2

## Нови и обновени
Всички *_2.md и ER_DIAGRAM_2.* са обновени версии на документите от Етап 1. WEEK_2_REPORT.md е нов отчет; WEEK_1_REPORT.md остава непроменен. Кодът е нов спрямо провереното GitHub хранилище, но сцената е адаптирана от предишното демо. Не е нужен втори index_2.html: основната страница на новия код е index.html.
Оригиналните макети, RESEARCH.md и WEEK_1_REPORT.md се запазват в хранилището и не се дублират в този пакет. `.gitignore_2` не действа сам — съдържанието се слива с `.gitignore`.

Качването на файловете не създава автоматично Issues и не изпълнява SQL в Supabase. Всеки прави собствен commit от своя профил и описва действителните си промени и проверки.
