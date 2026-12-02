\encoding UTF8
-- =====================================================================
-- A_integridad.sql · Persona A · integridad de las 17 relaciones de A
-- Categorías del enunciado §4: Identidad (ID), Referencias (RF), Dominios y
-- obligatoriedad (DO), Contexto (CX) y Reglas entre filas (RE).
-- La matriz modelo/Matriz_trazabilidad.md enlaza cada relación y regla con
-- estos identificadores.
--
-- Todo corre dentro de UNA transacción que termina en ROLLBACK: la base no
-- cambia y el guion se repite igual. Los resultados se muestran ANTES del
-- ROLLBACK (la tabla de resultados se creó fuera de la transacción).
-- Datos de partida: 70_datos_A.sql y 80_datos_A_dependientes.sql
--   eventos 1-3; servicio_evento 1-6 (E1: 1,2 · E2: 3,4 · E3: 5,6);
--   contrataciones 1 (se 2) y 2→3 (se 4, sustitución); incidencias 1 (E2),
--   2-4 (E1); ajustes 1 (E1), 2-3 (E2); cargos 1-8; pagos 1-3.
-- =====================================================================
\ir 00_utilidades_pruebas.sql
BEGIN;

-- ------------------------------------------------------------- Identidad
DO $$ DECLARE p INTEGER; BEGIN
    INSERT INTO persona (identificacion, nombre_completo) VALUES ('9-9999-0001', 'Persona de prueba') RETURNING id_persona INTO p;
    PERFORM pg_temp.registrar('INT-ID01', 'PERSONA identidad', 'Positiva', 'Alta válida de una persona nueva',
        'Fila legible con identidad generada', (SELECT format('id %s · %s', id_persona, nombre_completo) FROM persona WHERE id_persona = p),
        EXISTS (SELECT 1 FROM persona WHERE id_persona = p AND identificacion = '9-9999-0001'));
END $$;
SELECT pg_temp.esperar_rechazo('INT-ID02', 'PERSONA clave alternativa', 'Repetir la identificación 1-1111-0001',
    $$INSERT INTO persona (identificacion, nombre_completo) VALUES ('1-1111-0001', 'Duplicada')$$, '23505', 'uq_persona_identificacion');
SELECT pg_temp.esperar_rechazo('INT-ID03', 'CLIENTE clave alternativa', 'Repetir la cédula jurídica 3-101-456789',
    $$INSERT INTO cliente (tipo_cliente, identificacion_juridica, razon_social) VALUES ('Organización', '3-101-456789', 'Copia S.A.')$$,
    '23505', 'uq_cliente_identificacion_juridica');
SELECT pg_temp.esperar_rechazo('INT-ID04', 'PROPUESTA_SERVICIO identidad compuesta', 'Repetir (propuesta 2, línea 1)',
    $$INSERT INTO propuesta_servicio (id_propuesta, numero_linea, id_servicio, cantidad, precio_ofrecido) VALUES (2, 1, 1, 1, 1)$$,
    '23505', 'pk_propuesta_servicio');
SELECT pg_temp.esperar_rechazo('INT-ID05', 'PROPUESTA clave candidata', 'Repetir la versión 1 de la solicitud 1',
    $$INSERT INTO propuesta (id_solicitud, numero_version, fecha_version, vigencia_hasta, condiciones) VALUES (1, 1, '2026-11-01', '2026-11-30', 'x')$$,
    '23505', 'uq_propuesta_solicitud_version');
SELECT pg_temp.esperar_rechazo('INT-ID06', 'APLICACION_PAGO identidad compuesta', 'Repetir (pago 1, cargo 1)',
    $$INSERT INTO aplicacion_pago (id_pago, id_cargo, id_evento, monto_aplicado) VALUES (1, 1, 1, 1)$$, '23505', 'pk_aplicacion_pago');
SELECT pg_temp.esperar_rechazo('INT-ID07', 'PAGO clave candidata', 'Repetir el comprobante SINPE Móvil SP-10001',
    $$INSERT INTO pago (id_evento, monto, medio_pago, referencia) VALUES (2, 1000, 'SINPE Móvil', 'SP-10001')$$, '23505', 'uq_pago_medio_referencia');

SELECT pg_temp.esperar_rechazo('INT-ID08', 'MEDIO_CONTACTO sin duplicados (NULLS NOT DISTINCT)', 'Repetir el teléfono 8811-2233 de la persona 1',
    $$INSERT INTO medio_contacto (id_persona, tipo_medio, valor) VALUES (1, 'teléfono', '8811-2233')$$, '23505', 'uq_medio_contacto');
SELECT pg_temp.esperar_rechazo('INT-ID09', 'CONTRATACION sustituida una sola vez', 'Segunda contratación que sustituye a la 2 (ya sustituida por la 3)',
    $$INSERT INTO contratacion (id_servicio_evento, id_servicio, id_oferta, detalle_solicitado, condiciones_aceptadas, precio_contratado, fecha_contratacion,
      estado_contratacion, id_contratacion_anterior, motivo_sustitucion) VALUES (4, 3, 2, 'x', 'x', 1, '2026-11-01', 'Cancelada', 2, 'x')$$,
    '23505', 'uq_contratacion_anterior');

-- ----------------------------------------------------------- Referencias
SELECT pg_temp.esperar_rechazo('INT-RF01', 'SOLICITUD → CLIENTE', 'Solicitud de un cliente inexistente (999)',
    $$INSERT INTO solicitud (id_cliente, fecha_solicitud, tipo_evento, fecha_desde, fecha_hasta, horario_aproximado, asistentes_esperados)
      VALUES (999, '2026-11-01', 'boda', '2027-01-01', '2027-01-01', 'noche', 10)$$, '23503', 'fk_solicitud_cliente');
SELECT pg_temp.esperar_rechazo('INT-RF02', 'CLIENTE → PERSONA (eliminar referenciado)', 'Eliminar la persona 1, que es cliente',
    $$DELETE FROM persona WHERE id_persona = 1$$, '23503', 'fk_cliente_persona');
SELECT pg_temp.esperar_rechazo('INT-RF03', 'APLICACION_PAGO → PAGO (eliminar referenciado)', 'Eliminar el pago 1, ya aplicado',
    $$DELETE FROM pago WHERE id_pago = 1$$, '23503', 'fk_aplicacion_pago_pago');
SELECT pg_temp.esperar_rechazo('INT-RF04', 'EVENTO (eliminar)', 'Eliminar el evento 3: se cancela, no se borra',
    $$DELETE FROM evento WHERE id_evento = 3$$, 'G7E02');
SELECT pg_temp.esperar_rechazo('INT-RF05', 'SERVICIO_EVENTO → PROPUESTA_SERVICIO (referencia incompleta)', 'Servicio con id_propuesta pero sin numero_linea',
    $$INSERT INTO servicio_evento (id_evento, id_servicio, id_propuesta, alcance, cantidad, inicio_servicio, fin_servicio, precio_acordado, situacion_contratacion)
      VALUES (1, 1, 2, 'x', 1, '2026-12-12 10:00', '2026-12-12 11:00', 0, 'Propio')$$, '23514', 'ck_servicio_evento_linea_completa');
SELECT pg_temp.esperar_rechazo('INT-RF06', 'ALTERNATIVA → AREA', 'Área inexistente (espacio 1, área 9)',
    $$INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio, id_area) VALUES (3, '2027-01-16', '2027-01-16', 1, 9)$$,
    '23503', 'fk_alternativa_solicitud_area');
SELECT pg_temp.esperar_rechazo('INT-RF07', 'CONTRATACION → AJUSTE_EVENTO', 'Ajuste de origen inexistente (999)',
    $$INSERT INTO contratacion (id_servicio_evento, id_servicio, id_oferta, detalle_solicitado, condiciones_aceptadas, precio_contratado,
      fecha_contratacion, estado_contratacion, id_ajuste_origen) VALUES (4, 3, 2, 'x', 'x', 1, '2026-11-01', 'Cancelada', 999)$$, '23503', 'fk_contratacion_ajuste');

-- -------------------------------------------- Dominios y obligatoriedad
-- Un tipo ajeno al dominio incumple ck_cliente_tipo y también el arco exclusivo;
-- PostgreSQL informa la primera restricción que evalúa (orden por nombre), así
-- que se verifica el SQLSTATE sin fijar el nombre.
SELECT pg_temp.esperar_rechazo('INT-DO01', 'CLIENTE dominio', 'tipo_cliente = Empresa',
    $$INSERT INTO cliente (tipo_cliente, identificacion_juridica, razon_social) VALUES ('Empresa', '3-999', 'X')$$, '23514');
SELECT pg_temp.esperar_rechazo('INT-DO02', 'SOLICITUD extremo', 'asistentes_esperados = 0',
    $$INSERT INTO solicitud (id_cliente, fecha_solicitud, tipo_evento, fecha_desde, fecha_hasta, horario_aproximado, asistentes_esperados)
      VALUES (1, '2026-11-01', 'boda', '2027-01-01', '2027-01-01', 'noche', 0)$$, '23514', 'ck_solicitud_asistentes', 'Frontera');
DO $$ DECLARE s INTEGER; BEGIN
    INSERT INTO solicitud (id_cliente, fecha_solicitud, tipo_evento, fecha_desde, fecha_hasta, horario_aproximado, asistentes_esperados)
    VALUES (1, '2026-11-01', 'boda', '2027-01-01', '2027-01-01', 'noche', 1) RETURNING id_solicitud INTO s;
    PERFORM pg_temp.registrar('INT-DO03', 'SOLICITUD extremo', 'Frontera', 'asistentes_esperados = 1 y fecha_hasta = fecha_desde',
        'Aceptada', (SELECT format('solicitud %s: %s asistente, %s a %s', id_solicitud, asistentes_esperados, fecha_desde, fecha_hasta) FROM solicitud WHERE id_solicitud = s),
        EXISTS (SELECT 1 FROM solicitud WHERE id_solicitud = s));
END $$;
SELECT pg_temp.esperar_rechazo('INT-DO04', 'SOLICITUD obligatoriedad', 'Solicitud sin tipo_evento',
    $$INSERT INTO solicitud (id_cliente, fecha_solicitud, fecha_desde, fecha_hasta, horario_aproximado, asistentes_esperados)
      VALUES (1, '2026-11-01', '2027-01-01', '2027-01-01', 'noche', 10)$$, '23502');
SELECT pg_temp.esperar_rechazo('INT-DO05', 'PROPUESTA_SERVICIO extremo', 'Línea con cantidad 0',
    $$INSERT INTO propuesta_servicio (id_propuesta, numero_linea, id_servicio, cantidad, precio_ofrecido) VALUES (5, 9, 1, 0, 1000)$$,
    '23514', 'ck_propuesta_servicio_cantidad', 'Frontera');
SELECT pg_temp.esperar_rechazo('INT-DO06', 'PROPUESTA_SERVICIO decisión', 'Línea Aceptada sin persona ni fecha de decisión',
    $$INSERT INTO propuesta_servicio (id_propuesta, numero_linea, id_servicio, cantidad, precio_ofrecido, estado_componente) VALUES (5, 9, 1, 1, 1000, 'Aceptado')$$,
    '23514', 'ck_propuesta_servicio_decision');
SELECT pg_temp.esperar_rechazo('INT-DO07', 'EVENTO cierre (RN-17)', 'Pasar el evento 3 a Cerrado sin fecha de cierre',
    $$UPDATE evento SET estado_evento = 'Cerrado' WHERE id_evento = 3$$, '23514', 'ck_evento_cierre');
SELECT pg_temp.esperar_rechazo('INT-DO08', 'CONTACTO_CLIENTE vigencia', 'fecha_hasta anterior a fecha_desde',
    $$INSERT INTO contacto_cliente (id_cliente, id_persona, fecha_desde, fecha_hasta) VALUES (5, 7, '2026-05-01', '2026-04-30')$$,
    '23514', 'ck_contacto_cliente_vigencia', 'Frontera');
SELECT pg_temp.esperar_rechazo('INT-DO09', 'INCIDENCIA tipo por fase', 'Incidencia «Pendiente» en fase Ejecución',
    $$INSERT INTO incidencia (id_evento, fase, momento, tipo_incidencia, descripcion, id_persona_atiende, estado_incidencia)
      VALUES (1, 'Ejecución', '2026-12-12 20:00', 'Pendiente', 'x', 5, 'Abierta')$$, '23514', 'ck_incidencia_tipo_fase');
SELECT pg_temp.esperar_rechazo('INT-DO10', 'INCIDENCIA resolución', 'Incidencia Resuelta sin resolución',
    $$INSERT INTO incidencia (id_evento, fase, momento, tipo_incidencia, descripcion, id_persona_atiende, estado_incidencia)
      VALUES (1, 'Ejecución', '2026-12-12 20:00', 'Retraso', 'x', 5, 'Resuelta')$$, '23514', 'ck_incidencia_resolucion');
SELECT pg_temp.esperar_rechazo('INT-DO11', 'CARGO monto', 'Cargo Componente con monto negativo',
    $$INSERT INTO cargo (id_evento, tipo_cargo, descripcion, monto, fecha_cargo, id_servicio_evento, id_cliente_responsable)
      VALUES (1, 'Componente', 'x', -10, '2026-11-01', 1, 1)$$, '23514', 'ck_cargo_monto');
SELECT pg_temp.esperar_rechazo('INT-DO12', 'CARGO origen (RN-18)', 'Cargo Ajuste sin id_ajuste',
    $$INSERT INTO cargo (id_evento, tipo_cargo, descripcion, monto, fecha_cargo, id_cliente_responsable) VALUES (1, 'Ajuste', 'x', -10, '2026-11-01', 1)$$,
    '23514', 'ck_cargo_origen');
SELECT pg_temp.registrar('INT-DO13', 'CARGO tipos (CC-08)', 'Estado', 'Consultar los tipos de cargo cargados',
    'Los cuatro tipos existen con su origen; el Ajuste es negativo',
    (SELECT string_agg(format('%s %s', tipo_cargo, monto), ' | ' ORDER BY tipo_cargo) FROM (SELECT DISTINCT ON (tipo_cargo) tipo_cargo, monto FROM cargo ORDER BY tipo_cargo, id_cargo) t),
    (SELECT COUNT(DISTINCT tipo_cargo) FROM cargo) = 4 AND EXISTS (SELECT 1 FROM cargo WHERE tipo_cargo = 'Ajuste' AND monto < 0 AND id_ajuste IS NOT NULL));
SELECT pg_temp.esperar_rechazo('INT-DO14', 'PAGO dominio', 'Medio de pago Bitcoin',
    $$INSERT INTO pago (id_evento, monto, medio_pago, referencia) VALUES (1, 100, 'Bitcoin', 'B-1')$$, '23514', 'ck_pago_medio');
SELECT pg_temp.esperar_rechazo('INT-DO15', 'MEDIO_CONTACTO dueño', 'Medio con persona y cliente a la vez',
    $$INSERT INTO medio_contacto (id_persona, id_cliente, tipo_medio, valor) VALUES (3, 3, 'correo', 'x@y.test')$$, '23514', 'ck_medio_contacto_dueno');
SELECT pg_temp.esperar_rechazo('INT-DO16', 'MEDIO_CONTACTO dueño', 'Medio sin persona ni cliente',
    $$INSERT INTO medio_contacto (tipo_medio, valor) VALUES ('correo', 'x@y.test')$$, '23514', 'ck_medio_contacto_dueno');
SELECT pg_temp.esperar_rechazo('INT-DO17', 'AJUSTE_EVENTO decisión', 'Ajuste Aprobado sin persona que aprueba',
    $$INSERT INTO ajuste_evento (id_evento, fecha_ajuste, descripcion, id_persona_solicita, estado_ajuste, fecha_decision)
      VALUES (1, '2026-11-10', 'x', 1, 'Aprobado', '2026-11-11')$$, '23514', 'ck_ajuste_evento_decision');
SELECT pg_temp.esperar_rechazo('INT-DO18', 'CARGO adicional aprobado', 'Cargo Adicional Aprobado sin persona que aprueba',
    $$INSERT INTO cargo (id_evento, tipo_cargo, descripcion, monto, fecha_cargo, id_incidencia, id_cliente_responsable, estado_cargo)
      VALUES (1, 'Adicional', 'x', 10, '2026-12-12', 3, 1, 'Aprobado')$$, '23514', 'ck_cargo_adicional_aprobado');

-- -------------------------------------------------------------- Contexto
SELECT pg_temp.esperar_rechazo('INT-CX01', 'MEDIO_CONTACTO solo de organizaciones', 'Medio a nombre del cliente 1, que es Persona',
    $$INSERT INTO medio_contacto (id_cliente, tipo_medio, valor) VALUES (1, 'correo', 'x@y.test')$$, '23503', 'fk_medio_contacto_cliente_org');
SELECT pg_temp.esperar_rechazo('INT-CX02', 'CONTACTO_CLIENTE solo de organizaciones', 'Contacto designado por el cliente 1, que es Persona',
    $$INSERT INTO contacto_cliente (id_cliente, id_persona, fecha_desde) VALUES (1, 7, '2026-11-01')$$, '23503', 'fk_contacto_cliente_cliente_org');
INSERT INTO area (id_espacio, id_area, nombre_area, capacidad_area) VALUES (2, 1, 'Zona de prueba', 100),
       (2, 3, 'Zona de prueba 2', 100);   -- solo para INT-CX03 e INT-CX04 (se deshacen)
SELECT pg_temp.esperar_rechazo('INT-CX03', 'ALTERNATIVA: área del mismo espacio', 'Espacio 1 con el área 3, que solo existe en el espacio 2',
    $$INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio, id_area) VALUES (3, '2027-01-16', '2027-01-16', 1, 3)$$,
    '23503', 'fk_alternativa_solicitud_area');
SELECT pg_temp.esperar_rechazo('INT-CX04', 'ALTERNATIVA: área independiente solo si el espacio es divisible', 'Elegir el área 1 del espacio 2 (no divisible)',
    $$INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio, id_area) VALUES (3, '2027-01-16', '2027-01-16', 2, 1)$$, 'G7E03');
SELECT pg_temp.esperar_rechazo('INT-CX05', 'SERVICIO_EVENTO: línea de la propuesta del evento', 'Servicio del evento 1 con la línea 1 de la propuesta 3 (evento 2)',
    $$INSERT INTO servicio_evento (id_evento, id_servicio, id_propuesta, numero_linea, alcance, cantidad, inicio_servicio, fin_servicio, precio_acordado, situacion_contratacion)
      VALUES (1, 1, 3, 1, 'x', 1, '2026-12-12 10:00', '2026-12-12 11:00', 0, 'Propio')$$, '23503', 'fk_servicio_evento_propuesta_del_evento');
SELECT pg_temp.esperar_rechazo('INT-CX06', 'SERVICIO_EVENTO: mismo servicio de la línea', 'Línea 1 de la propuesta 2 (banquete) registrada como coordinación',
    $$INSERT INTO servicio_evento (id_evento, id_servicio, id_propuesta, numero_linea, alcance, cantidad, inicio_servicio, fin_servicio, precio_acordado, situacion_contratacion)
      VALUES (1, 5, 2, 1, 'x', 1, '2026-12-12 10:00', '2026-12-12 11:00', 0, 'Propio')$$, '23503', 'fk_servicio_evento_linea');
SELECT pg_temp.esperar_rechazo('INT-CX07', 'SERVICIO_EVENTO: solo líneas aceptadas (RN-11)', 'Comprometer la línea 3 de la propuesta 3, que sigue Pendiente',
    $$INSERT INTO servicio_evento (id_evento, id_servicio, id_propuesta, numero_linea, alcance, cantidad, inicio_servicio, fin_servicio, precio_acordado, situacion_contratacion)
      VALUES (2, 5, 3, 3, 'x', 1, '2026-12-05 08:00', '2026-12-05 17:00', 150000, 'Propio')$$, 'G7E07');
SELECT pg_temp.esperar_rechazo('INT-CX08', 'SERVICIO_EVENTO: «Propio» solo si el servicio es propio', 'Fotografía (externa) como Propio',
    $$INSERT INTO servicio_evento (id_evento, id_servicio, alcance, cantidad, inicio_servicio, fin_servicio, precio_acordado, situacion_contratacion)
      VALUES (1, 2, 'x', 1, '2026-12-12 10:00', '2026-12-12 11:00', 0, 'Propio')$$, 'G7E06');
SELECT pg_temp.esperar_rechazo('INT-CX09', 'CONTRATACION: oferta del mismo servicio', 'Contratar el sonido (servicio_evento 4) con la oferta 1 (fotografía)',
    $$INSERT INTO contratacion (id_servicio_evento, id_servicio, id_oferta, detalle_solicitado, condiciones_aceptadas, precio_contratado, fecha_contratacion, estado_contratacion)
      VALUES (4, 3, 1, 'x', 'x', 1, '2026-11-01', 'Cancelada')$$, '23503', 'fk_contratacion_oferta');
INSERT INTO proveedor_servicio (id_oferta, id_proveedor, id_servicio, precio_referencia, fecha_vigencia_desde)
VALUES (90, 1, 1, 1000, '2026-01-01');   -- oferta ficticia de un servicio propio, solo para INT-CX18
SELECT pg_temp.esperar_rechazo('INT-CX18', 'CONTRATACION: solo servicios externos (P1)', 'Contratar el banquete (propio, servicio_evento 1) con la oferta 90',
    $$INSERT INTO contratacion (id_servicio_evento, id_servicio, id_oferta, detalle_solicitado, condiciones_aceptadas, precio_contratado, fecha_contratacion, estado_contratacion)
      VALUES (1, 1, 90, 'x', 'x', 1, '2026-11-01', 'Cancelada')$$, 'G7E06');
SELECT pg_temp.esperar_rechazo('INT-CX19', 'CONTRATACION: ajuste de origen del mismo evento', 'Contratación del sonido de E2 (servicio_evento 4) originada en el ajuste 1 (E1)',
    $$INSERT INTO contratacion (id_servicio_evento, id_servicio, id_oferta, detalle_solicitado, condiciones_aceptadas, precio_contratado,
      fecha_contratacion, estado_contratacion, id_ajuste_origen) VALUES (4, 3, 2, 'x', 'x', 1, '2026-11-01', 'Cancelada', 1)$$, 'G7E03');
SELECT pg_temp.esperar_rechazo('INT-CX10', 'CONTRATACION: sustituida del mismo servicio del evento', 'Contratación del servicio_evento 2 que «sustituye» a la 3 (servicio_evento 4)',
    $$INSERT INTO contratacion (id_servicio_evento, id_servicio, id_oferta, detalle_solicitado, condiciones_aceptadas, precio_contratado, fecha_contratacion,
      estado_contratacion, id_contratacion_anterior, motivo_sustitucion) VALUES (2, 2, 1, 'x', 'x', 1, '2026-11-01', 'Cancelada', 3, 'x')$$,
    '23503', 'fk_contratacion_anterior');
SELECT pg_temp.esperar_rechazo('INT-CX11', 'INCIDENCIA: responsable asignado al evento (RN-15)', 'Incidencia del evento 1 atendida por la persona 7 (no asignada)',
    $$INSERT INTO incidencia (id_evento, fase, momento, tipo_incidencia, descripcion, id_persona_atiende, estado_incidencia)
      VALUES (1, 'Ejecución', '2026-12-12 20:00', 'Retraso', 'x', 7, 'Abierta')$$, 'G7E03');
SELECT pg_temp.esperar_rechazo('INT-CX12', 'INCIDENCIA: servicio del mismo evento', 'Incidencia del evento 1 sobre el servicio_evento 3 (evento 2)',
    $$INSERT INTO incidencia (id_evento, fase, momento, tipo_incidencia, descripcion, id_persona_atiende, estado_incidencia, id_servicio_evento)
      VALUES (1, 'Ejecución', '2026-12-12 20:00', 'Retraso', 'x', 5, 'Abierta', 3)$$, '23503', 'fk_incidencia_servicio_evento');
SELECT pg_temp.esperar_rechazo('INT-CX13', 'INCIDENCIA: contratación del mismo evento', 'Ausencia de proveedor en el evento 2 con la contratación 1 (evento 1)',
    $$INSERT INTO incidencia (id_evento, fase, momento, tipo_incidencia, descripcion, id_persona_atiende, estado_incidencia, id_contratacion)
      VALUES (2, 'Ejecución', '2026-12-05 09:00', 'Ausencia de proveedor', 'x', 10, 'Abierta', 1)$$, 'G7E03');
SELECT pg_temp.esperar_rechazo('INT-CX14', 'AJUSTE_EVENTO: incidencia del mismo evento', 'Ajuste del evento 2 originado en la incidencia 2 (evento 1)',
    $$INSERT INTO ajuste_evento (id_evento, fecha_ajuste, descripcion, id_persona_solicita, id_incidencia_origen) VALUES (2, '2026-12-05', 'x', 3, 2)$$,
    '23503', 'fk_ajuste_evento_incidencia');
SELECT pg_temp.esperar_rechazo('INT-CX15', 'CARGO: ajuste del mismo evento', 'Cargo de Ajuste del evento 2 con el ajuste 1 (evento 1)',
    $$INSERT INTO cargo (id_evento, tipo_cargo, descripcion, monto, fecha_cargo, id_ajuste, id_cliente_responsable) VALUES (2, 'Ajuste', 'x', -10, '2026-11-10', 1, 3)$$,
    '23503', 'fk_cargo_ajuste');
INSERT INTO pago (id_evento, monto, medio_pago, referencia) VALUES (2, 1000000, 'Cheque', 'CH-PRUEBA-1');   -- para INT-CX16 e INT-RE09
SELECT pg_temp.esperar_rechazo('INT-CX16', 'APLICACION_PAGO: cargo del mismo evento (Lab03 D1)', 'Aplicar el pago de prueba (evento 2, con saldo) al cargo 8 (evento 1, pendiente)',
    $$INSERT INTO aplicacion_pago (id_pago, id_cargo, id_evento, monto_aplicado)
      SELECT id_pago, 8, 2, 1 FROM pago WHERE referencia = 'CH-PRUEBA-1'$$, '23503', 'fk_aplicacion_pago_cargo');
SELECT pg_temp.esperar_rechazo('INT-CX17', 'EVENTO_AUTORIZADO: persona facultada (RN-06)', 'Autorizar a la persona 7 en el evento 1',
    $$INSERT INTO evento_autorizado (id_evento, id_persona, alcance, fecha_desde) VALUES (1, 7, 'Ambos', '2026-11-01')$$, 'G7E04');

-- FK hacia tablas operativas de B (40_integracion_A.sql). Toman la actividad y
-- la reserva de recurso del evento 1 que crean los datos de B (modelo/Decisiones.md §3).
SELECT pg_temp.esperar_rechazo('INT-CX20', 'SERVICIO_EVENTO: actividad del mismo evento (CC-02)', 'Servicio del evento 2 ligado a una actividad del evento 1',
    $$INSERT INTO servicio_evento (id_evento, id_servicio, id_actividad, alcance, cantidad, inicio_servicio, fin_servicio, precio_acordado, situacion_contratacion)
      SELECT 2, 1, MIN(id_actividad), 'x', 1, '2026-12-05 10:00', '2026-12-05 11:00', 0, 'Propio' FROM actividad WHERE id_evento = 1$$,
    '23503', 'fk_servicio_evento_actividad');
SELECT pg_temp.esperar_rechazo('INT-CX21', 'INCIDENCIA: recurso del mismo evento', 'Daño en el evento 2 sobre una reserva de recurso del evento 1',
    $$INSERT INTO incidencia (id_evento, fase, momento, tipo_incidencia, descripcion, id_persona_atiende, estado_incidencia, id_reserva_recurso)
      SELECT 2, 'Cierre', '2026-12-05 18:00', 'Daño', 'x', 10, 'Abierta', MIN(id_reserva_recurso) FROM reserva_recurso WHERE id_evento = 1$$,
    '23503', 'fk_incidencia_reserva_recurso');

-- ------------------------------------------------- Reglas entre filas
SELECT pg_temp.esperar_rechazo('INT-RE01', 'CONTACTO_CLIENTE sin vigencias traslapadas', 'Segunda vigencia de la persona 3 en el cliente 3 desde 2026-06-01',
    $$INSERT INTO contacto_cliente (id_cliente, id_persona, fecha_desde) VALUES (3, 3, '2026-06-01')$$, '23P01', 'ex_contacto_cliente_traslape');
SELECT pg_temp.esperar_rechazo('INT-RE02', 'CONTACTO_CLIENTE frontera', 'Persona 6 en el cliente 3 desde 2025-12-31 (su vigencia anterior termina ese día)',
    $$INSERT INTO contacto_cliente (id_cliente, id_persona, fecha_desde) VALUES (3, 6, '2025-12-31')$$, '23P01', 'ex_contacto_cliente_traslape', 'Frontera');
DO $$ DECLARE c INTEGER; BEGIN
    INSERT INTO contacto_cliente (id_cliente, id_persona, fecha_desde) VALUES (3, 6, '2026-01-01') RETURNING id_contacto INTO c;
    PERFORM pg_temp.registrar('INT-RE03', 'CONTACTO_CLIENTE frontera', 'Frontera',
        'Persona 6 en el cliente 3 desde 2026-01-01 (día siguiente al fin de la vigencia anterior)',
        'Aceptada: vigencias contiguas no se traslapan',
        (SELECT string_agg(format('%s a %s', fecha_desde, COALESCE(fecha_hasta::TEXT, 'vigente')), ' · ' ORDER BY fecha_desde)
           FROM contacto_cliente WHERE id_cliente = 3 AND id_persona = 6),
        EXISTS (SELECT 1 FROM contacto_cliente WHERE id_contacto = c));
END $$;
SELECT pg_temp.esperar_rechazo('INT-RE04', 'EVENTO_AUTORIZADO sin traslapes', 'Segunda autorización de la persona 1 en el evento 1',
    $$INSERT INTO evento_autorizado (id_evento, id_persona, alcance, fecha_desde) VALUES (1, 1, 'Cambios', '2026-12-01')$$, '23P01', 'ex_evento_autorizado_traslape');
SELECT pg_temp.esperar_rechazo('INT-RE05', 'AJUSTE_EVENTO aprobado por autorizado vigente (RN-09)', 'Aprobar un ajuste del evento 2 con la persona 6',
    $$INSERT INTO ajuste_evento (id_evento, fecha_ajuste, descripcion, id_persona_solicita, id_persona_aprueba, estado_ajuste, fecha_decision)
      VALUES (2, '2026-11-10', 'x', 3, 6, 'Aprobado', '2026-11-11')$$, 'G7E04');
SELECT pg_temp.esperar_rechazo('INT-RE06', 'CONTRATACION una activa por servicio', 'Segunda contratación activa para el servicio_evento 2',
    $$INSERT INTO contratacion (id_servicio_evento, id_servicio, id_oferta, detalle_solicitado, condiciones_aceptadas, precio_contratado, fecha_contratacion)
      VALUES (2, 2, 1, 'x', 'x', 1, '2026-11-01')$$, '23505', 'uq_contratacion_activa');
SELECT pg_temp.esperar_rechazo('INT-RE07', 'CONTRATACION oferta vigente (RN-13)', 'Contratar con la oferta 1 en 2025-06-01, antes de su vigencia',
    $$INSERT INTO contratacion (id_servicio_evento, id_servicio, id_oferta, detalle_solicitado, condiciones_aceptadas, precio_contratado, fecha_contratacion, estado_contratacion)
      VALUES (2, 2, 1, 'x', 'x', 1, '2025-06-01', 'Cancelada')$$, 'G7E07');
SELECT pg_temp.esperar_rechazo('INT-RE08', 'CONTRATACION sustitución con motivo', 'Sustitución sin motivo',
    $$INSERT INTO contratacion (id_servicio_evento, id_servicio, id_oferta, detalle_solicitado, condiciones_aceptadas, precio_contratado, fecha_contratacion,
      estado_contratacion, id_contratacion_anterior) VALUES (4, 3, 2, 'x', 'x', 1, '2026-11-01', 'Cancelada', 3)$$, '23514', 'ck_contratacion_sustitucion');
SELECT pg_temp.esperar_rechazo('INT-RE09', 'APLICACION_PAGO topes en cualquier ruta (CC-09)', 'INSERT directo que aplica 400000 al cargo 6 (monto 350000)',
    $$INSERT INTO aplicacion_pago (id_pago, id_cargo, id_evento, monto_aplicado)
      SELECT id_pago, 6, 2, 400000 FROM pago WHERE referencia = 'CH-PRUEBA-1'$$, 'G7E08');
SELECT pg_temp.esperar_rechazo('INT-RE10', 'APLICACION_PAGO solo cargos Aprobado', 'INSERT directo sobre el cargo 4 (Rechazado)',
    $$INSERT INTO aplicacion_pago (id_pago, id_cargo, id_evento, monto_aplicado) VALUES (2, 4, 1, 1)$$, 'G7E02');
SELECT pg_temp.esperar_rechazo('INT-RE11', 'PROPUESTA base de la misma solicitud', 'Versión de la solicitud 3 con base en la propuesta 2 (solicitud 1)',
    $$INSERT INTO propuesta (id_solicitud, numero_version, id_propuesta_base, fecha_version, vigencia_hasta, condiciones) VALUES (3, 9, 2, '2026-11-10', '2026-12-10', 'x')$$,
    '23503', 'fk_propuesta_base');
DO $$ DECLARE a INTEGER; b INTEGER; BEGIN
    INSERT INTO servicio_evento (id_evento, id_servicio, alcance, cantidad, inicio_servicio, fin_servicio, precio_acordado, situacion_contratacion)
    VALUES (1, 1, 'Desayuno del día siguiente', 40, '2026-12-13 08:00', '2026-12-13 10:00', 5000, 'Propio') RETURNING id_servicio_evento INTO a;
    INSERT INTO servicio_evento (id_evento, id_servicio, alcance, cantidad, inicio_servicio, fin_servicio, precio_acordado, situacion_contratacion)
    VALUES (1, 1, 'Merienda de cierre', 40, '2026-12-13 15:00', '2026-12-13 16:00', 4000, 'Propio') RETURNING id_servicio_evento INTO b;
    PERFORM pg_temp.registrar('INT-RE12', 'SERVICIO_EVENTO repetido por evento (anexo §C)', 'Positiva',
        'Mismo servicio (banquete) dos veces en el evento 1, en momentos distintos',
        'Ambas filas aceptadas: el servicio puede repetirse por evento',
        (SELECT string_agg(format('%s %s–%s', alcance, inicio_servicio::TIME, fin_servicio::TIME), ' | ' ORDER BY id_servicio_evento)
           FROM servicio_evento WHERE id_servicio_evento IN (a, b)),
        (SELECT COUNT(*) FROM servicio_evento WHERE id_evento = 1 AND id_servicio = 1) >= 3);
END $$;

-- ------------------------------------- Cobertura por categoría (complemento)
-- Casos que completan las cinco categorías en relaciones donde la regla
-- principal se probó en otra categoría (ver Matriz_trazabilidad.md §5).
SELECT pg_temp.esperar_rechazo('INT-ID10', 'CLIENTE: una persona es titular de un solo cliente', 'Segundo cliente Persona para la persona 1',
    $$INSERT INTO cliente (tipo_cliente, id_persona) VALUES ('Persona', 1)$$, '23505', 'uq_cliente_id_persona');
DO $$ DECLARE a INTEGER; i INTEGER; c INTEGER; BEGIN
    INSERT INTO ajuste_evento (id_evento, fecha_ajuste, descripcion, id_persona_solicita)
    VALUES (2, '2026-11-20', 'Agregar 10 sillas', 3) RETURNING id_ajuste INTO a;
    INSERT INTO incidencia (id_evento, fase, momento, tipo_incidencia, descripcion, id_persona_atiende, estado_incidencia)
    VALUES (1, 'Ejecución', '2026-12-12 21:00', 'Retraso', 'El DJ llega 15 minutos tarde', 5, 'Abierta') RETURNING id_incidencia INTO i;
    INSERT INTO cargo (id_evento, tipo_cargo, descripcion, monto, fecha_cargo, id_cliente_responsable, justificacion)
    VALUES (2, 'Penalización', 'Cancelación tardía de un servicio', 25000, '2026-11-20', 2, 'Cláusula 4 del contrato') RETURNING id_cargo INTO c;
    PERFORM pg_temp.registrar('INT-ID11', 'AJUSTE_EVENTO, INCIDENCIA y CARGO: alta válida', 'Positiva',
        'Registrar un ajuste Solicitado, una incidencia de Retraso y un cargo de Penalización',
        'Las tres filas quedan con identidad generada y su estado inicial',
        format('ajuste %s %s · incidencia %s %s · cargo %s %s',
               a, (SELECT estado_ajuste FROM ajuste_evento WHERE id_ajuste = a),
               i, (SELECT estado_incidencia FROM incidencia WHERE id_incidencia = i),
               c, (SELECT estado_cargo FROM cargo WHERE id_cargo = c)),
        (SELECT estado_ajuste FROM ajuste_evento WHERE id_ajuste = a) = 'Solicitado'
        AND EXISTS (SELECT 1 FROM incidencia WHERE id_incidencia = i)
        AND (SELECT estado_cargo FROM cargo WHERE id_cargo = c) = 'Pendiente de aprobación');
END $$;
DO $$ DECLARE c INTEGER; m INTEGER; k INTEGER; a INTEGER; t INTEGER; BEGIN
    INSERT INTO cliente (tipo_cliente, identificacion_juridica, razon_social)
    VALUES ('Organización', '3-101-999001', 'Asociación de Prueba') RETURNING id_cliente INTO c;
    INSERT INTO medio_contacto (id_cliente, tipo_medio, valor) VALUES (c, 'correo', 'eventos@asociacion.test') RETURNING id_medio INTO m;
    INSERT INTO contacto_cliente (id_cliente, id_persona, fecha_desde) VALUES (c, 7, '2026-11-01') RETURNING id_contacto INTO k;
    INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio, id_area)
    VALUES (3, '2027-01-23', '2027-01-23', 1, 2) RETURNING id_alternativa INTO a;
    INSERT INTO contratacion (id_servicio_evento, id_servicio, id_oferta, detalle_solicitado, condiciones_aceptadas, precio_contratado, fecha_contratacion)
    VALUES (5, 3, 2, 'Sonido para 120 personas', 'Pago contra entrega', 280000, '2026-11-20') RETURNING id_contratacion INTO t;
    PERFORM pg_temp.registrar('INT-ID12', 'CLIENTE, MEDIO_CONTACTO, CONTACTO_CLIENTE, ALTERNATIVA_SOLICITUD y CONTRATACION: alta válida', 'Positiva',
        'Cliente organización con su medio y su contacto; alternativa por área en espacio divisible; contratación del sonido de E3',
        'Las cinco filas quedan con su identidad y sus vínculos',
        format('cliente %s (%s) · medio %s · contacto %s → persona 7 · alternativa %s (espacio 1, área 2) · contratación %s %s',
               c, (SELECT tipo_cliente FROM cliente WHERE id_cliente = c), m, k, a, t,
               (SELECT estado_contratacion FROM contratacion WHERE id_contratacion = t)),
        EXISTS (SELECT 1 FROM medio_contacto WHERE id_medio = m AND id_cliente = c)
        AND EXISTS (SELECT 1 FROM contacto_cliente WHERE id_contacto = k AND id_cliente = c)
        AND EXISTS (SELECT 1 FROM alternativa_solicitud WHERE id_alternativa = a AND id_area = 2)
        AND (SELECT id_servicio_evento FROM contratacion WHERE id_contratacion = t) = 5);
END $$;
SELECT pg_temp.esperar_rechazo('INT-RF08', 'CLIENTE → PERSONA', 'Cliente Persona con la persona 999',
    $$INSERT INTO cliente (tipo_cliente, id_persona) VALUES ('Persona', 999)$$, '23503', 'fk_cliente_persona');
SELECT pg_temp.esperar_rechazo('INT-RF09', 'MEDIO_CONTACTO → PERSONA', 'Medio de la persona 999',
    $$INSERT INTO medio_contacto (id_persona, tipo_medio, valor) VALUES (999, 'correo', 'x@y.test')$$, '23503', 'fk_medio_contacto_persona');
SELECT pg_temp.esperar_rechazo('INT-RF10', 'CONTACTO_CLIENTE → PERSONA', 'Contacto del cliente 5 con la persona 999',
    $$INSERT INTO contacto_cliente (id_cliente, id_persona, fecha_desde) VALUES (5, 999, '2026-11-01')$$, '23503', 'fk_contacto_cliente_persona');
SELECT pg_temp.esperar_rechazo('INT-RF11', 'PROPUESTA → SOLICITUD', 'Propuesta de la solicitud 999',
    $$INSERT INTO propuesta (id_solicitud, numero_version, fecha_version, vigencia_hasta, condiciones) VALUES (999, 1, '2026-11-01', '2026-11-30', 'x')$$,
    '23503', 'fk_propuesta_solicitud');
SELECT pg_temp.esperar_rechazo('INT-RF12', 'PROPUESTA_SERVICIO → SERVICIO', 'Línea de la propuesta 5 con el servicio 999',
    $$INSERT INTO propuesta_servicio (id_propuesta, numero_linea, id_servicio, cantidad, precio_ofrecido) VALUES (5, 9, 999, 1, 1000)$$,
    '23503', 'fk_propuesta_servicio_servicio');
SELECT pg_temp.esperar_rechazo('INT-RF13', 'AJUSTE_EVENTO → EVENTO', 'Ajuste del evento 999',
    $$INSERT INTO ajuste_evento (id_evento, fecha_ajuste, descripcion, id_persona_solicita) VALUES (999, '2026-11-20', 'x', 1)$$,
    '23503', 'fk_ajuste_evento_evento');
SELECT pg_temp.esperar_rechazo('INT-RF14', 'CARGO → EVENTO', 'Cargo de Penalización del evento 999',
    $$INSERT INTO cargo (id_evento, tipo_cargo, descripcion, monto, fecha_cargo, id_cliente_responsable, justificacion) VALUES (999, 'Penalización', 'x', 10, '2026-11-20', 1, 'x')$$,
    '23503', 'fk_cargo_evento');
SELECT pg_temp.esperar_rechazo('INT-RF15', 'PAGO → EVENTO (escritura directa)', 'Pago del evento 999 sin pasar por la operación',
    $$INSERT INTO pago (id_evento, monto, medio_pago) VALUES (999, 1000, 'Efectivo')$$, '23503', 'fk_pago_evento');
SELECT pg_temp.esperar_rechazo('INT-RF16', 'Modificar un objeto referenciado', 'Cambiar el id de la persona 1, que tiene filas que la referencian',
    $$UPDATE persona SET id_persona = 9999 WHERE id_persona = 1$$, '23503');
SELECT pg_temp.esperar_rechazo('INT-DO19', 'PERSONA obligatoriedad', 'Persona sin nombre',
    $$INSERT INTO persona (identificacion) VALUES ('9-9999-0002')$$, '23502');
SELECT pg_temp.esperar_rechazo('INT-DO20', 'ALTERNATIVA_SOLICITUD rango', 'Alternativa con fecha_hasta anterior a fecha_desde',
    $$INSERT INTO alternativa_solicitud (id_solicitud, fecha_desde, fecha_hasta, id_espacio) VALUES (3, '2027-01-16', '2027-01-15', 3)$$,
    '23514', 'ck_alternativa_solicitud_rango', 'Frontera');
SELECT pg_temp.esperar_rechazo('INT-DO21', 'PROPUESTA vigencia', 'Versión con vigencia_hasta anterior a fecha_version',
    $$INSERT INTO propuesta (id_solicitud, numero_version, fecha_version, vigencia_hasta, condiciones) VALUES (3, 9, '2026-11-10', '2026-11-09', 'x')$$,
    '23514', 'ck_propuesta_vigencia', 'Frontera');
SELECT pg_temp.esperar_rechazo('INT-DO22', 'EVENTO_AUTORIZADO dominio', 'Autorización con alcance «Total»',
    $$INSERT INTO evento_autorizado (id_evento, id_persona, alcance, fecha_desde) VALUES (1, 1, 'Total', '2030-01-01')$$,
    '23514', 'ck_evento_autorizado_alcance');
SELECT pg_temp.esperar_rechazo('INT-DO23', 'SERVICIO_EVENTO extremo', 'Servicio con cantidad 0',
    $$INSERT INTO servicio_evento (id_evento, id_servicio, alcance, cantidad, inicio_servicio, fin_servicio, precio_acordado, situacion_contratacion)
      VALUES (1, 1, 'x', 0, '2026-12-12 10:00', '2026-12-12 11:00', 0, 'Propio')$$, '23514', 'ck_servicio_evento_cantidad', 'Frontera');
SELECT pg_temp.esperar_rechazo('INT-DO24', 'CONTRATACION dominio', 'Contratación en estado «Pagada»',
    $$INSERT INTO contratacion (id_servicio_evento, id_servicio, id_oferta, detalle_solicitado, condiciones_aceptadas, precio_contratado, fecha_contratacion, estado_contratacion)
      VALUES (4, 3, 2, 'x', 'x', 1, '2026-11-01', 'Pagada')$$, '23514', 'ck_contratacion_estado');
SELECT pg_temp.esperar_rechazo('INT-DO25', 'APLICACION_PAGO extremo', 'Aplicar 0 del pago de prueba al cargo 6',
    $$INSERT INTO aplicacion_pago (id_pago, id_cargo, id_evento, monto_aplicado)
      SELECT id_pago, 6, 2, 0 FROM pago WHERE referencia = 'CH-PRUEBA-1'$$, '23514', 'ck_aplicacion_pago_monto', 'Frontera');

\echo '=== Resultados de integridad (Persona A) ==='
SELECT id_prueba, regla, tipo, accion, esperado, observado, conclusion FROM resultado_prueba ORDER BY orden;
SELECT * FROM pg_temp.resumen();
-- Cierre: se deshace todo lo insertado por estas pruebas
ROLLBACK;
