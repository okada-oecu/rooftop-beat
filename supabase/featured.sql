-- Rooftop Beat: 管理者が選ぶステージ（夕暮れの屋上・ネオン街・摩天楼の枠）
-- setup.sql と admin.sql のあとに、このファイル全体を Supabase → SQL Editor で Run。何度 Run しても大丈夫。
--
-- 枠に置いた譜面は、ここに丸ごと写して保存する。元の譜面を非表示や削除にしても、枠のステージは遊べる。
-- 行がない枠は、ゲームに入っている自動生成のステージのまま。

create table if not exists public.featured (
  slot        text primary key check (slot in ('dusk', 'neon', 'sky')),
  updated_at  timestamptz not null default now(),
  chart_id    uuid,                                                  -- the みんなの譜面 chart it was copied from (may be deleted later)
  title       text not null check (char_length(title) between 1 and 60),
  author      text not null check (char_length(author) between 1 and 24),
  bpm         real not null check (bpm between 40 and 300),
  phase       real not null check (phase between -2 and 5),
  duration    real not null check (duration between 5 and 900),
  seed        integer not null default 1,
  notes       jsonb not null check (jsonb_typeof(notes) = 'array' and jsonb_array_length(notes) between 1 and 5000),
  audio_path  text not null check (audio_path ~ '^[0-9a-f-]{36}\.(mp3|m4a|mp4|aac|ogg|oga|wav|flac|webm)$')
);

alter table public.featured enable row level security;
drop policy if exists "featured is public" on public.featured;
create policy "featured is public" on public.featured for select using (true);
drop policy if exists "admins set featured" on public.featured;
create policy "admins set featured" on public.featured for insert to authenticated with check (public.is_admin());
drop policy if exists "admins edit featured" on public.featured;
create policy "admins edit featured" on public.featured for update to authenticated using (public.is_admin()) with check (public.is_admin());
drop policy if exists "admins clear featured" on public.featured;
create policy "admins clear featured" on public.featured for delete to authenticated using (public.is_admin());

-- song files used by a stage are never deleted (not by the publisher, not by an admin deleting the chart)
drop policy if exists "songs: remove orphans" on storage.objects;
create policy "songs: remove orphans" on storage.objects for delete to anon, authenticated
  using (bucket_id = 'songs'
    and not exists (select 1 from public.charts c where c.audio_path = storage.objects.name)
    and not exists (select 1 from public.featured f where f.audio_path = storage.objects.name));
drop policy if exists "songs: admin remove" on storage.objects;
create policy "songs: admin remove" on storage.objects for delete to authenticated
  using (bucket_id = 'songs' and public.is_admin()
    and not exists (select 1 from public.featured f where f.audio_path = storage.objects.name));

-- check: shows what is in each slot (empty right after setup)
select slot, title, author from public.featured order by slot;
