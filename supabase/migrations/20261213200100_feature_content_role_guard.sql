-- Normalize and constrain target_role so campaign/category visibility does
-- not depend on operator casing ('Athlete' vs 'athlete').
update public.feature_content
set target_role = lower(btrim(target_role))
where target_role <> lower(btrim(target_role));

alter table public.feature_content
  drop constraint if exists feature_content_target_role_lowercase;
alter table public.feature_content
  add constraint feature_content_target_role_lowercase
  check (
    target_role = lower(btrim(target_role))
    and target_role in (
      'all',
      'athlete',
      'coach',
      'administrator',
      'superuser',
      'admin',
      'club manager'
    )
  );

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
    and content.target_role in ('all', lower(btrim(p_role)))
    and content.is_published
    and (content.published_at is null or content.published_at <= now())
    and (content.expires_at is null or content.expires_at > now())
  order by content.sort_order, content.content_key;
$$;

revoke all on function public.get_feature_content(text, text, text) from public;
grant execute on function public.get_feature_content(text, text, text)
  to anon, authenticated;
