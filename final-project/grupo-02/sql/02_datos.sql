-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Datos ficticios de preparacion.
-- Basados en los datos originales del Lab03.
-- No se precargan resultados de los procesos evaluados.


-- 1. CLIENTES

INSERT INTO cliente
(cliente_id, identificacion, nombre_razon_social, tipo_cliente)
VALUES
(101, 'FICT-P001', 'María Rojas', 'Persona'),
(102, 'FICT-P002', 'Carlos Méndez', 'Persona'),
(103, 'FICT-O003', 'Transportes del Valle S.A.', 'Organización'),
(104, 'FICT-P004', 'Ana Solís', 'Persona'),
(105, 'FICT-O005', 'Mensajería Central S.A.', 'Organización');


-- 2. CONTACTOS DE CLIENTES

INSERT INTO contacto_cliente
(cliente_id, tipo_contacto, valor_contacto, recibe_avisos)
VALUES
(101, 'Correo', 'maria@example.com', TRUE),
(102, 'Correo', 'carlos@example.com', TRUE),
(103, 'Correo', 'transportes@example.com', TRUE),
(104, 'Correo', 'ana@example.com', TRUE),
(105, 'Correo', 'mensajeria@example.com', TRUE),
(101, 'Teléfono', '0000-0001', FALSE);


-- 3. VEHICULOS

INSERT INTO vehiculo
(vin, placa, marca, modelo, anio, tipo_combustible)
VALUES
('1HGCM82633A123456', 'ABC123', 'Honda', 'Accord', 2018, 'Gasolina'),
('3VWFE21C04M000001', 'DEF456', 'Volkswagen', 'Jetta', 2020, 'Gasolina'),
('1FTFW1ET1EFA00001', 'GHI789', 'Ford', 'F-150', 2022, 'Diésel'),
('2T1BURHE5JC000001', 'JKL012', 'Toyota', 'Corolla', 2021, 'Híbrido');


-- 4. PERSONAL

INSERT INTO personal
(personal_id, nombre, rol)
VALUES
(201, 'Lucía Vargas', 'Recepción'),
(202, 'Diego Mora', 'Técnico'),
(203, 'Sofía Arias', 'Técnico');


-- 5. ESPECIALIDADES TECNICAS

INSERT INTO especialidad_tecnico
(tecnico_id, especialidad, fecha_inicio, fecha_fin)
VALUES
(202, 'Frenos', '2025-01-01', NULL),
(202, 'Mecánica general', '2025-01-01', NULL),
(203, 'Electricidad', '2025-02-01', NULL),
(203, 'Mecánica general', '2025-02-01', NULL);


-- 6. ORDENES DE TRABAJO

INSERT INTO orden_trabajo (
    orden_id,
    vin,
    cliente_factura_id,
    entregado_por_cliente_id,
    autorizador_cliente_id,
    receptor_id,
    fecha_hora_recepcion,
    kilometraje_ingreso,
    nivel_combustible,
    motivo_informado,
    observaciones_visibles,
    fecha_prometida_actual
)
VALUES
(9001, '1HGCM82633A123456', 101, 101, 101, 201,
 '2026-10-05 08:15', 85000, '1/2',
 'Ruido al frenar', 'Rayón leve en puerta',
 '2026-10-07 16:00'),

(9002, '3VWFE21C04M000001', 102, 102, 102, 201,
 '2026-10-06 09:10', 42000, '3/4',
 'Pérdida de potencia', NULL,
 '2026-10-09 16:00'),

(9003, '1HGCM82633A123456', 101, 104, 101, 201,
 '2026-10-08 10:20', 85300, '1/4',
 'Fuga de líquido de frenos',
 'Vehículo llegó en grúa', NULL),

(9004, '1FTFW1ET1EFA00001', 103, 104, 103, 201,
 '2026-10-09 11:00', 99000, 'Lleno',
 'Mantenimiento preventivo', NULL,
 '2026-10-12 15:00'),

(9005, '2T1BURHE5JC000001', 105, 104, 105, 201,
 '2026-10-10 08:30', 23000, '1/2',
 'Revisión por vibración', NULL, NULL);


-- 7. HISTORIAL INICIAL DE ORDENES
-- Solo se prepara el estado de recepcion.
-- Los cambios posteriores se demostraran
-- mediante las operaciones del proceso G02-P03.

INSERT INTO historial_orden
(orden_id, estado, fecha_hora, personal_id, motivo)
SELECT
    orden_id,
    'Recibida',
    fecha_hora_recepcion,
    receptor_id,
    'Recepción inicial del vehículo'
FROM orden_trabajo
ORDER BY orden_id;


-- 8. PROMESAS INICIALES DE ENTREGA

INSERT INTO historial_fecha_prometida (
    orden_id,
    fecha_prometida_anterior,
    fecha_prometida,
    fecha_hora_comunicacion,
    motivo,
    personal_id
)
SELECT
    orden_id,
    NULL,
    fecha_prometida_actual,
    fecha_hora_recepcion,
    'Compromiso inicial de entrega',
    receptor_id
FROM orden_trabajo
WHERE fecha_prometida_actual IS NOT NULL;


-- 9. FACULTADES POR VISITA

INSERT INTO facultad_cliente_orden (
    orden_id,
    cliente_id,
    tipo_facultad,
    fecha_inicio,
    registrado_por,
    respaldo_autorizacion
)
SELECT
    orden_id,
    autorizador_cliente_id,
    'Aprobar',
    fecha_hora_recepcion,
    receptor_id,
    'Facultad registrada en recepción para caso ficticio'
FROM orden_trabajo;


INSERT INTO facultad_cliente_orden (
    orden_id,
    cliente_id,
    tipo_facultad,
    fecha_inicio,
    registrado_por,
    respaldo_autorizacion
)
VALUES
(9001, 101, 'Retirar', '2026-10-05 08:15', 201,
 'Autorización de retiro registrada en recepción'),

(9002, 102, 'Retirar', '2026-10-06 09:10', 201,
 'Autorización de retiro registrada en recepción'),

(9003, 104, 'Retirar', '2026-10-08 10:20', 201,
 'Autorización de retiro registrada en recepción'),

(9004, 104, 'Retirar', '2026-10-09 11:00', 201,
 'Autorización de retiro registrada en recepción'),

(9005, 104, 'Retirar', '2026-10-10 08:30', 201,
 'Autorización de retiro registrada en recepción');


-- 10. OBJETOS Y DANOS

INSERT INTO objeto_dano
(orden_id, tipo_detalle, descripcion, confirmado_cliente)
VALUES
(9001, 'Daño', 'Rayón leve en puerta', TRUE),
(9001, 'Objeto', 'Extintor en cajuela', TRUE),
(9002, 'Objeto', 'Llanta de repuesto', TRUE);


-- 11. HALLAZGOS TECNICOS
-- Se agrega el responsable de cada hallazgo.

INSERT INTO hallazgo (
    hallazgo_id,
    orden_id,
    sintoma_comprobado,
    posible_causa,
    urgencia,
    recomendacion,
    personal_id
)
VALUES
(4101, 9001,
 'Vibración leve al frenar',
 'Pastillas desgastadas',
 'Media',
 'Revisar y reemplazar pastillas',
 202),

(4102, 9001,
 'Desgaste de limpiaparabrisas',
 'Uso normal',
 'Baja',
 'Sustituir escobillas',
 202),

(4103, 9002,
 'Falla al acelerar',
 'Sensor defectuoso',
 'Alta',
 'Diagnóstico electrónico prioritario',
 203),

(4104, 9003,
 'Pérdida de presión de frenado',
 'Fuga hidráulica',
 'Crítica',
 'No circular hasta reparar el sistema de frenos',
 202),

(4105, 9004,
 'Filtro de aire sucio',
 'Intervalo de mantenimiento',
 'Baja',
 'Cambiar filtro durante el servicio',
 203);


-- 12. CATALOGO DE REPUESTOS

INSERT INTO repuesto
(repuesto_id, descripcion, marca, unidad_manejo)
VALUES
('FR-001', 'Pastillas de freno', 'Bosch', 'Juego'),
('FR-002', 'Disco de freno', 'Bosch', 'Unidad'),
('FR-003', 'Líquido de frenos', 'ATE', 'Litro'),
('EL-001', 'Sensor de aceleración', 'Denso', 'Unidad'),
('MT-001', 'Filtro de aire', 'Mann', 'Unidad'),
('AC-001', 'Escobillas limpiaparabrisas', 'Bosch', 'Juego');


-- 13. PROVEEDORES DE REPUESTOS

INSERT INTO proveedor_repuesto (
    repuesto_id,
    proveedor_nombre,
    codigo_proveedor,
    precio_referencia
)
VALUES
('FR-001', 'Repuestos Ficticios A', 'PF-001', 18000),
('FR-002', 'Repuestos Ficticios A', 'DF-002', 25000),
('FR-003', 'Repuestos Ficticios B', 'LF-003', 6500),
('EL-001', 'Repuestos Ficticios B', 'SA-001', 35000),
('MT-001', 'Repuestos Ficticios A', 'FA-001', 8000),
('AC-001', 'Repuestos Ficticios B', 'EL-002', 9500);


-- 14. EXISTENCIAS INICIALES
-- No se registran consumos de reparaciones todavia.

INSERT INTO movimiento_inventario (
    repuesto_id,
    tipo_movimiento,
    cantidad,
    fecha_hora,
    personal_id,
    motivo
)
VALUES
('FR-001', 'Entrada', 10, '2026-10-01 08:00', 201,
 'Inventario inicial ficticio'),

('FR-002', 'Entrada', 8, '2026-10-01 08:00', 201,
 'Inventario inicial ficticio'),

('FR-003', 'Entrada', 15, '2026-10-01 08:00', 201,
 'Inventario inicial ficticio'),

('EL-001', 'Entrada', 5, '2026-10-01 08:00', 201,
 'Inventario inicial ficticio'),

('MT-001', 'Entrada', 12, '2026-10-01 08:00', 201,
 'Inventario inicial ficticio'),

('AC-001', 'Entrada', 10, '2026-10-01 08:00', 201,
 'Inventario inicial ficticio');