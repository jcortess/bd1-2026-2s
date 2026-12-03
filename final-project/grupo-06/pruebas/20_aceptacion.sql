-- =============================================================================
-- Proyecto 2 · Grupo 6 · Hotel Mirador del Valle
-- pruebas/20_aceptacion.sql — Aceptación de los procesos del anexo G06
--
--   G06-P01 Confirmar reservas y adelantos        (A-P01-xx)
--   G06-P02 Registrar ingreso y ocupación         (A-P02-xx)
--   G06-P03 Aplicar pagos y cerrar estancia       (A-P03-xx)
--
-- Cómo se demuestra cada criterio (enunciado §7, anexo §E):
--   * pruebas.ejecutar : la operación se EJECUTA y se CONFIRMA (COMMIT) — no se precarga.
--   * pruebas.comprobar: LECTURA POSTERIOR, en otra transacción, de estados, valores,
--                        vínculos y antecedentes (persistencia).
--   * pruebas.neg      : rechazo con su CAUSA (SQLSTATE + regla) y comprobación de que no
--                        quedó ningún efecto (atomicidad cuando la operación es compuesta).
--   * pruebas.pos      : frontera aceptada; se captura el estado y se revierte.
--
-- Las operaciones se ejecutan con el ROL OPERATIVO (hotel_operador): la misma ruta de
-- escritura de la operación diaria (sin acceso directo a las tablas).
--
-- Estado inicial: base recién creada (sql/ejecutar_todo.sql) y, opcionalmente, después de
-- 10_integridad.sql (que no deja cambios). Este guion CONFIRMA cambios: para repetirlo,
-- reinicie la base (ver README). La historia es cronológica: 1 al 14 de diciembre de 2026.
-- =============================================================================
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET client_min_messages = notice;

DO $$
BEGIN
    IF (SELECT count(*) FROM hotel.reservacion) <> 10 OR (SELECT count(*) FROM hotel.estancia) <> 3
       OR (SELECT estado FROM hotel.estancia WHERE id_estancia = 3) <> 'abierta' THEN
        RAISE EXCEPTION 'La base no está en el estado inicial. Reiníciela: 99_reiniciar_base.sql y ejecutar_todo.sql';
    END IF;
END $$;

SET ROLE hotel_operador;

-- #############################################################################
-- G06-P01 — CONFIRMAR RESERVAS Y ADELANTOS
-- #############################################################################
SET pruebas.bloque = 'G06-P01';
SELECT pruebas.guardar('n_res', (SELECT count(*)::int FROM reservacion));
SELECT pruebas.guardar('n_det', (SELECT count(*)::int FROM detalle_reservacion));

-- V · Reserva de varias categorías, sin habitaciones concretas, con adelanto ------
CALL pruebas.ejecutar('A-P01-01','reservacion, detalle_reservacion','AC-G06-P01-01',
 'Jorge confirma 1 Estándar (2 personas) + 1 Familiar (4 personas), 15–17 dic, Plan Desayuno (exige 20 %)',
 $$SELECT reservacion_confirmada FROM fn_p01_confirmar_reservacion(5, NULL, '2026-12-15', '2026-12-17', 6,
   '[{"categoria":1,"plan":2,"ocupantes":2,"cantidad":1},{"categoria":2,"plan":2,"ocupantes":4,"cantidad":1}]', '2026-12-01')$$, 'r_multi');
CALL pruebas.comprobar('A-P01-02','reservacion, detalle_reservacion','AC-G06-P01-01',
 'Lectura posterior: reserva confirmada con detalle, responsable/contacto y pacto completo; sin habitaciones ni acompañantes',
 'A-P01-01',
 $$SELECT count(*)=2 AND bool_and(estado='confirmada') AND bool_and(responsable='Jorge Villalobos Campos') AND bool_and(contacto IS NOT NULL)
          AND sum(precio_pactado)=147000 AND bool_and(porcentaje_adelanto_pactado=20) AND bool_and(condiciones_pactadas LIKE 'Incluye desayuno%')
          AND NOT EXISTS (SELECT 1 FROM asignacion_habitacion a JOIN detalle_reservacion d USING (id_detalle) WHERE d.id_reservacion=pruebas.v('r_multi'))
          AND NOT EXISTS (SELECT 1 FROM estancia WHERE id_reservacion=pruebas.v('r_multi')),
          string_agg(categoria||' x'||cantidad_habitaciones||' ('||cantidad_ocupantes||' pers.) '||precio_pactado||' «'||left(condiciones_pactadas,24)||'…» '||porcentaje_adelanto_pactado||'%', '; ' ORDER BY categoria)
          ||' | responsable: '||min(responsable)||' | contacto: '||min(contacto)
     FROM v_reservacion_pacto WHERE id_reservacion=pruebas.v('r_multi')$$,
 '2 líneas confirmadas (62 000 y 85 000), condiciones y 20 % congelados; sin habitaciones ni estancias');
CALL pruebas.comprobar('A-P01-03','reservacion, pago','AC-G06-P01-02','Adelanto requerido (20 % de 294 000) aún no recibido',
 'A-P01-01',
 $$SELECT adelanto_requerido=58800 AND adelanto_recibido=0 AND situacion='pendiente',
          'requerido '||adelanto_requerido||', recibido '||adelanto_recibido||', '||situacion FROM v_adelantos WHERE id_reservacion=pruebas.v('r_multi')$$,
 'requerido 58 800, recibido 0, pendiente');

-- L · Adelanto parcial: no se afirma que cubre la obligación ------------------------
CALL pruebas.ejecutar('A-P01-04','pago','AC-G06-P01-02','Adelanto PARCIAL de 30 000 (tarjeta)',
 $$SELECT fn_p01_registrar_adelanto(pruebas.v('r_multi'), 30000, '2026-12-01', 'tarjeta', 'AUTH-A-0001')$$, 'p_adel1');
CALL pruebas.comprobar('A-P01-05','pago, reservacion','AC-G06-P01-02',
 'Lectura posterior: adelanto parcial; la reserva sigue confirmada; el adelanto ajeno (R10) no cambia', 'A-P01-04',
 $$SELECT a.situacion='parcial' AND a.adelanto_recibido=30000 AND a.adelanto_pendiente=28800
          AND (SELECT estado FROM reservacion WHERE id_reservacion=pruebas.v('r_multi'))='confirmada'
          AND (SELECT adelanto_recibido FROM v_adelantos WHERE id_reservacion=10)=47000,
          'r_multi: '||a.situacion||', recibido '||a.adelanto_recibido||', pendiente '||a.adelanto_pendiente
          ||' | reservación 10: recibido '||(SELECT adelanto_recibido FROM v_adelantos WHERE id_reservacion=10)
     FROM v_adelantos a WHERE a.id_reservacion=pruebas.v('r_multi')$$,
 'parcial: 30 000 de 58 800; R10 sigue en 47 000');
CALL pruebas.ejecutar('A-P01-06','pago','AC-G06-P01-02','Segundo adelanto de 28 800 (transferencia) completa lo requerido',
 $$SELECT fn_p01_registrar_adelanto(pruebas.v('r_multi'), 28800, '2026-12-02', 'transferencia', 'TRF-A-0002')$$, 'p_adel2');
CALL pruebas.comprobar('A-P01-07','pago','AC-G06-P01-02','Lectura posterior: adelanto completo con dos pagos', 'A-P01-06',
 $$SELECT situacion='completo' AND pagos_de_adelanto=2, situacion||' con '||pagos_de_adelanto||' pagos ('||adelanto_recibido||')' FROM v_adelantos WHERE id_reservacion=pruebas.v('r_multi')$$,
 'completo: 58 800 en 2 pagos');

-- V · Otra reserva cuyo plan NO exige adelanto --------------------------------------
CALL pruebas.ejecutar('A-P01-08','reservacion','AC-G06-P01-01','Carlos confirma 1 Estándar 28–30 dic, Plan Básico (sin adelanto)',
 $$SELECT reservacion_confirmada FROM fn_p01_confirmar_reservacion(2, NULL, '2026-12-28', '2026-12-30', 2,
   '[{"categoria":1,"plan":1,"ocupantes":2,"cantidad":1}]', '2026-12-01')$$, 'r_basico');
CALL pruebas.comprobar('A-P01-09','reservacion','AC-G06-P01-02','Lectura posterior: no exige adelanto', 'A-P01-08',
 $$SELECT adelanto_requerido=0 AND situacion='no exige', situacion||' (requerido '||adelanto_requerido||')' FROM v_adelantos WHERE id_reservacion=pruebas.v('r_basico')$$,
 'no exige');
CALL pruebas.neg_a('A-P01-10','pago','AC-G06-P01-02','Registrar un adelanto a la reserva del Plan Básico',
 $$SELECT fn_p01_registrar_adelanto(pruebas.v('r_basico'), 1000, '2026-12-01', 'efectivo', 'REC-A-0003')$$, 'HM002','[C-40]', NULL,
 $$SELECT count(*)=0, 'pagos de la reserva: '||count(*) FROM pago WHERE id_reservacion=pruebas.v('r_basico')$$);

-- V · Cambiar el tarifario no altera el pacto anterior (AC-03) ----------------------
RESET ROLE;   -- el mantenimiento del tarifario lo hace el propietario del catálogo
CALL pruebas.ejecutar('A-P01-11','tarifa, plan_tarifario','AC-G06-P01-03',
 'Cambio de tarifario (C-01): la vigencia de T11 (Estándar, Plan Desayuno, 62 000) termina el 1-dic y se registra una tarifa NUEVA de 70 000 desde el 2-dic; el plan pasa a exigir 25 % y cambia su texto',
 $$WITH t AS (UPDATE tarifa SET vigencia_fin=DATE '2026-12-01' WHERE id_tarifa=11 RETURNING 1),
        n AS (INSERT INTO tarifa (id_plan, id_categoria, temporada, cantidad_ocupantes, precio, vigencia_inicio, vigencia_fin)
              VALUES (2, 1, 'alta', 2, 70000, DATE '2026-12-02', DATE '2026-12-31') RETURNING 1),
        p AS (UPDATE plan_tarifario SET porcentaje_adelanto=25, condiciones='Incluye desayuno buffet; adelanto del 25 %; cancelación sin costo hasta 72 horas antes' WHERE id_plan=2 RETURNING 1)
   SELECT (SELECT count(*) FROM t) + (SELECT count(*) FROM n) + (SELECT count(*) FROM p)$$, NULL, '3');
SET ROLE hotel_operador;
CALL pruebas.comprobar('A-P01-12','detalle_reservacion','AC-G06-P01-03',
 'Lectura posterior: el pacto de r_multi conserva 62 000, 20 % y el texto original, aunque el tarifario diga 70 000 / 25 %', 'A-P01-11',
 $$SELECT precio_pactado=62000 AND precio_tarifario_hoy=70000 AND porcentaje_adelanto_pactado=20
          AND condiciones_pactadas LIKE '%adelanto del 20 %%' AND condiciones_plan_hoy LIKE '%25 %%'
          AND (SELECT adelanto_requerido FROM reservacion WHERE id_reservacion=pruebas.v('r_multi'))=58800,
          'pactado '||precio_pactado||' vs tarifario hoy '||precio_tarifario_hoy||'; % pactado '||porcentaje_adelanto_pactado
          ||'; condiciones pactadas «'||left(condiciones_pactadas,45)||'…»'
     FROM v_reservacion_pacto WHERE id_reservacion=pruebas.v('r_multi') AND categoria='Estándar'$$,
 'pacto intacto: 62 000 / 20 %');
CALL pruebas.ejecutar('A-P01-13','reservacion','AC-G06-P01-03','Una reserva NUEVA sí toma el tarifario vigente (Ana, Estándar, 15–16 dic)',
 $$SELECT reservacion_confirmada FROM fn_p01_confirmar_reservacion(4, NULL, '2026-12-15', '2026-12-16', 2,
   '[{"categoria":1,"plan":2,"ocupantes":2,"cantidad":1}]', '2026-12-01')$$, 'r_nueva_tarifa');
CALL pruebas.comprobar('A-P01-14','detalle_reservacion','AC-G06-P01-03','Lectura posterior: la nueva reserva pactó 70 000 y 25 %', 'A-P01-13',
 $$SELECT precio_pactado=70000 AND porcentaje_adelanto_pactado=25, 'pactado '||precio_pactado||', '||porcentaje_adelanto_pactado||'%'
     FROM v_reservacion_pacto WHERE id_reservacion=pruebas.v('r_nueva_tarifa')$$, '70 000 y 25 %');

-- I · Rechazos (sin efectos) ---------------------------------------------------------
SELECT pruebas.guardar('n_res', (SELECT count(*)::int FROM reservacion));
SELECT pruebas.guardar('n_det', (SELECT count(*)::int FROM detalle_reservacion));
CALL pruebas.neg_a('A-P01-15','reservacion','AC-G06-P01-04','Confirmar sin ninguna línea de detalle',
 $$SELECT * FROM fn_p01_confirmar_reservacion(5, NULL, '2026-12-15', '2026-12-17', 2, '[]', '2026-12-01')$$, 'HM006','[L-08]', NULL,
 $$SELECT count(*)=pruebas.v('n_res'), 'reservaciones: '||count(*)||' (antes '||pruebas.v('n_res')||')' FROM reservacion$$);
CALL pruebas.neg_a('A-P01-16','reservacion','AC-G06-P01-04','Fechas inválidas (salida antes de la entrada)',
 $$SELECT * FROM fn_p01_confirmar_reservacion(5, NULL, '2026-12-17', '2026-12-15', 2, '[{"categoria":1,"plan":1,"ocupantes":2,"cantidad":1}]', '2026-12-01')$$, 'HM007','Fechas inválidas', NULL,
 $$SELECT count(*)=pruebas.v('n_res'), 'reservaciones: '||count(*) FROM reservacion$$);
CALL pruebas.neg_a('A-P01-17','reservacion','AC-G06-P01-04','Cantidad de habitaciones 0',
 $$SELECT * FROM fn_p01_confirmar_reservacion(5, NULL, '2026-12-15', '2026-12-17', 2, '[{"categoria":1,"plan":1,"ocupantes":2,"cantidad":0}]', '2026-12-01')$$, 'HM007','cantidad > 0', NULL,
 $$SELECT count(*)=pruebas.v('n_res'), 'reservaciones: '||count(*) FROM reservacion$$, 'frontera');
CALL pruebas.neg_a('A-P01-18','reservacion','AC-G06-P01-04','Huéspedes que no coinciden con las líneas (5 personas en una habitación de 2)',
 $$SELECT * FROM fn_p01_confirmar_reservacion(5, NULL, '2026-12-15', '2026-12-17', 5, '[{"categoria":1,"plan":1,"ocupantes":2,"cantidad":1}]', '2026-12-01')$$, 'HM007','[C-49]', NULL,
 $$SELECT count(*)=pruebas.v('n_res'), 'reservaciones: '||count(*) FROM reservacion$$);
CALL pruebas.neg_a('A-P01-19','reservacion, detalle_reservacion','AC-G06-P01-04 (atomicidad)',
 'Operación compuesta: 1.ª línea válida + 2.ª línea sin tarifa (Suite, 3 ocupantes, Plan Básico) → no queda cabecera ni línea',
 $$SELECT * FROM fn_p01_confirmar_reservacion(5, NULL, '2026-12-15', '2026-12-17', 5,
   '[{"categoria":1,"plan":1,"ocupantes":2,"cantidad":1},{"categoria":3,"plan":1,"ocupantes":3,"cantidad":1}]', '2026-12-01')$$, 'HM007','[RN-23]', NULL,
 $$SELECT (SELECT count(*) FROM reservacion)=pruebas.v('n_res') AND (SELECT count(*) FROM detalle_reservacion)=pruebas.v('n_det'),
          'reservaciones '||(SELECT count(*) FROM reservacion)||', líneas '||(SELECT count(*) FROM detalle_reservacion)$$, 'atomicidad');
CALL pruebas.neg_a('A-P01-20','reservacion','AC-G06-P01-04','Sin disponibilidad compatible: 2 Estándar el 11 dic (queda 1)',
 $$SELECT * FROM fn_p01_confirmar_reservacion(5, NULL, '2026-12-11', '2026-12-12', 2, '[{"categoria":1,"plan":1,"ocupantes":1,"cantidad":2}]', '2026-12-01')$$, 'HM003','[RN-10] Sin disponibilidad', NULL,
 $$SELECT count(*)=pruebas.v('n_res'), 'reservaciones: '||count(*) FROM reservacion$$);
CALL pruebas.neg_a('A-P01-21','pago','AC-G06-P01-02','Usar el pago de OTRA reserva (AUTH-A-0001, de r_multi) como adelanto de la reservación 10',
 $$SELECT fn_p01_registrar_adelanto(10, 30000, '2026-12-01', 'tarjeta', 'AUTH-A-0001')$$, 'HM005','[C-45]', NULL,
 $$SELECT adelanto_recibido=47000, 'reservación 10: recibido '||adelanto_recibido FROM v_adelantos WHERE id_reservacion=10$$);
CALL pruebas.neg_a('A-P01-22','pago_cargo','AC-G06-P01-02','Aplicar el adelanto de r_multi a un cargo de la estancia 3 (otra reservación)',
 $$SELECT fn_p03_aplicar_pago(pruebas.v('p_adel1'), '[{"cargo":7,"monto":1000}]')$$, 'HM001','[C-11]', NULL,
 $$SELECT count(*)=0, 'aplicaciones del adelanto: '||count(*) FROM pago_cargo WHERE id_pago=pruebas.v('p_adel1')$$);
CALL pruebas.neg_a('A-P01-23','pago','AC-G06-P01-02','Adelanto que excede lo requerido (r_multi ya completo)',
 $$SELECT fn_p01_registrar_adelanto(pruebas.v('r_multi'), 0.01, '2026-12-02', 'efectivo', 'REC-A-0004')$$, 'HM004','[C-48]', NULL,
 $$SELECT adelanto_recibido=58800, 'recibido: '||adelanto_recibido FROM v_adelantos WHERE id_reservacion=pruebas.v('r_multi')$$, 'frontera');

-- L · Último cupo de una categoría -----------------------------------------------
CALL pruebas.ejecutar('A-P01-24','reservacion','AC-G06-P01-04','Lucía confirma la ÚLTIMA Estándar libre la noche del 11 dic',
 $$SELECT reservacion_confirmada FROM fn_p01_confirmar_reservacion(6, NULL, '2026-12-11', '2026-12-12', 1,
   '[{"categoria":1,"plan":1,"ocupantes":1,"cantidad":1}]', '2026-12-01')$$, 'r_ultimo');
CALL pruebas.neg_a('A-P01-25','reservacion','AC-G06-P01-04','Otra Estándar para la misma noche: ya no hay',
 $$SELECT * FROM fn_p01_confirmar_reservacion(4, NULL, '2026-12-11', '2026-12-12', 1, '[{"categoria":1,"plan":1,"ocupantes":1,"cantidad":1}]', '2026-12-01')$$, 'HM003','[RN-10] Sin disponibilidad', NULL,
 $$SELECT libres=0, 'Estándar libres el 11 dic: '||libres FROM fn_disponibilidad('2026-12-11','2026-12-12') WHERE categoria='Estándar'$$, 'frontera');

-- #############################################################################
-- G06-P02 — REGISTRAR INGRESO Y OCUPACIÓN
-- #############################################################################
SET pruebas.bloque = 'G06-P02';
SELECT pruebas.guardar('n_est', (SELECT count(*)::int FROM estancia));

-- V · Llegada desde reserva (con asignación previa) — 1 dic -------------------------
CALL pruebas.ejecutar('A-P02-01','estancia, ocupacion_habitacion, huesped_ocupacion','AC-G06-P02-01',
 'Llega Emily (reservación 10) el 1 dic 15:00 a la 104 asignada previamente',
 $$SELECT fn_p02_registrar_ingreso(10, '2026-12-01 15:00', NULL, '[{"habitacion":104,"huespedes":[{"persona":3,"responsable":true}]}]')$$, 'e_emily');
CALL pruebas.comprobar('A-P02-02','estancia, ocupacion_habitacion, asignacion_habitacion','AC-G06-P02-02',
 'Lectura posterior: estancia abierta; ocupación 104 con su responsable; asignación utilizada; reservación convertida', 'A-P02-01',
 $$SELECT e.estado='abierta' AND o.numero_habitacion=104 AND o.categoria_contratada='Estándar' AND o.categoria_proporcionada='Estándar'
          AND (SELECT estado FROM asignacion_habitacion WHERE id_asignacion=2)='utilizada'
          AND (SELECT estado FROM reservacion WHERE id_reservacion=10)='convertida en estancia'
          AND (SELECT bool_and(es_responsable_adulto) FROM huesped_ocupacion WHERE id_estancia=e.id_estancia),
          'estancia '||e.id_estancia||' '||e.estado||'; hab '||o.numero_habitacion||' ('||o.categoria_contratada||'→'||o.categoria_proporcionada||'); asignación 2: '
          ||(SELECT estado FROM asignacion_habitacion WHERE id_asignacion=2)||'; reservación 10: '||(SELECT estado FROM reservacion WHERE id_reservacion=10)
     FROM estancia e JOIN v_ocupaciones o USING (id_estancia) WHERE e.id_estancia=pruebas.v('e_emily')$$,
 'abierta, 104, asignación utilizada, reserva convertida');

-- V · Llegada sin reserva con disponibilidad — 1 dic -------------------------------
CALL pruebas.ejecutar('A-P02-03','persona','RN-01 / RN-06','Registrar (comprobar identidad) a un huésped nuevo sin reserva',
 $$SELECT fn_p02_registrar_huesped('pasaporte','P-MX-445566','Rodrigo','Salas',NULL,'1980-04-04','México')$$, 'p_rodrigo');
CALL pruebas.ejecutar('A-P02-04','persona','RN-01','Volver a presentar el mismo documento con los mismos datos devuelve la misma persona',
 $$SELECT fn_p02_registrar_huesped('pasaporte','P-MX-445566','Rodrigo','Salas',NULL,'1980-04-04','México') = pruebas.v('p_rodrigo')$$, NULL, 'true');
CALL pruebas.neg_a('A-P02-05','persona','RN-01','El mismo documento con otra fecha de nacimiento (identidad distinta)',
 $$SELECT fn_p02_registrar_huesped('pasaporte','P-MX-445566','Rodrigo','Salas',NULL,'1981-04-04','México')$$, 'HM001','[RN-01]');
CALL pruebas.ejecutar('A-P02-06','estancia, ocupacion_habitacion','AC-G06-P02-01',
 'Rodrigo llega SIN reserva el 1 dic 16:00 a la 103 (Plan Básico) hasta el 3 dic',
 $$SELECT fn_p02_registrar_ingreso(NULL, '2026-12-01 16:00', '2026-12-03', ('[{"habitacion":103,"huespedes":[{"persona":'||pruebas.v('p_rodrigo')||',"responsable":true}]}]')::jsonb, 1)$$, 'e_walkin');
CALL pruebas.comprobar('A-P02-07','ocupacion_habitacion, tarifa','AC-G06-P02-02','Lectura posterior: sin reserva; precio = tarifa vigente T3 (50 000)', 'A-P02-06',
 $$SELECT o.id_reservacion IS NULL AND o.precio_noche_aplicado=50000 AND o.categoria_contratada IS NULL,
          'reservación: '||COALESCE(o.id_reservacion::text,'ninguna')||'; precio por noche '||o.precio_noche_aplicado||'; habitación '||o.numero_habitacion
     FROM v_ocupaciones o WHERE o.id_estancia=pruebas.v('e_walkin')$$, 'sin reserva, 50 000');

-- I · Rechazos de ingreso -------------------------------------------------------------
SELECT pruebas.guardar('n_est', (SELECT count(*)::int FROM estancia));
CALL pruebas.neg_a('A-P02-08','ocupacion_habitacion','AC-G06-P02-03','Asignar la 202 durante su bloqueo (llegada de r_multi el 15 dic)',
 $$SELECT fn_p02_registrar_ingreso(pruebas.v('r_multi'), '2026-12-15 15:00', NULL,
   ('[{"habitacion":202,"detalle":'||(SELECT id_detalle FROM detalle_reservacion WHERE id_reservacion=pruebas.v('r_multi') AND id_categoria=2)||',"huespedes":[{"persona":1,"responsable":true},{"persona":16},{"persona":8},{"persona":9}]}]')::jsonb)$$,
 'HM003','bloqueo', NULL,
 $$SELECT count(*)=pruebas.v('n_est') AND (SELECT estado FROM reservacion WHERE id_reservacion=pruebas.v('r_multi'))='confirmada',
          'estancias: '||count(*)||'; r_multi: '||(SELECT estado FROM reservacion WHERE id_reservacion=pruebas.v('r_multi')) FROM estancia$$);
CALL pruebas.neg_a('A-P02-09','ocupacion_habitacion','AC-G06-P02-03','Ocupar la 104 (ya ocupada por Emily) el 2 dic, sin reserva',
 $$SELECT fn_p02_registrar_ingreso(NULL, '2026-12-02 16:00', '2026-12-03', '[{"habitacion":104,"huespedes":[{"persona":16,"responsable":true}]}]', 1)$$,
 'HM003','ocupación', NULL, $$SELECT count(*)=pruebas.v('n_est'), 'estancias: '||count(*) FROM estancia$$);
CALL pruebas.neg_a('A-P02-10','huesped_ocupacion','AC-G06-P02-03','Exceder la capacidad (3 personas en la 101, capacidad 2) sin excepción — llegada de la reservación 2',
 $$SELECT fn_p02_registrar_ingreso(2, '2026-12-05 15:00', NULL, '[{"habitacion":101,"huespedes":[{"persona":2,"responsable":true},{"persona":16},{"persona":8}]}]')$$,
 'HM003','[RN-17]', NULL,
 $$SELECT count(*)=pruebas.v('n_est') AND (SELECT estado FROM reservacion WHERE id_reservacion=2)='confirmada', 'estancias: '||count(*)||'; reservación 2 sigue confirmada' FROM estancia$$);
CALL pruebas.pos_a('A-P02-11','huesped_ocupacion','AC-G06-P02-03','Frontera: capacidad EXACTA (2 personas en la 101)',
 $$SELECT fn_p02_registrar_ingreso(2, '2026-12-05 15:00', NULL, '[{"habitacion":101,"huespedes":[{"persona":2,"responsable":true},{"persona":16}]}]')$$,
 $$SELECT huespedes=2 AND capacidad_maxima=2, 'huéspedes '||huespedes||' / capacidad '||capacidad_maxima FROM v_ocupaciones WHERE id_reservacion=2$$, 'se acepta', NULL, 'frontera');
CALL pruebas.pos_a('A-P02-12','huesped_ocupacion','AC-G06-P02-03','Excepción AUTORIZADA y documentada: 3 personas en la 101',
 $$SELECT fn_p02_registrar_ingreso(2, '2026-12-05 15:00', NULL, '[{"habitacion":101,"huespedes":[{"persona":2,"responsable":true},{"persona":16},{"persona":8}],"excepcion_motivo":"Niño de 10 años en cama adicional","excepcion_autorizada_por":"Recepción - M. Vargas"}]')$$,
 $$SELECT huespedes=3 AND excepcion_capacidad_autorizada_por IS NOT NULL, 'huéspedes '||huespedes||' / capacidad '||capacidad_maxima||'; autorizó: '||excepcion_capacidad_autorizada_por FROM v_ocupaciones WHERE id_reservacion=2$$, 'se acepta con excepción');
CALL pruebas.neg_a('A-P02-13','huesped_ocupacion','AC-G06-P02-02','Ingreso sin adulto responsable (solo un menor)',
 $$SELECT fn_p02_registrar_ingreso(NULL, '2026-12-05 16:00', '2026-12-06', '[{"habitacion":101,"huespedes":[{"persona":8,"responsable":false}]}]', 1)$$,
 'HM006','[RN-07]', NULL, $$SELECT count(*)=pruebas.v('n_est'), 'estancias: '||count(*) FROM estancia$$);
CALL pruebas.neg_a('A-P02-14','huesped_ocupacion','C-44 (edad declarada)','Frontera de edad: Valeria (18 años el 5 dic) responsable el 4 dic',
 $$SELECT fn_p02_registrar_ingreso(NULL, '2026-12-04 16:00', '2026-12-05', '[{"habitacion":101,"huespedes":[{"persona":17,"responsable":true}]}]', 1)$$,
 'HM007','[RN-07]', NULL, $$SELECT count(*)=pruebas.v('n_est'), 'estancias: '||count(*) FROM estancia$$, 'frontera');
CALL pruebas.pos_a('A-P02-15','huesped_ocupacion','C-44 (edad declarada)','Frontera de edad: Valeria responsable el 5 dic (cumple 18)',
 $$SELECT fn_p02_registrar_ingreso(NULL, '2026-12-05 16:00', '2026-12-06', '[{"habitacion":101,"huespedes":[{"persona":17,"responsable":true}]}]', 1)$$,
 $$SELECT count(*)=1, 'responsables de 18 años: '||count(*) FROM huesped_ocupacion WHERE id_persona=17 AND es_responsable_adulto$$, 'se acepta', NULL, 'frontera');
CALL pruebas.neg_a('A-P02-16','huesped_ocupacion','AC-G06-P01 (identidad al ocupar)','Ocupar con un huésped no registrado (identidad no comprobada)',
 $$SELECT fn_p02_registrar_ingreso(NULL, '2026-12-05 16:00', '2026-12-06', '[{"habitacion":101,"huespedes":[{"persona":99999,"responsable":true}]}]', 1)$$,
 'HM008','[RN-06]', NULL, $$SELECT count(*)=pruebas.v('n_est'), 'estancias: '||count(*) FROM estancia$$);

-- V/I · Traslado de habitación — 2 dic --------------------------------------------------
CALL pruebas.neg_a('A-P02-17','ocupacion_habitacion','AC-G06-P02-04 (atomicidad)','Traslado FALLIDO de Andrés a la 104 (ocupada): conserva el alojamiento previo',
 $$SELECT fn_p02_trasladar(3, 33, 104::smallint, '2026-12-02 10:00', 'Prueba de traslado fallido', ARRAY[14])$$, 'HM003','[RN-10]', NULL,
 $$SELECT o.fecha_hasta IS NULL AND (SELECT count(*) FROM huesped_ocupacion WHERE id_estancia=3 AND id_ocupacion=33)=2
          AND NOT EXISTS (SELECT 1 FROM ocupacion_habitacion WHERE id_estancia=3 AND id_ocupacion_anterior=33),
          'ocupación 3/33 (201): '||CASE WHEN o.fecha_hasta IS NULL THEN 'sigue abierta' ELSE 'cerrada' END||' con '||(SELECT count(*) FROM huesped_ocupacion WHERE id_estancia=3 AND id_ocupacion=33)||' huéspedes'
     FROM ocupacion_habitacion o WHERE id_estancia=3 AND id_ocupacion=33$$, 'atomicidad');
CALL pruebas.ejecutar('A-P02-18','ocupacion_habitacion, huesped_ocupacion','AC-G06-P02-01',
 'Traslado de UNA persona: Andrés pasa de la 201 a la 202 el 2 dic 10:00 (Paula se queda)',
 $$SELECT fn_p02_trasladar(3, 33, 202::smallint, '2026-12-02 10:00', 'Solicitud del huésped: habitación separada', ARRAY[14])$$, 'o_andres');
CALL pruebas.comprobar('A-P02-19','v_huesped_noche','AC-G06-P02-03','Lectura posterior: dónde durmió cada uno cada noche; motivo y momento; noches anteriores intactas', 'A-P02-18',
 $$SELECT string_agg(to_char(noche,'DD')||':'||numero_habitacion, ' ' ORDER BY noche) FILTER (WHERE id_persona=14) = '28:201 29:201 30:201 01:201 02:202'
          AND string_agg(to_char(noche,'DD')||':'||numero_habitacion, ' ' ORDER BY noche) FILTER (WHERE id_persona=15) = '28:201 29:201 30:201 01:201 02:201'
          AND (SELECT motivo_cambio FROM ocupacion_habitacion WHERE id_estancia=3 AND id_ocupacion=pruebas.v('o_andres')) LIKE 'Solicitud%'
          AND (SELECT bool_and(es_responsable_adulto) FROM huesped_ocupacion h JOIN ocupacion_habitacion o USING (id_estancia,id_ocupacion) WHERE o.id_ocupacion_anterior=33),
          'Andrés: '||string_agg(to_char(noche,'DD')||':'||numero_habitacion, ' ' ORDER BY noche) FILTER (WHERE id_persona=14)
          ||' | Paula: '||string_agg(to_char(noche,'DD')||':'||numero_habitacion, ' ' ORDER BY noche) FILTER (WHERE id_persona=15)
     FROM v_huesped_noche WHERE id_estancia=3 AND id_persona IN (14,15)$$,
 'Andrés 201 hasta el 1 y 202 el 2; Paula sigue en la 201 y queda como responsable');

-- V/I · Ampliación de estancia ------------------------------------------------------------
CALL pruebas.ejecutar('A-P02-20','estancia','AC-G06-P02-03','Ampliar la estancia 3 del 3 al 4 de dic (hay disponibilidad)',
 $$SELECT fn_p02_ampliar_estancia(3, '2026-12-04')::text$$, NULL, '2026-12-03');
CALL pruebas.neg_a('A-P02-21','estancia','AC-G06-P02-03','Ampliar la estancia de Emily hasta el 12 dic: no hay Estándar el 11',
 $$SELECT fn_p02_ampliar_estancia(pruebas.v('e_emily'), '2026-12-12')$$, 'HM003','[RN-10] Sin disponibilidad', NULL,
 $$SELECT fecha_salida_prevista='2026-12-04', 'salida prevista: '||fecha_salida_prevista FROM estancia WHERE id_estancia=pruebas.v('e_emily')$$);

-- V · Salidas reales (no son el cierre) -----------------------------------------------------
CALL pruebas.ejecutar('A-P02-22','ocupacion_habitacion, estancia','AC-G06-P02-02','Rodrigo entrega la 103 el 2 dic 11:00',
 $$SELECT fn_p02_registrar_salida(pruebas.v('e_walkin'), '2026-12-02 11:00')$$, NULL, '1');
CALL pruebas.ejecutar('A-P02-23','ocupacion_habitacion, estancia','AC-G06-P02-02','La estancia 3 entrega sus 4 habitaciones el 4 dic 10:00',
 $$SELECT fn_p02_registrar_salida(3, '2026-12-04 10:00')$$, NULL, '4');
CALL pruebas.comprobar('A-P02-24','estancia','AC-G06-P02-02','Lectura posterior: salida real registrada y habitaciones libres, pero la estancia sigue ABIERTA (cierre en P03)', 'A-P02-23',
 $$SELECT estado='abierta' AND fecha_salida_real='2026-12-04 10:00' AND habitaciones_ocupadas=0 AND saldo>0,
          estado||'; salida real '||fecha_salida_real||'; ocupadas '||habitaciones_ocupadas||'; saldo '||saldo FROM v_saldo_estancia WHERE id_estancia=3$$,
 'abierta, salida 4-dic 10:00, 0 ocupadas, saldo > 0');
CALL pruebas.ejecutar('A-P02-25','ocupacion_habitacion, estancia','AC-G06-P02-02','Emily entrega la 104 el 4 dic 11:00',
 $$SELECT fn_p02_registrar_salida(pruebas.v('e_emily'), '2026-12-04 11:00')$$, NULL, '1');

-- V · Una reservación origina DOS estancias (llegadas en momentos distintos) -------------
CALL pruebas.ejecutar('A-P02-26','persona','RN-06','Registrar huésped de la Constructora (1)', $$SELECT fn_p02_registrar_huesped('cédula nacional','4-0101-0001','Óscar','Mena','Rojas','1984-02-02','Costa Rica')$$, 'c1');
CALL pruebas.ejecutar('A-P02-27','persona','RN-06','Registrar huésped de la Constructora (2)', $$SELECT fn_p02_registrar_huesped('cédula nacional','4-0101-0002','Irene','Vega','Mora','1989-06-06','Costa Rica')$$, 'c2');
CALL pruebas.ejecutar('A-P02-28','persona','RN-06','Registrar huésped de la Constructora (3)', $$SELECT fn_p02_registrar_huesped('cédula nacional','4-0101-0003','Hugo','Arias','Solano','1979-09-09','Costa Rica')$$, 'c3');
CALL pruebas.ejecutar('A-P02-29','persona','RN-06','Registrar huésped de la Constructora (4)', $$SELECT fn_p02_registrar_huesped('DIMEX','1-8000-0104','Sara','Pineda',NULL,'1992-12-12','Honduras')$$, 'c4');
CALL pruebas.ejecutar('A-P02-30','estancia, ocupacion_habitacion','AC-G06-P02-01','1.ª llegada de la reservación 8 (10 dic): 2 Estándar (101, 102)',
 $$SELECT fn_p02_registrar_ingreso(8, '2026-12-10 15:00', NULL,
   ('[{"habitacion":101,"detalle":81,"huespedes":[{"persona":'||pruebas.v('c1')||',"responsable":true}]},{"habitacion":102,"detalle":81,"huespedes":[{"persona":'||pruebas.v('c2')||',"responsable":true}]}]')::jsonb)$$, 'e_r8a');
CALL pruebas.ejecutar('A-P02-31','estancia, ocupacion_habitacion','AC-G06-P02-01 / RN-12',
 '2.ª llegada de la reservación 8 (11 dic): la 3.ª Estándar se entrega en la Familiar 201 (sustitución) + la Suite 301',
 $$SELECT fn_p02_registrar_ingreso(8, '2026-12-11 14:00', NULL,
   ('[{"habitacion":201,"detalle":81,"huespedes":[{"persona":'||pruebas.v('c3')||',"responsable":true}]},{"habitacion":301,"detalle":82,"huespedes":[{"persona":'||pruebas.v('c4')||',"responsable":true}]}]')::jsonb)$$, 'e_r8b');
CALL pruebas.comprobar('A-P02-32','estancia, ocupacion_habitacion','AC-G06-P02-01 / AC-G06-P02-02',
 'Lectura posterior: la reservación 8 tiene 2 estancias; contratada vs. proporcionada; ya no está pendiente de asignación', 'A-P02-31',
 $$SELECT (SELECT count(*) FROM estancia WHERE id_reservacion=8)=2
          AND (SELECT estado FROM reservacion WHERE id_reservacion=8)='convertida en estancia'
          AND NOT EXISTS (SELECT 1 FROM v_reservaciones_pendientes_asignacion WHERE id_reservacion=8)
          AND bool_or(numero_habitacion=201 AND categoria_contratada='Estándar' AND categoria_proporcionada='Familiar' AND hubo_sustitucion),
          'estancias de R8: '||(SELECT count(*) FROM estancia WHERE id_reservacion=8)||' | '||string_agg(numero_habitacion||': '||categoria_contratada||'→'||categoria_proporcionada, '; ' ORDER BY numero_habitacion)
     FROM v_ocupaciones WHERE id_reservacion=8$$,
 '2 estancias; 201 Estándar→Familiar');
CALL pruebas.neg_a('A-P02-33','ocupacion_habitacion','C-47','Una 3.ª llegada sobre la línea Estándar de la reservación 8 (ya usó sus 3 habitaciones)',
 $$SELECT fn_p02_registrar_ingreso(8, '2026-12-12 14:00', NULL, '[{"habitacion":103,"detalle":81,"huespedes":[{"persona":16,"responsable":true}]}]')$$,
 'HM004','[C-47]', NULL, $$SELECT count(*)=2, 'estancias de R8: '||count(*) FROM estancia WHERE id_reservacion=8$$);

-- #############################################################################
-- G06-P03 — APLICAR PAGOS Y CERRAR ESTANCIA
-- #############################################################################
SET pruebas.bloque = 'G06-P03';

-- Estancia 3 (Cafetalera): salidas hechas; falta revisión, liquidación y pagos ----------
CALL pruebas.neg_a('A-P03-01','estancia','AC-G06-P03-03','Cerrar la estancia 3 con un consumo pendiente de revisión',
 $$SELECT fn_p03_cerrar_estancia(3)$$, 'HM002','pendientes de revisión', NULL,
 $$SELECT estado='abierta', 'estado: '||estado FROM estancia WHERE id_estancia=3$$);
CALL pruebas.ejecutar('A-P03-02','consumo, cargo','RN-21 / RN-19','Revisar (aprobar) la lavandería pendiente: genera su cargo a quien la pidió (Pablo)',
 $$SELECT fn_p03_revisar_consumo(6, TRUE, 'Recepción - M. Vargas')$$, NULL, '1');
CALL pruebas.neg_a('A-P03-03','estancia','AC-G06-P03-03','Cerrar con saldo pendiente aunque las habitaciones se entregaron y los consumos se revisaron',
 $$SELECT fn_p03_cerrar_estancia(3)$$, 'HM004','[C-41]', NULL,
 $$SELECT estado='abierta', 'estado: '||estado||'; saldo '||fn_saldo_estancia(3) FROM estancia WHERE id_estancia=3$$);
CALL pruebas.ejecutar('A-P03-04','cargo','AC-G06-P03-02','Liquidar el hospedaje de la estancia 3 por NOCHES EFECTIVAS (6 ocupaciones)',
 $$SELECT fn_p03_liquidar_hospedaje(3)$$, NULL, '6');
CALL pruebas.comprobar('A-P03-05','cargo, ocupacion_habitacion','AC-G06-P03-02',
 'Lectura posterior: cada cargo = noches efectivas × precio pactado; responsabilidad 100 % empresa (autorización hospedaje); difiere del total previsto', 'A-P03-04',
 $$SELECT bool_and(c.monto = o.precio_noche_aplicado * (upper(o.noches)-lower(o.noches)) AND daterange(c.noche_desde,c.noche_hasta)=o.noches AND c.id_empresa_pagadora=1)
          AND sum(c.monto)=1096000
          AND (SELECT sum(total_previsto_linea) FROM v_reservacion_pacto WHERE id_reservacion=3)=805000,
          string_agg(o.numero_habitacion||' '||to_char(lower(o.noches),'DD')||'–'||to_char(upper(o.noches),'DD')||' = '||c.monto, '; ' ORDER BY c.id_ocupacion)
          ||' | total real '||sum(c.monto)||' vs previsto '||(SELECT sum(total_previsto_linea) FROM v_reservacion_pacto WHERE id_reservacion=3)
     FROM v_cargos c JOIN v_ocupaciones o ON o.id_estancia=c.id_estancia AND o.id_ocupacion=c.id_ocupacion
    WHERE c.id_estancia=3 AND c.tipo='hospedaje' AND c.estado='vigente'$$,
 '6 cargos por noches reales (1 096 000), todos a la empresa; previsto 805 000');
CALL pruebas.ejecutar('A-P03-06','cargo','AC-G06-P03-02','Reintento de la liquidación: no duplica cargos',
 $$SELECT fn_p03_liquidar_hospedaje(3)$$, NULL, '0');

-- V · Un pago cubre varios cargos y otro completa uno de ellos ------------------------------
CALL pruebas.ejecutar('A-P03-07','pago, pago_cargo','AC-G06-P03-01','La empresa paga 1 000 000: cubre 5 cargos de hospedaje y parte del 6.º',
 $$SELECT fn_p03_registrar_pago(3, 1000000, '2026-12-04', 'transferencia', 'TRF-CAF-001',
   (SELECT jsonb_agg(jsonb_build_object('cargo', id_cargo, 'monto', aplicar) ORDER BY id_cargo) FROM (
      SELECT id_cargo, LEAST(pendiente, 1000000 - COALESCE(sum(pendiente) OVER (ORDER BY id_cargo ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING), 0)) AS aplicar
        FROM v_cargos WHERE id_estancia=3 AND tipo='hospedaje' AND estado='vigente') x WHERE aplicar > 0))$$, 'p_caf1');
CALL pruebas.ejecutar('A-P03-08','pago, pago_cargo','AC-G06-P03-01','La empresa paga 113 000: completa el 6.º hospedaje y sus 2 cargos de restaurante (50 %)',
 $$SELECT fn_p03_registrar_pago(3, 113000, '2026-12-04', 'transferencia', 'TRF-CAF-002',
   (SELECT jsonb_agg(jsonb_build_object('cargo', id_cargo, 'monto', pendiente) ORDER BY id_cargo) FROM v_cargos
     WHERE id_estancia=3 AND id_empresa_pagadora=1 AND estado='vigente' AND pendiente > 0))$$, 'p_caf2');
CALL pruebas.comprobar('A-P03-09','pago_cargo','AC-G06-P03-01','Lectura posterior: N:M — el 1.er pago cubre 6 cargos; un cargo recibió 2 pagos; la empresa no debe nada', 'A-P03-08',
 $$SELECT (SELECT count(*) FROM pago_cargo WHERE id_pago=pruebas.v('p_caf1'))=6
          AND EXISTS (SELECT 1 FROM pago_cargo GROUP BY id_cargo HAVING count(*)=2 AND bool_or(id_pago=pruebas.v('p_caf1')) AND bool_or(id_pago=pruebas.v('p_caf2')))
          AND (SELECT saldo FROM v_saldo_responsable WHERE id_estancia=3 AND responsable='Cafetalera del Norte S.A.')=0,
          'cargos del pago 1: '||(SELECT count(*) FROM pago_cargo WHERE id_pago=pruebas.v('p_caf1'))
          ||'; cargo cubierto por los dos pagos: '||(SELECT min(id_cargo) FROM (SELECT id_cargo FROM pago_cargo GROUP BY id_cargo HAVING bool_or(id_pago=pruebas.v('p_caf1')) AND bool_or(id_pago=pruebas.v('p_caf2'))) z)
          ||'; saldo de la empresa: '||(SELECT saldo FROM v_saldo_responsable WHERE id_estancia=3 AND responsable='Cafetalera del Norte S.A.')$$,
 'N:M verificado; saldo de la empresa 0');

-- I · Reintento, exceso, contexto ajeno y atomicidad ---------------------------------------
CALL pruebas.neg_a('A-P03-10','pago','AC-G06-P03-03','Reintento del mismo pago de 113 000 (misma referencia): no se duplica',
 $$SELECT fn_p03_registrar_pago(3, 113000, '2026-12-04', 'transferencia', 'TRF-CAF-002', '[{"cargo":6,"monto":8500}]')$$, 'HM005','[C-45]', NULL,
 $$SELECT count(*)=1 AND sum(aplicado)=113000, 'pagos con esa referencia: '||count(*)||'; aplicado '||sum(aplicado) FROM v_distribucion_pagos WHERE referencia='TRF-CAF-002'$$);
CALL pruebas.neg_a('A-P03-11','pago_cargo','AC-G06-P03-03','Aplicar más de lo pendiente (9 000 al cargo 7 de 8 500)',
 $$SELECT fn_p03_registrar_pago(3, 9000, '2026-12-04', 'efectivo', 'REC-A-3001', '[{"cargo":7,"monto":9000}]')$$, 'HM004','[C-10]', NULL,
 $$SELECT count(*)=0, 'pagos con esa referencia: '||count(*) FROM pago WHERE referencia='REC-A-3001'$$);
CALL pruebas.ejecutar('A-P03-12','cargo','AC-G06-P03-02','Liquidar el hospedaje de Emily (3 noches × 47 000)',
 $$SELECT fn_p03_liquidar_hospedaje(pruebas.v('e_emily'))$$, NULL, '1');
CALL pruebas.neg_a('A-P03-13','pago_cargo','AC-G06-P03-03','Pago de la estancia 3 aplicado a un cargo de la estancia de Emily (contexto ajeno)',
 $$SELECT fn_p03_registrar_pago(3, 1000, '2026-12-04', 'efectivo', 'REC-A-3002',
   jsonb_build_array(jsonb_build_object('cargo',(SELECT id_cargo FROM cargo WHERE id_estancia=pruebas.v('e_emily') AND tipo='hospedaje'),'monto',1000)))$$, 'HM001','[C-11]', NULL,
 $$SELECT count(*)=0, 'pagos con esa referencia: '||count(*) FROM pago WHERE referencia='REC-A-3002'$$);
CALL pruebas.neg_a('A-P03-14','pago, pago_cargo','AC-G06-P03-04 (atomicidad)','Pago compuesto: 1.ª aplicación válida (cargo 7) + 2.ª de otro contexto → no queda pago ni aplicación parcial',
 $$SELECT fn_p03_registrar_pago(3, 9500, '2026-12-04', 'efectivo', 'REC-A-3003',
   jsonb_build_array(jsonb_build_object('cargo',7,'monto',8500), jsonb_build_object('cargo',(SELECT id_cargo FROM cargo WHERE id_estancia=pruebas.v('e_emily') AND tipo='hospedaje'),'monto',1000)))$$, 'HM001','[C-11]', NULL,
 $$SELECT (SELECT count(*) FROM pago WHERE referencia='REC-A-3003')=0 AND (SELECT aplicado FROM v_cargos WHERE id_cargo=7)=0,
          'pagos REC-A-3003: '||(SELECT count(*) FROM pago WHERE referencia='REC-A-3003')||'; aplicado al cargo 7: '||(SELECT aplicado FROM v_cargos WHERE id_cargo=7)$$, 'atomicidad');

-- V · Pagos de huéspedes, ajuste autorizado y residuo mínimo ----------------------------------
CALL pruebas.ejecutar('A-P03-15','pago','AC-G06-P03-01','Ricardo paga su mitad de la cena (8 500)',
 $$SELECT fn_p03_registrar_pago(3, 8500, '2026-12-04', 'efectivo', 'REC-A-3004', '[{"cargo":7,"monto":8500}]')$$, 'p_ricardo');
CALL pruebas.ejecutar('A-P03-16','pago','AC-G06-P03-01','Andrés paga su mitad de la cena corregida (8 500)',
 $$SELECT fn_p03_registrar_pago(3, 8500, '2026-12-04', 'tarjeta', 'AUTH-A-3005', '[{"cargo":11,"monto":8500}]')$$, 'p_andres');
CALL pruebas.ejecutar('A-P03-17','cargo','AC-G06-P03-01','Descuento AUTORIZADO de 1 000 a Pablo (ajuste válido, no es un pago)',
 $$SELECT fn_p03_registrar_descuento(3, 1000, 'Gerencia de recepción', 10, NULL, '2026-12-04 10:30')$$, 'c_desc');
CALL pruebas.ejecutar('A-P03-18','pago','AC-G06-P03-01','Pablo paga 7 999,99 de su lavandería (8 000 tras el descuento)',
 $$SELECT fn_p03_registrar_pago(3, 7999.99, '2026-12-04', 'efectivo', 'REC-A-3006',
   jsonb_build_array(jsonb_build_object('cargo',(SELECT id_cargo FROM cargo WHERE id_estancia=3 AND id_persona_pagadora=10 AND tipo='servicio' AND estado='vigente'),'monto',7999.99)))$$, 'p_pablo1');
CALL pruebas.neg_a('A-P03-19','estancia','AC-G06-P03-04','Frontera: cerrar con un residuo de 0,01 (unidad mínima declarada)',
 $$SELECT fn_p03_cerrar_estancia(3)$$, 'HM004','[C-41]', NULL,
 $$SELECT estado='abierta' AND fn_saldo_estancia(3)=0.01, 'estado: '||estado||'; saldo '||fn_saldo_estancia(3) FROM estancia WHERE id_estancia=3$$, 'frontera');
CALL pruebas.ejecutar('A-P03-20','pago','AC-G06-P03-01','Pablo paga el 0,01 restante',
 $$SELECT fn_p03_registrar_pago(3, 0.01, '2026-12-04', 'efectivo', 'REC-A-3007',
   jsonb_build_array(jsonb_build_object('cargo',(SELECT id_cargo FROM cargo WHERE id_estancia=3 AND id_persona_pagadora=10 AND tipo='servicio' AND estado='vigente'),'monto',0.01)))$$, 'p_pablo2');
CALL pruebas.ejecutar('A-P03-21','estancia','AC-G06-P03-04','Cerrar la estancia 3 con liquidación exacta (saldo 0,00)',
 $$SELECT fn_p03_cerrar_estancia(3)::text$$, NULL, '0.00');
CALL pruebas.comprobar('A-P03-22','estancia, cargo, pago_cargo','AC-G06-P03-04','Lectura posterior: estancia cerrada, saldo 0,00 verificable por responsable y por cargos − descuentos − aplicaciones', 'A-P03-21',
 $$SELECT s.estado='cerrada' AND s.saldo=0 AND s.habitaciones_ocupadas=0 AND s.consumos_pendientes=0 AND s.ocupaciones_sin_liquidar=0
          AND NOT EXISTS (SELECT 1 FROM v_saldo_responsable WHERE id_estancia=3 AND saldo<>0)
          AND (SELECT sum(monto) FILTER (WHERE tipo<>'descuento') - sum(monto) FILTER (WHERE tipo='descuento') - sum(aplicado) FROM v_cargos WHERE id_estancia=3 AND estado='vigente')=0,
          s.estado||'; saldo '||s.saldo||' | '||(SELECT string_agg(responsable||' '||saldo, '; ' ORDER BY responsable) FROM v_saldo_responsable WHERE id_estancia=3)
     FROM v_saldo_estancia s WHERE s.id_estancia=3$$,
 'cerrada, 0,00 para todos los responsables');
CALL pruebas.neg_a('A-P03-23','pago','RN-21','Registrar un pago en la estancia ya cerrada',
 $$SELECT fn_p03_registrar_pago(3, 10, '2026-12-05', 'efectivo', 'REC-A-3008', '[{"cargo":7,"monto":10}]')$$, 'HM002','[RN-21]');

-- V · Adelanto aplicado una sola vez; salida física con deuda ≠ cierre ------------------------
CALL pruebas.comprobar('A-P03-24','estancia','AC-G06-P03-04','Emily ya entregó la habitación pero debe 141 000: sigue ABIERTA (pendiente de cierre)', 'A-P02-25, A-P03-12',
 $$SELECT estado='abierta' AND fecha_salida_real IS NOT NULL AND saldo=141000, estado||'; salida real '||fecha_salida_real||'; saldo '||saldo FROM v_saldo_estancia WHERE id_estancia=pruebas.v('e_emily')$$,
 'abierta con saldo 141 000');
CALL pruebas.neg_a('A-P03-25','estancia','AC-G06-P03-03','Cerrar la estancia de Emily con saldo pendiente',
 $$SELECT fn_p03_cerrar_estancia(pruebas.v('e_emily'))$$, 'HM004','[C-41]', NULL,
 $$SELECT estado='abierta', 'estado: '||estado FROM estancia WHERE id_estancia=pruebas.v('e_emily')$$);
CALL pruebas.ejecutar('A-P03-26','pago_cargo','AC-G06-P03-01','Aplicar el adelanto PARCIAL (47 000) de la reservación 10 a su hospedaje',
 $$SELECT fn_p03_aplicar_pago(8, jsonb_build_array(jsonb_build_object('cargo',(SELECT id_cargo FROM cargo WHERE id_estancia=pruebas.v('e_emily') AND tipo='hospedaje'),'monto',47000)))::text$$, NULL, '47000.00');
CALL pruebas.neg_a('A-P03-27','pago_cargo','AC-G06-P03-01','Reintento de la aplicación del adelanto: no se cuenta dos veces',
 $$SELECT fn_p03_aplicar_pago(8, jsonb_build_array(jsonb_build_object('cargo',(SELECT id_cargo FROM cargo WHERE id_estancia=pruebas.v('e_emily') AND tipo='hospedaje'),'monto',47000)))$$, 'HM005','[RN-20]', NULL,
 $$SELECT aplicado=47000 AND fn_saldo_estancia(pruebas.v('e_emily'))=94000, 'adelanto aplicado: '||aplicado||'; saldo '||fn_saldo_estancia(pruebas.v('e_emily')) FROM v_distribucion_pagos WHERE id_pago=8$$);
CALL pruebas.ejecutar('A-P03-28','pago','AC-G06-P03-01','Emily paga los 94 000 restantes',
 $$SELECT fn_p03_registrar_pago(pruebas.v('e_emily'), 94000, '2026-12-04', 'tarjeta', 'AUTH-A-3009',
   jsonb_build_array(jsonb_build_object('cargo',(SELECT id_cargo FROM cargo WHERE id_estancia=pruebas.v('e_emily') AND tipo='hospedaje'),'monto',94000)))$$, 'p_emily');
CALL pruebas.ejecutar('A-P03-29','estancia','AC-G06-P03-04','Cerrar la estancia de Emily',
 $$SELECT fn_p03_cerrar_estancia(pruebas.v('e_emily'))::text$$, NULL, '0.00');
CALL pruebas.comprobar('A-P03-30','pago_cargo, v_adelantos','AC-G06-P03-01','Lectura posterior: 141 000 = adelanto 47 000 (una vez) + pago 94 000; estancia cerrada', 'A-P03-29',
 $$SELECT c.aplicado=141000 AND a.adelanto_aplicado_a_cargos=47000 AND a.adelanto_recibido=47000
          AND (SELECT estado FROM estancia WHERE id_estancia=pruebas.v('e_emily'))='cerrada',
          'cargo '||c.monto||' cubierto con '||c.aplicado||' (adelanto aplicado '||a.adelanto_aplicado_a_cargos||' de '||a.adelanto_recibido||' recibido)'
     FROM v_cargos c, v_adelantos a WHERE c.id_estancia=pruebas.v('e_emily') AND c.tipo='hospedaje' AND a.id_reservacion=10$$,
 'adelanto contado una sola vez');

-- I · Saldo cero NO basta: habitación ocupada, consumo pendiente u hospedaje sin liquidar ------
CALL pruebas.neg_a('A-P03-31','estancia','AC-G06-P03-03','Saldo 0 pero con habitaciones ocupadas (1.ª estancia de la reservación 8)',
 $$SELECT fn_p03_cerrar_estancia(pruebas.v('e_r8a'))$$, 'HM002','habitaciones ocupadas', NULL,
 $$SELECT estado='abierta' AND fn_saldo_estancia(id_estancia)=0, 'estado: '||estado||'; saldo '||fn_saldo_estancia(id_estancia) FROM estancia WHERE id_estancia=pruebas.v('e_r8a')$$);
CALL pruebas.ejecutar('A-P03-32','cargo','AC-G06-P03-02','Liquidar la estancia de Rodrigo (1 noche × 50 000)', $$SELECT fn_p03_liquidar_hospedaje(pruebas.v('e_walkin'))$$, NULL, '1');
CALL pruebas.ejecutar('A-P03-33','pago','AC-G06-P03-01','Rodrigo paga 50 000',
 $$SELECT fn_p03_registrar_pago(pruebas.v('e_walkin'), 50000, '2026-12-02', 'efectivo', 'REC-A-3010',
   jsonb_build_array(jsonb_build_object('cargo',(SELECT id_cargo FROM cargo WHERE id_estancia=pruebas.v('e_walkin') AND tipo='hospedaje'),'monto',50000)))$$, 'pago_rodrigo');
RESET ROLE;   -- el registro de consumos es preparación (no es proceso asignado)
CALL pruebas.neg_a('A-P03-34','estancia','AC-G06-P03-03','Saldo 0 pero con un consumo pendiente de revisión (preparado para la prueba)',
 $$SELECT fn_p03_cerrar_estancia(pruebas.v('e_walkin'))$$, 'HM002','pendientes de revisión',
 $$INSERT INTO consumo(id_servicio,id_estancia,numero_habitacion,id_persona_solicitante,fecha_hora,cantidad,precio_aplicado) VALUES (3,pruebas.v('e_walkin'),103,pruebas.v('p_rodrigo'),'2026-12-01 20:00',1,3000)$$,
 $$SELECT estado='abierta', 'estado: '||estado FROM estancia WHERE id_estancia=pruebas.v('e_walkin')$$);
SET ROLE hotel_operador;
CALL pruebas.ejecutar('A-P03-35','estancia','AC-G06-P03-04','Cerrar la estancia de Rodrigo (saldo 0, sin pendientes)', $$SELECT fn_p03_cerrar_estancia(pruebas.v('e_walkin'))::text$$, NULL, '0.00');
CALL pruebas.ejecutar('A-P03-36','ocupacion_habitacion','AC-G06-P02-02','La 1.ª estancia de la reservación 8 entrega sus habitaciones el 14 dic',
 $$SELECT fn_p02_registrar_salida(pruebas.v('e_r8a'), '2026-12-14 10:00')$$, NULL, '2');
CALL pruebas.neg_a('A-P03-37','estancia','C-46','Saldo 0 sin cargos porque el hospedaje NO se liquidó: no se cierra',
 $$SELECT fn_p03_cerrar_estancia(pruebas.v('e_r8a'))$$, 'HM006','[C-46]', NULL,
 $$SELECT estado='abierta', 'estado: '||estado||'; saldo '||fn_saldo_estancia(id_estancia) FROM estancia WHERE id_estancia=pruebas.v('e_r8a')$$);

RESET ROLE;
\echo 'Pruebas de aceptación terminadas.'
