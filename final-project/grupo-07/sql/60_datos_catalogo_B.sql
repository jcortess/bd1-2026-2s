\encoding UTF8
-- =====================================================================
-- Segunda entrega · Grupo 07 · Eventos Nexo
-- 60_datos_catalogo_B.sql · Persona B · datos ficticios del catálogo
--
-- Conserva los identificadores que A da por supuestos
-- (modelo/Decisiones.md §3):
--   espacios 1 (divisible), 2 y 3 (no divisibles); áreas (1,1) y (1,2),
--   sin área 3 en el espacio 1 ni áreas en el espacio 2; servicios 1-5;
--   proveedores 1-3; ofertas 1-3 (la 3 vence el 2026-12-31); sin oferta 90.
-- Agrega filas propias de B para P02/P03 y para probar el catálogo:
--   espacio 4 (de terceros, divisible) y 5 (con áreas, NO divisible:
--   caso G07-P02-I «área sin configuración habilitada»), historial de
--   ofertas y recursos en distintas condiciones.
-- =====================================================================

INSERT INTO espacio (id_espacio, nombre, tipo_propiedad, ubicacion, capacidad, propietario_externo, divisible) VALUES
    (1, 'Salón Arenal',            'Propio',      'La Fortuna, San Carlos',     250, NULL,                      TRUE),
    (2, 'Finca El Roble',          'De terceros', 'Ciudad Quesada, San Carlos', 400, 'Hacienda El Roble S.A.',  FALSE),
    (3, 'Terraza Mirador',         'Propio',      'La Fortuna, San Carlos',      80, NULL,                      FALSE),
    (4, 'Centro de Convenciones Llanuras', 'De terceros', 'Florencia, San Carlos', 600, 'Inversiones Llanuras Ltda.', TRUE),
    (5, 'Rancho Los Guayabos',     'Propio',      'Aguas Zarcas, San Carlos',   150, NULL,                      FALSE);

INSERT INTO espacio_caracteristica (id_espacio, caracteristica) VALUES
    (1, 'Aire acondicionado'), (1, 'Tarima'), (1, 'Parqueo'),
    (2, 'Jardín'), (2, 'Capilla'), (2, 'Parqueo'),
    (3, 'Vista al volcán'), (3, 'Techo retráctil'),
    (4, 'Pantallas'), (4, 'Paneles divisorios'), (4, 'Cocina industrial'),
    (5, 'Fogón de leña'), (5, 'Zona verde');

-- El espacio 5 tiene dos zonas físicas, pero su configuración no permite
-- reservarlas por separado (divisible = FALSE).
INSERT INTO area (id_espacio, id_area, nombre_area, capacidad_area) VALUES
    (1, 1, 'Ala norte',  120),
    (1, 2, 'Ala sur',    120),
    (4, 1, 'Sala A',     300),
    (4, 2, 'Sala B',     200),
    (4, 3, 'Vestíbulo',  100),
    (5, 1, 'Rancho principal', 100),
    (5, 2, 'Zona verde',        50);

INSERT INTO servicio (id_servicio, nombre, categoria, modo_suministro) VALUES
    (1, 'Banquete',                'alimentación', 'Propio'),
    (2, 'Fotografía',              'fotografía',   'Externo'),
    (3, 'Sonido y DJ',             'sonido',       'Externo'),
    (4, 'Decoración floral',       'decoración',   'Externo'),
    (5, 'Coordinación del evento', 'coordinación', 'Propio'),
    (6, 'Transporte de invitados', 'transporte',   'Externo'),
    (7, 'Seguridad',               'seguridad',    'Externo');

INSERT INTO proveedor (id_proveedor, nombre_razon_social, contacto, condiciones_generales) VALUES
    (1, 'Foto Luz S.A.',          '8810-2233 · fotoluz@correo.test',  'Adelanto del 30 %; entrega de fotos en 15 días'),
    (2, 'Sonido Total S.A.',      '8888-1234 · ventas@sonido.test',   'Adelanto del 50 %; montaje incluido'),
    (3, 'Flores del Norte',       '2460-5566',                        NULL),
    (4, 'Transportes Llanura',    '2479-1100 · reservas@llanura.test', 'Pago contra servicio'),
    (5, 'Vigilancia Segura Ltda.', '2460-9090',                       'Mínimo 4 horas por guarda');

-- Ofertas 1-3: las de modelo/Decisiones.md §3. El resto es historial de B:
--   proveedor 2 / sonido: versión 2025 (precio y condiciones anteriores)
--   cerrada antes de la oferta 2 vigente desde 2026-01-01;
--   proveedor 1 / fotografía: versión 2025 que usaba condiciones generales.
INSERT INTO proveedor_servicio (id_oferta, id_proveedor, id_servicio, precio_referencia, fecha_vigencia_desde,
                                fecha_vigencia_hasta, disponibilidad_general, condiciones_comerciales) VALUES
    (1, 1, 2, 400000, '2026-01-01', NULL,         'Todos los días',     'Seis horas de cobertura; hora extra 60 000'),
    (2, 2, 3, 320000, '2026-01-01', NULL,         'Fines de semana',    'Adelanto del 40 %; cancelación sin costo hasta 15 días antes'),
    (3, 3, 4,  25000, '2026-01-01', '2026-12-31', 'Bajo pedido',        'Precio por arreglo; mínimo 10 arreglos'),
    (4, 2, 3, 280000, '2025-01-01', '2025-12-31', 'Fines de semana',    'Adelanto del 50 %; cancelación sin costo hasta 30 días antes'),
    (5, 1, 2, 350000, '2025-01-01', '2025-12-31', 'Todos los días',     NULL),
    (6, 4, 6, 180000, '2026-01-01', NULL,         'Bajo pedido',        'Buseta de 30 pasajeros; precio por viaje'),
    (7, 5, 7,  45000, '2026-06-01', NULL,         'Todos los días',     'Precio por guarda y turno de 6 horas');

-- A-11: cada fila es una unidad o un lote que se reserva completo
INSERT INTO recurso (id_recurso, nombre, tipo, propiedad, unidades, condicion) VALUES
    (1, 'Consola de sonido 1',        'equipo de sonido', 'Propio',    1,   'Operativo'),
    (2, 'Lote de 100 sillas blancas', 'mobiliario',       'Propio',    100, 'Operativo'),
    (3, 'Lote de 20 mesas redondas',  'mobiliario',       'Propio',    20,  'Operativo'),
    (4, 'Camión de carga',            'vehículo',         'Alquilado', 1,   'Operativo'),
    (5, 'Proyector y pantalla',       'audiovisual',      'Propio',    1,   'En mantenimiento'),
    (6, 'Toldo 10 x 20 m',            'mobiliario',       'Alquilado', 1,   'Dañado');

SELECT setval(pg_get_serial_sequence('espacio', 'id_espacio'), (SELECT max(id_espacio) FROM espacio));
SELECT setval(pg_get_serial_sequence('servicio', 'id_servicio'), (SELECT max(id_servicio) FROM servicio));
SELECT setval(pg_get_serial_sequence('proveedor', 'id_proveedor'), (SELECT max(id_proveedor) FROM proveedor));
SELECT setval(pg_get_serial_sequence('proveedor_servicio', 'id_oferta'), (SELECT max(id_oferta) FROM proveedor_servicio));
SELECT setval(pg_get_serial_sequence('recurso', 'id_recurso'), (SELECT max(id_recurso) FROM recurso));
