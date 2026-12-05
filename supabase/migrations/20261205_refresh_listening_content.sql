-- ============================================================
--  Examen de Español — migration 26
--  Dinleme içeriği taslakta donmasın
--
--  Aday sınava başladığında dinleme kaydı ve soru kimlikleri taslakta
--  saklanıyordu. Yönetici sonradan soru/görsel eklediğinde ya da ses
--  kaydını değiştirdiğinde, açık taslaklar eski içerikte kalıyordu.
--
--  exam_bundle artık dinleme bölümünü her açılışta yöneticinin güncel
--  içeriğinden okur: seviyedeki soruları olan bir kayıt seçilir, sorular
--  (en fazla 10, position sırasıyla) yeniden yazılır ve taslak buna göre
--  güncellenir. Böylece atanmış adaylar sınavı yenilediğinde son
--  değişiklikleri görür; gönderim de aynı setle puanlanır.
--
--  Test soruları bilinçli olarak taslaktaki sabit sette kalır (her adaya
--  havuzdan rastgele 50 soru verilir).
--
--  Idempotent: tekrar çalıştırmak güvenli.
-- ============================================================

create or replace function public.exam_bundle(p_token uuid)
returns jsonb
language plpgsql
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
  v_item_id uuid;
  v_listening_ids uuid[];
begin
  select * into v_draft
  from public.exam_drafts d
  where d.id = p_token;

  if not found then
    raise exception 'DRAFT_NOT_FOUND';
  end if;

  -- Test: adaya atanmış sabit 50 soru.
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

  -- Dinleme: taslaktaki kayıt hâlâ soru taşıyorsa onu, yoksa seviyenin
  -- soruları olan ilk kaydını kullan (silinen kayıtlar adayı kilitlemesin).
  select i.id into v_item_id
  from public.listening_items i
  where i.id = v_draft.listening_item_id
    and exists (
      select 1 from public.listening_questions q where q.item_id = i.id
    );

  if v_item_id is null then
    select i.id into v_item_id
    from public.listening_items i
    where i.level = v_draft.level
      and exists (
        select 1 from public.listening_questions q where q.item_id = i.id
      )
    order by i.position, i.created_at
    limit 1;
  end if;

  if v_item_id is not null then
    -- Güncel soru seti: paneldeki sıra, en fazla 10 soru.
    select coalesce(array_agg(t.id order by t.ord), '{}'::uuid[])
    into v_listening_ids
    from (
      select q.id, row_number() over (order by q.position nulls last, q.created_at) as ord
      from public.listening_questions q
      where q.item_id = v_item_id
      order by q.position nulls last, q.created_at
      limit 10
    ) t;

    -- Taslak eski içerikte kaldıysa sessizce güncelle.
    if v_draft.listening_item_id is distinct from v_item_id
       or v_draft.listening_question_ids is distinct from v_listening_ids then
      begin
        update public.exam_drafts
        set listening_item_id = v_item_id,
            listening_question_ids = v_listening_ids,
            updated_at = now()
        where id = p_token;
      exception
        when others then
          -- Taslak yazılamıyorsa adaya eski set gösterilir; puanlama da onu kullanır.
          v_item_id := v_draft.listening_item_id;
          v_listening_ids := v_draft.listening_question_ids;
      end;
    end if;
  end if;

  if v_item_id is not null then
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
    where i.id = v_item_id;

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
        order by t.ord
      ),
      '[]'::jsonb
    )
    into v_listening_questions
    from unnest(v_listening_ids) with ordinality as t(question_id, ord)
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
