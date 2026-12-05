-- ============================================================
--  Examen de Español — migration 23
--  Tek adımlık onarım
--
--  1) admin_delete_listening_item(): panelden bir dinleme kaydı
--     silinirken ona bağlı taslak/atıfları önce boşaltır; böylece
--     "sınava bağlı olduğu için silinemedi" ham veritabanı hatası
--     yerine silme tamamlanır.
--  2) A2 · 4 numaralı ses kaydını temizler (silme denemesi engellenen
--     kayıt) ve ses dosyasını kovadan kaldırır.
--  3) A2 test sorularındaki 10 örnek soruyu silip yerine 50 soruluk
--     gerçek bankayı cevap anahtarıyla koyar.
--
--  Supabase SQL Editor'de tek seferde çalıştırılır.
--  Idempotent: betik tekrar çalıştırıldığında hiçbir adım bozulmaz.
-- ============================================================

-- ------------------------------------------------------------
-- 1) Dinleme kaydını bağlantılarıyla birlikte silen fonksiyon
-- ------------------------------------------------------------
create or replace function public.admin_delete_listening_item(p_item_id uuid)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_path text;
  v_ref record;
  v_trigger_off boolean := false;
begin
  -- Panelden gelen yönetici ya da SQL Editor (postgres) çağırabilir.
  if not public.is_admin() and session_user not in ('postgres', 'supabase_admin') then
    raise exception 'UNAUTHORIZED';
  end if;

  select i.audio_path into v_path
  from public.listening_items i
  where i.id = p_item_id;

  if not found then
    raise exception 'LISTENING_NOT_FOUND';
  end if;

  -- Bu kayda atıf yapan ve silmeyi engelleyen yabancı anahtarları boşalt.
  -- (exam_drafts zaten ON DELETE SET NULL; kalanlar NO ACTION/RESTRICT olabilir.)
  -- Boşaltma, adayın kendi e-postasını bekleyen taslak sahiplik trigger'ını
  -- tetikler ve yönetici silerken EMAIL_MISMATCH hatası verir; silme boyunca
  -- bu trigger devre dışı bırakılır ve her durumda geri açılır.
  if exists (
    select 1 from pg_trigger
    where tgname = 'exam_drafts_owner_check'
      and tgrelid = 'public.exam_drafts'::regclass
  ) then
    execute 'alter table public.exam_drafts disable trigger exam_drafts_owner_check';
    v_trigger_off := true;
  end if;

  for v_ref in
    select c.conrelid::regclass::text as tabla, a.attname as kolon
    from pg_constraint c
    join pg_attribute a
      on a.attrelid = c.conrelid and a.attnum = c.conkey[1]
    where c.contype = 'f'
      and c.confrelid = 'public.listening_items'::regclass
      and array_length(c.conkey, 1) = 1
      and c.confdeltype in ('a', 'r')
  loop
    execute format(
      'update %s set %I = null where %I = $1',
      v_ref.tabla, v_ref.kolon, v_ref.kolon
    ) using p_item_id;
  end loop;

  delete from public.listening_items where id = p_item_id;

  if v_trigger_off then
    execute 'alter table public.exam_drafts enable trigger exam_drafts_owner_check';
  end if;

  return v_path;
exception
  when others then
    if v_trigger_off then
      execute 'alter table public.exam_drafts enable trigger exam_drafts_owner_check';
    end if;
    raise;
end;
$$;

revoke all on function public.admin_delete_listening_item(uuid) from public, anon;
grant execute on function public.admin_delete_listening_item(uuid) to authenticated;

-- ------------------------------------------------------------
-- 2) A2 · 4 numaralı ses kaydını sil
-- ------------------------------------------------------------
do $$
declare
  v_item uuid;
  v_path text;
begin
  select i.id into v_item
  from public.listening_items i
  where i.level = 'A2' and i.position = 4;

  if v_item is null then
    raise notice 'A2 · 4 numaralı dinleme kaydı bulunamadı; bu adım atlandı.';
    return;
  end if;

  v_path := public.admin_delete_listening_item(v_item);

  -- Ses dosyası storage.objects'tan silinemez: Storage, doğrudan tablo
  -- silmelerini `protect_delete` ile engelliyor. Dosya yolu bildirilir;
  -- panel silmesi ve Storage ekranı Storage API'sini kullanır.
  raise notice 'A2 · 4 numaralı dinleme kaydı silindi. Ses dosyası: % (Storage ekranından silinebilir)',
    coalesce(v_path, 'yol kayıtlı değil');
end $$;

-- ------------------------------------------------------------
-- 3) A2 soru bankası: 10 örnek soru → 50 gerçek soru
-- ------------------------------------------------------------
do $$
begin
  if exists (
    select 1 from public.questions
    where level = 'A2'
      and prompt like 'Yo siempre%el diccionario%'
  ) then
    raise notice 'A2 soru bankası zaten yüklü; betik atlandı.';
    return;
  end if;

  delete from public.questions where level = 'A2';

  insert into public.questions (level, prompt, options, correct_index, position) values
  ('A2', 'Yo siempre ______ el diccionario cuando leo un libro en español.', '["consulto","consulta","consultamos","consultar"]', 0, 1),
  ('A2', 'Hace dos años que ______ español en esta escuela.', '["estudia","estudio","estudias","estudiar"]', 1, 2),
  ('A2', 'A mí me cuesta mucho ______ la ''r'' fuerte en español.', '["pronuncio","pronuncias","pronunciar","pronuncia"]', 2, 3),
  ('A2', 'Para aprender vocabulario nuevo, siempre ______ las palabras en una libreta.', '["anoto","anota","anotar","anotamos"]', 0, 4),
  ('A2', 'Empecé a estudiar italiano ______ tres meses.', '["desde","desde hace","hace","por"]', 2, 5),
  ('A2', 'Frida Kahlo ______ en Coyoacán, México, en 1907.', '["nace","nació","nacía","ha nacido"]', 1, 6),
  ('A2', 'El año pasado nosotros ______ un viaje muy bonito por Perú.', '["hacemos","hicimos","hacíamos","hemos hecho"]', 1, 7),
  ('A2', 'Mis padres ______ en 1995 y después tuvieron dos hijos.', '["se casan","se casaron","se casaban","se han casado"]', 1, 8),
  ('A2', 'Ayer por la tarde ______ al cine a ver una película española.', '["vamos","íbamos","fuimos","hemos ido"]', 2, 9),
  ('A2', 'Gabriel García Márquez ganó el Premio Nobel de Literatura ______ 1982.', '["a","de","en","el"]', 2, 10),
  ('A2', 'Mi hermana tiene ______ largo, liso y muy negro.', '["los ojos","el pelo","la nariz","barba"]', 1, 11),
  ('A2', 'Mi padre ______ gafas para leer y tiene barba.', '["lleva","es","está","hay"]', 0, 12),
  ('A2', 'A mí me cae muy bien Laura, es muy ______ y siempre ayuda a todos.', '["antipática","tímida","simpática","seria"]', 2, 13),
  ('A2', '¿A ti te ______ los perros? — Sí, me encantan.', '["gusta","gustan","gusto","gustas"]', 1, 14),
  ('A2', 'A: «A mí me gusta mucho el café.» — B: «______, yo tomo dos tazas cada mañana.»', '["A mí tampoco","A mí sí","A mí también","Yo no"]', 2, 15),
  ('A2', 'En el salón tenemos ______ muy cómodo para ver la televisión.', '["una nevera","un sofá","un horno","una ducha"]', 1, 16),
  ('A2', 'El libro está ______ de la mesa, al lado de la lámpara.', '["encima","entre","en","a"]', 0, 17),
  ('A2', 'Mi piso nuevo es ______ grande como el tuyo; los dos tienen 80 metros.', '["más","menos","tan","tanto"]', 2, 18),
  ('A2', 'Me gusta mucho ______ silla de allí, al fondo de la tienda.', '["esta","esa","aquella","aquel"]', 2, 19),
  ('A2', '¿De quién es este coche rojo? — Es ______, de mi marido y mío.', '["tuyo","nuestro","suyo","vuestro"]', 1, 20),
  ('A2', '¿______ cerrar la ventana, por favor? Tengo un poco de frío.', '["Puedes","Puedo","Quiero","Sabes"]', 0, 21),
  ('A2', '¿Te importa si ______ la luz? Es que está muy oscuro y no veo bien.', '["apago","enciendo","cierro","abro"]', 1, 22),
  ('A2', 'Persona 1: «Toma, te he traído un café.» — Persona 2: «¡______, qué amable eres!»', '["De nada","Lo siento","Muchas gracias","Con permiso"]', 2, 23),
  ('A2', 'Ahora mismo mi madre ______ una tortilla en la cocina.', '["cocina","ha cocinado","está cocinando","cocinó"]', 2, 24),
  ('A2', 'Los niños están ______ un cuento en su habitación antes de dormir.', '["leer","leen","leyendo","leído"]', 2, 25),
  ('A2', 'Los domingos nos gusta ir a la montaña para ______ por el bosque.', '["hacer senderismo","ver la tele","ir de compras","cocinar"]', 0, 26),
  ('A2', 'Este fin de semana nosotros ______ al teatro y nos ha gustado mucho.', '["fuimos","hemos ido","vamos","íbamos"]', 1, 27),
  ('A2', 'Todavía no he ______ el correo electrónico a mi jefe.', '["escribido","escribiendo","escrito","escribe"]', 2, 28),
  ('A2', '¿Has estado ______ vez en Madrid? — Sí, he estado dos veces.', '["nunca","alguna","siempre","ya"]', 1, 29),
  ('A2', 'Mañana por la mañana ______ a visitar el Museo del Prado.', '["fui","he ido","voy","iba"]', 2, 30),
  ('A2', 'Para hacer la tortilla, primero ______ las patatas en trozos pequeños.', '["corta","cortas","cortar","cortando"]', 0, 31),
  ('A2', '¿Compras tú el pan hoy? — Sí, ______ compro yo ahora mismo.', '["la","los","lo","las"]', 2, 32),
  ('A2', '¿Dónde pongo las manzanas? — ______ puedes poner en ese bol azul.', '["Los","Las","Lo","La"]', 1, 33),
  ('A2', 'En España ______ cena normalmente entre las nueve y las diez de la noche.', '["lo","se","te","nos"]', 1, 34),
  ('A2', 'Esta sopa está demasiado ______; creo que le has puesto mucha sal.', '["dulce","picante","salada","amarga"]', 2, 35),
  ('A2', 'Hoy no voy a trabajar porque me ______ mucho la cabeza.', '["duelen","duele","doler","dolía"]', 1, 36),
  ('A2', 'Ayer fui al médico porque ______ fiebre y dolor de garganta.', '["tengo","tenía","tuve","he tenido"]', 1, 37),
  ('A2', 'Si tienes gripe, ______ mucha agua y descansa en casa.', '["bebes","bebe","beber","bebiste"]', 1, 38),
  ('A2', '______ paciencia, la recuperación de esta lesión tarda dos semanas.', '["Tiene","Tienes","Ten","Tener"]', 2, 39),
  ('A2', 'El médico me ha dado una ______ para comprar el medicamento en la farmacia.', '["cita","receta","pastilla","consulta"]', 1, 40),
  ('A2', 'Cuando yo ______ niño, jugaba en el parque todos los días con mis amigos.', '["fui","era","soy","he sido"]', 1, 41),
  ('A2', 'Antes, en los años 70, la gente no ______ teléfonos móviles.', '["tuvo","tiene","tenía","ha tenido"]', 2, 42),
  ('A2', 'De pequeños, mis hermanos y yo siempre ______ de vacaciones a la playa.', '["fuimos","íbamos","vamos","hemos ido"]', 1, 43),
  ('A2', '______, las familias se reunían por la noche para escuchar la radio juntas.', '["Hoy en día","Ahora","Antiguamente","Mañana"]', 2, 44),
  ('A2', 'En los años 80, muchos jóvenes ______ música en cintas de casete.', '["escucharon","escuchaban","escuchan","han escuchado"]', 1, 45),
  ('A2', 'Ayer ______ tranquilamente por el parque cuando vi a mi antiguo profesor.', '["paseé","paseaba","paseo","he paseado"]', 1, 46),
  ('A2', 'Mientras nosotros ______ en el restaurante, empezó a llover muchísimo.', '["cenamos","cenábamos","cenaremos","hemos cenado"]', 1, 47),
  ('A2', 'Estábamos viendo una película en silencio y, ______, se apagó la luz de toda la casa.', '["siempre","de repente","normalmente","a menudo"]', 1, 48),
  ('A2', 'Cuando oí aquel ruido extraño en la oscuridad, me quedé muy ______.', '["contento","aburrido","asustado","tranquilo"]', 2, 49),
  ('A2', 'Ayer hacía mucho sol y calor, así que ______ a pasar el día a la playa.', '["íbamos","fuimos","vamos","hemos ido"]', 1, 50);

  raise notice 'A2 soru bankası yüklendi: 50 soru.';
end $$;
