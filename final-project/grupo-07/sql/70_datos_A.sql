\encoding UTF8
-- =====================================================================
-- Segunda entrega · Grupo 07 · Eventos Nexo
-- 70_datos_A.sql · Persona A · datos ficticios (sin datos personales reales)
-- Requiere: 60_datos_catalogo_B.sql (espacios 1-3, áreas 1/1 y 1/2,
--   servicios 1-5, ofertas 1-3; ver modelo/Decisiones.md).
--
-- Procedencia de cada bloque:
--   [PREP]   preparación directa de hechos de procesos NO asignados o de
--            antecedentes (clientes, solicitudes, alternativas, cargos…).
--   [OP-P01] eventos de fondo creados EJECUTANDO las operaciones de P01.
--            No son las evidencias de aceptación de P01: esas se ejecutan
--            en pruebas/A_P01_aceptacion.sql sobre solicitudes propias.
--   [OP-L3]  pagos registrados con la operación reutilizada de Lab03.
--
-- Eventos de fondo (los usa también la Persona B en P02/P03):
--   E1 = solicitud 1 (boda, cliente persona, Finca El Roble, 2026-12-12)
--   E2 = solicitud 2 (empresarial, organización, Salón Arenal ala norte,
--        2026-12-05)
--   E3 = solicitud 4 (comunitario, organización, Finca El Roble, 2026-12-20)
--   Solicitud 3 queda en evaluación, con una propuesta sin confirmar.
-- =====================================================================

BEGIN;

-- [PREP] Personas: clientes, contactos y personal de Eventos Nexo
INSERT INTO persona (id_persona, identificacion, nombre_completo) VALUES
    ( 1, '1-1111-0001', 'Ana Rojas Mora'),          -- cliente persona (C1)
    ( 2, '2-0745-0312', 'Luis Vargas Solís'),       -- cliente persona (C2)
    ( 3, '4-0222-0456', 'María Jiménez Castro'),    -- contacto vigente de C3
    ( 4, '1-0987-0654', 'Carlos Méndez Arias'),     -- cliente persona (C4)
    ( 5, '2-0555-0777', 'Sofía Alfaro Quesada'),    -- personal: coordinadora
    ( 6, '3-0333-0999', 'Diego Chaves Rojas'),      -- contacto VENCIDO de C3
    ( 7, '5-0111-0222', 'Valeria Solano Pérez'),    -- sin relación con clientes
    ( 8, '6-0444-0555', 'Jorge Ulate Mora'),        -- personal: logística
    ( 9, '7-0123-0987', 'Daniela Brenes Soto'),     -- contacto vigente de C5
    (10, '1-0765-0432', 'Andrés Vega Rojas');       -- personal: técnico

-- [PREP] Clientes: tres personas y dos organizaciones
INSERT INTO cliente (id_cliente, tipo_cliente, id_persona, identificacion_juridica, razon_social) VALUES
    (1, 'Persona',      1,    NULL,           NULL),
    (2, 'Persona',      2,    NULL,           NULL),
    (3, 'Organización', NULL, '3-101-456789', 'Café del Valle S.A.'),
    (4, 'Persona',      4,    NULL,           NULL),
    (5, 'Organización', NULL, '3-102-778899', 'Cooperativa Agrícola Norte R.L.');

-- [PREP] Medios de contacto de personas y de organizaciones
INSERT INTO medio_contacto (id_persona, id_cliente, tipo_medio, valor) VALUES
    (1,    NULL, 'teléfono', '8811-2233'),
    (1,    NULL, 'correo',   'ana.rojas@correo.test'),
    (3,    NULL, 'WhatsApp', '8899-0011'),
    (NULL, 3,    'correo',   'eventos@cafedelvalle.test'),
    (NULL, 5,    'teléfono', '2460-1122');

-- [PREP] Contactos designados por las organizaciones, con vigencia
INSERT INTO contacto_cliente (id_cliente, id_persona, fecha_desde, fecha_hasta) VALUES
    (3, 3, '2026-01-01', NULL),           -- vigente
    (3, 6, '2025-01-01', '2025-12-31'),   -- vencido
    (5, 9, '2026-06-01', NULL);           -- vigente

-- [PREP] Solicitudes y alternativas (antecedentes de P01)
INSERT INTO solicitud (id_solicitud, id_cliente, fecha_solicitud, tipo_evento, fecha_desde, fecha_hasta,
                       horario_aproximado, asistentes_esperados, ubicacion_preferida, necesidades_conocidas) VALUES
    (1, 1, '2026-10-01', 'boda',        '2026-12-12', '2026-12-19', '17:00 a 24:00', 150, 'San Carlos', 'Menú vegetariano'),
    (2, 3, '2026-10-05', 'empresarial', '2026-12-05', '2026-12-05', '08:00 a 17:00',  90, NULL,         'Proyector'),
    (3, 2, '2026-11-02', 'familiar',    '2027-01-16', '2027-01-16', '18:00 a 23:00',  60, 'La Fortuna', NULL),
    (4, 5, '2026-10-20', 'comunitario', '2026-12-20', '2026-12-20', '09:00 a 15:00', 300, NULL,         'Tarima');

INSERT INTO alternativa_solicitud (id_alternativa, id_solicitud, fecha_desde, fecha_hasta, id_espacio, id_area) VALUES
    (1, 1, '2026-12-12', '2026-12-12', 2, NULL),   -- elegida para E1
    (2, 1, '2026-12-19', '2026-12-19', 1, NULL),
    (3, 2, '2026-12-05', '2026-12-05', 1, 1),      -- área independiente (espacio divisible); elegida para E2
    (4, 2, '2026-12-05', '2026-12-05', 3, NULL),
    (5, 3, '2027-01-16', '2027-01-16', 3, NULL),
    (6, 4, '2026-12-20', '2026-12-20', 2, NULL);   -- elegida para E3

SELECT setval(pg_get_serial_sequence('persona', 'id_persona'), 10);
SELECT setval(pg_get_serial_sequence('cliente', 'id_cliente'), 5);
SELECT setval(pg_get_serial_sequence('solicitud', 'id_solicitud'), 4);
SELECT setval(pg_get_serial_sequence('alternativa_solicitud', 'id_alternativa'), 6);

-- [OP-P01] Propuestas, decisiones y confirmaciones mediante las operaciones
DO $$
DECLARE v1 INTEGER; v2 INTEGER; v3 INTEGER; v4 INTEGER; e INTEGER;
BEGIN
    -- E1: versión 1, versión 2 (cambia cantidad de banquete), aceptación parcial
    CALL sp_crear_propuesta(1, '2026-10-10', '2026-11-30', 'Adelanto de 500 000 al confirmar',
        '[{"id_servicio":1,"cantidad":150,"precio":12000},
          {"id_servicio":2,"cantidad":1,"precio":450000,"condiciones":"Cobertura de 6 h"},
          {"id_servicio":4,"cantidad":15,"precio":25000}]', v1);
    CALL sp_derivar_version(v1, '2026-10-20', '2026-11-30', '[{"numero_linea":1,"cantidad":160}]', NULL, v2);
    CALL sp_decidir_componente(v2, 1, 'Aceptado',  1, '2026-10-25');
    CALL sp_decidir_componente(v2, 2, 'Aceptado',  1, '2026-10-25');
    CALL sp_decidir_componente(v2, 3, 'Rechazado', 1, '2026-10-25', 'Decorarán por su cuenta');
    CALL sp_confirmar_evento(v2, 1, 1, '2026-10-26', 500000, e);

    -- E2: organización; decide y confirma su contacto vigente (persona 3)
    CALL sp_crear_propuesta(2, '2026-10-12', '2026-11-15', 'Adelanto de 300 000',
        '[{"id_servicio":1,"cantidad":90,"precio":9500},
          {"id_servicio":3,"cantidad":1,"precio":350000},
          {"id_servicio":5,"cantidad":1,"precio":150000}]', v3);
    CALL sp_decidir_componente(v3, 1, 'Aceptado', 3, '2026-10-15');
    CALL sp_decidir_componente(v3, 2, 'Aceptado', 3, '2026-10-15');
    -- la línea 3 queda Pendiente: no genera compromiso
    CALL sp_confirmar_evento(v3, 3, 3, '2026-10-16', 300000, e);

    -- E3: cooperativa (contacto vigente persona 9)
    CALL sp_crear_propuesta(4, '2026-10-25', '2026-11-20', 'Adelanto de 200 000',
        '[{"id_servicio":3,"cantidad":1,"precio":300000},
          {"id_servicio":5,"cantidad":1,"precio":200000}]', v4);
    CALL sp_decidir_componente(v4, 1, 'Aceptado', 9, '2026-10-28');
    CALL sp_decidir_componente(v4, 2, 'Aceptado', 9, '2026-10-28');
    CALL sp_confirmar_evento(v4, 6, 9, '2026-10-29', 200000, e);

    -- Solicitud 3: propuesta emitida, sin decisiones
    CALL sp_crear_propuesta(3, '2026-11-05', '2026-12-20', 'Adelanto de 150 000',
        '[{"id_servicio":1,"cantidad":60,"precio":11000}]', v1);
END $$;

-- [PREP] Ajustes (proceso no asignado; solicitante para P03)
INSERT INTO ajuste_evento (id_evento, fecha_ajuste, descripcion, id_persona_solicita,
                           id_persona_aprueba, estado_ajuste, fecha_decision, motivo_decision) VALUES
    (1, '2026-11-02', 'Descuento por cambio de menú',            1, 1,    'Aprobado',   '2026-11-03', NULL),
    (2, '2026-11-04', 'Mover el almuerzo una hora más tarde',     3, NULL, 'Solicitado', NULL,         NULL),
    (2, '2026-11-05', 'Agregar un segundo proyector',             3, 3,    'Rechazado',  '2026-11-06', 'No hay equipo disponible');

-- [PREP] Contrataciones (proceso no asignado; condición previa de P03).
-- Servicios externos contratados: E1 fotografía (servicio_evento 2) y E2 sonido (servicio_evento 4)
INSERT INTO contratacion (id_servicio_evento, id_servicio, id_oferta, detalle_solicitado, condiciones_aceptadas,
                          precio_contratado, fecha_contratacion, estado_contratacion) VALUES
    (2, 2, 1, 'Fotografía 6 h',          'Entrega en 15 días', 400000, '2026-10-28', 'Confirmada'),
    (4, 3, 2, 'Sonido para conferencia', 'Montaje desde 7:00', 320000, '2026-10-20', 'Sustituida');
-- Sustitución de proveedor conservando el antecedente (misma oferta, nuevas condiciones)
INSERT INTO contratacion (id_servicio_evento, id_servicio, id_oferta, detalle_solicitado, condiciones_aceptadas,
                          precio_contratado, fecha_contratacion, estado_contratacion,
                          id_contratacion_anterior, motivo_sustitucion) VALUES
    (4, 3, 2, 'Sonido para conferencia', 'Montaje desde 6:30', 330000, '2026-10-30', 'Confirmada',
     2, 'Cambio de condiciones de montaje');

-- [PREP] Incidencia que no requiere responsable
INSERT INTO incidencia (id_evento, fase, momento, tipo_incidencia, descripcion)
VALUES (2, 'Ejecución', '2026-12-05 10:15', 'Observación del cliente', 'Solicitan más café en la pausa');

-- [PREP] Cargos (cobro reutilizado de Lab03; no es proceso asignado)
INSERT INTO cargo (id_evento, tipo_cargo, descripcion, monto, fecha_cargo, id_servicio_evento, id_ajuste,
                   justificacion, id_cliente_responsable, estado_cargo, id_persona_aprueba, fecha_aprobacion) VALUES
    (1, 'Componente',   'Banquete: 160 × 12 000', 1920000, '2026-10-26', 1,    NULL, NULL, 1, 'Aprobado', 5, '2026-10-26'),
    (1, 'Componente',   'Fotografía 6 h',          450000, '2026-10-26', 2,    NULL, NULL, 1, 'Aprobado', 5, '2026-10-26'),
    (1, 'Ajuste',       'Descuento por menú',      -60000, '2026-11-03', NULL, 1,    NULL, 1, 'Aprobado', 5, '2026-11-03'),
    (1, 'Penalización', 'Hora extra solicitada',    80000, '2026-11-03', NULL, NULL, 'Extensión de una hora', 1, 'Rechazado', NULL, NULL),
    (2, 'Componente',   'Almuerzo: 90 × 9 500',    855000, '2026-10-16', 3,    NULL, NULL, 3, 'Aprobado', 5, '2026-10-16'),
    (2, 'Componente',   'Sonido conferencia',      350000, '2026-10-16', 4,    NULL, NULL, 3, 'Aprobado', 5, '2026-10-16'),
    (3, 'Componente',   'Tarima con sonido',       300000, '2026-10-29', 5,    NULL, NULL, 5, 'Pendiente de aprobación', NULL, NULL);

COMMIT;

-- [OP-L3] Pagos con la operación reutilizada (reparte con el cursor)
CALL sp_registrar_pago(1, 500000, 'SINPE Móvil',   'SP-10001', TRUE,  '2026-10-27');
CALL sp_registrar_pago(1, 1500000, 'Transferencia', 'TR-55001', FALSE, '2026-11-20');
CALL sp_registrar_pago(2, 300000, 'Transferencia', 'TR-55120', TRUE,  '2026-10-17');
