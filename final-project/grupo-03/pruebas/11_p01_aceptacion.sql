-- Casos secuenciales de G03-P01. Los resultados se verifican en otra conexión.
BEGIN;
SELECT public.uh_publicar_grupo(7401, 41, 'UH-PROG1', 801, 2, 2, 'mixta', 1, ARRAY[2], '[
    {"id_bloque":74011,"dia_semana":1,"hora_inicio":"08:00","hora_fin":"09:00","es_presencial":true,"id_espacio":2},
    {"id_bloque":74012,"dia_semana":3,"hora_inicio":"11:00","hora_fin":"12:00","es_presencial":false}
]', 1, 'Primera publicación', '2026-09-23 09:00-06');

-- Los dos bloques presenciales de grupos diferentes son contiguos, con la misma aula.
SELECT public.uh_publicar_grupo(7402, 42, 'UH-PROG1', 801, 2, 2, 'presencial', 2, ARRAY[]::INTEGER[], '[
    {"id_bloque":74021,"dia_semana":1,"hora_inicio":"09:00","hora_fin":"10:00","es_presencial":true,"id_espacio":2}
]', 1, 'Publicación de franja contigua', '2026-09-23 10:00-06');

SELECT public.uh_publicar_grupo(7403, 43, 'UH-MAT1', 801, 2, 3, 'virtual', 2, NULL, '[
    {"id_bloque":74031,"dia_semana":1,"hora_inicio":"11:00","hora_fin":"12:00","es_presencial":false}
]', 1, 'Publicación virtual', '2026-09-23 11:00-06');

SELECT public.uh_publicar_grupo(7404, 44, 'UH-EST1', 801, 2, 1, 'virtual', 1, NULL, '[
    {"id_bloque":74041,"dia_semana":1,"hora_inicio":"20:00","hora_fin":"21:00","es_presencial":false}
]', 1, 'Publicación para prueba concurrente', '2026-09-23 12:00-06');
COMMIT;

BEGIN;
SELECT * FROM public.uh_resolver_matricula(74101, 7014, 7403, '2026-09-24 09:00-06');
SELECT * FROM public.uh_resolver_matricula(74102, 7016, 7401, '2026-09-24 10:00-06');
SELECT * FROM public.uh_resolver_matricula(74103, 7017, 7401, '2026-09-24 11:00-06');
SELECT public.uh_modificar_oferta(7401, 2, 'Aumento de capacidad', p_cupo => 3, p_instante => '2026-09-24 12:00-06');
SELECT public.uh_modificar_oferta(7401, 2, 'Cierre temporal', p_estado => 'cerrada', p_instante => '2026-09-24 13:00-06');
SELECT public.uh_modificar_oferta(7401, 2, 'Reapertura de la oferta', p_estado => 'abierta', p_instante => '2026-09-24 14:00-06');
SELECT public.uh_modificar_oferta(7403, 2, 'Cancelación de la oferta virtual', p_estado => 'cancelada', p_instante => '2026-09-24 13:00-06');
SELECT * FROM public.uh_resolver_matricula(74104, 7015, 7403, '2026-09-24 15:00-06');
COMMIT;

-- Reintentar un cierre confirmado despues de que la oferta fue reabierta.
SELECT public.uh_modificar_oferta(
    7401, 2, 'Cierre temporal',
    p_estado => 'cerrada',
    p_instante => '2026-09-24 13:00-06'
);

DO $$
DECLARE
    v_caso RECORD;
    v_restriccion TEXT;
BEGIN
    FOR v_caso IN
        SELECT * FROM (VALUES
          ('traslape de aula',
           $q$SELECT public.uh_publicar_grupo(7405, 45, 'UH-PROG1', 801, 2, 2, 'presencial', 1, NULL, '[
                {"id_bloque":74051,"dia_semana":1,"hora_inicio":"08:30","hora_fin":"09:30","es_presencial":true,"id_espacio":2}
           ]', 1, 'Publicación con traslape', '2026-09-23 13:00-06')$q$, '23514', 'uh_espacio_solapamiento'),
          ('docente responsable ausente',
           $q$SELECT public.uh_publicar_grupo(7406, 46, 'UH-PROG1', 801, 2, 2, 'virtual', NULL, ARRAY[2], '[
                {"id_bloque":74061,"dia_semana":1,"hora_inicio":"07:00","hora_fin":"08:00","es_presencial":false}
           ]', 1, 'Publicación sin responsable', '2026-09-23 13:00-06')$q$, '23514', 'uh_grupo_publicacion'),
          ('espacio ausente',
           $q$SELECT public.uh_publicar_grupo(7407, 47, 'UH-PROG1', 801, 2, 2, 'presencial', 1, NULL, '[
                {"id_bloque":74071,"dia_semana":1,"hora_inicio":"07:00","hora_fin":"08:00","es_presencial":true}
           ]', 1, 'Publicación sin espacio', '2026-09-23 13:00-06')$q$, '23514', 'ck_bloque_espacio_presencial'),
          ('sin bloques',
           $q$SELECT public.uh_publicar_grupo(7408, 48, 'UH-PROG1', 801, 2, 2, 'virtual', 1, NULL, '[]',
                1, 'Publicación sin horario', '2026-09-23 13:00-06')$q$, '23514', 'uh_grupo_publicacion'),
          ('reducción por debajo de la ocupación',
           $q$SELECT public.uh_modificar_oferta(7401, 2, 'Reducción incompatible', p_cupo => 1,
                p_instante => '2026-09-24 16:00-06')$q$, '23514', 'uh_grupo_cupo'),
          ('edición de oferta cancelada',
           $q$SELECT public.uh_modificar_oferta(7403, 2, 'Reapertura cancelada', p_estado => 'abierta',
                p_instante => '2026-09-24 16:00-06')$q$, '23514', 'uh_p01_oferta_cancelada'),
          ('cambio sin motivo',
           $q$SELECT public.uh_modificar_oferta(7401, 2, ' ', p_cupo => 4,
                p_instante => '2026-09-24 16:00-06')$q$, '23514', 'uh_oferta_auditoria_obligatoria'),
          ('lote de ventanas solapadas',
           $q$SELECT public.uh_registrar_ventanas_periodo(801, '[
               {"id_ventana":804,"tipo_ventana":"matricula","inicio":"2026-09-27 00:00-06","fin":"2026-09-28 00:00-06"},
               {"id_ventana":805,"tipo_ventana":"matricula","inicio":"2026-09-25 00:00-06","fin":"2026-09-26 00:00-06"}
           ]')$q$, '23P01', 'ex_ventana_tipo_periodo_no_solapado')
        ) casos(nombre, sentencia, codigo, restriccion)
    LOOP
        BEGIN
            EXECUTE v_caso.sentencia;
            RAISE EXCEPTION 'Se esperaba un error: %', v_caso.nombre;
        EXCEPTION WHEN check_violation OR exclusion_violation THEN
            GET STACKED DIAGNOSTICS v_restriccion = CONSTRAINT_NAME;
            IF SQLSTATE <> v_caso.codigo OR v_restriccion IS DISTINCT FROM v_caso.restriccion THEN
                RAISE;
            END IF;
            RAISE NOTICE 'Rechazo comprobado: % (% / %)', v_caso.nombre, SQLSTATE, v_restriccion;
        END;
    END LOOP;
END;
$$;
