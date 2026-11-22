-- Начални учебни данни: 5 епохи, 1 въпрос, 1 награда, 1 събитие.
-- Не съдържа лични данни. Повторно изпълнение запазва съществуващите редове.
begin;
insert into public.eras(id,title,title_en,sort_order) values
('10000000-0000-4000-8000-000000000001','Древен Египет','Ancient Egypt',1),
('10000000-0000-4000-8000-000000000002','Класическа античност','Classical Antiquity',2),
('10000000-0000-4000-8000-000000000003','Средновековна България','Medieval Bulgaria',3),
('10000000-0000-4000-8000-000000000004','Ренесансова Европа','Renaissance Europe',4),
('10000000-0000-4000-8000-000000000005','Индустриална епоха','Industrial Era',5)
on conflict(id) do nothing;
insert into public.quests(id,era_id,prompt,prompt_en,options,correct_answer,hint,hint_en,explanation,explanation_en,type,difficulty,sort_order,source_url,verified) values ('20000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','Кой предмет е попаднал тук по погрешка?','Which object does not belong here?','[{"id": "papyrus", "text": "Папирусен запис", "text_en": "Papyrus record"}, {"id": "brush", "text": "Тръстикова четка", "text_en": "Reed brush"}, {"id": "ticket", "text": "Железопътен билет", "text_en": "Railway ticket"}]'::jsonb,'"ticket"'::jsonb,'Помисли кой предмет е свързан с начин за пътуване, появил се много по-късно.','Think about the object connected to a way of travelling that appeared much later.','Железопътният билет е от по-късна епоха. Папирусът и тръстиковата четка са свързани с работата на египетския писар.','The railway ticket belongs to a later era. Papyrus and the reed brush belong in an Egyptian scribe’s workshop.','choice',1,1,'https://www.hopetowndarlington.co.uk/stories/the-stockton-darlington-railway/',true) on conflict(id) do nothing;
insert into public.artifacts(id,era_id,name,name_en,description,description_en,source_url) values ('30000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','Папирусен запис','Papyrus record','Дигитално копие — награда за първата мисия.','Digital copy — reward for the first mission.','https://www.metmuseum.org/essays/papyrus-in-ancient-egypt') on conflict(id) do nothing;
insert into public.events(id,era_id,title,title_en,year,source_url) values ('40000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000005','Откриване на железницата Стоктън–Дарлингтън','Opening of the Stockton and Darlington Railway',1825,'https://www.hopetowndarlington.co.uk/stories/the-stockton-darlington-railway/') on conflict(id) do nothing;
commit;
