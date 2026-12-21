-- Blorple backup for your own Supabase project. Schema version 1.
-- Safe to run more than once: it never drops data.
--
-- Every table belongs to the signed-in user. Row Level Security keeps each
-- user to their own rows, and visitors without an account get nothing.

create sequence if not exists public.blorple_rev;
revoke all on sequence public.blorple_rev from public, anon, authenticated;

-- Gives every write a rising number, one writer per user at a time, so a phone
-- can ask for "everything after N" and never miss a row. A write that was based
-- on an older version of the row is skipped, and the phone is told by getting
-- no row back. base_rev -1 means "write it anyway" (logs only).
create or replace function public.blorple_stamp() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform pg_advisory_xact_lock(hashtextextended(new.user_id::text, 7261));
  if tg_op = 'UPDATE' then
    if new.base_rev <> -1 and new.base_rev <> old.rev then
      return null;
    end if;
    new.created_at := old.created_at;
  end if;
  new.rev := nextval('public.blorple_rev');
  new.updated_at := now();
  return new;
end $$;
revoke all on function public.blorple_stamp() from public, anon, authenticated;

do $$
declare
  t text;
begin
  foreach t in array array[
    'blorple_chats', 'blorple_code_sessions', 'blorple_documents',
    'blorple_personas', 'blorple_prompts', 'blorple_skills',
    'blorple_projects', 'blorple_automations', 'blorple_memories',
    'blorple_notes', 'blorple_profile', 'blorple_settings',
    'blorple_files', 'blorple_vault', 'blorple_secrets',
    'blorple_runs', 'blorple_errors', 'blorple_activity',
    'blorple_jobs', 'blorple_models', 'blorple_devices'
  ] loop
    execute format('create table if not exists public.%I (
      user_id uuid not null default auth.uid()
        references auth.users (id) on delete cascade,
      id text not null,
      data jsonb not null default ''{}''::jsonb,
      hash text not null default '''',
      rev bigint not null default 0,
      base_rev bigint not null default 0,
      deleted boolean not null default false,
      device_id text,
      created_at timestamptz not null default now(),
      updated_at timestamptz not null default now(),
      primary key (user_id, id))', t);
    execute format('create index if not exists %I on public.%I (user_id, rev)',
      t || '_rev_idx', t);
    execute format('drop trigger if exists blorple_stamp on public.%I', t);
    execute format('create trigger blorple_stamp before insert or update
      on public.%I for each row execute function public.blorple_stamp()', t);
  end loop;
end $$;

-- The parts of a chat, a Code session and a document.
create table if not exists public.blorple_messages (
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  chat_id text not null,
  position integer not null,
  content text not null default '',
  data jsonb not null default '{}'::jsonb,
  hash text not null default '',
  updated_at timestamptz not null default now(),
  primary key (user_id, chat_id, position)
);
create table if not exists public.blorple_code_messages (
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  session_id text not null,
  position integer not null,
  content text not null default '',
  data jsonb not null default '{}'::jsonb,
  hash text not null default '',
  updated_at timestamptz not null default now(),
  primary key (user_id, session_id, position)
);
create table if not exists public.blorple_document_chunks (
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  document_id text not null,
  position integer not null,
  content text not null default '',
  data jsonb not null default '{}'::jsonb,
  hash text not null default '',
  updated_at timestamptz not null default now(),
  primary key (user_id, document_id, position)
);

-- Plain columns next to the JSON, so the tables read well in the dashboard.
do $$
declare
  c record;
begin
  for c in select * from (values
    ('blorple_chats', 'title', 'text', '(data->>''title'')'),
    ('blorple_chats', 'model', 'text', '(data->>''model'')'),
    ('blorple_chats', 'message_count', 'integer', '((data->>''messageCount'')::integer)'),
    ('blorple_code_sessions', 'title', 'text', '(data->>''title'')'),
    ('blorple_code_sessions', 'engine', 'text', '(data->>''engine'')'),
    ('blorple_code_sessions', 'model', 'text', '(data->>''model'')'),
    ('blorple_code_sessions', 'status', 'text', '(data->>''status'')'),
    ('blorple_messages', 'role', 'text', '(data->>''role'')'),
    ('blorple_messages', 'sent_at', 'text', '(data->>''timestamp'')'),
    ('blorple_messages', 'tokens_per_second', 'double precision', '((data->>''tokensPerSecond'')::double precision)'),
    ('blorple_code_messages', 'role', 'text', '(data->>''role'')'),
    ('blorple_code_messages', 'sent_at', 'text', '(data->>''timestamp'')'),
    ('blorple_documents', 'title', 'text', '(data->>''title'')'),
    ('blorple_personas', 'name', 'text', '(data->>''name'')'),
    ('blorple_prompts', 'title', 'text', '(data->>''title'')'),
    ('blorple_skills', 'title', 'text', '(data->>''title'')'),
    ('blorple_projects', 'name', 'text', '(data->>''name'')'),
    ('blorple_automations', 'name', 'text', '(data->>''name'')'),
    ('blorple_memories', 'fact', 'text', '(data->>''fact'')'),
    ('blorple_notes', 'title', 'text', '(data->>''title'')'),
    ('blorple_files', 'kind', 'text', '(data->>''kind'')'),
    ('blorple_files', 'name', 'text', '(data->>''name'')'),
    ('blorple_files', 'size_bytes', 'bigint', '((data->>''size'')::bigint)'),
    ('blorple_files', 'storage_path', 'text', '(data->>''path'')'),
    ('blorple_runs', 'chat_id', 'text', '(data->>''chatId'')'),
    ('blorple_runs', 'attempt', 'integer', '((data->>''attempt'')::integer)'),
    ('blorple_runs', 'model', 'text', '(data->>''modelName'')'),
    ('blorple_runs', 'outcome', 'text', '(data->>''outcome'')'),
    ('blorple_runs', 'error', 'text', '(data->>''errorMessage'')'),
    ('blorple_runs', 'total_ms', 'bigint', '((data->>''totalTimeMs'')::bigint)'),
    ('blorple_runs', 'finished_at', 'text', '(data->>''timestampUtc'')'),
    ('blorple_errors', 'severity', 'text', '(data->>''severity'')'),
    ('blorple_errors', 'message', 'text', '(data->>''message'')'),
    ('blorple_activity', 'action', 'text', '(data->>''action'')'),
    ('blorple_jobs', 'type', 'text', '(data->>''type'')'),
    ('blorple_jobs', 'state', 'text', '(data->>''state'')'),
    ('blorple_models', 'name', 'text', '(data->>''name'')')
  ) as v (tbl, col, typ, expr) loop
    execute format(
      'alter table public.%I add column if not exists %I %s generated always as %s stored',
      c.tbl, c.col, c.typ, c.expr);
  end loop;
end $$;

-- Access: signed-in users, their own rows only.
do $$
declare
  t text;
begin
  for t in select tablename from pg_tables
    where schemaname = 'public' and tablename like 'blorple\_%' loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from public, anon', t);
    execute format(
      'grant select, insert, update, delete on public.%I to authenticated', t);
    execute format('drop policy if exists blorple_owner on public.%I', t);
    execute format('create policy blorple_owner on public.%I for all
      to authenticated using ((select auth.uid()) = user_id)
      with check ((select auth.uid()) = user_id)', t);
  end loop;
end $$;

-- Saves one chat (or Code session, or document) with its changed parts in a
-- single step. Returns the new rev, or null when the row changed elsewhere.
do $$
declare
  f record;
begin
  for f in select * from (values
    ('blorple_push_chat', 'blorple_chats', 'blorple_messages', 'chat_id'),
    ('blorple_push_code_session', 'blorple_code_sessions', 'blorple_code_messages', 'session_id'),
    ('blorple_push_document', 'blorple_documents', 'blorple_document_chunks', 'document_id')
  ) as v (fn, parent, child, col) loop
    execute format($f$
      create or replace function public.%1$I(p_row jsonb, p_parts jsonb, p_count integer)
      returns bigint language plpgsql security invoker set search_path = '' as $body$
      declare
        v_rev bigint;
      begin
        insert into public.%2$I (id, data, hash, base_rev, deleted, device_id)
        values (p_row->>'id', p_row->'data', p_row->>'hash',
          (p_row->>'base_rev')::bigint, (p_row->>'deleted')::boolean,
          p_row->>'device_id')
        on conflict (user_id, id) do update set
          data = excluded.data, hash = excluded.hash,
          base_rev = excluded.base_rev, deleted = excluded.deleted,
          device_id = excluded.device_id
        returning rev into v_rev;
        if v_rev is null then
          return null;
        end if;
        insert into public.%3$I (%4$I, position, content, data, hash)
        select p_row->>'id', c.position, coalesce(c.content, ''), c.data, c.hash
        from jsonb_to_recordset(p_parts)
          as c(position integer, content text, data jsonb, hash text)
        on conflict (user_id, %4$I, position) do update set
          content = excluded.content, data = excluded.data,
          hash = excluded.hash, updated_at = now();
        delete from public.%3$I
        where user_id = (select auth.uid())
          and %4$I = p_row->>'id' and position >= p_count;
        return v_rev;
      end $body$ $f$, f.fn, f.parent, f.child, f.col);
    execute format(
      'revoke all on function public.%I(jsonb, jsonb, integer) from public, anon', f.fn);
    execute format(
      'grant execute on function public.%I(jsonb, jsonb, integer) to authenticated', f.fn);
  end loop;
end $$;

-- Pictures and recordings: a private bucket, one folder per user.
insert into storage.buckets (id, name, public, file_size_limit)
values ('blorple', 'blorple', false, 52428800)
on conflict (id) do update set public = false;

drop policy if exists blorple_files_owner on storage.objects;
create policy blorple_files_owner on storage.objects for all to authenticated
  using (bucket_id = 'blorple'
    and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'blorple'
    and (storage.foldername(name))[1] = (select auth.uid())::text);

-- Lets the app check that this file has been run. Reveals nothing else.
create or replace function public.blorple_schema_version() returns integer
language sql immutable set search_path = '' as $$ select 1 $$;
revoke all on function public.blorple_schema_version() from public;
grant execute on function public.blorple_schema_version() to anon, authenticated;

notify pgrst, 'reload schema';
