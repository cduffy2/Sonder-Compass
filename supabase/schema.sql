-- Sonder Ingredients Compass: Supabase setup
-- Run this once in the Supabase dashboard: SQL Editor > New query > paste > Run.
-- It is safe to run again; it replaces the functions and view.
--
-- Security model
-- * The table is not readable or writable through the public API at all.
-- * The public (anon / publishable) key can only call three functions:
--   save, load and delete the ONE response that matches a secret key held
--   in the respondent's browser. Nobody can list or read other answers.
-- * Only the stored hash of each secret key is kept, never the key itself.
-- * You read everything from the dashboard (Table Editor or SQL Editor),
--   for example: select * from public.responses_export;

create extension if not exists pgcrypto with schema extensions;

create table if not exists public.responses (
  id          uuid primary key default gen_random_uuid(),
  token_hash  text not null unique,
  name        text not null check (char_length(name) between 1 and 120),
  answers     jsonb not null default '{}'::jsonb
              check (jsonb_typeof(answers) = 'object' and pg_column_size(answers) < 32768),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

alter table public.responses enable row level security;
-- No policies on purpose: with RLS on and no policies, the API sees nothing.
revoke all on table public.responses from anon, authenticated;

-- Save (insert or update) the response belonging to this secret key.
create or replace function public.submit_response(p_token text, p_name text, p_answers jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text := btrim(coalesce(p_name, ''));
begin
  if p_token is null or char_length(p_token) not between 32 and 64 then
    raise exception 'Invalid key' using errcode = '22023';
  end if;
  if char_length(v_name) not between 1 and 120 then
    raise exception 'Name must be 1 to 120 characters' using errcode = '22023';
  end if;
  if p_answers is null or jsonb_typeof(p_answers) <> 'object' then
    raise exception 'Answers must be an object' using errcode = '22023';
  end if;

  insert into public.responses (token_hash, name, answers)
  values (encode(extensions.digest(p_token, 'sha256'), 'hex'), v_name, p_answers)
  on conflict (token_hash) do update
    set name = excluded.name,
        answers = excluded.answers,
        updated_at = now();
end;
$$;

-- Load the response belonging to this secret key (zero or one row).
create or replace function public.get_response(p_token text)
returns table (name text, answers jsonb, updated_at timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  select r.name, r.answers, r.updated_at
  from public.responses r
  where p_token is not null
    and r.token_hash = encode(extensions.digest(p_token, 'sha256'), 'hex');
$$;

-- Delete the response belonging to this secret key. Returns true if one was removed.
create or replace function public.delete_response(p_token text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count int;
begin
  delete from public.responses
  where p_token is not null
    and token_hash = encode(extensions.digest(p_token, 'sha256'), 'hex');
  get diagnostics v_count = row_count;
  return v_count > 0;
end;
$$;

revoke all on function public.submit_response(text, text, jsonb) from public;
revoke all on function public.get_response(text) from public;
revoke all on function public.delete_response(text) from public;
grant execute on function public.submit_response(text, text, jsonb) to anon, authenticated;
grant execute on function public.get_response(text) to anon, authenticated;
grant execute on function public.delete_response(text) to anon, authenticated;

-- One row per response, one column per answer, for reading and CSV export
-- (SQL Editor: select * from public.responses_export; then Download CSV).
-- Scales are 1 (fully left statement) to 7 (fully right statement).
create or replace view public.responses_export
with (security_invoker = true) as
select
  r.name,
  r.created_at,
  r.updated_at,
  (r.answers->'scores'->>'d1')::numeric as identity_and_brand,
  (r.answers->'scores'->>'d2')::numeric as offering,
  (r.answers->'scores'->>'d3')::numeric as way_of_working,
  (r.answers->'scores'->>'d9')::numeric as community_form,
  (r.answers->'scores'->>'t1')::numeric as thought_leadership,
  (r.answers->'scores'->>'d8')::numeric as decision_making,
  (r.answers->'scores'->>'d4')::numeric as business_development,
  (r.answers->'scores'->>'p1')::numeric as profit,
  (r.answers->'scores'->>'e1')::numeric as equality_or_equity,
  (r.answers->'scores'->>'w1')::numeric as work_preference,
  (r.answers->'scores'->>'w2')::numeric as type_of_work,
  (r.answers->'scores'->>'w3')::numeric as role,
  (r.answers->'scores'->>'w4')::numeric as involvement,
  (r.answers->'scores'->>'w5')::numeric as where_my_team_is,
  (r.answers->'scores'->>'b0')::numeric as what_i_need_sonder_for,
  (r.answers->'scores'->>'b1')::numeric as what_we_share,
  (r.answers->'scores'->>'b2')::numeric as how_we_belong,
  (r.answers->'scores'->>'b3')::numeric as who_membership_is_for,
  array_to_string(array(select jsonb_array_elements_text(coalesce(r.answers->'needs', '[]'::jsonb))), '; ') as needs,
  r.answers->>'needsOther' as needs_other,
  array_to_string(array(select jsonb_array_elements_text(coalesce(r.answers->'offers', '[]'::jsonb))), '; ') as offers,
  r.answers->>'offersOther' as offers_other,
  (r.answers->'budget'->>'bd')::numeric as budget_getting_work,
  (r.answers->'budget'->>'cl')::numeric as budget_community_learning,
  (r.answers->'budget'->>'ss')::numeric as budget_shared_services,
  (r.answers->'budget'->>'tl')::numeric as budget_thought_leadership,
  (r.answers->'budget'->>'fi')::numeric as budget_financial_incentives,
  r.answers->>'note' as anything_else,
  r.answers->>'proud' as proud_of
from public.responses r
order by r.created_at;

revoke all on table public.responses_export from anon, authenticated;

-- ---------------------------------------------------------------------------
-- Members' results page (results/index.html)
-- ---------------------------------------------------------------------------
-- The page is switched OFF until you turn it on. When you're ready to share:
--   update public.survey_settings set results_open = true where id = 1;
-- To hide it again:
--   update public.survey_settings set results_open = false where id = 1;
-- Nothing is shown until at least min_responses people have answered (default 5):
--   update public.survey_settings set min_responses = 8 where id = 1;

create table if not exists public.survey_settings (
  id             int primary key default 1 check (id = 1),
  results_open   boolean not null default false,
  min_responses  int not null default 5 check (min_responses >= 1)
);
insert into public.survey_settings (id) values (1) on conflict (id) do nothing;
alter table public.survey_settings enable row level security;
revoke all on table public.survey_settings from anon, authenticated;

-- Anonymised results: scale positions, budget splits and tick-box choices only,
-- in random order. Never names, open answers or "Other" free text.
create or replace function public.get_results()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  s public.survey_settings;
  n int;
begin
  select * into s from public.survey_settings where id = 1;
  if s.id is null or not s.results_open then
    return jsonb_build_object('open', false);
  end if;
  select count(*) into n from public.responses;
  if n < s.min_responses then
    return jsonb_build_object('open', true, 'enough', false, 'count', n, 'min', s.min_responses);
  end if;
  return jsonb_build_object(
    'open', true, 'enough', true, 'count', n,
    'responses', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'scores', coalesce(r.answers->'scores', '{}'::jsonb),
        'budget', coalesce(r.answers->'budget', '{}'::jsonb),
        'needs',  coalesce(r.answers->'needs',  '[]'::jsonb),
        'offers', coalesce(r.answers->'offers', '[]'::jsonb)
      ) order by random()), '[]'::jsonb)
      from public.responses r
    )
  );
end;
$$;

revoke all on function public.get_results() from public;
grant execute on function public.get_results() to anon, authenticated;
