-- =============================================================================
-- Proyecto 2 · Grupo 6 · Hotel Mirador del Valle
-- 04_datos.sql — Datos de prueba (PREPARACIÓN)
--
-- PROCEDENCIA: todo lo que carga este archivo es PREPARACIÓN: catálogos y hechos
-- previos («antecedentes») que existen antes de ejecutar los procesos evaluados.
-- Nada de lo que aquí se carga es resultado de una operación evaluada: los procesos
-- se ejecutan después (05_procesos / pruebas) y sus efectos se comprueban aparte.
--
-- Todos los datos son FICTICIOS (nombres, documentos, correos, referencias).
-- Reutiliza las personas, empresas, categorías y planes de Lab03 (02_datos.sql),
-- adaptados al modelo completo (ver Control_de_Cambios.md, L-10).
--
-- FECHA DE REFERENCIA DEL CONJUNTO: martes 2026-12-01, 10:00 («hoy» para los datos).
--   * Lo anterior a esa fecha está resuelto (estancias cerradas, cancelaciones,
--     no presentaciones).
--   * Lo posterior está pendiente (reservaciones futuras, una llegada para hoy).
-- Las fechas son fijas: los resultados no dependen del día en que se ejecute.
--
-- Los antecedentes se cargan RESPETANDO las reglas: los triggers de 02_reglas.sql
-- están activos, así que cada hecho previo sigue las transiciones válidas (p. ej. una
-- reservación cancelada se inserta confirmada y luego se cancela con su historial).
--
-- Cada bloque BEGIN … COMMIT es un antecedente coherente; las reglas diferidas
-- (al menos un huésped, adulto responsable, historial, …) se comprueban en su COMMIT.
-- =============================================================================
\set ON_ERROR_STOP on
SET search_path TO hotel, public;

-- =============================================================================
-- A. CATÁLOGOS
-- =============================================================================
BEGIN;

-- Categorías (Lab03)
INSERT INTO categoria_habitacion (id_categoria, nombre, descripcion, capacidad_habitual) VALUES
 (1, 'Estándar', 'Una cama doble, baño privado',                2),
 (2, 'Familiar', 'Dos camas dobles y espacio de sala',          4),
 (3, 'Suite',    'Dormitorio con sala independiente y terraza', 3);

-- Habitaciones: 9 en tres pisos. Cubren las tres categorías, capacidades distintas
-- de la habitual (104, 203) y las condiciones operativas no derivables (C-14).
INSERT INTO habitacion (numero_habitacion, piso, capacidad_maxima, condicion_operativa, id_categoria) VALUES
 (101, 1, 2, 'disponible',        1),
 (102, 1, 2, 'disponible',        1),
 (103, 1, 2, 'en limpieza',       1),
 (104, 1, 3, 'disponible',        1),   -- cama adicional: capacidad mayor que la habitual
 (201, 2, 4, 'disponible',        2),
 (202, 2, 4, 'disponible',        2),
 (203, 2, 5, 'disponible',        2),
 (301, 3, 3, 'disponible',        3),
 (302, 3, 3, 'fuera de servicio', 3);

-- Características particulares (RN-09)
INSERT INTO caracteristica_habitacion (numero_habitacion, descripcion_caracteristica) VALUES
 (103, 'accesible para silla de ruedas'),
 (104, 'cama adicional'),
 (203, 'accesible para silla de ruedas'),
 (203, 'cama adicional'),
 (301, 'vista al valle');

-- Planes (Lab03 + plan 4)
-- C-40: cada plan define su política de adelanto (% del total pactado). Los textos de
-- cancelación (48 h, 24 h) son condiciones ofrecidas que se copian al pactar; no son
-- una política universal del hotel (anexo G06-P01, L-02).
INSERT INTO plan_tarifario (id_plan, nombre, condiciones, vigencia_inicio, vigencia_fin, porcentaje_adelanto) VALUES
 (1, 'Plan Básico',             'Solo hospedaje; sin adelanto; cancelación sin costo hasta 48 horas antes de la llegada', '2026-01-01', '2026-12-31',   0),
 (2, 'Plan Desayuno Incluido',  'Incluye desayuno buffet; adelanto del 20 %; cancelación sin costo hasta 48 horas antes de la llegada', '2026-01-01', '2026-12-31',  20),
 (3, 'Plan Pago Anticipado',    'Pago anticipado del 100 %; el adelanto no se reembolsa dentro de las 48 horas previas a la llegada', '2026-03-01', NULL, 100),
 (4, 'Plan Familiar Flexible',  'Incluye desayuno buffet y 2 kg de lavandería; adelanto del 30 %; cancelación flexible hasta 24 horas antes', '2026-06-01', NULL,  30);

-- Empresas (Lab03 + cédula jurídica, C-19)
INSERT INTO empresa (id_empresa, cedula_juridica, nombre, medio_contacto) VALUES
 (1, '3-101-123456', 'Cafetalera del Norte S.A.',  'reservas@cafetaleranorte.example'),
 (2, '3-102-654321', 'Constructora Altura S.R.L.', 'compras@altura.example');

-- Tarifas (RN-23). Temporadas: baja 2026-05-01..2026-11-30; alta desde 2026-12-01.
-- T15 y T16 son la MISMA combinación en periodos distintos (C-01).
-- T6–T8 son tarifas de convenio de la empresa 1.
INSERT INTO tarifa (id_tarifa, id_plan, id_categoria, temporada, cantidad_ocupantes, id_empresa_convenio, precio, vigencia_inicio, vigencia_fin) VALUES
 ( 1, 1, 1, 'baja', 1, NULL,  45000, '2026-05-01', '2026-11-30'),
 ( 2, 1, 1, 'baja', 2, NULL,  50000, '2026-05-01', '2026-11-30'),
 ( 3, 1, 1, 'alta', 1, NULL,  50000, '2026-12-01', '2026-12-31'),
 ( 4, 1, 1, 'alta', 2, NULL,  55000, '2026-12-01', '2026-12-31'),
 ( 5, 1, 2, 'baja', 2, NULL,  70000, '2026-05-01', '2026-11-30'),
 ( 6, 1, 1, 'baja', 2, 1,     48000, '2026-05-01', '2026-11-30'),
 ( 7, 1, 1, 'alta', 2, 1,     52000, '2026-12-01', '2026-12-31'),
 ( 8, 1, 2, 'baja', 2, 1,     65000, '2026-05-01', '2026-11-30'),
 ( 9, 2, 2, 'baja', 3, NULL,  80000, '2026-05-01', '2026-11-30'),
 (10, 2, 2, 'alta', 4, NULL,  85000, '2026-12-01', '2026-12-31'),
 (11, 2, 1, 'alta', 2, NULL,  62000, '2026-12-01', '2026-12-31'),
 (12, 3, 3, 'alta', 1, NULL, 120000, '2026-12-01', '2027-04-30'),
 (13, 3, 1, 'alta', 1, NULL,  47000, '2026-12-01', '2027-04-30'),
 (14, 3, 1, 'baja', 2, NULL,  55000, '2026-05-01', '2026-11-30'),
 (15, 4, 2, 'alta', 4, NULL,  95000, '2026-12-01', '2027-04-30'),
 (16, 4, 2, 'alta', 4, NULL,  99000, '2027-12-01', '2028-04-30'),
 (17, 2, 1, 'baja', 2, NULL,  60000, '2026-05-01', '2026-11-30');

-- Servicios (C-25: precio de catálogo; C-26: alquiler de sala)
INSERT INTO servicio (id_servicio, nombre, descripcion, unidad_cobro, tipo_concepto, precio_unitario, vigencia_inicio, vigencia_fin) VALUES
 (1, 'Cena a la carta',          'Plato fuerte en el restaurante',     'por unidad',  'restaurante',    8500, '2026-01-01', NULL),
 (2, 'Desayuno buffet',          'Desayuno buffet por persona',        'por persona', 'restaurante',    6000, '2026-01-01', NULL),
 (3, 'Lavandería',               'Lavado y secado por kilo',           'por kilo',    'lavanderia',     3000, '2026-01-01', NULL),
 (4, 'Traslado al aeropuerto',   'Transporte privado hasta SJO',       'tarifa fija', 'transporte',    25000, '2026-01-01', NULL),
 (5, 'Alquiler de sala',         'Sala de reuniones para 12 personas', 'por hora',    'alquiler_sala', 20000, '2026-01-01', NULL),
 (6, 'Tour cafetalero (2025)',   'Servicio descontinuado',             'por persona', 'otro',          15000, '2025-01-01', '2025-12-31');

-- Servicios incluidos en planes (RN-22)
INSERT INTO plan_servicio (id_plan, id_servicio, cantidad_incluida) VALUES
 (2, 2, NULL),   -- desayuno sin límite
 (4, 2, NULL),   -- desayuno sin límite
 (4, 3, 2);      -- 2 kg de lavandería

COMMIT;

-- =============================================================================
-- B. PERSONAS Y CONTACTOS
-- =============================================================================
BEGIN;
INSERT INTO persona (id_persona, tipo_documento, numero_documento, nombre, apellido1, apellido2, fecha_nacimiento, nacionalidad) VALUES
 ( 1, 'cédula nacional', '1-0001-0001', 'Laura',   'Mora',       'Vega',   '1985-03-14', 'Costa Rica'),     -- Lab03
 ( 2, 'cédula nacional', '2-0002-0002', 'Carlos',  'Rojas',      'Solano', '1979-11-02', 'Costa Rica'),     -- Lab03
 ( 3, 'pasaporte',       'P-US-554433', 'Emily',   'Carter',     NULL,     '1990-07-21', 'Estados Unidos'), -- Lab03
 ( 4, 'DIMEX',           '1-8000-0004', 'Ana',     'Gómez',      'Castro', '1988-01-30', 'Nicaragua'),      -- Lab03
 ( 5, 'cédula nacional', '3-0005-0005', 'Jorge',   'Villalobos', 'Campos', '1995-05-09', 'Costa Rica'),     -- Lab03
 ( 6, 'pasaporte',       'P-ES-778899', 'Lucía',   'Fernández',  NULL,     '1982-09-17', 'España'),         -- Lab03
 ( 7, 'cédula nacional', '1-0007-0007', 'Mateo',   'Quesada',    'Brenes', '1992-06-01', 'Costa Rica'),
 ( 8, 'cédula nacional', '1-0008-0008', 'Diego',   'Arias',      'Mora',   '2016-04-10', 'Costa Rica'),     -- menor (hijo de Laura)
 ( 9, 'cédula nacional', '1-0009-0009', 'Sofía',   'Arias',      'Mora',   '2019-08-22', 'Costa Rica'),     -- menor (hija de Laura)
 (10, 'cédula nacional', '2-0010-0010', 'Pablo',   'Jiménez',    'Ureña',  '1987-02-11', 'Costa Rica'),     -- empleados de la empresa 1
 (11, 'cédula nacional', '2-0011-0011', 'Marta',   'Solís',      'Rojas',  '1990-12-03', 'Costa Rica'),
 (12, 'cédula nacional', '2-0012-0012', 'Ricardo', 'Brenes',     'Díaz',   '1975-07-19', 'Costa Rica'),
 (13, 'DIMEX',           '1-8000-0013', 'Elena',   'Vargas',     NULL,     '1983-05-25', 'Colombia'),
 (14, 'cédula nacional', '2-0014-0014', 'Andrés',  'Castro',     'León',   '1991-09-30', 'Costa Rica'),
 (15, 'cédula nacional', '2-0015-0015', 'Paula',   'Núñez',      'Arce',   '1994-03-08', 'Costa Rica'),
 (16, 'cédula nacional', '1-0016-0016', 'Tomás',   'Arias',      'Pérez',  '1983-11-15', 'Costa Rica'),     -- esposo de Laura
 (17, 'cédula nacional', '1-0017-0017', 'Valeria', 'Arias',      'Mora',   '2008-12-05', 'Costa Rica');     -- cumple 18 el 2026-12-05 (frontera RN-07)

-- RN-03: toda persona que es o será responsable tiene al menos un medio de contacto
INSERT INTO medio_contacto_persona (id_persona, tipo_contacto, valor) VALUES
 ( 1, 'correo',   'laura.mora@correo.example'),
 ( 1, 'telefono', '+506 8800-0001'),
 ( 2, 'telefono', '+506 8800-0002'),
 ( 3, 'correo',   'emily.carter@mail.example'),
 ( 4, 'telefono', '+505 8800-0004'),
 ( 5, 'correo',   'jorge.villalobos@correo.example'),
 ( 6, 'correo',   'lucia.fernandez@correo.example'),
 ( 7, 'telefono', '+506 8800-0007'),
 (12, 'correo',   'ricardo.brenes@cafetaleranorte.example');
COMMIT;

-- =============================================================================
-- C. BLOQUEOS (RN-10)
-- =============================================================================
INSERT INTO bloqueo (numero_habitacion, id_bloqueo, fecha_inicio, fecha_fin, motivo) VALUES
 (301, 1, '2026-11-20', '2026-11-22', 'Pintura de la terraza'),            -- pasado
 (202, 2, '2026-12-15', '2026-12-18', 'Mantenimiento de plomería');        -- futuro

-- =============================================================================
-- D. RESERVACIONES Y ESTANCIAS ANTERIORES A LA FECHA DE REFERENCIA
-- =============================================================================

-- D1. R1 · Laura · familia · 2026-10-10 a 10-13 · Familiar, Plan Desayuno
--     Antecedente completo: reservación → estancia E1 → consumos → cargos → pagos → cierre.
--     Desayuno incluido en el plan: el consumo se registra con precio aplicado 0 (C-39).
BEGIN;
INSERT INTO reservacion (id_reservacion, id_persona_responsable, fecha_solicitud, fecha_entrada_prevista,
                         fecha_salida_prevista, cantidad_huespedes, estado, adelanto_requerido)
VALUES (1, 1, '2026-09-01', '2026-10-10', '2026-10-13', 3, 'confirmada', 48000);   -- 20 % de 3 × 80 000
INSERT INTO detalle_reservacion (id_detalle, id_reservacion, id_categoria, id_plan, cantidad_ocupantes,
                                 cantidad_habitaciones, precio_pactado, condiciones_pactadas, porcentaje_adelanto_pactado)
VALUES (1, 1, 2, 2, 3, 1, 80000, 'Incluye desayuno buffet; adelanto del 20 %; cancelación sin costo hasta 48 horas antes de la llegada', 20);
INSERT INTO pago (id_pago, monto, fecha, medio, referencia, tipo, id_reservacion)
VALUES (1, 48000, '2026-09-02', 'tarjeta', 'AUTH-10001', 'adelanto', 1);

INSERT INTO estancia (id_estancia, id_reservacion, fecha_entrada_real, fecha_salida_prevista)
VALUES (1, 1, '2026-10-10 15:10', '2026-10-13');
INSERT INTO ocupacion_habitacion (id_estancia, id_ocupacion, numero_habitacion, id_detalle, fecha_desde)
VALUES (1, 1, 201, 1, '2026-10-10 15:10');
INSERT INTO huesped_ocupacion (id_estancia, id_ocupacion, id_persona, es_responsable_adulto) VALUES
 (1, 1, 1, TRUE), (1, 1, 8, FALSE), (1, 1, 9, FALSE);
UPDATE reservacion SET estado = 'convertida en estancia' WHERE id_reservacion = 1;

INSERT INTO consumo (id_consumo, id_servicio, id_estancia, numero_habitacion, id_persona_solicitante,
                     fecha_hora, cantidad, precio_aplicado, estado) VALUES
 (1, 2, 1, 201, 1, '2026-10-11 08:00', 3, 0,    'activo'),   -- desayuno incluido en el plan
 (2, 3, 1, 201, 1, '2026-10-12 09:30', 2, 3000, 'activo');   -- lavandería 2 kg
INSERT INTO cargo (id_cargo, id_estancia, tipo, monto, fecha_hora, id_ocupacion, noche_desde, noche_hasta, id_persona_pagadora)
VALUES (1, 1, 'hospedaje', 240000, '2026-10-13 11:00', 1, '2026-10-10', '2026-10-13', 1);   -- 3 noches × 80 000
INSERT INTO cargo (id_cargo, id_estancia, tipo, monto, fecha_hora, id_consumo, id_persona_pagadora)
VALUES (2, 1, 'servicio', 6000, '2026-10-12 09:30', 2, 1);
INSERT INTO pago (id_pago, monto, fecha, medio, referencia, tipo, id_estancia)
VALUES (2, 198000, '2026-10-13', 'tarjeta', 'AUTH-10002', 'pago', 1);
INSERT INTO pago_cargo (id_pago, id_cargo, monto_aplicado) VALUES
 (1, 1,  48000),     -- el adelanto se aplica al hospedaje (una sola vez)
 (2, 1, 192000),
 (2, 2,   6000);
UPDATE ocupacion_habitacion SET fecha_hasta = '2026-10-13 11:00' WHERE id_estancia = 1 AND id_ocupacion = 1;
UPDATE estancia SET estado = 'cerrada', fecha_salida_real = '2026-10-13 11:15' WHERE id_estancia = 1;
COMMIT;

-- D2. R4 · Emily · cancelada con 8 días de anticipación → decisión 'devolver' (Lab03 R4)
BEGIN;
INSERT INTO reservacion (id_reservacion, id_persona_responsable, fecha_solicitud, fecha_entrada_prevista,
                         fecha_salida_prevista, cantidad_huespedes, estado, adelanto_requerido)
VALUES (4, 3, '2026-08-15', '2026-09-20', '2026-09-22', 2, 'confirmada', 24000);   -- 20 % de 2 × 60 000
INSERT INTO detalle_reservacion (id_detalle, id_reservacion, id_categoria, id_plan, cantidad_ocupantes,
                                 cantidad_habitaciones, precio_pactado, condiciones_pactadas, porcentaje_adelanto_pactado)
VALUES (4, 4, 1, 2, 2, 1, 60000, 'Incluye desayuno buffet; adelanto del 20 %; cancelación sin costo hasta 48 horas antes de la llegada', 20);
INSERT INTO pago (id_pago, monto, fecha, medio, referencia, tipo, id_reservacion)
VALUES (3, 24000, '2026-08-16', 'tarjeta', 'AUTH-30003', 'adelanto', 4);
UPDATE reservacion SET estado = 'cancelada', decision_adelanto = 'devolver' WHERE id_reservacion = 4;
INSERT INTO modificacion_reservacion (id_reservacion, fecha_hora_modificacion, tipo_modificacion, solicitante,
                                      genero_cambio_precio, descripcion_cambio)
VALUES (4, '2026-09-12 09:00', 'cancelacion', 'Emily Carter', FALSE,
        'Cancelación con 8 días de anticipación; decisión sobre el adelanto: devolver');
COMMIT;

-- D3. R5 · Ana · cancelada con 1 día de anticipación → 'penalizar' (Lab03 R5)
--     El adelanto cubre el cargo de penalización (RN-15, RN-26).
BEGIN;
INSERT INTO reservacion (id_reservacion, id_persona_responsable, fecha_solicitud, fecha_entrada_prevista,
                         fecha_salida_prevista, cantidad_huespedes, estado, adelanto_requerido)
VALUES (5, 4, '2026-09-10', '2026-10-01', '2026-10-03', 2, 'confirmada', 110000);  -- 100 % de 2 × 55 000
INSERT INTO detalle_reservacion (id_detalle, id_reservacion, id_categoria, id_plan, cantidad_ocupantes,
                                 cantidad_habitaciones, precio_pactado, condiciones_pactadas, porcentaje_adelanto_pactado)
VALUES (5, 5, 1, 3, 2, 1, 55000, 'Pago anticipado del 100 %; el adelanto no se reembolsa dentro de las 48 horas previas a la llegada', 100);
INSERT INTO pago (id_pago, monto, fecha, medio, referencia, tipo, id_reservacion)
VALUES (4, 110000, '2026-09-11', 'tarjeta', 'AUTH-40004', 'adelanto', 5);
UPDATE reservacion SET estado = 'cancelada', decision_adelanto = 'penalizar' WHERE id_reservacion = 5;
INSERT INTO modificacion_reservacion (id_reservacion, fecha_hora_modificacion, tipo_modificacion, solicitante,
                                      genero_cambio_precio, descripcion_cambio)
VALUES (5, '2026-09-30 18:30', 'cancelacion', 'Ana Gómez Castro', FALSE,
        'Cancelación con 1 día de anticipación; decisión sobre el adelanto: penalizar');
INSERT INTO cargo (id_cargo, id_reservacion, tipo, monto, fecha_hora, id_persona_pagadora)
VALUES (3, 5, 'penalizacion', 110000, '2026-09-30 18:30', 4);
INSERT INTO pago_cargo (id_pago, id_cargo, monto_aplicado) VALUES (4, 3, 110000);
COMMIT;

-- D4. R7 · Lucía · no presentada → 'penalizar' (Lab03 R7; plan cambiado a Desayuno para que exija adelanto)
BEGIN;
INSERT INTO reservacion (id_reservacion, id_persona_responsable, fecha_solicitud, fecha_entrada_prevista,
                         fecha_salida_prevista, cantidad_huespedes, estado, adelanto_requerido)
VALUES (7, 6, '2026-09-05', '2026-10-15', '2026-10-17', 2, 'confirmada', 24000);   -- 20 % de 2 × 60 000
INSERT INTO detalle_reservacion (id_detalle, id_reservacion, id_categoria, id_plan, cantidad_ocupantes,
                                 cantidad_habitaciones, precio_pactado, condiciones_pactadas, porcentaje_adelanto_pactado)
VALUES (7, 7, 1, 2, 2, 1, 60000, 'Incluye desayuno buffet; adelanto del 20 %; cancelación sin costo hasta 48 horas antes de la llegada', 20);
INSERT INTO pago (id_pago, monto, fecha, medio, referencia, tipo, id_reservacion)
VALUES (5, 24000, '2026-09-06', 'transferencia', 'TRF-50005', 'adelanto', 7);
UPDATE reservacion SET estado = 'no presentada', decision_adelanto = 'penalizar' WHERE id_reservacion = 7;
INSERT INTO modificacion_reservacion (id_reservacion, fecha_hora_modificacion, tipo_modificacion, solicitante,
                                      genero_cambio_precio, descripcion_cambio)
VALUES (7, '2026-10-16 12:00', 'no presentacion', 'Recepción', FALSE,
        'La huésped no se presentó el 2026-10-15; se retiene el adelanto como penalización');
INSERT INTO cargo (id_cargo, id_reservacion, tipo, monto, fecha_hora, id_persona_pagadora)
VALUES (4, 7, 'penalizacion', 24000, '2026-10-16 12:00', 6);
INSERT INTO pago_cargo (id_pago, id_cargo, monto_aplicado) VALUES (5, 4, 24000);
COMMIT;

-- D5. E2 · Mateo · estancia SIN reservación (walk-in, RN-16) · 2026-11-20 a 11-22 · hab. 102
--     Condiciones propias de la ocupación: Plan Básico, tarifa T1 (C-13).
BEGIN;
INSERT INTO estancia (id_estancia, id_reservacion, fecha_entrada_real, fecha_salida_prevista)
VALUES (2, NULL, '2026-11-20 16:00', '2026-11-22');
INSERT INTO ocupacion_habitacion (id_estancia, id_ocupacion, numero_habitacion, id_plan, precio_noche, fecha_desde)
VALUES (2, 2, 102, 1, 45000, '2026-11-20 16:00');
INSERT INTO huesped_ocupacion (id_estancia, id_ocupacion, id_persona, es_responsable_adulto) VALUES (2, 2, 7, TRUE);
INSERT INTO cargo (id_cargo, id_estancia, tipo, monto, fecha_hora, id_ocupacion, noche_desde, noche_hasta, id_persona_pagadora)
VALUES (5, 2, 'hospedaje', 90000, '2026-11-22 10:00', 2, '2026-11-20', '2026-11-22', 7);
INSERT INTO pago (id_pago, monto, fecha, medio, referencia, tipo, id_estancia)
VALUES (6, 90000, '2026-11-22', 'efectivo', 'REC-0006', 'pago', 2);
INSERT INTO pago_cargo (id_pago, id_cargo, monto_aplicado) VALUES (6, 5, 90000);
UPDATE ocupacion_habitacion SET fecha_hasta = '2026-11-22 10:00' WHERE id_estancia = 2 AND id_ocupacion = 2;
UPDATE estancia SET estado = 'cerrada', fecha_salida_real = '2026-11-22 10:05' WHERE id_estancia = 2;
COMMIT;

-- =============================================================================
-- E. ESTANCIA ABIERTA A LA FECHA DE REFERENCIA
-- =============================================================================

-- E1. R3 · Cafetalera del Norte (empresa 1) · 6 huéspedes · 2026-11-28 a 12-03
--     Convenio (tarifas T6, T8). Antecedentes que cubren:
--       * sustitución de categoría: línea Estándar entregada en la Suite 301 (RN-12);
--       * cambio de habitación 101 → 102 con motivo y momento (RN-08, RN-18);
--       * autorización de la empresa: hospedaje 100 %, restaurante 50 % (RN-04);
--       * consumo dividido empresa/huésped (RN-19), corrección (C-09), anulación (RN-24)
--         y un consumo pendiente de revisión (RN-21: la estancia aún no puede cerrarse).
BEGIN;
INSERT INTO reservacion (id_reservacion, id_empresa_responsable, fecha_solicitud, fecha_entrada_prevista,
                         fecha_salida_prevista, cantidad_huespedes, estado)
VALUES (3, 1, '2026-09-25', '2026-11-28', '2026-12-03', 6, 'confirmada');
INSERT INTO detalle_reservacion (id_detalle, id_reservacion, id_categoria, id_plan, cantidad_ocupantes,
                                 cantidad_habitaciones, precio_pactado, condiciones_pactadas, porcentaje_adelanto_pactado) VALUES
 (31, 3, 1, 1, 2, 2, 48000, 'Solo hospedaje; sin adelanto; cancelación sin costo hasta 48 horas antes de la llegada', 0),
 (32, 3, 2, 1, 2, 1, 65000, 'Solo hospedaje; sin adelanto; cancelación sin costo hasta 48 horas antes de la llegada', 0);
INSERT INTO modificacion_reservacion (id_reservacion, fecha_hora_modificacion, tipo_modificacion, solicitante,
                                      genero_cambio_precio, descripcion_cambio)
VALUES (3, '2026-10-10 14:00', 'ocupacion', 'Cafetalera del Norte S.A.', FALSE,
        'Los huéspedes pasan de 5 a 6; caben en las habitaciones contratadas');
COMMIT;
-- (el cambio de 5 a 6 huéspedes es anterior a la carga: la fila ya nace con 6 y el
--  historial conserva el registro, como en Lab03)

BEGIN;
INSERT INTO estancia (id_estancia, id_reservacion, fecha_entrada_real, fecha_salida_prevista)
VALUES (3, 3, '2026-11-28 15:00', '2026-12-03');
INSERT INTO ocupacion_habitacion (id_estancia, id_ocupacion, numero_habitacion, id_detalle, fecha_desde) VALUES
 (3, 31, 101, 31, '2026-11-28 15:00'),     -- Estándar contratada, Estándar entregada
 (3, 32, 301, 31, '2026-11-28 15:00'),     -- Estándar contratada, SUITE entregada (sustitución)
 (3, 33, 201, 32, '2026-11-28 15:00');     -- Familiar contratada, Familiar entregada
INSERT INTO huesped_ocupacion (id_estancia, id_ocupacion, id_persona, es_responsable_adulto) VALUES
 (3, 31, 10, TRUE), (3, 31, 11, FALSE),
 (3, 32, 12, TRUE), (3, 32, 13, FALSE),
 (3, 33, 14, TRUE), (3, 33, 15, FALSE);
UPDATE reservacion SET estado = 'convertida en estancia' WHERE id_reservacion = 3;
INSERT INTO concepto_autorizado (id_concepto_autorizado, id_empresa, id_estancia, tipo_concepto, porcentaje_cobertura) VALUES
 (1, 1, 3, 'hospedaje',   100),
 (2, 1, 3, 'restaurante',  50);
COMMIT;

-- Cambio de habitación: 101 → 102 el 2026-11-30 a las 14:00
BEGIN;
UPDATE ocupacion_habitacion SET fecha_hasta = '2026-11-30 14:00' WHERE id_estancia = 3 AND id_ocupacion = 31;
INSERT INTO ocupacion_habitacion (id_estancia, id_ocupacion, numero_habitacion, id_detalle, fecha_desde,
                                  id_ocupacion_anterior, motivo_cambio)
VALUES (3, 34, 102, 31, '2026-11-30 14:00', 31, 'Falla del aire acondicionado en la 101');
INSERT INTO huesped_ocupacion (id_estancia, id_ocupacion, id_persona, es_responsable_adulto) VALUES
 (3, 34, 10, TRUE), (3, 34, 11, FALSE);
COMMIT;

-- Consumos de la estancia 3
BEGIN;
INSERT INTO consumo (id_consumo, id_servicio, id_estancia, numero_habitacion, id_persona_solicitante,
                     fecha_hora, cantidad, precio_aplicado, estado) VALUES
 (3, 1, 3, 301,  12, '2026-11-29 20:00', 2, 8500,  'activo'),                 -- cena: dividida 50/50
 (4, 4, 3, NULL, 12, '2026-11-28 16:00', 1, 25000, 'activo'),                 -- traslado (luego anulado)
 (5, 1, 3, 201,  14, '2026-11-30 13:00', 3, 8500,  'activo'),                 -- cena (luego corregida)
 (6, 3, 3, 101,  10, '2026-11-30 09:00', 3, 3000,  'pendiente de revision');  -- lavandería por revisar
-- RN-19: la empresa cubre 50 % del restaurante; el resto lo paga quien lo solicitó
INSERT INTO cargo (id_cargo, id_estancia, tipo, monto, fecha_hora, id_consumo, id_empresa_pagadora, id_persona_pagadora) VALUES
 (6, 3, 'servicio', 8500,  '2026-11-29 20:00', 3, 1,    NULL),
 (7, 3, 'servicio', 8500,  '2026-11-29 20:00', 3, NULL, 12),
 (8, 3, 'servicio', 12750, '2026-11-30 13:00', 5, 1,    NULL),
 (9, 3, 'servicio', 12750, '2026-11-30 13:00', 5, NULL, 14);
COMMIT;

-- Anulación del traslado (RN-24: motivo y responsable)
UPDATE consumo SET estado = 'anulado', motivo_anulacion = 'El traslado fue una cortesía del hotel',
                   responsable_anulacion = 'Recepción - M. Vargas'
 WHERE id_consumo = 4;

-- Corrección de la cena 5: eran 2 platos, no 3 (C-09: se conserva el original)
BEGIN;
UPDATE cargo SET estado = 'anulado', motivo_anulacion = 'Consumo corregido (eran 2 platos)',
                 responsable_anulacion = 'Restaurante - J. Solano'
 WHERE id_consumo = 5;
UPDATE consumo SET estado = 'corregido', motivo_anulacion = 'Se registraron 3 platos en lugar de 2',
                   responsable_anulacion = 'Restaurante - J. Solano'
 WHERE id_consumo = 5;
INSERT INTO consumo (id_consumo, id_servicio, id_estancia, numero_habitacion, id_persona_solicitante,
                     fecha_hora, cantidad, precio_aplicado, estado, id_consumo_corregido)
VALUES (7, 1, 3, 201, 14, '2026-11-30 13:00', 2, 8500, 'activo', 5);
INSERT INTO cargo (id_cargo, id_estancia, tipo, monto, fecha_hora, id_consumo, id_empresa_pagadora, id_persona_pagadora) VALUES
 (10, 3, 'servicio', 8500, '2026-11-30 13:00', 7, 1,    NULL),
 (11, 3, 'servicio', 8500, '2026-11-30 13:00', 7, NULL, 14);
COMMIT;

-- =============================================================================
-- F. RESERVACIONES FUTURAS (pendientes a la fecha de referencia)
-- =============================================================================

-- F1. R2 · Carlos · 2026-12-05 a 12-09 · Estándar, Plan Básico (no exige adelanto).
--     Antecedente de modificación con cambio de precio (Lab03): la salida pasó del 8 al 9.
BEGIN;
INSERT INTO reservacion (id_reservacion, id_persona_responsable, fecha_solicitud, fecha_entrada_prevista,
                         fecha_salida_prevista, cantidad_huespedes, estado, adelanto_requerido)
VALUES (2, 2, '2026-09-20', '2026-12-05', '2026-12-08', 2, 'confirmada', 0);
INSERT INTO detalle_reservacion (id_detalle, id_reservacion, id_categoria, id_plan, cantidad_ocupantes,
                                 cantidad_habitaciones, precio_pactado, condiciones_pactadas, porcentaje_adelanto_pactado)
VALUES (2, 2, 1, 1, 2, 1, 55000, 'Solo hospedaje; sin adelanto; cancelación sin costo hasta 48 horas antes de la llegada', 0);
COMMIT;
BEGIN;
UPDATE reservacion SET fecha_salida_prevista = '2026-12-09' WHERE id_reservacion = 2;
INSERT INTO modificacion_reservacion (id_reservacion, fecha_hora_modificacion, tipo_modificacion, solicitante,
                                      genero_cambio_precio, diferencia_precio, descripcion_cambio)
VALUES (2, '2026-10-01 10:15', 'fechas', 'Carlos Rojas Solano', TRUE, 55000,
        'La salida pasa del 2026-12-08 al 2026-12-09 (una noche adicional)');
COMMIT;

-- F2. R6 · Jorge · SOLICITADA · exige adelanto y no lo ha pagado (candidata a vencer, Lab03 R6)
BEGIN;
INSERT INTO reservacion (id_reservacion, id_persona_responsable, fecha_solicitud, fecha_entrada_prevista,
                         fecha_salida_prevista, cantidad_huespedes, estado, adelanto_requerido)
VALUES (6, 5, '2026-10-01', '2026-12-20', '2026-12-23', 4, 'solicitada', 51000);   -- 20 % de 3 × 85 000
INSERT INTO detalle_reservacion (id_detalle, id_reservacion, id_categoria, id_plan, cantidad_ocupantes,
                                 cantidad_habitaciones, precio_pactado, condiciones_pactadas, porcentaje_adelanto_pactado)
VALUES (6, 6, 2, 2, 4, 1, 85000, 'Incluye desayuno buffet; adelanto del 20 %; cancelación sin costo hasta 48 horas antes de la llegada', 20);
COMMIT;

-- F3. R8 · Constructora Altura (empresa 2) · 2026-12-10 a 12-14 · 3 Estándar + 1 Suite
--     CONFIRMADA y SIN habitaciones asignadas (necesidad: pendientes de asignación).
BEGIN;
INSERT INTO reservacion (id_reservacion, id_empresa_responsable, fecha_solicitud, fecha_entrada_prevista,
                         fecha_salida_prevista, cantidad_huespedes, estado, adelanto_requerido)
VALUES (8, 2, '2026-10-05', '2026-12-10', '2026-12-14', 4, 'confirmada', 480000);
-- adelanto requerido: línea Suite (Plan Pago Anticipado 100 %) = 4 noches × 120 000; la línea Estándar (Plan Básico) no exige
INSERT INTO detalle_reservacion (id_detalle, id_reservacion, id_categoria, id_plan, cantidad_ocupantes,
                                 cantidad_habitaciones, precio_pactado, condiciones_pactadas, porcentaje_adelanto_pactado) VALUES
 (81, 8, 1, 1, 1, 3,  50000, 'Solo hospedaje; sin adelanto; cancelación sin costo hasta 48 horas antes de la llegada', 0),
 (82, 8, 3, 3, 1, 1, 120000, 'Pago anticipado del 100 %; el adelanto no se reembolsa dentro de las 48 horas previas a la llegada', 100);
COMMIT;

-- F4. R9 · Laura · familia de 4 · 2026-12-20 a 12-27 · Familiar, Plan Familiar Flexible
--     Habitación ya asignada (203) antes de la llegada (C-05).
BEGIN;
INSERT INTO reservacion (id_reservacion, id_persona_responsable, fecha_solicitud, fecha_entrada_prevista,
                         fecha_salida_prevista, cantidad_huespedes, estado, adelanto_requerido)
VALUES (9, 1, '2026-11-15', '2026-12-20', '2026-12-27', 4, 'confirmada', 199500);   -- 30 % de 7 × 95 000 (pendiente)
INSERT INTO detalle_reservacion (id_detalle, id_reservacion, id_categoria, id_plan, cantidad_ocupantes,
                                 cantidad_habitaciones, precio_pactado, condiciones_pactadas, porcentaje_adelanto_pactado)
VALUES (9, 9, 2, 4, 4, 1, 95000, 'Incluye desayuno buffet y 2 kg de lavandería; adelanto del 30 %; cancelación flexible hasta 24 horas antes', 30);
COMMIT;
INSERT INTO asignacion_habitacion (id_asignacion, id_detalle, id_reservacion, numero_habitacion,
                                   fecha_desde, fecha_hasta, fecha_hora_registro)
VALUES (1, 9, 9, 203, '2026-12-20', '2026-12-27', '2026-11-30 16:00');

-- F5. R10 · Emily · LLEGA HOY 2026-12-01 a 12-04 · Estándar, Plan Pago Anticipado
--     Adelanto PARCIAL (47 000 de 141 000) y habitación asignada (104): lista para el check-in.
BEGIN;
INSERT INTO reservacion (id_reservacion, id_persona_responsable, fecha_solicitud, fecha_entrada_prevista,
                         fecha_salida_prevista, cantidad_huespedes, estado, adelanto_requerido)
VALUES (10, 3, '2026-11-10', '2026-12-01', '2026-12-04', 1, 'confirmada', 141000);  -- 100 % de 3 × 47 000
INSERT INTO detalle_reservacion (id_detalle, id_reservacion, id_categoria, id_plan, cantidad_ocupantes,
                                 cantidad_habitaciones, precio_pactado, condiciones_pactadas, porcentaje_adelanto_pactado)
VALUES (10, 10, 1, 3, 1, 1, 47000, 'Pago anticipado del 100 %; el adelanto no se reembolsa dentro de las 48 horas previas a la llegada', 100);
INSERT INTO pago (id_pago, monto, fecha, medio, referencia, tipo, id_reservacion)
VALUES (8, 47000, '2026-11-15', 'tarjeta', 'AUTH-80008', 'adelanto', 10);
COMMIT;
INSERT INTO asignacion_habitacion (id_asignacion, id_detalle, id_reservacion, numero_habitacion,
                                   fecha_desde, fecha_hasta, fecha_hora_registro)
VALUES (2, 10, 10, 104, '2026-12-01', '2026-12-04', '2026-11-30 16:05');

-- =============================================================================
-- G. SINCRONIZAR IDENTIDADES (E-01)
-- Las claves se insertaron explícitamente para que las pruebas puedan citarlas;
-- se avanzan todas las secuencias para que los INSERT posteriores sin id no choquen.
-- =============================================================================
DO $$
DECLARE c RECORD; v_max BIGINT;
BEGIN
    FOR c IN SELECT table_name, column_name
               FROM information_schema.columns
              WHERE table_schema = 'hotel' AND is_identity = 'YES' LOOP
        EXECUTE format('SELECT max(%I) FROM hotel.%I', c.column_name, c.table_name) INTO v_max;
        PERFORM setval(pg_get_serial_sequence(format('hotel.%I', c.table_name), c.column_name),
                       COALESCE(v_max, 0) + 1, false);
    END LOOP;
END $$;

\echo 'Datos de prueba cargados.'
