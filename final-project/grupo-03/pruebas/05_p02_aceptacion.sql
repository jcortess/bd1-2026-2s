-- AC-G03-P02-01 a 03. Preparación: 04_p02_preparacion.sql.
-- ON_ERROR_STOP=1. El resultado persistido se verifica con 06_p02_comprobar.sql.
BEGIN;

-- El antecedente de notas se prepara sobre una matrícula realmente adjudicada.
SELECT * FROM public.uh_resolver_matricula(71001, 7011, 7010, '2026-02-25 09:00-06');
UPDATE solicitud_matricula SET calificacion = 'A', resultado_academico = 'aprobado'
WHERE id_solicitud = 71001;

-- Caso válido por aprobación y extremo inicial de la ventana.
SELECT * FROM public.uh_resolver_matricula(71002, 7011, 7020, '2026-09-24 00:00-06');
-- Caso válido por reconocimiento 300 del plan 102 de la admisión 1.
SELECT * FROM public.uh_resolver_matricula(71003, 1, 7022, '2026-09-24 09:00-06');

-- El correquisito se comprueba en el momento exacto de cada decisión.
SELECT * FROM public.uh_resolver_matricula(71004, 7012, 7020, '2026-09-24 10:00-06');
SELECT * FROM public.uh_resolver_matricula(71005, 7012, 7021, '2026-09-24 11:00-06');
SELECT * FROM public.uh_resolver_matricula(71006, 7012, 7020, '2026-09-24 12:00-06');

-- La autorización satisface solo el requisito indicado y para la solicitud indicada.
SELECT resolucion.*
FROM requisito_curso r
CROSS JOIN LATERAL public.uh_resolver_matricula(
    71007, 7014, 7027, '2026-09-24 13:00-06',
    jsonb_build_array(jsonb_build_object(
        'id_requisito', r.id_requisito,
        'id_autorizador', 1,
        'motivo', 'Autorización curricular de prueba'
    ))
) resolucion
WHERE r.id_version_plan = 102 AND r.codigo_curso_objetivo = 'UH-PROG2';

-- Mismo solicitante y mismo requisito, en otra solicitud y con otra autorización ausente.
-- Aunque el grupo tiene cupo cero, un requisito faltante causa rechazo.
SELECT * FROM public.uh_resolver_matricula(71008, 7014, 7026, '2026-09-24 14:00-06');

SELECT * FROM public.uh_resolver_matricula(71009, 1, 7023, '2026-09-24 15:00-06');
SELECT * FROM public.uh_resolver_matricula(71010, 3, 7025, '2026-09-24 16:00-06');
SELECT * FROM public.uh_resolver_matricula(71011, 1, 7024, '2026-09-24 17:00-06');
SELECT * FROM public.uh_resolver_matricula(71012, 7013, 7021, '2026-09-24 18:00-06');
SELECT * FROM public.uh_resolver_matricula(71013, 7014, 7028, '2026-09-24 19:00-06');

SELECT * FROM public.uh_resolver_matricula(71014, 7014, 7031, '2026-09-25 09:00-06');
SELECT * FROM public.uh_resolver_matricula(71015, 7015, 7031, '2026-09-25 10:00-06');
SELECT * FROM public.uh_resolver_matricula(71016, 7014, 7032, '2026-09-27 00:00-06');
SELECT * FROM public.uh_resolver_matricula(71017, 1, 7030, '2027-01-15 10:00-06');

-- Reintento de la misma solicitud y rechazo técnico al cambiar su contexto.
SELECT * FROM public.uh_resolver_matricula(71009, 1, 7023, '2026-09-24 15:00-06');
DO $$
BEGIN
    BEGIN
        PERFORM public.uh_resolver_matricula(71009, 1, 7025, '2026-09-24 15:00-06');
        RAISE EXCEPTION 'Se aceptó un identificador reutilizado con otro grupo';
    EXCEPTION WHEN unique_violation THEN
        NULL;
    END;
END;
$$;
COMMIT;

-- Fallo controlado al guardar una autorización válida para comprobar la atomicidad.
-- La restricción de prueba solo existe dentro de esta transacción.
BEGIN;
ALTER TABLE excepcion_requisito ADD CONSTRAINT p02_fallo_prueba CHECK (id_autorizador <> 2);
DO $$
DECLARE
    v_requisito INTEGER;
    v_restriccion TEXT;
BEGIN
    SELECT r.id_requisito INTO STRICT v_requisito
    FROM requisito_curso r
    WHERE r.id_version_plan = 102 AND r.codigo_curso_objetivo = 'UH-PROG2';

    BEGIN
        PERFORM public.uh_resolver_matricula(
            71018, 7015, 7027, '2026-09-25 12:00-06',
            jsonb_build_array(jsonb_build_object('id_requisito', v_requisito,
                'id_autorizador', 2, 'motivo', 'Autorización de prueba atómica'))
        );
        RAISE EXCEPTION 'Se esperaba que fallara la escritura de la autorización';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS v_restriccion = CONSTRAINT_NAME;
        IF v_restriccion IS DISTINCT FROM 'p02_fallo_prueba' THEN RAISE; END IF;
    END;
END;
$$;
ALTER TABLE excepcion_requisito DROP CONSTRAINT p02_fallo_prueba;
COMMIT;
