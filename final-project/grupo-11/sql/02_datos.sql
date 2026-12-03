-- ==================================
-- Proyecto 2 - Grupo 11 - Dilan Andrey Sibaja Ugalde
-- 02_datos - datos de prueba para las 32 tablas del esquema final (01_esquema.sql)
-- Cooperativa Valle Verde
-- Proceso de negocio: trazabilidad del producto, de la finca al despacho
-- Compatible con PostgreSQL 16 o superior (probado en 16)
-- ==================================
-- Ejecutar despues de 01_esquema.sql, sobre la base de datos vacia.
--
-- Recorrido que permiten seguir estos datos:
--   productor -> finca -> ciclo -> cosecha -> lote -> entrega -> resultado
--   -> lote disponible -> despacho -> pedido -> solicitud -> comprador (y rechazos / perdidas)
--
-- Convenciones de coherencia:
--   * cantidad_original_de_producto de cada lote = cantidad_obtenida de su cosecha.
--   * cantidad_disponible = suma de lo ACEPTADO en resultados - lo despachado - lo perdido.
--     Lo rechazado o en revision no cuenta como disponible.
--   * La suma recibida de un lote en todas sus entregas no supera su cantidad original.
--   * La suma clasificada de un lote en una entrega no supera lo recibido (RN-10).
--   * Cada entrega contiene lotes de un solo productor (RN-07).
--   * El responsable de cada cosecha era el responsable de la finca en esa fecha (Supuesto 15).
--   * La unidad de un lote es la de su cosecha (lotes 0007 y 0008 en lb; los demas en kg).
--
-- Casos especiales cubiertos:
--   Productores : 0001 y 0002 varias fincas y activos; 0003 una sola finca;
--                 0004 sin fincas y activo; 0005 sin fincas e inactivo.
--   Fincas      : 0005 sin responsable actual pero con responsable previo en el historial;
--                 0003 sin responsable actual ni en el historial; 0001, 0002, 0004 y 0006 con responsable actual.
--   Ciclos      : finca 0001 con 3 ciclos simultaneos que suman exactamente su area (1500);
--                 finca 0002 con un ciclo previo y dos simultaneos.
--   Cosechas    : ciclos 0003, 0006, 0008 y 0009 sin cosechas; 0004 y 0005 con una; 0001, 0002 y 0007 con varias.
--   Entregas    : lotes 0001, 0002, 0004, 0007 y 0008 entregados enteros; lote 0005 con una sola entrega parcial
--                 (menos de la mitad); lote 0003 entregado parcialmente 3 veces; entrega 0004 con dos lotes parciales.
--   Resultados  : aceptados, rechazados (0004 y 0013) y uno pendiente en revision (0009).
--   Despachos   : lote 0003 en varios despachos; aceptados totalmente 0001, 0004 y 0006;
--                 rechazado totalmente 0003; rechazados parcialmente 0002, 0005, 0007 y 0008.
--   Perdidas    : 5 perdidas con motivo.
BEGIN;

-- ----------------------------------
-- 1. Productores
-- ----------------------------------
INSERT INTO productores (productor_id, nombre, fecha_de_afiliacion, condicion)
VALUES ('productor_0001', 'Manuel Alfaro Ugalde', '2021-03-15', 'activo'),
    ('productor_0002', 'Juan Rodríguez Mora', '2022-08-02', 'activo'),
    ('productor_0003', 'Lucía Barrantes Chaves', '2023-05-20', 'activo'),
    ('productor_0004', 'Rodrigo Mora Soto', '2024-02-10', 'activo'),
    ('productor_0005', 'Elena Castro Vega', '2020-11-03', 'inactivo');
-- Teléfonos de productores
INSERT INTO telefonos_productor (telefono, productor_id)
VALUES ('2460-1234', 'productor_0001'),
    ('8845-6721', 'productor_0001'),
    ('2461-9087', 'productor_0001'),
    ('8712-3456', 'productor_0002'),
    ('8456-7788', 'productor_0003'),
    ('7099-1234', 'productor_0004'),
    ('2551-4020', 'productor_0005');
-- Correos de productores
INSERT INTO correos_productor (correo, productor_id)
VALUES ('contacto@losandes.co.cr', 'productor_0001'),
    ('administracion@losandes.co.cr', 'productor_0001'),
    ('juan.rodriguez@gmail.com', 'productor_0002'),
    ('lucia.barrantes@gmail.com', 'productor_0003'),
    ('rmora@hotmail.com', 'productor_0004'),
    ('elena.castro@outlook.com', 'productor_0005');

-- ----------------------------------
-- 2. Personas responsables de finca
-- ----------------------------------
INSERT INTO personas_responsables (responsable_id, nombre)
VALUES ('responsable_0001', 'María Fernández Solís'),
    ('responsable_0002', 'Carlos Vargas Jiménez'),
    ('responsable_0003', 'Ana Lucía Rojas Campos'),
    ('responsable_0004', 'Pedro Quesada Arias'),
    ('responsable_0005', 'Sofía Mena Picado');
-- Teléfonos de personas responsables
INSERT INTO telefonos_persona_responsable (telefono, responsable_id)
VALUES ('8890-1122', 'responsable_0001'),
    ('2237-4455', 'responsable_0001'),
    ('7015-3344', 'responsable_0002'),
    ('8321-9988', 'responsable_0003'),
    ('2278-6601', 'responsable_0003'),
    ('6190-2273', 'responsable_0003'),
    ('8604-5512', 'responsable_0004'),
    ('7122-9038', 'responsable_0005');
-- Correos de personas responsables
INSERT INTO correos_persona_responsable (correo, responsable_id)
VALUES ('maria.fernandez@gmail.com', 'responsable_0001'),
    ('carlos.vargas@gmail.com', 'responsable_0002'),
    ('cvargas@fincaslaesperanza.com', 'responsable_0002'),
    ('analucia.rojas@outlook.com', 'responsable_0003'),
    ('pedro.quesada@gmail.com', 'responsable_0004'),
    ('sofia.mena@gmail.com', 'responsable_0005');

-- ----------------------------------
-- 3. Fincas (productor <- finca -> responsable actual, que puede ser NULL)
-- ----------------------------------
INSERT INTO fincas (
        finca_id,
        productor_id,
        responsable_id,
        provincia,
        canton,
        distrito,
        indicacion_especifica,
        area_aproximada
    )
VALUES (
        'finca_0001',
        'productor_0001',
        'responsable_0001',
        'Alajuela',
        'San Carlos',
        'Quesada',
        '200 metros norte de la iglesia católica',
        1500
    ),
    (
        'finca_0002',
        'productor_0001',
        'responsable_0002',
        'Heredia',
        'Sarapiquí',
        'Puerto Viejo',
        'Camino a La Chiripa, 3 km al este de la escuela',
        25000
    ),
    (
        -- sin responsable actual ni en el historial
        'finca_0003',
        'productor_0001',
        NULL,
        'Cartago',
        'Paraíso',
        'Orosi',
        'Frente a la plaza de deportes, portón negro',
        4000
    ),
    (
        'finca_0004',
        'productor_0002',
        'responsable_0003',
        'Cartago',
        'Turrialba',
        'Santa Rosa',
        'Frente al río, portón verde',
        12000.50
    ),
    (
        -- sin responsable actual, con responsables previos en el historial
        'finca_0005',
        'productor_0002',
        NULL,
        'Guanacaste',
        'Nicoya',
        'Nosara',
        '1 km sur del palo de mango del parque,',
        8000.75
    ),
    (
        'finca_0006',
        'productor_0003',
        'responsable_0004',
        'Puntarenas',
        'Esparza',
        'Espíritu Santo',
        'Entrada a 500 metros del cruce principal',
        5000
    );

-- ----------------------------------
-- 4. Historiales de responsables (uno por finca, relación 1 a 1)
-- ----------------------------------
INSERT INTO historiales_responsable (historial_responsables_id, productor_id, finca_id)
VALUES ('historialR_0001', 'productor_0001', 'finca_0001'),
    ('historialR_0002', 'productor_0001', 'finca_0002'),
    ('historialR_0003', 'productor_0001', 'finca_0003'),
    ('historialR_0004', 'productor_0002', 'finca_0004'),
    ('historialR_0005', 'productor_0002', 'finca_0005'),
    ('historialR_0006', 'productor_0003', 'finca_0006');

-- ----------------------------------
-- 5. Registros en historial (historial <- registro -> responsable)
-- historialR_0003 (finca_0003) queda sin registros.
-- responsable_0001 aparece en todos los historiales que tienen registros.
-- responsable_0004 solo aparece en su finca actual (finca_0006).
-- ----------------------------------
INSERT INTO registro_en_historial (
        historial_responsables_id,
        productor_id,
        finca_id,
        responsable_id,
        fecha_de_ingreso_como_responsable,
        fecha_de_salida_como_responsable
    )
VALUES ('historialR_0001', 'productor_0001', 'finca_0001', 'responsable_0002', '2020-01-10', '2021-03-14'),
    ('historialR_0001', 'productor_0001', 'finca_0001', 'responsable_0001', '2021-03-15', NULL),
    ('historialR_0002', 'productor_0001', 'finca_0002', 'responsable_0001', '2019-05-01', '2021-05-31'),
    ('historialR_0002', 'productor_0001', 'finca_0002', 'responsable_0002', '2021-06-01', NULL),
    ('historialR_0004', 'productor_0002', 'finca_0004', 'responsable_0001', '2022-02-05', '2023-09-30'),
    ('historialR_0004', 'productor_0002', 'finca_0004', 'responsable_0003', '2023-10-01', NULL),
    ('historialR_0005', 'productor_0002', 'finca_0005', 'responsable_0001', '2022-01-01', '2023-12-31'),
    ('historialR_0005', 'productor_0002', 'finca_0005', 'responsable_0003', '2024-01-01', '2024-12-31'),
    ('historialR_0006', 'productor_0003', 'finca_0006', 'responsable_0001', '2023-06-01', '2024-03-31'),
    ('historialR_0006', 'productor_0003', 'finca_0006', 'responsable_0005', '2024-04-01', '2024-12-31'),
    ('historialR_0006', 'productor_0003', 'finca_0006', 'responsable_0004', '2025-01-01', NULL);

-- ----------------------------------
-- 6. Ciclos (area en m2). Sin historial de ciclos: cada ciclo apunta a su finca
-- ----------------------------------
INSERT INTO ciclos (
        ciclo_id,
        productor_id,
        finca_id,
        producto,
        variedad,
        fecha_de_siembra,
        area_utilizada,
        fecha_estimada_de_cosecha,
        situacion
    )
VALUES -- finca_0001 (1500 m2): tres ciclos simultaneos, 500 + 700 + 300 = 1500
    ('ciclo_0001', 'productor_0001', 'finca_0001', 'Chile dulce', 'Nathalie', '2026-07-01', 500, '2026-12-15', 'activo'),
    ('ciclo_0002', 'productor_0001', 'finca_0001', 'Tomate', 'Cherry', '2026-07-10', 700, '2026-12-20', 'activo'),
    ('ciclo_0003', 'productor_0001', 'finca_0001', 'Lechuga', 'Romana', '2026-09-15', 300, '2026-12-30', 'activo'),
    -- finca_0002 (25000 m2): un ciclo previo y dos simultaneos (8000 + 6000)
    ('ciclo_0004', 'productor_0001', 'finca_0002', 'Papa', 'Granola', '2025-03-01', 10000, '2025-07-15', 'finalizado'),
    ('ciclo_0005', 'productor_0001', 'finca_0002', 'Frijol', 'Chircano', '2026-06-01', 8000, '2026-10-01', 'finalizado'),
    ('ciclo_0006', 'productor_0001', 'finca_0002', 'Maíz', 'Híbrido', '2026-07-15', 6000, '2026-12-15', 'activo'),
    -- finca_0004 (12000.50 m2)
    ('ciclo_0007', 'productor_0002', 'finca_0004', 'Café', 'Caturra', '2026-02-01', 12000, '2026-11-01', 'finalizado'),
    -- finca_0006 (5000 m2): ciclo todavia planificado
    ('ciclo_0008', 'productor_0003', 'finca_0006', 'Maíz', 'Híbrido', '2026-12-10', 3000, '2027-04-10', 'planificado'),
    -- finca_0003 (4000 m2): ciclo cancelado
    ('ciclo_0009', 'productor_0001', 'finca_0003', 'Cebolla', 'Amarilla', '2025-05-01', 2000, '2025-09-01', 'cancelado');

-- ----------------------------------
-- 7. Lotes (se crean con la cosecha: cantidad_original = cantidad_obtenida)
-- cantidad_disponible = aceptado - despachado - perdido (ver encabezado)
-- ----------------------------------
INSERT INTO lotes (lote_id, cantidad_original_de_producto, cantidad_disponible)
VALUES ('lote_0001', 400, 0),
    ('lote_0002', 350, 0),
    ('lote_0003', 900, 170),
    ('lote_0004', 600, 160),
    ('lote_0005', 5000, 900),
    ('lote_0006', 3000, 640),
    ('lote_0007', 2000, 1000),
    ('lote_0008', 1500, 400);

-- ----------------------------------
-- 8. Cosechas (una por lote). El responsable es el de la finca en esa fecha
-- ----------------------------------
INSERT INTO cosechas (
        cosecha_id,
        ciclo_id,
        lote_id,
        responsable_id,
        fecha_de_cosecha,
        cantidad_obtenida,
        unidad,
        valoracion_inicial
    )
VALUES ('cosecha_0001', 'ciclo_0001', 'lote_0001', 'responsable_0001', '2026-10-15', 400, 'kg', 'buena'),
    ('cosecha_0002', 'ciclo_0001', 'lote_0002', 'responsable_0001', '2026-11-05', 350, 'kg', 'buena'),
    ('cosecha_0003', 'ciclo_0002', 'lote_0003', 'responsable_0001', '2026-10-20', 900, 'kg', 'regular'),
    ('cosecha_0004', 'ciclo_0002', 'lote_0004', 'responsable_0001', '2026-11-10', 600, 'kg', 'buena'),
    ('cosecha_0005', 'ciclo_0004', 'lote_0005', 'responsable_0002', '2025-07-12', 5000, 'kg', 'buena'),
    ('cosecha_0006', 'ciclo_0005', 'lote_0006', 'responsable_0002', '2026-10-05', 3000, 'kg', 'regular'),
    ('cosecha_0007', 'ciclo_0007', 'lote_0007', 'responsable_0003', '2026-11-02', 2000, 'lb', 'buena'),
    ('cosecha_0008', 'ciclo_0007', 'lote_0008', 'responsable_0003', '2026-11-15', 1500, 'lb', 'buena');

-- ----------------------------------
-- 9. Recepcionistas, empleados y sus medios de contacto
-- ----------------------------------
INSERT INTO recepcionistas (id_recepcionista, nombre)
VALUES ('recepcionista_0001', 'Daniela Porras Murillo'),
    ('recepcionista_0002', 'Luis Carvajal Ureña'),
    ('recepcionista_0003', 'Natalia Obando Rojas'),
    ('recepcionista_0004', 'Kevin Brenes Solís'),
    ('recepcionista_0005', 'Marta Chinchilla Vega');
INSERT INTO telefonos_recepcionista (telefono, id_recepcionista)
VALUES ('2222-1010', 'recepcionista_0001'),
    ('8811-2020', 'recepcionista_0001'),
    ('2222-3030', 'recepcionista_0002'),
    ('8822-4040', 'recepcionista_0003'),
    ('7033-5050', 'recepcionista_0004'),
    ('8844-6060', 'recepcionista_0005');
INSERT INTO correos_recepcionista (correo, id_recepcionista)
VALUES ('daniela.porras@valleverde.co.cr', 'recepcionista_0001'),
    ('luis.carvajal@valleverde.co.cr', 'recepcionista_0002'),
    ('natalia.obando@valleverde.co.cr', 'recepcionista_0003'),
    ('kevin.brenes@valleverde.co.cr', 'recepcionista_0004'),
    ('marta.chinchilla@valleverde.co.cr', 'recepcionista_0005');

INSERT INTO empleados (empleado_id, nombre, area_de_responsabilidad)
VALUES ('empleado_0001', 'Rebeca Salas Vindas', 'revisor'),
    ('empleado_0002', 'Mauricio Cruz Herrera', 'revisor'),
    ('empleado_0003', 'Gabriela Soto Alvarado', 'responsable de despachos'),
    ('empleado_0004', 'Esteban Vargas Montero', 'repartidor'),
    ('empleado_0005', 'Karina Arce Zamora', 'responsable de despachos');
INSERT INTO telefonos_empleado (telefono, empleado_id)
VALUES ('8855-7070', 'empleado_0001'),
    ('2255-8080', 'empleado_0002'),
    ('8866-9090', 'empleado_0003'),
    ('7044-1111', 'empleado_0004'),
    ('8877-2222', 'empleado_0005'),
    ('2255-3333', 'empleado_0005');
INSERT INTO correos_empleado (correo, empleado_id)
VALUES ('rebeca.salas@valleverde.co.cr', 'empleado_0001'),
    ('mauricio.cruz@valleverde.co.cr', 'empleado_0002'),
    ('gabriela.soto@valleverde.co.cr', 'empleado_0003'),
    ('esteban.vargas@valleverde.co.cr', 'empleado_0004'),
    ('karina.arce@valleverde.co.cr', 'empleado_0005');

-- ----------------------------------
-- 10. Entregas y lotes recibidos en cada una (cada entrega, un solo productor)
-- ----------------------------------
INSERT INTO entregas (id_entrega, id_recepcionista, fecha_en_que_se_recibio)
VALUES ('entrega_0001', 'recepcionista_0001', '2025-07-14'),
    ('entrega_0002', 'recepcionista_0002', '2026-10-08'),
    ('entrega_0003', 'recepcionista_0001', '2026-10-16'),
    ('entrega_0004', 'recepcionista_0002', '2026-10-22'),
    ('entrega_0005', 'recepcionista_0003', '2026-11-03'),
    ('entrega_0006', 'recepcionista_0001', '2026-11-06'),
    ('entrega_0007', 'recepcionista_0002', '2026-11-12'),
    ('entrega_0008', 'recepcionista_0003', '2026-11-16'),
    ('entrega_0009', 'recepcionista_0001', '2026-11-20');
INSERT INTO entregas_lote (id_entrega, lote_id, cantidad_ofrecida, cantidad_recibida)
VALUES -- lote_0005: una sola entrega parcial (se ofrecen 1500 de 5000 y se reciben 1000; el resto no se ofrece a la cooperativa)
    ('entrega_0001', 'lote_0005', 1500, 1000),
    ('entrega_0002', 'lote_0006', 600, 500),
    -- lote_0001: entregado entero
    ('entrega_0003', 'lote_0001', 400, 400),
    -- una entrega con varios lotes parciales (lote_0003 y lote_0006)
    ('entrega_0004', 'lote_0003', 300, 300),
    ('entrega_0004', 'lote_0006', 700, 700),
    -- lote_0007: entregado entero (productor_0002)
    ('entrega_0005', 'lote_0007', 2000, 2000),
    ('entrega_0006', 'lote_0002', 350, 350),
    ('entrega_0006', 'lote_0004', 200, 200),
    -- lote_0004 se completa en dos entregas (200 + 400); lote_0003 lleva 300 + 200 + 250
    ('entrega_0007', 'lote_0003', 200, 200),
    ('entrega_0007', 'lote_0004', 400, 400),
    ('entrega_0008', 'lote_0008', 1500, 1500),
    ('entrega_0009', 'lote_0003', 250, 250);

-- ----------------------------------
-- 11. Resultados de la revision (por lote dentro de cada entrega) y observaciones
-- ----------------------------------
INSERT INTO resultados (
        resultado_id,
        id_entrega,
        lote_id,
        empleado_id,
        cantidad_clasificada,
        unidad,
        calidad,
        resolucion
    )
VALUES ('resultado_0001', 'entrega_0001', 'lote_0005', 'empleado_0001', 1000, 'kg', 'media', 'aceptada'),
    ('resultado_0002', 'entrega_0002', 'lote_0006', 'empleado_0001', 500, 'kg', 'alta', 'aceptada'),
    ('resultado_0003', 'entrega_0003', 'lote_0001', 'empleado_0001', 300, 'kg', 'alta', 'aceptada'),
    -- rechazo dentro de la misma entrega y lote
    ('resultado_0004', 'entrega_0003', 'lote_0001', 'empleado_0002', 100, 'kg', 'mala', 'rechazada'),
    ('resultado_0005', 'entrega_0004', 'lote_0003', 'empleado_0001', 300, 'kg', 'media', 'aceptada'),
    ('resultado_0006', 'entrega_0004', 'lote_0006', 'empleado_0002', 700, 'kg', 'alta', 'aceptada'),
    ('resultado_0007', 'entrega_0005', 'lote_0007', 'empleado_0001', 2000, 'lb', 'alta', 'aceptada'),
    ('resultado_0008', 'entrega_0006', 'lote_0002', 'empleado_0002', 350, 'kg', 'media', 'aceptada'),
    -- pendiente de revision
    ('resultado_0009', 'entrega_0006', 'lote_0004', 'empleado_0001', 200, 'kg', 'media', 'en revision'),
    ('resultado_0010', 'entrega_0007', 'lote_0003', 'empleado_0001', 200, 'kg', 'media', 'aceptada'),
    ('resultado_0011', 'entrega_0007', 'lote_0004', 'empleado_0002', 400, 'kg', 'alta', 'aceptada'),
    ('resultado_0012', 'entrega_0008', 'lote_0008', 'empleado_0001', 1200, 'lb', 'media', 'aceptada'),
    ('resultado_0013', 'entrega_0008', 'lote_0008', 'empleado_0001', 300, 'lb', 'muy mala', 'rechazada'),
    ('resultado_0014', 'entrega_0009', 'lote_0003', 'empleado_0002', 250, 'kg', 'media', 'aceptada');
INSERT INTO observaciones (num_observacion, resultado_id, descripcion)
VALUES (1, 'resultado_0001', 'Madurez adecuada, entrega parcial acordada con el productor'),
    (1, 'resultado_0002', 'Madurez ideal para despacho inmediato'),
    (1, 'resultado_0004', 'Madurez excesiva en la cantidad rechazada'),
    (2, 'resultado_0004', 'Se informó al productor sobre el manejo previo a la entrega'),
    (1, 'resultado_0007', 'Madurez homogénea en todo el lote'),
    (1, 'resultado_0009', 'Pendiente de segunda revisión por variación de madurez entre cajas'),
    (1, 'resultado_0013', 'Madurez insuficiente en la cantidad rechazada');

-- ----------------------------------
-- 12. Compradores, contactos y direcciones de entrega
-- ----------------------------------
INSERT INTO compradores (comprador_id, nombre, razon_social)
VALUES ('comprador_0001', 'Mario Solano Arce', 'Supermercados El Valle S.A.'),
    ('comprador_0002', 'Laura Jiménez Cordero', NULL),
    ('comprador_0003', 'Andrés Pizarro León', 'Sabor Tico Sociedad Anónima'),
    ('comprador_0004', 'Patricia Naranjo Ruiz', 'Hotel Monte Real S.A.'),
    ('comprador_0005', 'José Pablo Arias Quirós', NULL);
INSERT INTO telefonos_comprador (telefono, comprador_id)
VALUES ('2288-4455', 'comprador_0001'),
    ('8899-1212', 'comprador_0001'),
    ('8700-3434', 'comprador_0002'),
    ('2266-5656', 'comprador_0003'),
    ('8811-7878', 'comprador_0004'),
    ('6055-9090', 'comprador_0005');
INSERT INTO correos_comprador (correo, comprador_id)
VALUES ('compras@supervalle.co.cr', 'comprador_0001'),
    ('laura.jimenez@gmail.com', 'comprador_0002'),
    ('pedidos@sabortico.co.cr', 'comprador_0003'),
    ('proveeduria@montereal.co.cr', 'comprador_0004'),
    ('jp.arias@hotmail.com', 'comprador_0005');
INSERT INTO direcciones_entrega (
        num_direccion,
        comprador_id,
        provincia,
        canton,
        distrito,
        indicacion_especifica
    )
VALUES (1, 'comprador_0001', 'San Jose', 'Escazú', 'San Rafael', 'Bodega trasera del supermercado, portón 2'),
    (2, 'comprador_0001', 'Alajuela', 'Alajuela', 'San José', 'Centro de distribución, 100 metros oeste del Más X Menos'),
    (1, 'comprador_0002', 'Heredia', 'Heredia', 'Mercedes', 'Casa blanca de dos pisos, frente al parque'),
    (1, 'comprador_0003', 'Cartago', 'Cartago', 'Oriental', 'Cocina del restaurante, entrada lateral'),
    (1, 'comprador_0004', 'Guanacaste', 'Liberia', 'Liberia', 'Proveeduría del hotel, 300 metros norte de la entrada principal'),
    (1, 'comprador_0005', 'Alajuela', 'Grecia', 'San Roque', 'Local comercial esquinero, frente a la feria');

-- ----------------------------------
-- 13. Solicitudes de compra y pedidos (un pedido por solicitud)
-- precio_acordado: numero junto a la moneda (₡), segun el diccionario
-- ----------------------------------
INSERT INTO solicitudes_de_compra (
        solicitud_id,
        comprador_id,
        variedad_aceptable,
        producto_aceptable,
        calidad_deseada,
        cantidad_requerida,
        unidad,
        fecha_requerida,
        precio_acordado
    )
VALUES ('solicitud_0001', 'comprador_0001', 'Cherry', 'Tomate', 'media', 800, 'kg', '2026-11-30', '₡640 000'),
    ('solicitud_0002', 'comprador_0003', 'Caturra', 'Café', 'alta', 1800, 'lb', '2026-12-05', '₡900 000'),
    ('solicitud_0003', 'comprador_0002', 'Nathalie', 'Chile dulce', 'alta', 300, 'kg', '2026-11-22', '₡150 000'),
    ('solicitud_0004', 'comprador_0004', 'Nathalie', 'Chile dulce', 'media', 300, 'kg', '2026-11-28', '₡150 000'),
    ('solicitud_0005', 'comprador_0005', 'Granola', 'Papa', 'media', 2000, 'kg', '2026-12-10', '₡600 000'),
    ('solicitud_0006', 'comprador_0002', 'Chircano', 'Frijol', 'alta', 500, 'kg', '2026-12-15', '₡300 000');
INSERT INTO pedidos (id_pedido, solicitud_id, estado)
VALUES ('pedido_0001', 'solicitud_0001', 'en proceso'),
    ('pedido_0002', 'solicitud_0002', 'en proceso'),
    -- cerrado con cierre parcial aceptado por el comprador (RN-16)
    ('pedido_0003', 'solicitud_0003', 'cerrado'),
    ('pedido_0004', 'solicitud_0004', 'completado'),
    ('pedido_0005', 'solicitud_0005', 'cancelado'),
    ('pedido_0006', 'solicitud_0006', 'en proceso');

-- ----------------------------------
-- 14. Despachos y cantidades tomadas de cada lote
-- ----------------------------------
INSERT INTO despachos (
        despacho_id,
        id_pedido,
        empleado_id,
        fecha_en_que_se_realizo,
        direccion
    )
VALUES ('despacho_0001', 'pedido_0001', 'empleado_0003', '2026-11-18', 'Bodega trasera del supermercado, portón 2'),
    ('despacho_0002', 'pedido_0001', 'empleado_0003', '2026-11-25', 'Bodega trasera del supermercado, portón 2'),
    ('despacho_0003', 'pedido_0002', 'empleado_0004', '2026-11-26', 'Cocina del restaurante, entrada lateral'),
    ('despacho_0004', 'pedido_0002', 'empleado_0004', '2026-11-27', 'Cocina del restaurante, entrada lateral'),
    ('despacho_0005', 'pedido_0003', 'empleado_0003', '2026-11-20', 'Casa blanca de dos pisos, frente al parque'),
    ('despacho_0006', 'pedido_0004', 'empleado_0005', '2026-11-24', 'Proveeduría del hotel, 300 metros norte de la entrada principal'),
    ('despacho_0007', 'pedido_0006', 'empleado_0004', '2026-11-28', 'Casa blanca de dos pisos, frente al parque'),
    ('despacho_0008', 'pedido_0002', 'empleado_0004', '2026-11-28', 'Cocina del restaurante, entrada lateral');
INSERT INTO despachos_lote (despacho_id, lote_id, cantidad_tomada)
VALUES ('despacho_0001', 'lote_0003', 300),
    ('despacho_0001', 'lote_0004', 200),
    ('despacho_0002', 'lote_0003', 250),
    ('despacho_0003', 'lote_0007', 1000),
    ('despacho_0004', 'lote_0008', 600),
    ('despacho_0005', 'lote_0001', 300),
    ('despacho_0006', 'lote_0002', 300),
    ('despacho_0007', 'lote_0006', 500),
    ('despacho_0008', 'lote_0008', 200);

-- ----------------------------------
-- 15. Rechazos de despacho (el comprador es el del pedido)
-- despacho_0003: rechazo total; los demas: rechazo parcial. resolucion NULL = aun sin resolver
-- ----------------------------------
INSERT INTO rechazos_de_despacho (
        despacho_id,
        comprador_id,
        cantidad_rechazada,
        motivo,
        resolucion
    )
VALUES ('despacho_0002', 'comprador_0001', 50, 'Parte de los tomates llegó golpeada', 'Se reembolsó la cantidad rechazada'),
    ('despacho_0003', 'comprador_0003', 1000, 'El café llegó con humedad visible', 'Se reprogramó el despacho con otro lote'),
    ('despacho_0005', 'comprador_0002', 30, 'Algunos chiles estaban sobremaduros', 'El comprador aceptó cerrar el pedido con la cantidad restante'),
    ('despacho_0007', 'comprador_0002', 100, 'El frijol venía con grano partido', NULL),
    ('despacho_0008', 'comprador_0003', 100, 'Sacos rotos al momento de recibir', NULL);

-- ----------------------------------
-- 16. Perdidas posteriores a la recepcion (justifican la baja de cantidad_disponible)
-- ----------------------------------
INSERT INTO perdidas (
        id_perdida,
        lote_id,
        empleado_id,
        fecha_cuando_se_registro,
        cantidad_perdida,
        motivo_de_la_perdida
    )
VALUES ('perdida_0001', 'lote_0002', 'empleado_0003', '2026-11-12', 50, 'Humedad en la bodega dañó varias cajas de chile dulce'),
    ('perdida_0002', 'lote_0003', 'empleado_0003', '2026-11-19', 30, 'Plaga detectada en cajas almacenadas de tomate'),
    ('perdida_0003', 'lote_0005', 'empleado_0005', '2026-11-10', 100, 'Papas con brotes por almacenamiento prolongado'),
    ('perdida_0004', 'lote_0006', 'empleado_0005', '2026-11-15', 60, 'Frijol con gorgojo detectado durante el inventario'),
    ('perdida_0005', 'lote_0004', 'empleado_0003', '2026-11-22', 40, 'Cajas aplastadas durante el traslado interno');
COMMIT;