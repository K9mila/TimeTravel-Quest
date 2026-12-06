-- TimeTravel Quest / „Счупеният архив“ — schema.sql
-- Paste the whole file in Supabase → SQL Editor → New query → Run.
-- 3 related tables: players 1—N progress N—1 missions

-- 1) Мисии (съдържание на играта, BG + EN)
create table if not exists missions (
  id            text primary key,                 -- напр. 'egypt-1'
  chapter       text not null,                    -- 'egypt', 'antiq', 'timeline'
  position      int  not null check (position > 0),
  type          text not null check (type in ('odd','quiz','chrono')),
  objects       text not null default '',         -- 3D обекти, разделени със запетая
  correct_index int  not null default 0,          -- индекс на верния отговор
  reward        text not null,                    -- артефакт за инвентара
  content       jsonb not null,                   -- {"bg": {...}, "en": {...}}
  unique (chapter, position)
);

-- 2) Играчи (профил без парола — само име)
create table if not exists players (
  id         uuid primary key default gen_random_uuid(),
  name       text not null check (char_length(trim(name)) between 1 and 20),
  lang       text not null default 'bg' check (lang in ('bg','en')),
  created_at timestamptz not null default now()
);

-- 3) Напредък (коя мисия е решена, с колко точки)
create table if not exists progress (
  id            bigint generated always as identity primary key,
  player_id     uuid not null references players(id) on delete cascade,
  mission_id    text not null references missions(id) on delete cascade,
  points        int  not null check (points between 0 and 200),
  hints_used    int  not null default 0 check (hints_used >= 0),
  wrong_answers int  not null default 0 check (wrong_answers >= 0),
  completed_at  timestamptz not null default now(),
  unique (player_id, mission_id)                  -- всяка мисия носи точки само веднъж
);

-- Права за публичния ключ (anon). Без тях новите Supabase проекти отказват достъп до таблиците.
grant usage on schema public to anon, authenticated;
grant select on missions to anon, authenticated;
grant select, insert on players to anon, authenticated;
grant select, insert on progress to anon, authenticated;

-- Правила за достъп (RLS): публичният ключ може само да чете мисии
-- и да създава/чете играчи и напредък. Не може да трие или променя.
alter table missions enable row level security;
alter table players  enable row level security;
alter table progress enable row level security;

drop policy if exists "missions are readable" on missions;
create policy "missions are readable" on missions for select to anon, authenticated using (true);

drop policy if exists "players can be created" on players;
create policy "players can be created" on players for insert to anon, authenticated with check (true);
drop policy if exists "players are readable" on players;
create policy "players are readable" on players for select to anon, authenticated using (true);

drop policy if exists "progress can be saved" on progress;
create policy "progress can be saved" on progress for insert to anon, authenticated with check (true);
drop policy if exists "progress is readable" on progress;
create policy "progress is readable" on progress for select to anon, authenticated using (true);

-- Тестови данни: 6 мисии + хронология (BG и EN)
insert into missions (id, chapter, position, type, objects, correct_index, reward, content) values
('egypt-1', 'egypt', 1, 'odd', 'papyrus,reed,ticket', 2, 'papyrus', '{"bg":{"title":"Предметът, който не принадлежи тук","line":"„Разгледай записите ми. Един предмет е попаднал тук по погрешка.“","items":[{"name":"Папирус","label":"Папирусният запис","clue":"Лист от стъблата на растението папирус, което расте покрай Нил. Писарите водели на него сметки и писма."},{"name":"Тръстика","label":"Тръстиковата четка","clue":"Тънка тръстика, чийто край писарят сдъвквал на четчица. До нея — палитра с черно и червено мастило."},{"name":"Билет","label":"Железопътният билет","clue":"Хартиен билет за влак Русе — Варна, 1866 г. Първите обществени железници се появяват едва през XIX век."}],"q":"Провери за какво се използва всеки предмет. Кой противоречи на контекста на работилницата?","hint":"Кой предмет има нужда от машина, изобретена хиляди години по-късно?","win":"Точно така! Железниците се появяват през XIX век — около 4000 години след писарите на Египет.","no":["Папирусът е основният материал за писане в Египет. Той е на мястото си.","Тръстиковата четка е инструментът на всеки писар. Тя принадлежи тук."]},"en":{"title":"The object that doesn’t belong here","line":"“Look through my records. One object ended up here by mistake.”","items":[{"name":"Papyrus","label":"The papyrus record","clue":"A sheet made from the stems of the papyrus plant, which grows along the Nile. Scribes used it for accounts and letters."},{"name":"Reed","label":"The reed brush","clue":"A thin reed whose tip the scribe chewed into a small brush. Next to it is a palette with black and red ink."},{"name":"Ticket","label":"The railway ticket","clue":"A paper train ticket, Ruse — Varna, 1866. The first public railways appeared only in the 19th century."}],"q":"Check what each object is used for. Which one doesn’t fit the workshop?","hint":"Which object needs a machine invented thousands of years later?","win":"Exactly! Railways appeared in the 19th century — about 4,000 years after the scribes of Egypt.","no":["Papyrus was the main writing material in Egypt. It belongs here.","The reed brush is every scribe’s tool. It belongs here."]}}'::jsonb),
('egypt-2', 'egypt', 2, 'quiz', 'reed', 0, 'reed', '{"bg":{"title":"Черно и червено","line":"„Без мастило писарят е безсилен. Погледни палитрата ми.“","objName":"Палитра","look":"Палитрата има две вдлъбнатини с изсъхнало мастило — една тъмна и една с цвят на ръжда.","q":"Какви цветове мастило използвали египетските писари най-често?","opts":["Черно и червено","Синьо и зелено","Златно и сребърно"],"hint":"Огледай гнездата на палитрата — единият цвят идва от сажди, другият от червена глина (охра).","win":"Браво! Черното било за основния текст, а червеното — за заглавия и важни думи.","no":["","Синьото и зеленото се използвали в рисунките по стените, но не и за писане.","Златото и среброто били скъпи — с тях се украсявало, не се пишело."]},"en":{"title":"Black and red","line":"“Without ink, a scribe is powerless. Take a look at my palette.”","objName":"Palette","look":"The palette has two hollows with dried ink — one dark and one the colour of rust.","q":"Which ink colours did Egyptian scribes use most often?","opts":["Black and red","Blue and green","Gold and silver"],"hint":"Look at the palette’s wells — one colour comes from soot, the other from red clay (ochre).","win":"Well done! Black was for the main text and red for headings and important words.","no":["","Blue and green were used in wall paintings, but not for writing.","Gold and silver were expensive — they were used for decoration, not for writing."]}}'::jsonb),
('egypt-3', 'egypt', 3, 'quiz', 'pyramid', 1, 'pyramid', '{"bg":{"title":"Каменната планина","line":"„Край Гиза се издига каменна планина, построена от хора.“","objName":"Пирамида","look":"Голямата пирамида е висока около 146 метра и е построена от над два милиона каменни блока.","q":"За кой фараон е построена Голямата пирамида в Гиза?","opts":["Тутанкамон","Хеопс (Хуфу)","Клеопатра"],"hint":"Пирамидата е строена около 2560 г. пр.Хр. Тутанкамон и Клеопатра живеят много по-късно.","win":"Правилно! Пирамидата е гробница на фараона Хуфу, когото гърците наричат Хеопс.","no":["Тутанкамон живее около 1200 години след строежа на пирамидата.","","Клеопатра е по-близо във времето до нас, отколкото до строежа на пирамидата!"]},"en":{"title":"The stone mountain","line":"“Near Giza rises a mountain of stone, built by people.”","objName":"Pyramid","look":"The Great Pyramid is about 146 metres tall and was built from over two million stone blocks.","q":"Which pharaoh was the Great Pyramid of Giza built for?","opts":["Tutankhamun","Khufu (Cheops)","Cleopatra"],"hint":"The pyramid was built around 2560 BC. Tutankhamun and Cleopatra lived much later.","win":"Correct! The pyramid is the tomb of Pharaoh Khufu, whom the Greeks called Cheops.","no":["Tutankhamun lived about 1,200 years after the pyramid was built.","","Cleopatra lived closer in time to us than to the building of the pyramid!"]}}'::jsonb),
('egypt-4', 'egypt', 4, 'quiz', 'wheat', 2, 'wheat', '{"bg":{"title":"Даровете на Нил","line":"„Всяко лято реката излиза от бреговете си. И всички се радват.“","objName":"Житен сноп","look":"Житото в Египет растяло в тясна ивица земя покрай реката. Отвъд нея започва пустинята.","q":"Защо ежегодните разливи на Нил били толкова важни за египтяните?","opts":["Носели злато от планините","Пазели градовете от врагове","Оставяли плодородна тиня по полетата"],"hint":"Погледни снопа жито. Какво му трябва, за да расте в пустинята?","win":"Точно! Тинята правела полята толкова плодородни, че Египет хранел и съседите си.","no":["Златото в Египет се добивало в мини, не идвало с реката.","Разливът наводнявал полята, а не служел за защита."]},"en":{"title":"Gifts of the Nile","line":"“Every summer the river overflows its banks. And everyone rejoices.”","objName":"Sheaf of wheat","look":"Wheat in Egypt grew on a narrow strip of land along the river. Beyond it, the desert begins.","q":"Why were the Nile’s yearly floods so important to the Egyptians?","opts":["They brought gold from the mountains","They protected the cities from enemies","They left fertile silt on the fields"],"hint":"Look at the sheaf of wheat. What does it need to grow in the desert?","win":"Exactly! The silt made the fields so fertile that Egypt could feed its neighbours too.","no":["Gold in Egypt was mined; it didn’t come with the river.","The flood covered the fields; it wasn’t a defence."]}}'::jsonb),
('antiq-1', 'antiq', 1, 'odd', 'amphora,wreath,watch', 2, 'amphora', '{"bg":{"title":"Странният дар","line":"„Подредих даровете за атлетите. Един от тях не съм виждал никога.“","items":[{"name":"Амфора","label":"Глинената амфора","clue":"Глинен съд с две дръжки за зехтин или вино. Победителите в игрите в Атина получавали амфори със зехтин."},{"name":"Венец","label":"Маслиновият венец","clue":"Венец от клонки на свещената маслина — наградата за победителите в Олимпия."},{"name":"Часовник","label":"Джобният часовник","clue":"Механичен часовник с пружина, който се побира в джоба. Такива се появяват в Европа чак през XVI век."}],"q":"Кой от даровете не може да съществува в Древна Гърция?","hint":"Гърците мерели времето по слънцето и с водни часовници. Нещо тук има пружина и зъбни колела.","win":"Браво! Джобните часовници идват около 2000 години по-късно.","no":["Амфорите са навсякъде в античния свят — за зехтин, вино и зърно.","Маслиновият венец е точно наградата в Олимпия."]},"en":{"title":"The strange gift","line":"“I laid out the gifts for the athletes. One of them I have never seen before.”","items":[{"name":"Amphora","label":"The clay amphora","clue":"A clay jar with two handles for olive oil or wine. Winners of the games in Athens received amphorae full of olive oil."},{"name":"Wreath","label":"The olive wreath","clue":"A wreath of branches from the sacred olive tree — the prize for winners at Olympia."},{"name":"Watch","label":"The pocket watch","clue":"A spring-driven mechanical watch that fits in a pocket. These appeared in Europe only in the 16th century."}],"q":"Which gift could not exist in Ancient Greece?","hint":"The Greeks told time by the sun and with water clocks. Something here has a spring and gears.","win":"Well done! Pocket watches came about 2,000 years later.","no":["Amphorae were everywhere in the ancient world — for olive oil, wine and grain.","The olive wreath is exactly the prize at Olympia."]}}'::jsonb),
('antiq-2', 'antiq', 2, 'quiz', 'wreath', 1, 'wreath', '{"bg":{"title":"Наградата на победителя","line":"„Победителят ще получи нещо по-ценно от злато. Знаеш ли какво?“","objName":"Венец","look":"Венецът е от клонки на маслина. Листата му са тесни, сребристо-зелени.","q":"Какво получавал победителят на древните Олимпийски игри в самата Олимпия?","opts":["Златен медал","Маслинов венец","Сребърна чаша"],"hint":"Медалите се появяват едва при съвременните Олимпийски игри, от 1896 г.","win":"Правилно! А у дома победителят бил посрещан като герой.","no":["Медалите са измислени за съвременните игри — хиляди години по-късно.","","Чаши и съдове давали на други игри, но в Олимпия наградата била друга."]},"en":{"title":"The winner’s prize","line":"“The winner will receive something more valuable than gold. Do you know what?”","objName":"Wreath","look":"The wreath is made of olive branches. Its leaves are narrow and silvery green.","q":"What did a winner of the ancient Olympic Games at Olympia itself receive?","opts":["A gold medal","An olive wreath","A silver cup"],"hint":"Medals only appeared with the modern Olympic Games, from 1896.","win":"Correct! And back home the winner was welcomed as a hero.","no":["Medals were invented for the modern games — thousands of years later.","","Cups and vessels were given at other games, but at Olympia the prize was different."]}}'::jsonb),
('chrono-1', 'timeline', 1, 'chrono', '', 0, 'seal', '{"bg":{"events":[{"t":"Строеж на Голямата пирамида в Гиза","e":"Египет","y":"ок. 2560 г. пр.Хр."},{"t":"Първите известни Олимпийски игри","e":"Античност","y":"776 г. пр.Хр."},{"t":"Създаване на българската държава на Дунав","e":"Средновековие","y":"681 г."},{"t":"Леонардо да Винчи започва „Мона Лиза“","e":"Ренесанс","y":"ок. 1503 г."},{"t":"Първата железница в българските земи: Русе — Варна","e":"Индустриализация","y":"1866 г."}]},"en":{"events":[{"t":"Building of the Great Pyramid of Giza","e":"Egypt","y":"c. 2560 BC"},{"t":"The first recorded Olympic Games","e":"Antiquity","y":"776 BC"},{"t":"The Bulgarian state is founded on the Danube","e":"Middle Ages","y":"681 AD"},{"t":"Leonardo da Vinci begins the “Mona Lisa”","e":"Renaissance","y":"c. 1503"},{"t":"First railway in the Bulgarian lands: Ruse — Varna","e":"Industrialisation","y":"1866"}]}}'::jsonb)
on conflict (id) do update set content = excluded.content, objects = excluded.objects, correct_index = excluded.correct_index, reward = excluded.reward;
