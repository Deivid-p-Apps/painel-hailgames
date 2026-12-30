-- =====================================================================
-- 0001_owner_write_rls_and_capas.sql — Painel Hail Games
-- APLICAR MANUALMENTE pelo dono no SQL Editor do Supabase (uma vez).
-- =====================================================================
-- O que esta migração faz:
--   1. Policies de ESCRITA para o papel `authenticated` (a conta ADM do
--      dono logada via OAuth no projeto), mantendo a leitura pública atual
--      INTACTA (anon continua lendo só o que o site mostra).
--   2. Bucket `capas` (público para leitura, escrita só autenticada) para
--      upload de capas no futuro.
--
-- Quando aplicar:
--   • O app hoje escreve pela Management API com o SEU token pessoal — não
--     depende destas policies. Aplique quando quiser:
--     (a) adotar o caminho PostgREST autenticado no app, ou
--     (b) usar o bucket de capas.
--   • O e-mail hailplay7@gmail.com precisa existir como usuário
--     autenticado no projeto (Authentication → Users → Add user) para que
--     `to authenticated` valha para a conta do dono.
--
-- Segurança: NADA aqui enfraquece a leitura pública; nada de service_role.
-- =====================================================================

begin;

-- ---------------------------------------------------------------------
-- 1) Escrita do dono autenticado em posts
-- ---------------------------------------------------------------------
drop policy if exists owner_insert_posts on public.posts;
create policy owner_insert_posts on public.posts
  for insert to authenticated
  with check (true);

drop policy if exists owner_update_posts on public.posts;
create policy owner_update_posts on public.posts
  for update to authenticated
  using (true)
  with check (true);

drop policy if exists owner_delete_posts on public.posts;
create policy owner_delete_posts on public.posts
  for delete to authenticated
  using (true);

-- ---------------------------------------------------------------------
-- 2) Escrita do dono autenticado em catalog_games
-- ---------------------------------------------------------------------
drop policy if exists owner_insert_games on public.catalog_games;
create policy owner_insert_games on public.catalog_games
  for insert to authenticated
  with check (true);

drop policy if exists owner_update_games on public.catalog_games;
create policy owner_update_games on public.catalog_games
  for update to authenticated
  using (true)
  with check (true);

drop policy if exists owner_delete_games on public.catalog_games;
create policy owner_delete_games on public.catalog_games
  for delete to authenticated
  using (true);

-- ---------------------------------------------------------------------
-- 3) post_views: o dono pode limpar a linha agregada ao excluir um post
--    (o app usa a Management API hoje; esta policy cobre o caminho
--    autenticado futuro)
-- ---------------------------------------------------------------------
drop policy if exists owner_delete_post_views on public.post_views;
create policy owner_delete_post_views on public.post_views
  for delete to authenticated
  using (true);

-- ---------------------------------------------------------------------
-- 4) Bucket de capas: leitura pública, escrita só do dono autenticado
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('capas', 'capas', true)
on conflict (id) do nothing;

drop policy if exists capas_public_read on storage.objects;
create policy capas_public_read on storage.objects
  for select to anon, authenticated
  using (bucket_id = 'capas');

drop policy if exists capas_owner_insert on storage.objects;
create policy capas_owner_insert on storage.objects
  for insert to authenticated
  with check (bucket_id = 'capas');

drop policy if exists capas_owner_update on storage.objects;
create policy capas_owner_update on storage.objects
  for update to authenticated
  using (bucket_id = 'capas')
  with check (bucket_id = 'capas');

drop policy if exists capas_owner_delete on storage.objects;
create policy capas_owner_delete on storage.objects
  for delete to authenticated
  using (bucket_id = 'capas');

commit;

-- ---------------------------------------------------------------------
-- Verificação rápida (rode depois do commit):
--   select id, public from storage.buckets where id = 'capas';
--   select tablename, policyname, cmd from pg_policies
--     where schemaname = 'public' and policyname like 'owner_%';
--
-- Como reverter (se um dia quiser):
--   drop policy owner_insert_posts on public.posts;  -- (e as demais)
--   delete from storage.buckets where id = 'capas';
-- ---------------------------------------------------------------------
