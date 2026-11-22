# База данни — Етап 2
Изпълнимата схема е в ../../../database/schema.sql. Диаграмата е ER_DIAGRAM.svg и ER_DIAGRAM.mmd. В реален Supabase проект предстои изпълнение и проверка от екипа.

## Запазен модел и промени
Осемте таблици от Етап 1 са запазени; auth.users е отделна системна таблица на Supabase. Добавени са полета за EN. Nullable са artifacts.image_path и quest_progress.first_correct. Останалите полета са NOT NULL; точните типове, default стойности и CHECK ограничения са в schema.sql.

| Таблица | Основни ключове | Данни за Етап 2 |
|---|---|---|
| profiles | PK id, FK → auth.users.id | display_name, created_at; създава се при първи отговор |
| eras | PK id, UNIQUE sort_order | title/title_en, intro/intro_en, character_name, character_dialogue |
| events | PK id, FK era_id | title/title_en, year != 0, source_url |
| artifacts | PK id, FK era_id UNIQUE | name/name_en, description/description_en, source_url, image_path |
| quests | PK id, FK era_id, UNIQUE(era_id,sort_order) | prompt/prompt_en, options JSON, correct_answer JSON, hint/hint_en, explanation/explanation_en, type, difficulty, source_url, verified |
| player_progress | PK(user_id,era_id), два FK | status, difficulty, success_streak, error_streak, updated_at |
| quest_progress | PK(user_id,quest_id), два FK | attempts, solved, first_correct, hint_used, updated_at |
| inventory | PK(user_id,artifact_id), два FK | acquired_at |

UNIQUE(artifacts.era_id) означава най-много една награда за епоха. Не гарантира, че всяка епоха има награда. В seed има награда само за Египет. PK(user_id,artifact_id) не допуска дублиране на същата награда за играча.
options е масив от {id,text,text_en}; correct_answer е JSON низ с правилното id. Сценичните следи са статични в demo-data.js; онлайн въпросът, отговорите и обяснението се четат от quests. Полетата за персонаж и events са подготовка за следващи етапи.

## Достъп
Всички осем таблици имат RLS. На anon няма четене на приложните таблици. authenticated има SELECT; quests допуска само verified=true. profiles и личните таблици ограничават редовете с auth.uid(). Няма директни клиентски INSERT/UPDATE/DELETE права.

`tq_submit_answer(p_quest_id,p_option_id,p_hint_used)`:
1. Взема играча от auth.uid(); отказва без вход.
2. Проверява verified задача, тип choice, валиден option ID и отключена епоха.
3. Създава профил при нужда и заключва неговия ред за сериализация на заявките.
4. Записва опит и solved; вече решена задача не увеличава attempts.
5. Завършва епохата, ако всички verified задачи са решени; добавя наградата в същата транзакция.
6. Връща correct, solved, attempts и awarded.

`tq_reset_era(p_era_id)` изтрива само личните награда и прогрес за първата епоха. Отказва при завършен по-късен етап, за да не нарушава зависимостите. Интерфейсът изисква потвърждение.
И двете функции имат SECURITY DEFINER, празен search_path, schema-qualified таблици, проверка за вход и EXECUTE само за authenticated.

## Ограничения
Отговорите са видими за регистрирания клиент: учебна игра без състезателна класация. Проверка на посещените следи има в интерфейса, не на сървъра. Адаптивните полета са подготвени, но не се обновяват алгоритмично в Етап 2. chronology типът още се отказва от RPC.
schema.sql е за празен проект или повторно изпълнение върху същата схема. CREATE TABLE IF NOT EXISTS не е миграция на различни съществуващи таблици. seed използва ON CONFLICT DO NOTHING и не презаписва редактирано съдържание.

## Проверка
Локалните SQL проверки са описани във ../../../docs/VERIFICATION.md. Реалните Auth, PostgREST и Supabase политики трябва да се проверят по TESTS.md с два тестови профила.
