-- IC-4301 | Segunda entrega | Grupo 04 | Alquileres El Roble
-- Datos ficticios; IDs explicitos compatibles con 01_esquema.sql. Ejecutar tras 01_esquema.sql.
-- Fecha de referencia del conjunto: 2026-10-29 10:00:00-06 (la misma del Lab 3).
--
-- Procedencia (ver Control_de_Cambios.md):
--   [LAB3]  Filas de lab03/grupo-04/sql/02_datos.sql reutilizadas SIN cambio:
--           persona 1-5, cliente 1-4, facultad 1-4, autorizacion 1-6, autorizacion_facultad.
--   [CAT]   Catalogos y hechos previos preparados como datos (tipos, unidades, tarifas,
--           mantenimientos, suspensiones, certificaciones, contactos).
--   [ANT-HIST] Ciclo historico COMPLETO ya cerrado (reservacion 100 -> contrato 2001),
--           preparado para dar datos validos a relaciones fuera de los procesos asignados
--           (versiones, sustitucion, devolucion, incidencias, cargos, garantia, prorroga).
--   [ANT-P03] Contratos 2002 y 2003 con entregas e inspecciones de salida validas, SIN
--           devolucion: antecedente permitido para probar G04-P03.
-- NO se precargan resultados de G04-P01 (reservas nuevas), G04-P02 (contratos/asignaciones
-- nuevos ni sustituciones nuevas) ni G04-P03 (devoluciones/incidencias de 2002 y 2003):
-- esos se producen ejecutando las operaciones. IDs de pruebas futuras: reservacion >= 200,
-- reserva >= 3000, detalle >= 300, contrato >= 4000, asignacion >= 8000.
BEGIN;

-- ===== [LAB3] personas, clientes, facultades, autorizaciones =====
INSERT INTO public.persona (id_persona, tipo_identificacion, identificacion, nombre) VALUES
(1, 'Documento de prueba', 'DOC-FICT-001', 'Ana Prueba'),
(2, 'Documento de prueba', 'DOC-FICT-002', 'Bruno Prueba'),
(3, 'Documento de prueba', 'DOC-FICT-003', 'Carla Prueba'),
(4, 'Documento de prueba', 'DOC-FICT-004', 'Diego Prueba'),
(5, 'Documento de prueba', 'DOC-FICT-005', 'Elena Prueba');
-- [CAT] personal interno y cliente fisico adicional
INSERT INTO public.persona (id_persona, tipo_identificacion, identificacion, nombre) VALUES
(6, 'Documento de prueba', 'DOC-FICT-006', 'Fabiola Mostrador'),
(7, 'Documento de prueba', 'DOC-FICT-007', 'Gustavo Bodega'),
(8, 'Documento de prueba', 'DOC-FICT-008', 'Helena Taller'),
(9, 'Documento de prueba', 'DOC-FICT-009', 'Ivan Cliente Fisico'),
(10, 'Documento de prueba', 'DOC-FICT-010', 'Julia Supervisora');

INSERT INTO public.cliente (id_cliente, tipo_cliente, id_persona, identificacion_organizacion, razon_social, direccion) VALUES
(1, 'Física', 1, NULL, NULL, 'Direccion ficticia A'),
(2, 'Organización', NULL, 'ORG-FICT-002', 'Constructora de Prueba', 'Direccion ficticia B'),
(3, 'Organización', NULL, 'ORG-FICT-003', 'Jardines de Prueba', 'Direccion ficticia C'),
(4, 'Organización', NULL, 'ORG-FICT-004', 'Organizacion sin Autorizaciones', 'Direccion ficticia D');
INSERT INTO public.cliente (id_cliente, tipo_cliente, id_persona, identificacion_organizacion, razon_social, direccion) VALUES
(5, 'Física', 9, NULL, NULL, 'Direccion ficticia E');

INSERT INTO public.facultad (id_facultad, nombre) VALUES
(1, 'Reservar'), (2, 'Recibir'), (3, 'Devolver'), (4, 'Consultar cotizacion');

INSERT INTO public.autorizacion (id_autorizacion, id_cliente, id_persona, inicio_vigencia, fin_vigencia) VALUES
(1, 2, 2, '2026-01-01 08:00:00-06', '2026-12-31 18:00:00-06'),
(2, 2, 3, '2026-06-01 08:00:00-06', NULL),
(3, 2, 4, '2026-01-01 08:00:00-06', '2026-02-01 08:00:00-06'),
(4, 2, 5, '2026-12-01 08:00:00-06', '2027-01-01 08:00:00-06'),
(5, 3, 2, '2026-01-01 08:00:00-06', '2026-12-31 18:00:00-06'),
(6, 2, 2, '2026-10-01 08:00:00-06', '2026-12-31 18:00:00-06');
INSERT INTO public.autorizacion_facultad (id_autorizacion, id_facultad) VALUES
(1,1), (1,2), (2,2), (2,3), (3,1), (4,1), (5,3), (6,1);

-- ===== [CAT] contactos, suspensiones, certificaciones =====
INSERT INTO public.contacto_cliente (id_cliente, tipo_contacto, valor_contacto) VALUES
(1, 'correo', 'ana@prueba.test'),
(2, 'teléfono', '2222-0002'),
(2, 'correo', 'compras@constructora.prueba'),
(3, 'teléfono', '2222-0003'),
(4, 'teléfono', '2222-0002');
INSERT INTO public.suspension_cliente (id_cliente, numero_suspension, inicio, fin, motivo, id_responsable) VALUES
(3, 1, '2026-03-01 08:00:00-06', '2026-03-15 08:00:00-06', 'Mora ficticia en pago anterior', 6),
(4, 1, '2026-10-20 08:00:00-06', '2026-11-20 08:00:00-06', 'Documentacion pendiente de la organizacion', 10);
INSERT INTO public.certificacion_persona (id_certificacion, id_persona, tipo_certificacion, entidad_emisora, fecha_vencimiento) VALUES
(1, 3, 'Operador de motosierra', 'Instituto Ficticio de Capacitacion', '2027-06-30'),
(2, 2, 'Operador de motosierra', 'Instituto Ficticio de Capacitacion', '2026-09-30'),
(3, 3, 'Manejo de compactadora', 'Instituto Ficticio de Capacitacion', '2028-01-31'),
(4, 1, 'Operador de motosierra', 'Instituto Ficticio de Capacitacion', '2027-12-31'),
(5, 9, 'Manejo de compactadora', 'Instituto Ficticio de Capacitacion', '2027-12-31');

-- ===== [CAT] catalogo, requisitos e inventario =====
INSERT INTO public.tipo_recurso (id_tipo, nombre, clase_recurso, categoria, caracteristicas, requisitos_operacion, monto_referencia, moneda_referencia, unidad_cobro_referencia) VALUES
(1, 'Rotomartillo demoledor', 'Equipo', 'Construcción', 'Rotomartillo electrico de 1500 W con control de horas de uso', 'Usar proteccion auditiva', 25000.00, 'CRC', 'día'),
(2, 'Motosierra de gasolina', 'Equipo', 'Jardinería', 'Motosierra de 45 cc con barra de 18 pulgadas', 'Exige certificacion de operador', 18000.00, 'CRC', 'día'),
(3, 'Compactadora de placa', 'Equipo', 'Construcción', 'Compactadora de placa vibratoria de 90 kg', 'Exige certificacion de operador', 45000.00, 'CRC', 'día'),
(4, 'Casco de seguridad', 'Accesorio', 'Seguridad', 'Casco con barbiquejo ajustable', NULL, 1500.00, 'CRC', 'día'),
(5, 'Cadena de repuesto', 'Accesorio', 'Jardinería', 'Cadena de corte de repuesto para motosierra de 18 pulgadas', NULL, 3000.00, 'CRC', 'día'),
(6, 'Brocas de demolicion', 'Accesorio', 'Construcción', 'Broca cincel para rotomartillo demoledor', NULL, 2000.00, 'CRC', 'día');
INSERT INTO public.certificacion_requerida (id_tipo, tipo_certificacion) VALUES
(2, 'Operador de motosierra'),
(3, 'Manejo de compactadora');
INSERT INTO public.accesorio_requerido (id_tipo_equipo, id_tipo_accesorio, cantidad, obligatorio) VALUES
(1, 6, 2, true),
(1, 4, 1, false),
(2, 4, 1, true),
(2, 5, 1, false);
INSERT INTO public.unidad (codigo_inventario, id_tipo, numero_serie, fecha_adquisicion, condicion_actual, estado_actual) VALUES
('RTM-001', 1, 'SN-RTM-0001', '2025-02-10', 'Buena', 'entregada'),
('RTM-002', 1, 'SN-RTM-0002', '2025-02-10', 'Buena', 'disponible'),
('RTM-003', 1, 'SN-RTM-0003', '2025-06-15', 'En reparacion', 'en mantenimiento'),
('MTS-001', 2, 'SN-MTS-0001', '2025-03-01', 'Desgaste normal de cadena', 'disponible'),
('MTS-002', 2, 'SN-MTS-0002', '2025-03-01', 'Buena', 'entregada'),
('CPT-001', 3, 'SN-CPT-0001', '2024-11-20', 'Buena', 'entregada'),
('CSC-001', 4, NULL, '2025-01-05', 'Buena', 'disponible'),
('CSC-002', 4, NULL, '2025-01-05', 'Buena', 'entregada'),
('CSC-003', 4, NULL, '2025-01-05', 'Buena', 'disponible'),
('CSC-004', 4, NULL, '2025-01-05', 'Buena', 'disponible'),
('CDN-001', 5, NULL, '2025-04-01', 'Nueva', 'disponible'),
('CDN-002', 5, NULL, '2025-04-01', 'Nueva', 'disponible'),
('BRC-001', 6, NULL, '2025-02-10', 'Buena', 'entregada'),
('BRC-002', 6, NULL, '2025-02-10', 'Buena', 'entregada'),
('BRC-003', 6, NULL, '2025-02-10', 'Buena', 'disponible'),
('BRC-004', 6, NULL, '2025-02-10', 'Buena', 'disponible'),
('BRC-005', 6, NULL, '2025-02-10', 'Buena', 'disponible'),
('BRC-006', 6, NULL, '2025-02-10', 'Buena', 'disponible');

-- ===== [CAT] tarifas (versiones; la 5 es una version anterior ya cerrada) =====
INSERT INTO public.tarifa (id_tarifa_version, monto, moneda, unidad_cobro, inicio_vigencia, fin_vigencia, categoria_aplicable, temporada_aplicable, id_cliente_convenio) VALUES
(1, 18000.00, 'CRC', 'día', '2026-01-01 00:00:00-06', NULL, 'Jardinería', NULL, NULL),
(2, 25000.00, 'CRC', 'día', '2026-01-01 00:00:00-06', NULL, 'Construcción', NULL, NULL),
(3, 22000.00, 'CRC', 'día', '2026-06-01 00:00:00-06', NULL, 'Construcción', NULL, 2),
(4, 1500.00, 'CRC', 'día', '2026-01-01 00:00:00-06', NULL, 'Seguridad', NULL, NULL),
(5, 16000.00, 'CRC', 'día', '2025-01-01 00:00:00-06', '2026-01-01 00:00:00-06', 'Jardinería', NULL, NULL),
(6, 45000.00, 'CRC', 'día', '2026-01-01 00:00:00-06', NULL, 'Construcción', 'Alta', NULL);

-- ===== [ANT-HIST] reservacion 100: v1 cotizada -> v2 confirmada -> v3 convertida =====
INSERT INTO public.reservacion (numero_reserva, id_cliente) VALUES (100, 2);
INSERT INTO public.reserva (id_reserva_version, numero_reserva, numero_version, id_version_anterior, fecha_registro, inicio_solicitado, fin_solicitado, lugar_uso, estado, motivo_cambio, id_solicitante, id_responsable_registro) VALUES
(1001, 100, 1, NULL, '2026-08-25 10:00:00-06', '2026-09-02 08:00:00-06', '2026-09-05 18:00:00-06', 'Obra Sur ficticia', 'cotizada', NULL, 2, 6);
INSERT INTO public.reserva (id_reserva_version, numero_reserva, numero_version, id_version_anterior, fecha_registro, inicio_solicitado, fin_solicitado, lugar_uso, estado, motivo_cambio, id_solicitante, id_responsable_registro) VALUES
(1002, 100, 2, 1001, '2026-08-27 09:30:00-06', '2026-09-02 08:00:00-06', '2026-09-05 18:00:00-06', 'Obra Sur ficticia', 'confirmada', 'Se agrega casco de seguridad', 2, 6);
INSERT INTO public.reserva (id_reserva_version, numero_reserva, numero_version, id_version_anterior, fecha_registro, inicio_solicitado, fin_solicitado, lugar_uso, estado, motivo_cambio, id_solicitante, id_responsable_registro) VALUES
(1003, 100, 3, 1002, '2026-09-01 08:00:00-06', '2026-09-02 08:00:00-06', '2026-09-05 18:00:00-06', 'Obra Sur ficticia', 'convertida', 'Conversion en contrato 2001', 2, 6);
INSERT INTO public.detalle_reserva (id_detalle, id_reserva_version, id_tipo, cantidad, id_tarifa_cotizada) VALUES
(11, 1001, 2, 1, 1),
(12, 1002, 2, 1, 1),
(13, 1002, 4, 1, 4),
(14, 1003, 2, 1, 1),
(15, 1003, 4, 1, 4);
-- Version 4 pendiente de confirmar en otra reservacion (solicitada, sin tarifa aun)
INSERT INTO public.reservacion (numero_reserva, id_cliente) VALUES (101, 3);
INSERT INTO public.reserva (id_reserva_version, numero_reserva, numero_version, id_version_anterior, fecha_registro, inicio_solicitado, fin_solicitado, lugar_uso, estado, motivo_cambio, id_solicitante, id_responsable_registro) VALUES
(1101, 101, 1, NULL, '2026-10-28 15:00:00-06', '2026-11-16 08:00:00-06', '2026-11-18 18:00:00-06', 'Jardin ficticio Este', 'solicitada', NULL, 2, 6);
INSERT INTO public.detalle_reserva (id_detalle, id_reserva_version, id_tipo, cantidad, id_tarifa_cotizada) VALUES
(16, 1101, 2, 1, NULL);

-- ===== [ANT-HIST] contrato 2001 (cerrado) =====
INSERT INTO public.contrato (numero_contrato, id_cliente, id_reserva_version, fecha_celebracion, inicio_original, fin_original, lugar_uso, referencia_condiciones, fecha_aceptacion, estado, situacion_saldo) VALUES
(2001, 2, 1002, '2026-09-01 08:00:00-06', '2026-09-02 08:00:00-06', '2026-09-05 18:00:00-06', 'Obra Sur ficticia', 'COND-2026-A', '2026-09-01 08:30:00-06', 'cerrado', 'sin pendiente');
-- 6000 (MTS-002) averiada y sustituida por 6001 (MTS-001); 6002 casco ligado al equipo 6001
INSERT INTO public.asignacion (id_asignacion, codigo_inventario, id_detalle, numero_contrato, id_tarifa_acordada, fecha_asignacion, estado, id_asignacion_anterior, fecha_sustitucion, motivo_sustitucion, id_responsable_sustitucion, id_asignacion_equipo) VALUES
(6000, 'MTS-002', 12, 2001, 1, '2026-08-30 10:00:00-06', 'sustituida', NULL, NULL, NULL, NULL, NULL);
INSERT INTO public.asignacion (id_asignacion, codigo_inventario, id_detalle, numero_contrato, id_tarifa_acordada, fecha_asignacion, estado, id_asignacion_anterior, fecha_sustitucion, motivo_sustitucion, id_responsable_sustitucion, id_asignacion_equipo) VALUES
(6001, 'MTS-001', 12, 2001, 1, '2026-09-01 07:00:00-06', 'devuelta', 6000, '2026-09-01 07:00:00-06', 'Unidad averiada antes de la entrega', 7, NULL);
INSERT INTO public.asignacion (id_asignacion, codigo_inventario, id_detalle, numero_contrato, id_tarifa_acordada, fecha_asignacion, estado, id_asignacion_anterior, fecha_sustitucion, motivo_sustitucion, id_responsable_sustitucion, id_asignacion_equipo) VALUES
(6002, 'CSC-001', 13, 2001, 4, '2026-08-30 10:05:00-06', 'devuelta', NULL, NULL, NULL, NULL, 6001);
INSERT INTO public.inspeccion_salida (id_asignacion, fecha_inspeccion, condicion, nivel_combustible_carga, unidad_nivel, horas_uso, danos_preexistentes, id_responsable) VALUES
(6001, '2026-09-02 07:30:00-06', 'Buena, sin danos visibles', 100.00, '%', 120.50, 'ninguno', 7),
(6002, '2026-09-02 07:32:00-06', 'Buena', NULL, NULL, NULL, 'ninguno', 7);
INSERT INTO public.entrega (id_asignacion, fecha_entrega, id_persona_entrega, id_persona_recibe, constancia_entrega, constancia_recepcion) VALUES
(6001, '2026-09-02 08:00:00-06', 7, 3, 'ENT-2026-0001', 'REC-2026-0001'),
(6002, '2026-09-02 08:00:00-06', 7, 3, 'ENT-2026-0002', 'REC-2026-0002');
INSERT INTO public.devolucion (id_asignacion, fecha_devolucion, id_persona_devuelve, id_responsable_registro, constancia_recepcion) VALUES
(6001, '2026-09-05 17:00:00-06', 3, 6, 'DEV-2026-0001'),
(6002, '2026-09-05 17:00:00-06', 3, 6, 'DEV-2026-0002');
INSERT INTO public.inspeccion_retorno (id_asignacion, fecha_inspeccion, condicion, horas_uso, nivel_combustible_carga, unidad_nivel, observaciones, id_responsable) VALUES
(6001, '2026-09-05 17:30:00-06', 'Desgaste normal en cadena', 131.00, 40.00, '%', 'Desgaste esperado por uso', 7),
(6002, '2026-09-05 17:35:00-06', 'Casco con grieta', NULL, NULL, NULL, 'Grieta no presente en la salida', 7);
INSERT INTO public.incidencia (id_incidencia, id_asignacion, fecha_deteccion, tipo, descripcion, comparacion_con_salida, estado, id_responsable_resolucion) VALUES
(1, 6001, '2026-09-05 17:30:00-06', 'Desgaste', 'Desgaste de la cadena de corte', 'Salida sin danos; retorno con desgaste normal por uso', 'desgaste normal', 10),
(2, 6002, '2026-09-05 17:35:00-06', 'Dano', 'Grieta en el casco', 'Salida sin danos; retorno con grieta nueva', 'atribuida al cliente', 10);
INSERT INTO public.cargo (id_cargo, numero_contrato, concepto, monto_calculado, moneda, estado, fecha_objecion, motivo_objecion, fecha_resolucion, justificacion_resolucion, monto_resuelto, id_responsable_resolucion) VALUES
(1, 2001, 'Reposicion de casco danado', 15000.00, 'CRC', 'confirmado', NULL, NULL, '2026-09-08 10:00:00-06', 'Dano atribuible al cliente verificado contra la inspeccion de salida', 15000.00, 10),
(2, 2001, 'Cargo por retraso de devolucion', 6000.00, 'CRC', 'anulado', '2026-09-07 09:00:00-06', 'Devolucion dentro del plazo segun constancia', '2026-09-08 10:30:00-06', 'Objecion procedente: no hubo retraso', 0.00, 10);
INSERT INTO public.cargo_asignacion (id_cargo, id_asignacion) VALUES (1, 6002);
INSERT INTO public.cargo_incidencia (id_cargo, id_incidencia) VALUES (1, 2);
INSERT INTO public.prorroga (id_prorroga, id_asignacion, fecha_solicitud, nuevo_fin, estado, id_tarifa_propuesta, id_tarifa_aceptada, fecha_decision, motivo_rechazo, id_solicitante, id_responsable_decision) VALUES
(1, 6001, '2026-09-04 09:00:00-06', '2026-09-06 18:00:00-06', 'rechazada', 1, NULL, '2026-09-04 11:00:00-06', 'Unidad comprometida en una reserva posterior', 3, 10);
INSERT INTO public.garantia (id_garantia, id_reserva_version, numero_contrato, tipo, monto, moneda, estado, fecha_recepcion, metodo_recepcion, referencia_comprobante) VALUES
(1, 1002, 2001, 'depósito', 50000.00, 'CRC', 'aplicada', '2026-08-30 11:00:00-06', 'transferencia', 'COMP-2026-0001'),
(4, 1101, NULL, 'depósito', 30000.00, 'CRC', 'pendiente', NULL, NULL, NULL);

-- ===== [CAT] mantenimientos =====
INSERT INTO public.mantenimiento (id_mantenimiento, codigo_inventario, inicio, fin_estimado, fin_real, motivo, estado, id_responsable_registro) VALUES
(1, 'MTS-002', '2026-09-01 07:00:00-06', '2026-09-03 18:00:00-06', '2026-09-02 16:00:00-06', 'Averia del sistema de arranque', 'finalizado', 8),
(2, 'RTM-003', '2026-10-25 08:00:00-06', '2026-11-05 18:00:00-06', NULL, 'Cambio de carbones y revision electrica', 'en curso', 8),
(3, 'MTS-001', '2026-12-10 08:00:00-06', '2026-12-12 18:00:00-06', NULL, 'Mantenimiento preventivo programado', 'programado', 8);

-- ===== [ANT-P03] contrato 2002 (organizacion 2, alquiler inmediato) con entregas validas =====
INSERT INTO public.contrato (numero_contrato, id_cliente, id_reserva_version, fecha_celebracion, inicio_original, fin_original, lugar_uso, referencia_condiciones, fecha_aceptacion, estado, situacion_saldo) VALUES
(2002, 2, NULL, '2026-10-27 07:00:00-06', '2026-10-27 08:00:00-06', '2026-11-03 18:00:00-06', 'Obra Norte ficticia', 'COND-2026-A', '2026-10-27 07:15:00-06', 'activo', 'sin pendiente');
INSERT INTO public.asignacion (id_asignacion, codigo_inventario, id_detalle, numero_contrato, id_tarifa_acordada, fecha_asignacion, estado, id_asignacion_anterior, fecha_sustitucion, motivo_sustitucion, id_responsable_sustitucion, id_asignacion_equipo) VALUES
(7001, 'RTM-001', NULL, 2002, 3, '2026-10-26 15:00:00-06', 'entregada', NULL, NULL, NULL, NULL, NULL),
(7004, 'MTS-002', NULL, 2002, 1, '2026-10-26 15:05:00-06', 'entregada', NULL, NULL, NULL, NULL, NULL);
INSERT INTO public.asignacion (id_asignacion, codigo_inventario, id_detalle, numero_contrato, id_tarifa_acordada, fecha_asignacion, estado, id_asignacion_anterior, fecha_sustitucion, motivo_sustitucion, id_responsable_sustitucion, id_asignacion_equipo) VALUES
(7002, 'BRC-001', NULL, 2002, NULL, '2026-10-26 15:01:00-06', 'entregada', NULL, NULL, NULL, NULL, 7001),
(7003, 'BRC-002', NULL, 2002, NULL, '2026-10-26 15:02:00-06', 'entregada', NULL, NULL, NULL, NULL, 7001),
(7005, 'CSC-002', NULL, 2002, 4, '2026-10-26 15:06:00-06', 'entregada', NULL, NULL, NULL, NULL, 7004);
INSERT INTO public.inspeccion_salida (id_asignacion, fecha_inspeccion, condicion, nivel_combustible_carga, unidad_nivel, horas_uso, danos_preexistentes, id_responsable) VALUES
(7001, '2026-10-27 07:30:00-06', 'Buena', NULL, NULL, 340.00, 'ninguno', 7),
(7002, '2026-10-27 07:31:00-06', 'Buena', NULL, NULL, NULL, 'ninguno', 7),
(7003, '2026-10-27 07:31:00-06', 'Buena, punta con desgaste previo', NULL, NULL, NULL, 'Desgaste previo en la punta de la broca', 7),
(7004, '2026-10-27 07:32:00-06', 'Buena', 100.00, '%', 98.00, 'ninguno', 7),
(7005, '2026-10-27 07:33:00-06', 'Buena', NULL, NULL, NULL, 'ninguno', 7);
INSERT INTO public.entrega (id_asignacion, fecha_entrega, id_persona_entrega, id_persona_recibe, constancia_entrega, constancia_recepcion) VALUES
(7001, '2026-10-27 08:00:00-06', 7, 3, 'ENT-2026-0010', 'REC-2026-0010'),
(7002, '2026-10-27 08:00:00-06', 7, 3, 'ENT-2026-0011', 'REC-2026-0011'),
(7003, '2026-10-27 08:00:00-06', 7, 3, 'ENT-2026-0012', 'REC-2026-0012'),
(7004, '2026-10-27 08:00:00-06', 7, 3, 'ENT-2026-0013', 'REC-2026-0013'),
(7005, '2026-10-27 08:00:00-06', 7, 3, 'ENT-2026-0014', 'REC-2026-0014');
INSERT INTO public.garantia (id_garantia, id_reserva_version, numero_contrato, tipo, monto, moneda, estado, fecha_recepcion, metodo_recepcion, referencia_comprobante) VALUES
(2, NULL, 2002, 'garantía', 40000.00, 'CRC', 'recibida', '2026-10-27 07:10:00-06', 'transferencia', 'COMP-2026-0002');
INSERT INTO public.prorroga (id_prorroga, id_asignacion, fecha_solicitud, nuevo_fin, estado, id_tarifa_propuesta, id_tarifa_aceptada, fecha_decision, motivo_rechazo, id_solicitante, id_responsable_decision) VALUES
(2, 7001, '2026-10-29 09:00:00-06', '2026-11-05 18:00:00-06', 'solicitada', 3, NULL, NULL, NULL, 3, NULL);

-- ===== [ANT-P03] contrato 2003 (cliente fisico 5, alquiler inmediato) =====
INSERT INTO public.contrato (numero_contrato, id_cliente, id_reserva_version, fecha_celebracion, inicio_original, fin_original, lugar_uso, referencia_condiciones, fecha_aceptacion, estado, situacion_saldo) VALUES
(2003, 5, NULL, '2026-10-28 07:00:00-06', '2026-10-28 08:00:00-06', '2026-11-04 18:00:00-06', 'Patio ficticio Oeste', 'COND-2026-B', '2026-10-28 07:10:00-06', 'activo', 'sin pendiente');
INSERT INTO public.asignacion (id_asignacion, codigo_inventario, id_detalle, numero_contrato, id_tarifa_acordada, fecha_asignacion, estado, id_asignacion_anterior, fecha_sustitucion, motivo_sustitucion, id_responsable_sustitucion, id_asignacion_equipo) VALUES
(7006, 'CPT-001', NULL, 2003, 2, '2026-10-27 16:00:00-06', 'entregada', NULL, NULL, NULL, NULL, NULL);
INSERT INTO public.inspeccion_salida (id_asignacion, fecha_inspeccion, condicion, nivel_combustible_carga, unidad_nivel, horas_uso, danos_preexistentes, id_responsable) VALUES
(7006, '2026-10-28 07:30:00-06', 'Buena', 100.00, '%', 55.00, 'ninguno', 7);
INSERT INTO public.entrega (id_asignacion, fecha_entrega, id_persona_entrega, id_persona_recibe, constancia_entrega, constancia_recepcion) VALUES
(7006, '2026-10-28 08:00:00-06', 6, 9, 'ENT-2026-0020', 'REC-2026-0020');
INSERT INTO public.garantia (id_garantia, id_reserva_version, numero_contrato, tipo, monto, moneda, estado, fecha_recepcion, metodo_recepcion, referencia_comprobante) VALUES
(3, NULL, 2003, 'depósito', 60000.00, 'CRC', 'recibida', '2026-10-28 07:05:00-06', 'efectivo', 'COMP-2026-0003');
INSERT INTO public.prorroga (id_prorroga, id_asignacion, fecha_solicitud, nuevo_fin, estado, id_tarifa_propuesta, id_tarifa_aceptada, fecha_decision, motivo_rechazo, id_solicitante, id_responsable_decision) VALUES
(3, 7006, '2026-10-28 12:00:00-06', '2026-11-10 18:00:00-06', 'aprobada', 2, 2, '2026-10-28 15:00:00-06', NULL, 9, 10);

COMMIT;
