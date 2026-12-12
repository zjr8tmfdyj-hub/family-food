-- Запустите целиком в Supabase: SQL Editor -> New query -> вставить -> Run.
create table if not exists fs_codes(role text primary key, code text not null);
create table if not exists fs_rows(c text not null, id text not null, data jsonb not null, updated_at timestamptz not null default now(), primary key (c,id));
alter table fs_codes enable row level security;
alter table fs_rows enable row level security;
revoke all on table fs_codes, fs_rows from anon, authenticated;

-- Коды доступа: editor меняет данные (Таня), viewer только смотрит (Артемий).
insert into fs_codes(role,code) values ('editor','t55nj-rsxjk'),('viewer','a7fhg-hekx2')
  on conflict (role) do update set code = excluded.code;

create or replace function fs_role(p_code text) returns text
language sql security definer set search_path = public stable as $$
  select role from fs_codes where code = p_code limit 1
$$;

create or replace function fs_list(p_code text) returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  if fs_role(p_code) is null then raise exception 'bad code'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('c',c,'id',id,'data',data)) from fs_rows), '[]'::jsonb);
end $$;

create or replace function fs_put(p_code text, p_c text, p_id text, p_data jsonb) returns void
language plpgsql security definer set search_path = public as $$
begin
  if fs_role(p_code) is distinct from 'editor' then raise exception 'bad code'; end if;
  if p_c not in ('purchases','stock','meals','settings') then raise exception 'bad collection'; end if;
  if length(p_data::text) > 20000 then raise exception 'too large'; end if;
  insert into fs_rows(c,id,data) values (p_c,p_id,p_data)
    on conflict (c,id) do update set data = excluded.data, updated_at = now();
end $$;

create or replace function fs_del(p_code text, p_c text, p_id text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if fs_role(p_code) is distinct from 'editor' then raise exception 'bad code'; end if;
  delete from fs_rows where c = p_c and id = p_id;
end $$;

revoke all on function fs_role(text), fs_list(text), fs_put(text,text,text,jsonb), fs_del(text,text,text) from public;
grant execute on function fs_role(text), fs_list(text), fs_put(text,text,text,jsonb), fs_del(text,text,text) to anon;

-- Стартовые запасы (этот блок можно удалить, если не нужен)
insert into fs_rows(c,id,data) values
  ('stock','s01','{"name": "Як", "qty": 27.0, "unit": "кг", "place": "Балкон", "min": 11.0, "step": 1.0, "note": "К 10 января должно остаться не меньше 11 кг"}'::jsonb),
  ('stock','s02','{"name": "Говядина", "qty": 1.0, "unit": "кг", "place": "Балкон", "min": 0.5, "step": 0.5, "note": ""}'::jsonb),
  ('stock','s03','{"name": "Бёдра куриные", "qty": 1.3, "unit": "кг", "place": "Балкон", "min": 0.5, "step": 0.5, "note": ""}'::jsonb),
  ('stock','s04','{"name": "Грудка куриная", "qty": 0.695, "unit": "кг", "place": "Балкон", "min": 0.5, "step": 0.5, "note": ""}'::jsonb),
  ('stock','s05','{"name": "Пельмени", "qty": 3.4, "unit": "кг", "place": "Балкон", "min": 0.0, "step": 0.5, "note": ""}'::jsonb),
  ('stock','s06','{"name": "Рыба", "qty": 0.0, "unit": "кг", "place": "Балкон", "min": 1.5, "step": 0.5, "note": "Нужно ≈1 кг в неделю (4 рыбных дня)"}'::jsonb),
  ('stock','s07','{"name": "Яйца", "qty": 20.0, "unit": "шт", "place": "Холодильник", "min": 10.0, "step": 10.0, "note": ""}'::jsonb),
  ('stock','s08','{"name": "Творог 5%", "qty": 0.0, "unit": "кг", "place": "Холодильник", "min": 1.0, "step": 0.5, "note": ""}'::jsonb),
  ('stock','s09','{"name": "Кефир", "qty": 1.0, "unit": "пакет", "place": "Холодильник", "min": 2.0, "step": 1.0, "note": ""}'::jsonb),
  ('stock','s10','{"name": "Протеин", "qty": 0.4, "unit": "кг", "place": "Шкаф", "min": 0.3, "step": 0.1, "note": ""}'::jsonb),
  ('stock','s11','{"name": "Овсянка", "qty": 0.3, "unit": "кг", "place": "Шкаф", "min": 0.0, "step": 0.1, "note": ""}'::jsonb),
  ('stock','s12','{"name": "Рис", "qty": 0.6, "unit": "кг", "place": "Шкаф", "min": 0.0, "step": 0.1, "note": ""}'::jsonb),
  ('stock','s13','{"name": "Булгур", "qty": 2.25, "unit": "кг", "place": "Шкаф", "min": 0.0, "step": 0.25, "note": ""}'::jsonb),
  ('stock','s14','{"name": "Макароны", "qty": 1.4, "unit": "кг", "place": "Шкаф", "min": 0.0, "step": 0.25, "note": ""}'::jsonb),
  ('stock','s15','{"name": "Нут", "qty": 11.0, "unit": "банок", "place": "Шкаф", "min": 0.0, "step": 1.0, "note": ""}'::jsonb),
  ('stock','s16','{"name": "Фасоль", "qty": 2.0, "unit": "банки", "place": "Шкаф", "min": 0.0, "step": 1.0, "note": ""}'::jsonb),
  ('stock','s17','{"name": "Овощи (кабачок, лук, капуста)", "qty": 1.0, "unit": "набор", "place": "Холодильник", "min": 0.0, "step": 1.0, "note": ""}'::jsonb),
  ('stock','s18','{"name": "Зефир", "qty": 0.854, "unit": "кг", "place": "Шкаф", "min": 0.0, "step": 0.1, "note": ""}'::jsonb),
  ('stock','s19','{"name": "Финики", "qty": 1.0, "unit": "кг", "place": "Шкаф", "min": 0.0, "step": 0.1, "note": ""}'::jsonb)
on conflict (c,id) do nothing;
