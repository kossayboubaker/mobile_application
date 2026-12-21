create table if not exists public.feature_content (
  id uuid primary key default gen_random_uuid(),
  feature text not null check (feature ~ '^[a-z][a-z0-9_]{1,63}$'),
  content_key text not null check (length(content_key) between 1 and 120),
  locale text not null default 'fr' check (locale ~ '^[a-z]{2}(-[A-Z]{2})?$'),
  target_role text not null default 'all',
  sort_order integer not null default 0,
  payload jsonb not null check (jsonb_typeof(payload) = 'object'),
  is_published boolean not null default false,
  published_at timestamptz,
  expires_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (feature, content_key, locale),
  check (expires_at is null or published_at is null or expires_at > published_at)
);

create index if not exists idx_feature_content_published
  on public.feature_content (feature, locale, target_role, sort_order)
  where is_published;

alter table public.feature_content enable row level security;

drop policy if exists "Published feature content is readable" on public.feature_content;
create policy "Published feature content is readable"
  on public.feature_content for select
  using (
    is_published
    and (published_at is null or published_at <= now())
    and (expires_at is null or expires_at > now())
  );

grant select on public.feature_content to anon, authenticated;

create or replace function public.get_feature_content(
  p_feature text,
  p_locale text default 'fr',
  p_role text default 'all'
)
returns table (
  feature text,
  content_key text,
  locale text,
  target_role text,
  sort_order integer,
  payload jsonb
)
language sql
stable
security invoker
set search_path = public
as $$
  select
    content.feature,
    content.content_key,
    content.locale,
    content.target_role,
    content.sort_order,
    content.payload
  from public.feature_content as content
  where content.feature = p_feature
    and content.locale = p_locale
    and content.target_role in ('all', p_role)
    and content.is_published
    and (content.published_at is null or content.published_at <= now())
    and (content.expires_at is null or content.expires_at > now())
  order by content.sort_order, content.content_key;
$$;

revoke all on function public.get_feature_content(text, text, text) from public;
grant execute on function public.get_feature_content(text, text, text)
  to anon, authenticated;

insert into storage.buckets (id, name, public)
values ('feature-media', 'feature-media', true)
on conflict (id) do update set public = excluded.public;

drop policy if exists "Published feature media is readable"
  on storage.objects;
create policy "Published feature media is readable"
  on storage.objects for select
  using (bucket_id = 'feature-media');
