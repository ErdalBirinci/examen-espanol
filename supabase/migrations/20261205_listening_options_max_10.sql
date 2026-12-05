-- ============================================================
--  Examen de Español — migration 25
--  Dinleme sorularında on seçenek
--
--  Dinleme soruları altı seçenekle sınırlıydı. Panel artık ona kadar
--  seçenek ekleyebildiği için correct_index sınırı 0–9'a çıkarılır.
--  Idempotent: tekrar çalıştırmak güvenli.
-- ============================================================

-- Eski check kısıtı hangi adla oluşmuşsa (varsayılan ad dahil) kaldır.
do $$
declare
  v_constraint record;
begin
  for v_constraint in
    select c.conname
    from pg_constraint c
    where c.conrelid = 'public.listening_questions'::regclass
      and c.contype = 'c'
      and pg_get_constraintdef(c.oid) ilike '%correct_index%'
  loop
    execute format(
      'alter table public.listening_questions drop constraint %I',
      v_constraint.conname
    );
  end loop;
end $$;

alter table public.listening_questions
  add constraint listening_questions_correct_index_check
  check (correct_index between 0 and 9);
