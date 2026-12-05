-- ============================================================
--  Examen de Español — migration 27
--  Konuşmanın 2. bölümü için kayıt
--
--  1) attempts tablosuna ikinci kayıt alanları
--  2) submit_attempt: iki kaydı ve sürelerini kabul eder
--  3) admin_candidate_detail: ikinci kayıt yolunu döndürür
--
--  Idempotent: tekrar çalıştırmak güvenli.
-- ============================================================

alter table public.attempts
  add column if not exists speaking_path_2 text;
alter table public.attempts
  add column if not exists speaking_duration_2 integer;

-- ------------------------------------------------------------
-- 1) Gönderim: iki bölümün kayıtlarını birlikte sakla
--
--    Eski istemciler (tek kayıt gönderen sürüm) çalışmaya devam etsin
--    diye 11 parametreli sürüm, 13 parametreliye yönlendiren bir sarmalayıcı
--    olarak korunur. Yeni istemci ikinci kaydı da gönderir.
-- ------------------------------------------------------------
create or replace function public.submit_attempt(
  p_level text,
  p_full_name text,
  p_email text,
  p_mc_answers jsonb,
  p_listening_answers jsonb,
  p_writing_text text,
  p_writing_text_2 text,
  p_speaking_path text,
  p_speaking_duration integer,
  p_speaking_path_2 text,
  p_speaking_duration_2 integer,
  p_assignment_id uuid,
  p_draft_token uuid
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id uuid := gen_random_uuid();
  v_name text := trim(coalesce(p_full_name, ''));
  v_email text := lower(trim(coalesce(p_email, '')));
  v_assignment public.exam_assignments%rowtype;
  v_draft public.exam_drafts%rowtype;
begin
  if p_assignment_id is null then
    raise exception 'ASSIGNMENT_REQUIRED';
  end if;
  if p_draft_token is null then
    raise exception 'DRAFT_REQUIRED';
  end if;

  select * into v_assignment
  from public.exam_assignments s
  where s.id = p_assignment_id
  for update;

  if not found then
    raise exception 'ASSIGNMENT_NOT_FOUND';
  end if;
  if lower(v_assignment.email) <> v_email then
    raise exception 'ASSIGNMENT_MISMATCH';
  end if;
  if v_assignment.level <> p_level then
    raise exception 'LEVEL_MISMATCH';
  end if;
  if v_assignment.due_at is not null and v_assignment.due_at < now() then
    raise exception 'DUE_DATE_PASSED';
  end if;
  if exists (select 1 from public.attempts a where a.assignment_id = p_assignment_id) then
    raise exception 'ALREADY_SUBMITTED';
  end if;

  select * into v_draft
  from public.exam_drafts d
  where d.id = p_draft_token
  for update;

  if not found then
    raise exception 'DRAFT_NOT_FOUND';
  end if;
  if lower(v_draft.email) <> v_email then
    raise exception 'DRAFT_MISMATCH';
  end if;
  if v_draft.level <> p_level then
    raise exception 'LEVEL_MISMATCH';
  end if;
  if v_draft.assignment_id is not null and v_draft.assignment_id <> p_assignment_id then
    raise exception 'DRAFT_MISMATCH';
  end if;

  if p_level not in ('A1','A2','B1','B2','C1','C2') then
    raise exception 'INVALID_LEVEL';
  end if;
  if char_length(v_name) < 2 or char_length(v_name) > 120 then
    raise exception 'INVALID_NAME';
  end if;
  if char_length(v_email) < 5 or char_length(v_email) > 254
     or v_email !~* '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]{2,}$' then
    raise exception 'INVALID_EMAIL';
  end if;
  if jsonb_typeof(coalesce(p_mc_answers, '{}'::jsonb)) <> 'object' then
    raise exception 'INVALID_ANSWERS';
  end if;
  if jsonb_typeof(coalesce(p_listening_answers, '{}'::jsonb)) <> 'object' then
    raise exception 'INVALID_ANSWERS';
  end if;
  if p_writing_text is not null and char_length(p_writing_text) > 20000 then
    raise exception 'WRITING_TOO_LONG';
  end if;
  if p_writing_text_2 is not null and char_length(p_writing_text_2) > 20000 then
    raise exception 'WRITING_TOO_LONG';
  end if;
  if p_speaking_path is not null
     and p_speaking_path !~ '^recordings/[A-Za-z0-9/_.-]+$' then
    raise exception 'INVALID_RECORDING';
  end if;
  if p_speaking_path_2 is not null
     and p_speaking_path_2 !~ '^recordings/[A-Za-z0-9/_.-]+$' then
    raise exception 'INVALID_RECORDING';
  end if;
  if p_speaking_duration is not null
     and (p_speaking_duration < 0 or p_speaking_duration > 3600) then
    raise exception 'INVALID_DURATION';
  end if;
  if p_speaking_duration_2 is not null
     and (p_speaking_duration_2 < 0 or p_speaking_duration_2 > 3600) then
    raise exception 'INVALID_DURATION';
  end if;

  if exists (
    select 1 from public.attempts a
    where a.email = v_email and a.created_at > now() - interval '2 minutes'
  ) then
    raise exception 'RATE_LIMIT';
  end if;

  insert into public.attempts (
    id, full_name, email, level, status, scoring_version,
    mc_answers, listening_answers,
    test_question_ids, listening_question_ids,
    writing_text, writing_text_2,
    speaking_path, speaking_duration,
    speaking_path_2, speaking_duration_2,
    submitted_at, assignment_id
  ) values (
    v_id, v_name, v_email, p_level, 'submitted', 2,
    coalesce(p_mc_answers, '{}'::jsonb),
    coalesce(p_listening_answers, '{}'::jsonb),
    v_draft.test_question_ids,
    v_draft.listening_question_ids,
    nullif(trim(coalesce(p_writing_text, '')), ''),
    nullif(trim(coalesce(p_writing_text_2, '')), ''),
    p_speaking_path, p_speaking_duration,
    p_speaking_path_2, p_speaking_duration_2,
    now(), p_assignment_id
  );

  return v_id;
end;
$$;

revoke all on function public.submit_attempt(
  text, text, text, jsonb, jsonb, text, text, text, integer, text, integer, uuid, uuid
) from public, anon;
grant execute on function public.submit_attempt(
  text, text, text, jsonb, jsonb, text, text, text, integer, text, integer, uuid, uuid
) to authenticated;

-- Eski imza: ikinci kayıt alanlarını boş bırakarak yeni sürüme devreder.
create or replace function public.submit_attempt(
  p_level text,
  p_full_name text,
  p_email text,
  p_mc_answers jsonb,
  p_listening_answers jsonb,
  p_writing_text text,
  p_writing_text_2 text,
  p_speaking_path text,
  p_speaking_duration integer,
  p_assignment_id uuid,
  p_draft_token uuid
)
returns uuid
language sql
security definer
set search_path = public
as $$
  select public.submit_attempt(
    p_level, p_full_name, p_email, p_mc_answers, p_listening_answers,
    p_writing_text, p_writing_text_2, p_speaking_path, p_speaking_duration,
    null::text, null::integer, p_assignment_id, p_draft_token
  );
$$;

revoke all on function public.submit_attempt(
  text, text, text, jsonb, jsonb, text, text, text, integer, uuid, uuid
) from public, anon;
grant execute on function public.submit_attempt(
  text, text, text, jsonb, jsonb, text, text, text, integer, uuid, uuid
) to authenticated;

-- ------------------------------------------------------------
-- 2) Aday detayı: ikinci kayıt yolu
-- ------------------------------------------------------------
create or replace function public.admin_candidate_detail(p_email text)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_email text := lower(trim(coalesce(p_email, '')));
  v_account jsonb;
  v_assignments jsonb;
  v_attempts jsonb;
  v_drafts jsonb;
begin
  if not public.is_admin() then
    raise exception 'UNAUTHORIZED';
  end if;

  select jsonb_build_object(
    'id', u.id,
    'email', u.email,
    'full_name', coalesce(
      nullif(trim(u.raw_user_meta_data ->> 'full_name'), ''),
      split_part(u.email, '@', 1)
    ),
    'created_at', u.created_at,
    'last_sign_in_at', u.last_sign_in_at,
    'email_confirmed_at', u.email_confirmed_at,
    'banned_until', u.banned_until,
    'sessions', (
      select count(*)::int
      from auth.sessions s
      where s.user_id = u.id
    )
  )
  into v_account
  from auth.users u
  where lower(u.email) = v_email
    and not exists (
      select 1 from public.profiles p where p.id = u.id
    )
  limit 1;

  if v_account is null then
    raise exception 'CANDIDATE_NOT_FOUND';
  end if;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', a.id,
        'level', a.level,
        'title', a.title,
        'note', a.note,
        'due_at', a.due_at,
        'duration_minutes', a.duration_minutes,
        'results_visible', a.results_visible,
        'created_at', a.created_at,
        'attempt_id', t.id,
        'attempt_status', t.status,
        'submitted_at', t.submitted_at
      )
      order by a.created_at desc
    ),
    '[]'::jsonb
  )
  into v_assignments
  from public.exam_assignments a
  left join public.attempts t on t.assignment_id = a.id
  where lower(a.email) = v_email;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', t.id,
        'level', t.level,
        'status', t.status,
        'scoring_version', t.scoring_version,
        'created_at', t.created_at,
        'submitted_at', t.submitted_at,
        'mc_correct', t.mc_correct,
        'mc_total', t.mc_total,
        'mc_score', t.mc_score,
        'listening_correct', t.listening_correct,
        'listening_total', t.listening_total,
        'listening_score', t.listening_score,
        'writing_score', t.writing_score,
        'writing_part1_score', t.writing_part1_score,
        'writing_part2_score', t.writing_part2_score,
        'speaking_score', t.speaking_score,
        'total_score', t.total_score,
        'certificate_code', t.certificate_code,
        'certificate_issued_at', t.certificate_issued_at,
        'result_notified_at', t.result_notified_at,
        'speaking_path', t.speaking_path,
        'speaking_path_2', t.speaking_path_2
      )
      order by t.created_at desc
    ),
    '[]'::jsonb
  )
  into v_attempts
  from public.attempts t
  where lower(t.email) = v_email;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'code', d.code,
        'level', d.level,
        'started_at', d.started_at,
        'updated_at', d.updated_at,
        'answered', (
          select count(*)::int from jsonb_object_keys(d.mc_answers)
        ),
        'listening_answered', (
          select count(*)::int from jsonb_object_keys(d.listening_answers)
        ),
        'writing_chars', char_length(coalesce(d.writing_text, ''))
          + char_length(coalesce(d.writing_text_2, ''))
      )
      order by d.updated_at desc
    ),
    '[]'::jsonb
  )
  into v_drafts
  from public.exam_drafts d
  where lower(d.email) = v_email;

  return jsonb_build_object(
    'account', v_account,
    'assignments', v_assignments,
    'attempts', v_attempts,
    'drafts', v_drafts
  );
end;
$$;

revoke all on function public.admin_candidate_detail(text) from public, anon;
grant execute on function public.admin_candidate_detail(text) to authenticated;
