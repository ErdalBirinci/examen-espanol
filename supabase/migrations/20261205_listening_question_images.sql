-- ============================================================
--  Examen de Español — migration 24
--  Dinleme sorularına görsel
--
--  A2 (ve diğer seviyelerde) dinleme soruları artık opsiyonel bir
--  görsel taşıyabilir: panelden yüklenir, aday soru metniyle birlikte
--  görür. Görsel, ses dosyalarıyla aynı herkese açık `exam-media`
--  kovasında tutulur.
--
--  Idempotent: tekrar çalıştırmak güvenli.
-- ============================================================

alter table public.listening_questions
  add column if not exists image_path text;

-- Aday görseli görebilsin; doğru cevap anahtarı gizli kalır.
-- `create or replace view` sütun sırasını değiştiremez (yeni sütun sona eklenir),
-- bu yüzden image_path en sonda yer alır.
create or replace view public.listening_questions_public
with (security_invoker = false) as
  select id, item_id, prompt, options, position, image_path
  from public.listening_questions;

revoke all on public.listening_questions_public from anon, authenticated;
grant select on public.listening_questions_public to anon, authenticated;

-- Sınav paketi: dinleme sorularına görsel yolu eklenir.
create or replace function public.exam_bundle(p_token uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_draft public.exam_drafts%rowtype;
  v_questions jsonb;
  v_listening jsonb;
  v_writing jsonb;
  v_speaking jsonb;
  v_settings jsonb;
  v_item jsonb;
  v_listening_questions jsonb;
begin
  select * into v_draft
  from public.exam_drafts d
  where d.id = p_token;

  if not found then
    raise exception 'DRAFT_NOT_FOUND';
  end if;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', q.id,
        'level', q.level,
        'prompt', q.prompt,
        'options', q.options,
        'position', q.position
      )
      order by t.ord
    ),
    '[]'::jsonb
  )
  into v_questions
  from unnest(v_draft.test_question_ids) with ordinality as t(question_id, ord)
  join public.questions q on q.id = t.question_id;

  if v_draft.listening_item_id is not null then
    select jsonb_build_object(
      'id', i.id,
      'level', i.level,
      'title', i.title,
      'audio_path', i.audio_path,
      'max_plays', i.max_plays,
      'position', i.position
    )
    into v_item
    from public.listening_items i
    where i.id = v_draft.listening_item_id;

    -- Admin panelindeki sıra: position, ardından created_at.
    select coalesce(
      jsonb_agg(
        jsonb_build_object(
          'id', q.id,
          'item_id', q.item_id,
          'prompt', q.prompt,
          'options', q.options,
          'image_path', q.image_path,
          'position', q.position
        )
        order by q.position nulls last, q.created_at
      ),
      '[]'::jsonb
    )
    into v_listening_questions
    from unnest(v_draft.listening_question_ids) as t(question_id)
    join public.listening_questions q on q.id = t.question_id;

    v_listening := jsonb_build_object(
      'item', v_item,
      'questions', v_listening_questions
    );
  else
    v_listening := null;
  end if;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', w.id,
        'level', w.level,
        'prompt', w.prompt,
        'min_words', w.min_words,
        'position', w.position,
        'part', w.part,
        'image_path', w.image_path
      )
      order by w.part, w.position
    ),
    '[]'::jsonb
  )
  into v_writing
  from (
    select * from public.writing_prompts
    where level = v_draft.level
    order by part, position
    limit 2
  ) w;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', s.id,
        'level', s.level,
        'prompt', s.prompt,
        'guidance', s.guidance,
        'prep_seconds', s.prep_seconds,
        'max_seconds', s.max_seconds,
        'position', s.position,
        'part', s.part,
        'image_path', s.image_path
      )
      order by s.part, s.position
    ),
    '[]'::jsonb
  )
  into v_speaking
  from (
    select * from public.speaking_prompts
    where level = v_draft.level
    order by part, position
    limit 2
  ) s;

  select jsonb_build_object(
    'level', v_draft.level,
    'duration_minutes', coalesce(e.duration_minutes, 60)
  )
  into v_settings
  from public.exam_settings e
  where e.level = v_draft.level;

  v_settings := coalesce(
    v_settings,
    jsonb_build_object('level', v_draft.level, 'duration_minutes', 60)
  );

  return jsonb_build_object(
    'questions', v_questions,
    'listening', v_listening,
    'writing', v_writing,
    'speaking', v_speaking,
    'settings', v_settings
  );
end;
$$;

revoke all on function public.exam_bundle(uuid) from public, anon;
grant execute on function public.exam_bundle(uuid) to authenticated;
