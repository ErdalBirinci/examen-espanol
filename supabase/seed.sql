-- ============================================================
--  Examen de Español — örnek içerik (isteğe bağlı)
--  Paneldeki "Test Soruları / Yazma / Konuşma" bölümlerinden
--  kendi içeriğini ekleyebilirsin. Bu dosya sadece ilk kurulumda
--  akışı test etmen için soru ve birer konu ekler (A2 tam 50 soruluk
--  gerçek sınav bankasıyla gelir).
--  Tekrar çalıştırıldığında mevcut sorular varsa hiçbir şey yapmaz.
-- ============================================================

do $$
begin
  if exists (select 1 from public.questions limit 1) then
    raise notice 'Seed atlandı: sorular zaten var.';
    return;
  end if;

  insert into public.questions (level, prompt, options, correct_index, position) values
  -- ------------------------------- A1 -------------------------------
  ('A1', 'Completa: «¿Cómo ___?»', '["te llamas","te llama","se llamas","llamas"]', 0, 1),
  ('A1', 'Completa: «Yo ___ de Turquía.»', '["estoy","soy","es","eres"]', 1, 2),
  ('A1', 'Completa: «Nosotros ___ estudiantes.»', '["estamos","son","somos","es"]', 2, 3),
  ('A1', 'Completa: «El libro ___ encima de la mesa.»', '["es","está","hay","son"]', 1, 4),
  ('A1', 'Completa: «¿___ años tienes?»', '["Cuanto","Cuántos","Cuántas","Que"]', 1, 5),
  ('A1', 'Completa: «Me gusta ___ café.»', '["la","el","los","las"]', 1, 6),
  ('A1', 'Completa: «Los lunes ___ al gimnasio.»', '["voy","vas","va","vamos"]', 0, 7),
  ('A1', 'Completa: «Ella ___ española.»', '["está","es","son","soy"]', 1, 8),
  ('A1', 'Completa: «¿Dónde ___ el baño?»', '["es","hay","está","están"]', 2, 9),
  ('A1', 'Completa: «Mi hermana ___ Ana.»', '["se llaman","me llamo","se llama","llama"]', 2, 10),
  -- ------------------------------- A2 (50 soruluk sınav bankası) -----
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
  ('A2', 'Ayer hacía mucho sol y calor, así que ______ a pasar el día a la playa.', '["íbamos","fuimos","vamos","hemos ido"]', 1, 50),
  -- ------------------------------- B1 -------------------------------
  ('B1', 'Completa: «Ojalá ___ buen tiempo mañana.»', '["hace","haga","hizo","hará"]', 1, 1),
  ('B1', 'Completa: «Cuando llegué, ellos ya ___.»', '["se iban","se habían ido","se irán","se vayan"]', 1, 2),
  ('B1', 'Completa: «Si tuviera dinero, ___ un coche.»', '["compro","compraría","compraba","compre"]', 1, 3),
  ('B1', 'Completa: «Es importante que ___ todos los días.»', '["practicas","practiques","practicaste","practicar"]', 1, 4),
  ('B1', 'Completa: «No creo que ___ verdad.»', '["es","sea","era","será"]', 1, 5),
  ('B1', 'Completa: «Llevo dos años ___ español.»', '["estudio","estudiando","estudiar","estudiado"]', 1, 6),
  ('B1', 'Completa: «Aunque ___ cansado, terminó el trabajo.»', '["está","estaba","esté","estar"]', 1, 7),
  ('B1', 'Completa: «Me pidió que le ___ la puerta.»', '["abro","abriera","abriré","abrir"]', 1, 8),
  ('B1', 'Completa: «Antes de ___, desayuno.»', '["salgo","salir","saliendo","salido"]', 1, 9),
  ('B1', 'Completa: «El libro ___ que te hablé es interesante.»', '["que","del","el","de"]', 1, 10),
  -- ------------------------------- B2 -------------------------------
  ('B2', 'Completa: «No es que no me guste, ___ que no tengo tiempo.»', '["pero","sino","aunque","si no"]', 1, 1),
  ('B2', 'Completa: «De haberlo sabido, ___ venido.»', '["había","habría","habrá","hubo"]', 1, 2),
  ('B2', 'Completa: «Por mucho que ___, no lo conseguirás.»', '["insistes","insistas","insistirás","insististe"]', 1, 3),
  ('B2', 'Completa: «En cuanto ___ el informe, te lo envío.»', '["termino","termine","terminaré","terminaba"]', 1, 4),
  ('B2', 'Completa: «A menos que ___, podremos salir.»', '["llueve","llueva","lloverá","llovía"]', 1, 5),
  ('B2', 'Completa: «Cuanto más practiques, ___ hablarás.»', '["mejor","más bien","bueno","bien"]', 0, 6),
  ('B2', 'Completa: «No cabe ___ que es un gran profesional.»', '["duda","dudas","una duda","dudar"]', 0, 7),
  ('B2', 'Completa: «Le dije que me ___ cuando llegara.»', '["llama","llamara","llamará","llame"]', 1, 8),
  ('B2', 'Completa: «Se trata de un tema ___ importancia.»', '["de gran","de grande","gran","muy"]', 0, 9),
  ('B2', 'Completa: «Hace falta que ___ más recursos.»', '["hay","haya","habrá","hubo"]', 1, 10),
  -- ------------------------------- C1 -------------------------------
  ('C1', 'Completa: «Los datos, ___ fiabilidad es cuestionable, no sirven.»', '["cuyo","cuya","cuyos","que su"]', 1, 1),
  ('C1', 'Completa: «Pese a ___, el equipo mantuvo la calma.»', '["las críticas","los críticas","la crítica","críticas"]', 0, 2),
  ('C1', 'Completa: «Actuó como si nada ___ ocurrido.»', '["había","hubiera","ha","haya"]', 1, 3),
  ('C1', 'Completa: «A fin de ___ el problema, contrataron a un experto.»', '["resolver","resuelven","resolviendo","resolvió"]', 0, 4),
  ('C1', 'Completa: «Es probable que ya ___ terminado.»', '["han","hayan","habrán","habían"]', 1, 5),
  ('C1', 'Completa: «De haber sabido la verdad, ___ otra decisión.»', '["tomé","habría tomado","tomaba","tome"]', 1, 6),
  ('C1', 'Completa: «El informe, ___ extensión era enorme, se leyó en una tarde.»', '["cuya","cuyo","cuyas","que"]', 0, 7),
  ('C1', 'Completa: «Son medidas ___ las que se opone la oposición.»', '["a","de","con","por"]', 0, 8),
  ('C1', 'Completa: «Cuanto más lo pienso, ___ convencido estoy.»', '["más","mucho","muy","tan"]', 0, 9),
  ('C1', 'Completa: «Lejos de ___, reconoció su error.»', '["ocultarlo","ocultar","ocultándolo","ocultó"]', 0, 10),
  -- ------------------------------- C2 -------------------------------
  ('C2', 'Completa: «No bien ___ llegado, sonó el teléfono.»', '["había","hubo","ha","habrá"]', 0, 1),
  ('C2', 'Completa: «De no ser por su ayuda, ___ fracasado.»', '["hemos","habríamos","habíamos","habremos"]', 1, 2),
  ('C2', 'Completa: «Por más que ___, no logró convencerla.»', '["se esforzó","se esforzara","se esfuerza","se esforzará"]', 1, 3),
  ('C2', 'Completa: «A fuerza de ___, consiguió lo que quería.»', '["insiste","insistir","insistió","insistiría"]', 1, 4),
  ('C2', 'Completa: «Mal que le ___, tendrá que aceptarlo.»', '["pese","pesa","pesara","pesó"]', 0, 5),
  ('C2', 'Completa: «Cabe la posibilidad ___ que haya un error.»', '["de","a","en","con"]', 0, 6),
  ('C2', 'Completa: «No es sino la propia experiencia ___ nos enseña.»', '["que","la que","quien","cual"]', 1, 7),
  ('C2', 'Completa: «Se diría ___ el tiempo se hubiera detenido.»', '["que","si","como","cuando"]', 0, 8),
  ('C2', 'Completa: «El autor se vale de la ironía ___ criticar la sociedad.»', '["para","por","a","de"]', 0, 9),
  ('C2', 'Completa: «Huelga ___ que su trabajo es excelente.»', '["decir","decirlo","diciendo","decirse"]', 0, 10);

  if not exists (select 1 from public.writing_prompts limit 1) then
    insert into public.writing_prompts (level, prompt, min_words, position) values
    ('A1', 'Escribe un texto breve sobre tu familia: quiénes son, qué hacen y cómo es un día normal con ellos.', 50, 1),
    ('A2', 'Describe tu barrio o tu ciudad. ¿Qué lugares te gustan más y por qué?', 80, 1),
    ('B1', '¿Qué harías si tuvieras un año libre? Explica tus planes y las razones de tus decisiones.', 120, 1),
    ('B2', '¿Crees que el turismo masivo beneficia o perjudica a las ciudades? Argumenta tu opinión con ejemplos.', 160, 1),
    ('C1', 'Reflexiona sobre el papel de la tecnología en las relaciones humanas: ¿nos acerca o nos aísla?', 220, 1),
    ('C2', '«La memoria es una construcción, no un archivo». ¿Estás de acuerdo con esta afirmación? Desarrolla tu postura.', 280, 1);
  end if;

  if not exists (select 1 from public.speaking_prompts limit 1) then
    insert into public.speaking_prompts (level, prompt, guidance, prep_seconds, max_seconds, position) values
    ('A1', 'Preséntate: di tu nombre, de dónde eres, qué te gusta hacer y cómo es tu familia.', 'Habla despacio y con frases cortas.', 45, 90, 1),
    ('A2', 'Cuenta cómo fue tu último viaje o unas vacaciones que recuerdes.', 'Usa el pasado y describe lugares y personas.', 60, 120, 1),
    ('B1', '¿Qué cambiarías de tu rutina diaria y por qué? Explica ventajas e inconvenientes.', 'Organiza tu respuesta en dos o tres ideas.', 60, 150, 1),
    ('B2', 'Debate: ¿deberían prohibirse los coches en el centro de las ciudades? Defiende tu posición.', 'Incluye argumentos a favor, en contra y una conclusión.', 90, 180, 1),
    ('C1', 'Analiza el impacto de las redes sociales en la opinión pública y propone posibles soluciones.', 'Usa conectores formales y ejemplos concretos.', 120, 240, 1),
    ('C2', 'Reflexiona sobre la relación entre el lenguaje y el poder: ¿cómo se usa el discurso para influir?', 'Estructura: tesis, argumentación, matices y conclusión.', 120, 300, 1);
  end if;
end $$;
