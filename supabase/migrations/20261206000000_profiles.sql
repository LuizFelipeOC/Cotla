-- Preferências de cada usuário (tela de Perfil). theme segue UIUserInterfaceStyle: 0 sistema, 1 claro, 2 escuro.
create table public.profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  theme smallint not null default 0 check (theme between 0 and 2),
  notifications boolean not null default true,
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

create policy "Ler o próprio perfil" on public.profiles
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "Criar o próprio perfil" on public.profiles
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Atualizar o próprio perfil" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Foto de perfil: bucket privado, um arquivo por usuário em "<user_id>/avatar.jpg".
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', false, 2097152, array['image/jpeg']);

create policy "Ler a própria foto" on storage.objects
  for select to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "Enviar a própria foto" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "Trocar a própria foto" on storage.objects
  for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "Apagar a própria foto" on storage.objects
  for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
