\encoding UTF8
-- =====================================================================
-- B_integridad_catalogo.sql · Persona B · integridad del catálogo
-- ESPACIO, ESPACIO_CARACTERISTICA, AREA, SERVICIO, PROVEEDOR,
-- PROVEEDOR_SERVICIO y RECURSO.
-- Categorías: Identidad (ID), Referencias (RF), Dominios y obligatoriedad
-- (DO), Contexto (CX) y Reglas entre filas e historial (RE). Prefijo INT-B
-- (modelo/Decisiones.md, D-4).
--
-- Una sola transacción que termina en ROLLBACK: la base no cambia y el
-- guion se repite igual. Los resultados se muestran antes del ROLLBACK.
-- Datos de partida: 60_datos_catalogo_B.sql (espacios 1-5, áreas, servicios
-- 1-7, proveedores 1-5, ofertas 1-7, recursos 1-6) y 70_datos_A.sql
-- (solicitud 3 en evaluación; alternativas 3 y 7 con área del espacio 1).
-- =====================================================================
\ir 00_utilidades_pruebas.sql
BEGIN;

-- ------------------------------------------------------------- Identidad
DO $$ DECLARE e INTEGER; BEGIN
    INSERT INTO espacio (nombre, tipo_propiedad, ubicacion, capacidad, divisible)
    VALUES ('Salón de prueba', 'Propio', 'Pital', 90, FALSE) RETURNING id_espacio INTO e;
    INSERT INTO espacio_caracteristica VALUES (e, 'Rampa de acceso');
    PERFORM pg_temp.registrar('INT-B-ID01', 'ESPACIO identidad', 'Positiva', 'Alta válida de un espacio con una característica',
        'Fila legible con identidad generada después de los datos (id > 5)',
        (SELECT format('id %s · %s · %s', id_espacio, nombre, caracteristicas) FROM v_espacios_configuracion WHERE id_espacio = e),
        e > 5 AND EXISTS (SELECT 1 FROM espacio_caracteristica WHERE id_espacio = e));
END $$;
SELECT pg_temp.esperar_rechazo('INT-B-ID02', 'ESPACIO clave primaria', 'Repetir el espacio 1',
    $$INSERT INTO espacio (id_espacio, nombre, tipo_propiedad, ubicacion, capacidad) VALUES (1, 'Copia', 'Propio', 'x', 10)$$,
    '23505', 'pk_espacio');
SELECT pg_temp.esperar_rechazo('INT-B-ID03', 'ESPACIO_CARACTERISTICA sin duplicados (A-02)', '«parqueo» en el espacio 1, que ya tiene «Parqueo»',
    $$INSERT INTO espacio_caracteristica VALUES (1, ' parqueo')$$, '23505', 'uq_espacio_caracteristica_normalizada');
SELECT pg_temp.esperar_rechazo('INT-B-ID04', 'AREA clave de entidad débil', 'Repetir el área (1, 1)',
    $$INSERT INTO area VALUES (1, 1, 'Otra', 50)$$, '23505', 'pk_area');
SELECT pg_temp.esperar_rechazo('INT-B-ID05', 'AREA nombre único por espacio', 'Segunda «Ala norte» en el espacio 1',
    $$INSERT INTO area VALUES (1, 9, 'Ala norte', 50)$$, '23505', 'uq_area_nombre');
SELECT pg_temp.esperar_rechazo('INT-B-ID06', 'SERVICIO nombre único', 'Repetir «Fotografía»',
    $$INSERT INTO servicio (nombre, categoria, modo_suministro) VALUES ('Fotografía', 'fotografía', 'Externo')$$,
    '23505', 'uq_servicio_nombre');
SELECT pg_temp.esperar_rechazo('INT-B-ID07', 'RECURSO nombre único', 'Repetir «Consola de sonido 1»',
    $$INSERT INTO recurso (nombre, tipo, propiedad) VALUES ('Consola de sonido 1', 'equipo de sonido', 'Propio')$$,
    '23505', 'uq_recurso_nombre');
DO $$ DECLARE a INTEGER; b INTEGER; BEGIN
    INSERT INTO area VALUES (2, 7, 'Zona norte de prueba', 50);   -- el espacio 2 no tiene áreas
    INSERT INTO area VALUES (3, 7, 'Zona norte de prueba', 40);   -- mismo id y nombre en otro espacio
    PERFORM pg_temp.registrar('INT-B-ID08', 'AREA identificada por su espacio', 'Frontera',
        'Mismo id_area y nombre en los espacios 2 y 3',
        'Dos filas distintas: la clave es (id_espacio, id_area)',
        (SELECT string_agg(format('(%s,%s)', id_espacio, id_area), ' ') FROM area WHERE id_area = 7),
        (SELECT COUNT(*) FROM area WHERE id_area = 7) = 2);
END $$;

-- ------------------------------------------------------------ Referencias
SELECT pg_temp.esperar_rechazo('INT-B-RF01', 'AREA → ESPACIO', 'Área del espacio inexistente 99',
    $$INSERT INTO area VALUES (99, 1, 'x', 10)$$, '23503', 'fk_area_espacio');
SELECT pg_temp.esperar_rechazo('INT-B-RF02', 'ESPACIO_CARACTERISTICA → ESPACIO', 'Característica del espacio 99',
    $$INSERT INTO espacio_caracteristica VALUES (99, 'x')$$, '23503', 'fk_espacio_caracteristica_espacio');
SELECT pg_temp.esperar_rechazo('INT-B-RF03', 'PROVEEDOR_SERVICIO → PROVEEDOR', 'Oferta del proveedor 99',
    $$INSERT INTO proveedor_servicio (id_proveedor, id_servicio, precio_referencia, fecha_vigencia_desde) VALUES (99, 2, 1, '2026-01-01')$$,
    '23503', 'fk_proveedor_servicio_proveedor');
SELECT pg_temp.esperar_rechazo('INT-B-RF04', 'PROVEEDOR_SERVICIO → SERVICIO', 'Oferta del servicio 99',
    $$INSERT INTO proveedor_servicio (id_proveedor, id_servicio, precio_referencia, fecha_vigencia_desde) VALUES (1, 99, 1, '2026-01-01')$$,
    '23503', 'fk_proveedor_servicio_servicio');
SELECT pg_temp.esperar_rechazo('INT-B-RF05', 'ESPACIO con áreas no se borra', 'Borrar el espacio 4, que tiene tres áreas',
    $$DELETE FROM espacio WHERE id_espacio = 4$$, '23503', 'fk_area_espacio');
DO $$ DECLARE e INTEGER; BEGIN
    INSERT INTO espacio (nombre, tipo_propiedad, ubicacion, capacidad) VALUES ('Temporal', 'Propio', 'x', 10) RETURNING id_espacio INTO e;
    INSERT INTO espacio_caracteristica VALUES (e, 'Toldo'), (e, 'Luz');
    DELETE FROM espacio WHERE id_espacio = e;
    PERFORM pg_temp.registrar('INT-B-RF06', 'ESPACIO_CARACTERISTICA depende del espacio', 'Estado',
        'Borrar un espacio sin uso que tiene dos características',
        'Se borran con él: el atributo multivaluado no queda huérfano',
        format('características restantes del espacio %s: %s', e, (SELECT COUNT(*) FROM espacio_caracteristica WHERE id_espacio = e)),
        NOT EXISTS (SELECT 1 FROM espacio_caracteristica WHERE id_espacio = e));
END $$;

-- -------------------------------------------------- Dominios y obligatoriedad
SELECT pg_temp.esperar_rechazo('INT-B-DO01', 'ESPACIO tipo de propiedad', 'Tipo «Alquilado»',
    $$INSERT INTO espacio (nombre, tipo_propiedad, ubicacion, capacidad) VALUES ('x', 'Alquilado', 'x', 10)$$,
    '23514', 'ck_espacio_tipo_propiedad');
SELECT pg_temp.esperar_rechazo('INT-B-DO02', 'ESPACIO capacidad > 0', 'Capacidad 0',
    $$INSERT INTO espacio (nombre, tipo_propiedad, ubicacion, capacidad) VALUES ('x', 'Propio', 'x', 0)$$,
    '23514', 'ck_espacio_capacidad');
SELECT pg_temp.esperar_rechazo('INT-B-DO03', 'RN-01 propietario de terceros', 'Espacio de terceros sin propietario',
    $$INSERT INTO espacio (nombre, tipo_propiedad, ubicacion, capacidad) VALUES ('x', 'De terceros', 'x', 10)$$,
    '23514', 'ck_espacio_propietario');
SELECT pg_temp.esperar_rechazo('INT-B-DO04', 'RN-01 propietario solo si es de terceros', 'Espacio propio con propietario externo',
    $$INSERT INTO espacio (nombre, tipo_propiedad, ubicacion, capacidad, propietario_externo) VALUES ('x', 'Propio', 'x', 10, 'Otro')$$,
    '23514', 'ck_espacio_propietario');
SELECT pg_temp.esperar_rechazo('INT-B-DO05', 'ESPACIO_CARACTERISTICA no vacía', 'Característica de solo espacios',
    $$INSERT INTO espacio_caracteristica VALUES (1, '   ')$$, '23514', 'ck_espacio_caracteristica_texto');
SELECT pg_temp.esperar_rechazo('INT-B-DO06', 'AREA capacidad > 0', 'Área con capacidad 0',
    $$INSERT INTO area VALUES (1, 9, 'x', 0)$$, '23514', 'ck_area_capacidad');
SELECT pg_temp.esperar_rechazo('INT-B-DO07', 'SERVICIO modo de suministro', 'Modo «Mixto»',
    $$INSERT INTO servicio (nombre, categoria, modo_suministro) VALUES ('x', 'x', 'Mixto')$$, '23514', 'ck_servicio_modo');
SELECT pg_temp.esperar_rechazo('INT-B-DO08', 'PROVEEDOR contacto obligatorio', 'Proveedor sin contacto',
    $$INSERT INTO proveedor (nombre_razon_social) VALUES ('Sin contacto')$$, '23502');
SELECT pg_temp.esperar_rechazo('INT-B-DO09', 'PROVEEDOR_SERVICIO precio ≥ 0', 'Precio −1',
    $$INSERT INTO proveedor_servicio (id_proveedor, id_servicio, precio_referencia, fecha_vigencia_desde) VALUES (5, 6, -1, '2027-01-01')$$,
    '23514', 'ck_proveedor_servicio_precio');
SELECT pg_temp.esperar_rechazo('INT-B-DO10', 'PROVEEDOR_SERVICIO vigencia ordenada', 'Hasta 2026-12-31 antes de desde 2027-01-01',
    $$INSERT INTO proveedor_servicio (id_proveedor, id_servicio, precio_referencia, fecha_vigencia_desde, fecha_vigencia_hasta)
      VALUES (5, 6, 1, '2027-01-01', '2026-12-31')$$, '23514', 'ck_proveedor_servicio_vigencia');
SELECT pg_temp.esperar_rechazo('INT-B-DO11', 'RECURSO propiedad (RN-04)', 'Propiedad «Prestado»',
    $$INSERT INTO recurso (nombre, tipo, propiedad) VALUES ('x', 'x', 'Prestado')$$, '23514', 'ck_recurso_propiedad');
SELECT pg_temp.esperar_rechazo('INT-B-DO12', 'RECURSO lote con unidades (A-11)', 'Lote de 0 unidades',
    $$INSERT INTO recurso (nombre, tipo, propiedad, unidades) VALUES ('x', 'x', 'Propio', 0)$$, '23514', 'ck_recurso_unidades');
SELECT pg_temp.esperar_rechazo('INT-B-DO13', 'RECURSO condición', 'Condición «Perdido»',
    $$INSERT INTO recurso (nombre, tipo, propiedad, condicion) VALUES ('x', 'x', 'Propio', 'Perdido')$$, '23514', 'ck_recurso_condicion');
DO $$ DECLARE r INTEGER; BEGIN
    INSERT INTO recurso (nombre, tipo, propiedad) VALUES ('Parlante portátil', 'equipo de sonido', 'Propio') RETURNING id_recurso INTO r;
    PERFORM pg_temp.registrar('INT-B-DO14', 'RECURSO valores por defecto', 'Positiva',
        'Recurso nuevo sin indicar unidades ni condición',
        'Unidad única (1) y condición Operativo',
        (SELECT format('unidades %s · %s', unidades, condicion) FROM recurso WHERE id_recurso = r),
        (SELECT unidades = 1 AND condicion = 'Operativo' FROM recurso WHERE id_recurso = r));
END $$;

-- ---------------------------------------------------------------- Contexto
SELECT pg_temp.esperar_rechazo('INT-B-CX01', 'AREA no supera su espacio (CC-17)', 'Área de 300 personas en el espacio 1 (250)',
    $$INSERT INTO area VALUES (1, 9, 'Gigante', 300)$$, 'G7E06');
SELECT pg_temp.esperar_rechazo('INT-B-CX02', 'ESPACIO capacidad coherente con sus áreas (CC-17)', 'Bajar el espacio 1 a 100 personas (áreas de 120)',
    $$UPDATE espacio SET capacidad = 100 WHERE id_espacio = 1$$, 'G7E06');
SELECT pg_temp.esperar_rechazo('INT-B-CX03', 'ESPACIO configuración estable (CC-14)', 'Espacio 1 deja de ser divisible con alternativas por área en evaluación',
    $$UPDATE espacio SET divisible = FALSE WHERE id_espacio = 1$$, 'G7E02');
SELECT pg_temp.esperar_rechazo('INT-B-CX04', 'Área independiente solo si el espacio lo permite (RN-01, CC-14)',
    'Alternativa de la solicitud 3 con el área (5,1): el espacio 5 tiene áreas pero no es divisible',
    $$INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio, id_area) VALUES (3, '2027-01-16', '2027-01-16', 5, 1)$$,
    'G7E03');
DO $$ DECLARE a INTEGER; BEGIN
    INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio, id_area)
    VALUES (3, '2027-01-23', '2027-01-23', 4, 2) RETURNING id_alternativa INTO a;
    PERFORM pg_temp.registrar('INT-B-CX05', 'Área independiente en espacio divisible', 'Positiva',
        'Alternativa de la solicitud 3 con la Sala B del espacio 4 (divisible)',
        'Alternativa aceptada con su área',
        (SELECT format('alternativa %s · espacio %s · área %s', id_alternativa, id_espacio, id_area) FROM alternativa_solicitud WHERE id_alternativa = a),
        EXISTS (SELECT 1 FROM alternativa_solicitud WHERE id_alternativa = a AND id_area = 2));
END $$;
SELECT pg_temp.esperar_rechazo('INT-B-CX06', 'SERVICIO modo estable si ya se ofreció', 'Fotografía (ofrecida y comprometida) pasa a Propio',
    $$UPDATE servicio SET modo_suministro = 'Propio' WHERE id_servicio = 2$$, 'G7E02');
DO $$ BEGIN
    UPDATE servicio SET modo_suministro = 'Propio' WHERE id_servicio = 7;
    PERFORM pg_temp.registrar('INT-B-CX07', 'SERVICIO modo editable sin uso', 'Positiva',
        'Seguridad (sin propuestas ni eventos) pasa a Propio',
        'Cambio aceptado',
        (SELECT modo_suministro FROM servicio WHERE id_servicio = 7),
        (SELECT modo_suministro = 'Propio' FROM servicio WHERE id_servicio = 7));
END $$;

-- --------------------------------------- Reglas entre filas e historial (RN-03)
SELECT pg_temp.esperar_rechazo('INT-B-RE01', 'Ofertas sin vigencias traslapadas', 'Proveedor 2 / sonido desde 2026-06-01 (la oferta 2 sigue abierta)',
    $$INSERT INTO proveedor_servicio (id_proveedor, id_servicio, precio_referencia, fecha_vigencia_desde) VALUES (2, 3, 300000, '2026-06-01')$$,
    '23P01', 'ex_proveedor_servicio_vigencia');
SELECT pg_temp.esperar_rechazo('INT-B-RE02', 'Vigencia inclusiva', 'Versión que termina el 2025-01-01, día en que empieza la oferta 4',
    $$INSERT INTO proveedor_servicio (id_proveedor, id_servicio, precio_referencia, fecha_vigencia_desde, fecha_vigencia_hasta)
      VALUES (2, 3, 250000, '2024-01-01', '2025-01-01')$$, '23P01', 'ex_proveedor_servicio_vigencia', 'Frontera');
DO $$ DECLARE o INTEGER; BEGIN
    INSERT INTO proveedor_servicio (id_proveedor, id_servicio, precio_referencia, fecha_vigencia_desde, fecha_vigencia_hasta)
    VALUES (2, 3, 250000, '2024-01-01', '2024-12-31') RETURNING id_oferta INTO o;
    PERFORM pg_temp.registrar('INT-B-RE03', 'Vigencias contiguas', 'Frontera',
        'Versión 2024 que termina el 2024-12-31, un día antes de la oferta 4',
        'Aceptada: contigua no es traslape',
        format('oferta %s', o), o IS NOT NULL);
END $$;
DO $$ DECLARE o INTEGER; BEGIN
    INSERT INTO proveedor_servicio (id_proveedor, id_servicio, precio_referencia, fecha_vigencia_desde)
    VALUES (1, 3, 300000, '2026-03-01') RETURNING id_oferta INTO o;
    PERFORM pg_temp.registrar('INT-B-RE04', 'RN-02 un servicio de varios proveedores', 'Positiva',
        'Proveedor 1 también ofrece sonido en 2026, a la vez que el proveedor 2',
        'Aceptada: el traslape solo se prohíbe para el mismo proveedor y servicio',
        (SELECT string_agg(format('oferta %s prov. %s', id_oferta, id_proveedor), ' | ' ORDER BY id_oferta)
           FROM v_ofertas_historial WHERE id_servicio = 3 AND vigente_hoy),
        (SELECT COUNT(*) FROM v_ofertas_historial WHERE id_servicio = 3 AND vigente_hoy) = 2);
END $$;
SELECT pg_temp.esperar_rechazo('INT-B-RE05', 'Oferta publicada no se reescribe (CC-15)', 'Cambiar el precio de la oferta 2',
    $$UPDATE proveedor_servicio SET precio_referencia = 1 WHERE id_oferta = 2$$, 'G7E02');
SELECT pg_temp.esperar_rechazo('INT-B-RE06', 'Condiciones históricas se conservan (CC-15)', 'Cambiar las condiciones de la oferta 1',
    $$UPDATE proveedor_servicio SET condiciones_comerciales = 'Otra' WHERE id_oferta = 1$$, 'G7E02');
SELECT pg_temp.esperar_rechazo('INT-B-RE07', 'Oferta histórica no se borra (CC-15)', 'Borrar la oferta 4 (2025)',
    $$DELETE FROM proveedor_servicio WHERE id_oferta = 4$$, 'G7E02');
SELECT pg_temp.esperar_rechazo('INT-B-RE08', 'Vigencia cerrada no se reabre (CC-15)', 'Quitar el fin de la oferta 3',
    $$UPDATE proveedor_servicio SET fecha_vigencia_hasta = NULL WHERE id_oferta = 3$$, 'G7E02');
DO $$ BEGIN
    PERFORM pg_temp.registrar('INT-B-RE09', 'Sin efectos de los rechazos', 'Estado',
        'Leer las ofertas 1-4 después de INT-B-RE05 a RE08',
        'Precios 400000/320000/25000/280000; oferta 3 cerrada el 2026-12-31; condiciones de la 1 intactas',
        (SELECT string_agg(format('%s:%s', id_oferta, precio_referencia), ' ' ORDER BY id_oferta) FROM proveedor_servicio WHERE id_oferta <= 4),
        (SELECT array_agg(precio_referencia ORDER BY id_oferta) FROM proveedor_servicio WHERE id_oferta <= 4) = ARRAY[400000, 320000, 25000, 280000]::NUMERIC[]
        AND (SELECT fecha_vigencia_hasta FROM proveedor_servicio WHERE id_oferta = 3) = '2026-12-31'
        AND (SELECT condiciones_comerciales FROM proveedor_servicio WHERE id_oferta = 1) LIKE 'Seis horas%');
END $$;
DO $$ DECLARE o INTEGER; BEGIN
    -- Cambio de precio y condiciones del proveedor 2 para sonido: se cierra
    -- la versión vigente y se publica una nueva
    UPDATE proveedor_servicio SET fecha_vigencia_hasta = '2026-12-31' WHERE id_oferta = 2;
    INSERT INTO proveedor_servicio (id_proveedor, id_servicio, precio_referencia, fecha_vigencia_desde, condiciones_comerciales)
    VALUES (2, 3, 350000, '2027-01-01', 'Adelanto del 40 %; incluye iluminación básica') RETURNING id_oferta INTO o;
    PERFORM pg_temp.registrar('INT-B-RE10', 'RN-03 historial comparable de ofertas', 'Positiva',
        'Cerrar la oferta 2 y publicar la versión 2027 (350 000, condiciones nuevas)',
        'Cuatro versiones 2024 → 2027; cada una con su precio anterior y sus condiciones',
        (SELECT string_agg(format('%s→%s', COALESCE(precio_version_anterior::TEXT, '—'), precio_referencia), ' | ' ORDER BY fecha_vigencia_desde)
           FROM v_ofertas_historial WHERE id_proveedor = 2 AND id_servicio = 3),
        (SELECT array_agg(precio_referencia ORDER BY fecha_vigencia_desde) FROM v_ofertas_historial
          WHERE id_proveedor = 2 AND id_servicio = 3) = ARRAY[250000, 280000, 320000, 350000]::NUMERIC[]
        AND (SELECT condiciones_que_rigen FROM v_ofertas_historial WHERE id_oferta = 2) LIKE 'Adelanto del 40 %; cancelación%');
END $$;
DO $$ BEGIN
    PERFORM pg_temp.registrar('INT-B-RE11', 'Condiciones generales cuando la oferta no tiene propias', 'Estado',
        'Leer la oferta 5 (fotografía 2025, sin condiciones propias)',
        'Rigen las condiciones generales del proveedor 1',
        (SELECT format('%s · generales: %s', condiciones_que_rigen, usa_condiciones_generales) FROM v_ofertas_historial WHERE id_oferta = 5),
        (SELECT usa_condiciones_generales AND condiciones_que_rigen LIKE 'Adelanto del 30 %%' FROM v_ofertas_historial WHERE id_oferta = 5));
END $$;

\echo '=== Resultados de integridad del catálogo (Persona B) ==='
SELECT id_prueba, regla, tipo, accion, esperado, observado, conclusion FROM resultado_prueba ORDER BY orden;
SELECT * FROM pg_temp.resumen();
-- Cierre: se deshace todo lo insertado por estas pruebas
ROLLBACK;
