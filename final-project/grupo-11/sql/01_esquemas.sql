-- ==================================
-- Proyecto 2  - Grupo 11 - Dilan Andrey Sibaja Ugalde
-- 01_esquema - esquema fisico (PostgreSQL) del modelo relacional final completo
-- Cooperativa Valle Verde
-- Fuente: modelo_relacional_final.md, diccionario de datos y reglas RN-01 a RN-19
-- Compatible con PostgreSQL 16 o superior (probado en 16)
-- ==================================
-- Ejecutar sobre una base de datos vacia. No depende de objetos
-- creados manualmente; crea todo lo necesario desde cero.
-- las tablas iniciales (no las del lab 03) de este archivo fueron generadas con claude. [Cualquier modificacion de parte del estudiante se expresa en un comentario como este]
-- Convenciones:
--   * Los identificadores siguen el formato del diccionario: prefijo_NNNN (ej. productor_0235).
--   * Todas las fechas usan DATE: PostgreSQL rechaza fechas inexistentes como 31/02.
--     El formato dia/mes/anio se aplica solo al presentar (TO_CHAR(fecha, 'DD/MM/YYYY')).
--   * Las cantidades de producto son enteros positivos; la unidad de medida (kg, g, lb)
--     se guarda aparte en la columna unidad o se hereda de la cosecha del lote.
BEGIN;

-- ----------------------------------
-- Dominios reutilizados (datos con el mismo significado en varias tablas)
-- ----------------------------------
CREATE DOMAIN dom_telefono AS VARCHAR(9)
    CHECK (VALUE ~ '^[0-9]{4}-[0-9]{4}$');
CREATE DOMAIN dom_correo AS VARCHAR(100)
    CHECK (VALUE ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');
CREATE DOMAIN dom_unidad AS VARCHAR(2)
    CHECK (VALUE IN ('kg', 'g', 'lb'));
CREATE DOMAIN dom_calidad AS VARCHAR(8)
    CHECK (VALUE IN ('muy mala', 'mala', 'media', 'alta'));
CREATE DOMAIN dom_provincia AS VARCHAR(12)
    CHECK (
        VALUE IN (
            'San Jose',
            'Alajuela',
            'Heredia',
            'Cartago',
            'Puntarenas',
            'Guanacaste',
            'Limon'
        )
    );
CREATE DOMAIN dom_canton AS VARCHAR(20)
    CHECK (
        VALUE IN (
            --esta lista fue generada por claude (aviso escrito por Dilan Sibaja)
            -- San José (20)
            'San José',
            'Escazú',
            'Desamparados',
            'Puriscal',
            'Tarrazú',
            'Aserrí',
            'Mora',
            'Goicoechea',
            'Santa Ana',
            'Alajuelita',
            'Vázquez de Coronado',
            'Acosta',
            'Tibás',
            'Moravia',
            'Montes de Oca',
            'Turrubares',
            'Dota',
            'Curridabat',
            'Pérez Zeledón',
            'León Cortés Castro',
            -- Alajuela (16)
            'Alajuela',
            'San Ramón',
            'Grecia',
            'San Mateo',
            'Atenas',
            'Naranjo',
            'Palmares',
            'Poás',
            'Orotina',
            'San Carlos',
            'Zarcero',
            'Sarchí',
            'Upala',
            'Los Chiles',
            'Guatuso',
            'Río Cuarto',
            -- Cartago (8)
            'Cartago',
            'Paraíso',
            'La Unión',
            'Jiménez',
            'Turrialba',
            'Alvarado',
            'Oreamuno',
            'El Guarco',
            -- Heredia (10)
            'Heredia',
            'Barva',
            'Santo Domingo',
            'Santa Bárbara',
            'San Rafael',
            'San Isidro',
            'Belén',
            'Flores',
            'San Pablo',
            'Sarapiquí',
            -- Guanacaste (11)
            'Liberia',
            'Nicoya',
            'Santa Cruz',
            'Bagaces',
            'Carrillo',
            'Cañas',
            'Abangares',
            'Tilarán',
            'Nandayure',
            'La Cruz',
            'Hojancha',
            -- Puntarenas (13)
            'Puntarenas',
            'Esparza',
            'Buenos Aires',
            'Montes de Oro',
            'Osa',
            'Quepos',
            'Golfito',
            'Coto Brus',
            'Parrita',
            'Corredores',
            'Garabito',
            'Monteverde',
            'Puerto Jiménez',
            -- Limón (6)
            'Limón',
            'Pococí',
            'Siquirres',
            'Talamanca',
            'Matina',
            'Guácimo'
        )
    );

-- ----------------------------------
-- Productores y metodos de contacto (RN-01, RN-18, Supuestos 8 y 9)
-- ----------------------------------
CREATE TABLE productores (
    productor_id VARCHAR(14) PRIMARY KEY CHECK (productor_id ~ '^productor_[0-9]{4}$'),
    nombre VARCHAR(80) NOT NULL,
    fecha_de_afiliacion DATE NOT NULL,
    condicion VARCHAR(8) NOT NULL CHECK (condicion IN ('activo', 'inactivo'))
);
CREATE TABLE telefonos_productor (
    telefono dom_telefono PRIMARY KEY,
    productor_id VARCHAR(14) NOT NULL,
    FOREIGN KEY (productor_id) REFERENCES productores (productor_id)
);
CREATE TABLE correos_productor (
    correo dom_correo PRIMARY KEY,
    productor_id VARCHAR(14) NOT NULL,
    FOREIGN KEY (productor_id) REFERENCES productores (productor_id)
);

-- ----------------------------------
-- Persona responsable de finca y metodos de contacto (Supuestos 11 y 12)
-- ----------------------------------
CREATE TABLE personas_responsables (
    responsable_id VARCHAR(16) PRIMARY KEY CHECK (responsable_id ~ '^responsable_[0-9]{4}$'),
    nombre VARCHAR(80) NOT NULL
);
CREATE TABLE telefonos_persona_responsable (
    telefono dom_telefono PRIMARY KEY,
    responsable_id VARCHAR(16) NOT NULL,
    FOREIGN KEY (responsable_id) REFERENCES personas_responsables (responsable_id)
);
CREATE TABLE correos_persona_responsable (
    correo dom_correo PRIMARY KEY,
    responsable_id VARCHAR(16) NOT NULL,
    FOREIGN KEY (responsable_id) REFERENCES personas_responsables (responsable_id)
);

-- ----------------------------------
-- Finca (RN-01). responsable_id NULL: una finca puede no tener responsable (Supuesto 13)
-- ----------------------------------
CREATE TABLE fincas (
    finca_id VARCHAR(10) NOT NULL CHECK (finca_id ~ '^finca_[0-9]{4}$'),
    productor_id VARCHAR(14) NOT NULL,
    responsable_id VARCHAR(16) NULL,
    provincia dom_provincia NOT NULL,
    canton dom_canton NOT NULL,
    distrito VARCHAR(50) NOT NULL,
    indicacion_especifica VARCHAR(200) NOT NULL,
    area_aproximada NUMERIC(12, 2) NOT NULL CHECK (area_aproximada > 0), -- metros cuadrados
    PRIMARY KEY (productor_id, finca_id), -- la identidad de una finca incluye a su productor: dos productores pueden usar el mismo codigo local
    FOREIGN KEY (productor_id) REFERENCES productores (productor_id),
    FOREIGN KEY (responsable_id) REFERENCES personas_responsables (responsable_id)
);

-- ----------------------------------
-- Historial de responsables de una finca y sus registros (RN-02, Supuestos 12 a 14)
-- ----------------------------------
-- Se conserva la mejora del Lab03: el historial referencia la identidad completa de la finca (productor + finca)
-- y la PK de 3 columnas permite que el registro lo referencie con la misma identidad.
CREATE TABLE historiales_responsable (
    historial_responsables_id VARCHAR(15) NOT NULL CHECK (
        historial_responsables_id ~ '^historialR_[0-9]{4}$'
    ),
    productor_id VARCHAR(14) NOT NULL,
    finca_id VARCHAR(10) NOT NULL,
    UNIQUE (productor_id, finca_id), -- un historial por finca
    FOREIGN KEY (productor_id, finca_id) REFERENCES fincas (productor_id, finca_id),
    PRIMARY KEY (historial_responsables_id, productor_id, finca_id)
);
CREATE TABLE registro_en_historial (
    historial_responsables_id VARCHAR(15) NOT NULL,
    productor_id VARCHAR(14) NOT NULL,
    finca_id VARCHAR(10) NOT NULL,
    responsable_id VARCHAR(16) NOT NULL,
    fecha_de_ingreso_como_responsable DATE NOT NULL,
    fecha_de_salida_como_responsable DATE NULL, -- NULL mientras siga como responsable
    -- Sin clave primaria: un mismo responsable puede tener varias entradas en el mismo historial (en fechas diferentes)
    CONSTRAINT registro_en_historial_fechas_check CHECK (
        fecha_de_salida_como_responsable IS NULL
        OR fecha_de_salida_como_responsable >= fecha_de_ingreso_como_responsable
    ),
    -- La tupla completa es unica en toda la base de datos (NULL = misma salida abierta)
    CONSTRAINT registro_en_historial_tupla_key UNIQUE NULLS NOT DISTINCT (
        historial_responsables_id,
        productor_id,
        finca_id,
        responsable_id,
        fecha_de_ingreso_como_responsable,
        fecha_de_salida_como_responsable
    ),
    FOREIGN KEY (responsable_id) REFERENCES personas_responsables (responsable_id),
    CONSTRAINT registro_en_historial_historial_fkey FOREIGN KEY (historial_responsables_id, productor_id, finca_id)
        REFERENCES historiales_responsable (historial_responsables_id, productor_id, finca_id)
);
-- Fechas validas entre registros de la misma finca (mismo historial): un registro no puede empezar antes de que termine
-- el anterior (la fecha de ingreso del posterior puede ser igual a la de salida del anterior). Un registro sin fecha
-- de salida sigue abierto, por lo que tampoco puede haber dos abiertos a la vez ni uno que empiece despues de uno abierto.
CREATE FUNCTION registro_en_historial_sin_solape() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_propia TID := NULL; -- en una modificacion, el registro no se compara consigo mismo
BEGIN
    IF TG_OP = 'UPDATE' THEN
        v_propia := OLD.ctid;
    END IF;
    -- serializa las escrituras de un mismo historial para que dos sesiones no inserten registros que se solapan
    PERFORM pg_advisory_xact_lock(hashtext(NEW.historial_responsables_id));
    IF EXISTS (
        SELECT 1
        FROM registro_en_historial r
        WHERE r.historial_responsables_id = NEW.historial_responsables_id
          AND (v_propia IS NULL OR r.ctid <> v_propia)
          AND NEW.fecha_de_ingreso_como_responsable < COALESCE(r.fecha_de_salida_como_responsable, 'infinity'::date)
          AND r.fecha_de_ingreso_como_responsable < COALESCE(NEW.fecha_de_salida_como_responsable, 'infinity'::date)
    ) THEN
        RAISE EXCEPTION 'El registro del responsable % se solapa con otro registro del historial %',
            NEW.responsable_id, NEW.historial_responsables_id
            USING ERRCODE = '23P01', CONSTRAINT = 'registro_en_historial_sin_solape', TABLE = 'registro_en_historial';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER registro_en_historial_sin_solape
    BEFORE INSERT OR UPDATE ON registro_en_historial
    FOR EACH ROW EXECUTE FUNCTION registro_en_historial_sin_solape();

-- ----------------------------------
-- Lote: existe desde su cosecha, antes de cualquier entrega (RN-05, RN-06)
-- ----------------------------------
CREATE TABLE lotes (
    lote_id VARCHAR(9) PRIMARY KEY CHECK (lote_id ~ '^lote_[0-9]{4}$'),
    cantidad_original_de_producto INTEGER NOT NULL CHECK (cantidad_original_de_producto > 0),
    cantidad_disponible INTEGER NOT NULL CHECK (cantidad_disponible >= 0),
    CHECK (cantidad_disponible <= cantidad_original_de_producto)
);

-- ----------------------------------
-- Ciclo y cosecha (RN-04, RN-17, RN-19). Cada cosecha constituye un lote (1 a 1)
-- Un ciclo pertenece directamente a una finca (sin historial de ciclos)
-- ELIMINADO POR EL ESTUDIANTE: la tabla historial de ciclos (y su FK compuesta) no hacia falta, ya que de por si todos los ciclos apuntan hacia su finca
-- ----------------------------------
CREATE TABLE ciclos (
    ciclo_id VARCHAR(10) PRIMARY KEY CHECK (ciclo_id ~ '^ciclo_[0-9]{4}$'),
    productor_id VARCHAR(14) NOT NULL,
    finca_id VARCHAR(10) NOT NULL,
    producto VARCHAR(50) NOT NULL,
    variedad VARCHAR(50) NOT NULL,
    fecha_de_siembra DATE NOT NULL,
    area_utilizada NUMERIC(12, 2) NOT NULL CHECK (area_utilizada > 0), -- metros cuadrados
    fecha_estimada_de_cosecha DATE NOT NULL,
    situacion VARCHAR(11) NOT NULL CHECK (
        situacion IN ('planificado', 'activo', 'finalizado', 'cancelado')
    ),
    FOREIGN KEY (productor_id, finca_id) REFERENCES fincas (productor_id, finca_id)
);
CREATE TABLE cosechas (
    cosecha_id VARCHAR(12) PRIMARY KEY CHECK (cosecha_id ~ '^cosecha_[0-9]{4}$'),
    ciclo_id VARCHAR(10) NOT NULL,
    lote_id VARCHAR(9) NOT NULL UNIQUE,
    responsable_id VARCHAR(16) NOT NULL,
    fecha_de_cosecha DATE NOT NULL,
    cantidad_obtenida INTEGER NOT NULL CHECK (cantidad_obtenida > 0),
    unidad dom_unidad NOT NULL,
    valoracion_inicial VARCHAR(10) NOT NULL CHECK (
        valoracion_inicial IN ('buena', 'regular', 'deficiente')
    ),
    FOREIGN KEY (ciclo_id) REFERENCES ciclos (ciclo_id),
    FOREIGN KEY (lote_id) REFERENCES lotes (lote_id),
    FOREIGN KEY (responsable_id) REFERENCES personas_responsables (responsable_id)
);

-- ----------------------------------
-- Recepcionista, empleado y metodos de contacto (Supuestos 1 a 5, 7 y 17)
-- ----------------------------------
CREATE TABLE recepcionistas (
    id_recepcionista VARCHAR(18) PRIMARY KEY CHECK (id_recepcionista ~ '^recepcionista_[0-9]{4}$'),
    nombre VARCHAR(80) NOT NULL
);
CREATE TABLE telefonos_recepcionista (
    telefono dom_telefono PRIMARY KEY,
    id_recepcionista VARCHAR(18) NOT NULL,
    FOREIGN KEY (id_recepcionista) REFERENCES recepcionistas (id_recepcionista)
);
CREATE TABLE correos_recepcionista (
    correo dom_correo PRIMARY KEY,
    id_recepcionista VARCHAR(18) NOT NULL,
    FOREIGN KEY (id_recepcionista) REFERENCES recepcionistas (id_recepcionista)
);
CREATE TABLE empleados (
    empleado_id VARCHAR(13) PRIMARY KEY CHECK (empleado_id ~ '^empleado_[0-9]{4}$'),
    nombre VARCHAR(80) NOT NULL,
    area_de_responsabilidad VARCHAR(25) NOT NULL CHECK (
        area_de_responsabilidad IN ('revisor', 'responsable de despachos', 'repartidor')
    )
);
CREATE TABLE telefonos_empleado (
    telefono dom_telefono PRIMARY KEY,
    empleado_id VARCHAR(13) NOT NULL,
    FOREIGN KEY (empleado_id) REFERENCES empleados (empleado_id)
);
CREATE TABLE correos_empleado (
    correo dom_correo PRIMARY KEY,
    empleado_id VARCHAR(13) NOT NULL,
    FOREIGN KEY (empleado_id) REFERENCES empleados (empleado_id)
);

-- ----------------------------------
-- Entrega (RN-05, RN-06, RN-07, RN-08): una entrega puede incluir varios lotes
-- y un lote puede entregarse parcialmente en varias entregas
-- ----------------------------------
CREATE TABLE entregas (
    id_entrega VARCHAR(12) PRIMARY KEY CHECK (id_entrega ~ '^entrega_[0-9]{4}$'),
    id_recepcionista VARCHAR(18) NOT NULL,
    fecha_en_que_se_recibio DATE NOT NULL,
    FOREIGN KEY (id_recepcionista) REFERENCES recepcionistas (id_recepcionista)
);
CREATE TABLE entregas_lote (
    id_entrega VARCHAR(12) NOT NULL,
    lote_id VARCHAR(9) NOT NULL,
    cantidad_ofrecida INTEGER NOT NULL CHECK (cantidad_ofrecida > 0), -- parte del lote que el productor ofrece en esta entrega; decision del estudiante: lo recibido puede ser mayor o menor que lo ofrecido (ej: debido a algun error de coordinacion), por eso no se compara
    cantidad_recibida INTEGER NOT NULL CHECK (cantidad_recibida > 0), -- parte efectivamente recibida por la recepcion
    PRIMARY KEY (id_entrega, lote_id),
    FOREIGN KEY (id_entrega) REFERENCES entregas (id_entrega),
    FOREIGN KEY (lote_id) REFERENCES lotes (lote_id)
);

-- ----------------------------------
-- Resultado de la revision de un lote dentro de una entrega (RN-09, RN-10, Supuestos 5 y 6)
-- La FK compuesta vincula el resultado con el lote realmente recibido en esa entrega
-- ----------------------------------
CREATE TABLE resultados (
    resultado_id VARCHAR(14) PRIMARY KEY CHECK (resultado_id ~ '^resultado_[0-9]{4}$'),
    id_entrega VARCHAR(12) NOT NULL,
    lote_id VARCHAR(9) NOT NULL,
    empleado_id VARCHAR(13) NOT NULL,
    cantidad_clasificada INTEGER NOT NULL CHECK (cantidad_clasificada > 0),
    unidad dom_unidad NOT NULL,
    calidad dom_calidad NOT NULL,
    resolucion VARCHAR(11) NOT NULL CHECK (resolucion IN ('aceptada', 'rechazada', 'en revision')),
    FOREIGN KEY (id_entrega, lote_id) REFERENCES entregas_lote (id_entrega, lote_id),
    FOREIGN KEY (empleado_id) REFERENCES empleados (empleado_id)
);
CREATE TABLE observaciones (
    num_observacion INTEGER NOT NULL CHECK (num_observacion > 0),
    resultado_id VARCHAR(14) NOT NULL,
    descripcion VARCHAR(500) NOT NULL,
    PRIMARY KEY (num_observacion, resultado_id),
    FOREIGN KEY (resultado_id) REFERENCES resultados (resultado_id)
);

-- ----------------------------------
-- Comprador, contactos y direcciones de entrega (Supuestos 8 y 9)
-- ----------------------------------
CREATE TABLE compradores (
    comprador_id VARCHAR(14) PRIMARY KEY CHECK (comprador_id ~ '^comprador_[0-9]{4}$'),
    nombre VARCHAR(80) NOT NULL,
    razon_social VARCHAR(100) NULL
);
CREATE TABLE telefonos_comprador (
    telefono dom_telefono PRIMARY KEY,
    comprador_id VARCHAR(14) NOT NULL,
    FOREIGN KEY (comprador_id) REFERENCES compradores (comprador_id)
);
CREATE TABLE correos_comprador (
    correo dom_correo PRIMARY KEY,
    comprador_id VARCHAR(14) NOT NULL,
    FOREIGN KEY (comprador_id) REFERENCES compradores (comprador_id)
);
CREATE TABLE direcciones_entrega (
    num_direccion INTEGER NOT NULL CHECK (num_direccion > 0),
    comprador_id VARCHAR(14) NOT NULL,
    provincia dom_provincia NOT NULL,
    canton dom_canton NOT NULL,
    distrito VARCHAR(50) NOT NULL,
    indicacion_especifica VARCHAR(200) NOT NULL,
    PRIMARY KEY (num_direccion, comprador_id),
    FOREIGN KEY (comprador_id) REFERENCES compradores (comprador_id)
);

-- ----------------------------------
-- Solicitud de compra y pedido (RN-13, RN-16, Supuesto 16)
-- precio_acordado: el diccionario lo define como numero junto a la moneda; se conserva como texto
-- hasta definir la moneda (decision pendiente, ver Cambios_01_esquema.md)
-- ----------------------------------
CREATE TABLE solicitudes_de_compra (
    solicitud_id VARCHAR(14) PRIMARY KEY CHECK (solicitud_id ~ '^solicitud_[0-9]{4}$'),
    comprador_id VARCHAR(14) NOT NULL,
    variedad_aceptable VARCHAR(50) NOT NULL,
    producto_aceptable VARCHAR(50) NOT NULL,
    calidad_deseada dom_calidad NOT NULL,
    cantidad_requerida INTEGER NOT NULL CHECK (cantidad_requerida > 0),
    unidad dom_unidad NOT NULL,
    fecha_requerida DATE NOT NULL,
    precio_acordado VARCHAR(30) NOT NULL CHECK (precio_acordado ~ '[0-9]'),
    FOREIGN KEY (comprador_id) REFERENCES compradores (comprador_id)
);
CREATE TABLE pedidos (
    id_pedido VARCHAR(11) PRIMARY KEY CHECK (id_pedido ~ '^pedido_[0-9]{4}$'),
    solicitud_id VARCHAR(14) NOT NULL UNIQUE,
    estado VARCHAR(10) NOT NULL CHECK (
        estado IN ('en proceso', 'completado', 'cancelado', 'cerrado')
    ),
    FOREIGN KEY (solicitud_id) REFERENCES solicitudes_de_compra (solicitud_id)
);

-- ----------------------------------
-- Despacho: datos generales (RN-12, RN-13, Supuestos 7 y 10) y cantidad tomada de cada lote
-- ----------------------------------
CREATE TABLE despachos (
    despacho_id VARCHAR(13) PRIMARY KEY CHECK (despacho_id ~ '^despacho_[0-9]{4}$'),
    id_pedido VARCHAR(11) NOT NULL,
    empleado_id VARCHAR(13) NOT NULL,
    fecha_en_que_se_realizo DATE NOT NULL,
    direccion VARCHAR(200) NOT NULL,
    FOREIGN KEY (id_pedido) REFERENCES pedidos (id_pedido),
    FOREIGN KEY (empleado_id) REFERENCES empleados (empleado_id)
);
CREATE TABLE despachos_lote (
    despacho_id VARCHAR(13) NOT NULL,
    lote_id VARCHAR(9) NOT NULL,
    cantidad_tomada INTEGER NOT NULL CHECK (cantidad_tomada > 0),
    PRIMARY KEY (despacho_id, lote_id),
    FOREIGN KEY (despacho_id) REFERENCES despachos (despacho_id),
    FOREIGN KEY (lote_id) REFERENCES lotes (lote_id)
);

-- ----------------------------------
-- Rechazo de despacho (RN-14, RN-15): como maximo un rechazo por despacho
-- ----------------------------------
CREATE TABLE rechazos_de_despacho (
    despacho_id VARCHAR(13) PRIMARY KEY,
    comprador_id VARCHAR(14) NOT NULL,
    cantidad_rechazada INTEGER NOT NULL CHECK (cantidad_rechazada > 0),
    motivo VARCHAR(300) NOT NULL,
    resolucion VARCHAR(300) NULL,
    FOREIGN KEY (despacho_id) REFERENCES despachos (despacho_id),
    FOREIGN KEY (comprador_id) REFERENCES compradores (comprador_id)
);

-- ----------------------------------
-- Perdida por dano o merma de un lote (RN-11, Supuesto 17)
-- ----------------------------------
CREATE TABLE perdidas (
    id_perdida VARCHAR(12) NOT NULL CHECK (id_perdida ~ '^perdida_[0-9]{4}$'),
    lote_id VARCHAR(9) NOT NULL,
    empleado_id VARCHAR(13) NOT NULL,
    fecha_cuando_se_registro DATE NOT NULL,
    cantidad_perdida INTEGER NOT NULL CHECK (cantidad_perdida > 0),
    motivo_de_la_perdida VARCHAR(300) NOT NULL,
    PRIMARY KEY (id_perdida, lote_id),
    FOREIGN KEY (lote_id) REFERENCES lotes (lote_id),
    FOREIGN KEY (empleado_id) REFERENCES empleados (empleado_id)
);

-- ----------------------------------
-- Triggers de reglas de negocio que un CHECK o una llave foranea no pueden expresar
-- (RN-03, RN-05, RN-07 y RN-16). Todos rechazan con SQLSTATE 23514 y nombran la regla en CONSTRAINT.
-- Los que dependen de otras filas toman un candado por finca, lote o entrega
-- (pg_advisory_xact_lock) para que dos sesiones simultaneas no se salten la regla.
-- ----------------------------------

-- RN-03: ciclos simultaneos de una finca no superan su area. Dos ciclos son simultaneos si sus periodos
-- (siembra a cosecha estimada, extremos incluidos) se traslapan; los cancelados no cuentan.
CREATE FUNCTION ciclos_dentro_del_area_de_la_finca() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_area NUMERIC; v_anterior VARCHAR := NEW.ciclo_id;
BEGIN
    IF NEW.situacion = 'cancelado' THEN
        RETURN NEW;
    END IF;
    IF TG_OP = 'UPDATE' THEN
        v_anterior := OLD.ciclo_id;
    END IF;
    PERFORM pg_advisory_xact_lock(hashtext('ciclos:' || NEW.productor_id || '/' || NEW.finca_id));
    SELECT area_aproximada INTO v_area FROM fincas WHERE productor_id = NEW.productor_id AND finca_id = NEW.finca_id;
    IF EXISTS (
        WITH c AS (
            SELECT ciclo_id, fecha_de_siembra AS ini, fecha_estimada_de_cosecha AS fin, area_utilizada AS area
            FROM ciclos
            WHERE productor_id = NEW.productor_id AND finca_id = NEW.finca_id AND situacion <> 'cancelado' AND ciclo_id NOT IN (NEW.ciclo_id, v_anterior)
            UNION ALL
            SELECT NEW.ciclo_id, NEW.fecha_de_siembra, NEW.fecha_estimada_de_cosecha, NEW.area_utilizada
        )
        SELECT 1
        FROM c x
        JOIN c o ON o.ini <= x.fin AND x.ini <= o.fin
        WHERE x.ini <= NEW.fecha_estimada_de_cosecha AND NEW.fecha_de_siembra <= x.fin  -- solo ciclos que coinciden con el modificado
        GROUP BY x.ciclo_id
        HAVING sum(o.area) > v_area
    ) THEN
        RAISE EXCEPTION 'Los ciclos simultaneos de la finca % del productor % superan su area (% m2) al registrar %',
            NEW.finca_id, NEW.productor_id, v_area, NEW.ciclo_id
            USING ERRCODE = '23514', CONSTRAINT = 'ciclos_dentro_del_area_de_la_finca', TABLE = 'ciclos';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER ciclos_dentro_del_area_de_la_finca
    BEFORE INSERT OR UPDATE ON ciclos
    FOR EACH ROW EXECUTE FUNCTION ciclos_dentro_del_area_de_la_finca();

-- RN-05: lo despachado y lo perdido de un lote no puede superar lo aceptado en sus revisiones
-- (cantidad_disponible = aceptado - despachado - perdido). Se revisa al registrar un despacho o una perdida.
CREATE FUNCTION lote_no_excede_lo_aceptado() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_aceptado BIGINT; v_tomado BIGINT; v_perdido BIGINT; v_propia TID := NULL;
BEGIN
    IF TG_OP = 'UPDATE' THEN
        v_propia := OLD.ctid;
    END IF;
    PERFORM pg_advisory_xact_lock(hashtext('lote:' || NEW.lote_id));
    SELECT coalesce(sum(cantidad_clasificada), 0) INTO v_aceptado
    FROM resultados WHERE lote_id = NEW.lote_id AND resolucion = 'aceptada';
    SELECT coalesce(sum(cantidad_tomada), 0) INTO v_tomado
    FROM despachos_lote WHERE lote_id = NEW.lote_id AND (v_propia IS NULL OR TG_TABLE_NAME <> 'despachos_lote' OR ctid <> v_propia);
    SELECT coalesce(sum(cantidad_perdida), 0) INTO v_perdido
    FROM perdidas WHERE lote_id = NEW.lote_id AND (v_propia IS NULL OR TG_TABLE_NAME <> 'perdidas' OR ctid <> v_propia);
    IF TG_TABLE_NAME = 'despachos_lote' THEN
        v_tomado := v_tomado + NEW.cantidad_tomada;
    ELSE
        v_perdido := v_perdido + NEW.cantidad_perdida;
    END IF;
    IF v_tomado + v_perdido > v_aceptado THEN
        RAISE EXCEPTION 'El lote % tiene % aceptados y no alcanza para % despachados y % perdidos',
            NEW.lote_id, v_aceptado, v_tomado, v_perdido
            USING ERRCODE = '23514', CONSTRAINT = 'lote_no_excede_lo_aceptado', TABLE = TG_TABLE_NAME;
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER despachos_lote_no_excede_lo_aceptado
    BEFORE INSERT OR UPDATE ON despachos_lote
    FOR EACH ROW EXECUTE FUNCTION lote_no_excede_lo_aceptado();
CREATE TRIGGER perdidas_no_excede_lo_aceptado
    BEFORE INSERT OR UPDATE ON perdidas
    FOR EACH ROW EXECUTE FUNCTION lote_no_excede_lo_aceptado();

-- RN-07: todos los lotes de una entrega son de un mismo productor (el productor de un lote es el de su ciclo). Un lote que todavia no tiene cosecha no tiene productor conocido y no se compara.
CREATE FUNCTION entregas_lote_un_solo_productor() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_productor VARCHAR; v_propia TID := NULL;
BEGIN
    IF TG_OP = 'UPDATE' THEN
        v_propia := OLD.ctid;
    END IF;
    PERFORM pg_advisory_xact_lock(hashtext('entrega:' || NEW.id_entrega));
    SELECT ci.productor_id INTO v_productor
    FROM cosechas co JOIN ciclos ci ON ci.ciclo_id = co.ciclo_id
    WHERE co.lote_id = NEW.lote_id;
    IF v_productor IS NOT NULL AND EXISTS (
        SELECT 1
        FROM entregas_lote el
        JOIN cosechas co ON co.lote_id = el.lote_id
        JOIN ciclos ci ON ci.ciclo_id = co.ciclo_id
        WHERE el.id_entrega = NEW.id_entrega AND ci.productor_id <> v_productor
          AND (v_propia IS NULL OR el.ctid <> v_propia)
    ) THEN
        RAISE EXCEPTION 'La entrega % ya tiene lotes de otro productor; el lote % es de %',
            NEW.id_entrega, NEW.lote_id, v_productor
            USING ERRCODE = '23514', CONSTRAINT = 'entregas_lote_un_solo_productor', TABLE = 'entregas_lote';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER entregas_lote_un_solo_productor
    BEFORE INSERT OR UPDATE ON entregas_lote
    FOR EACH ROW EXECUTE FUNCTION entregas_lote_un_solo_productor();

-- RN-16: un pedido solo pasa a 'completado' si lo despachado menos lo rechazado cubre la cantidad requerida.
-- Se revisa al cambiar el estado (no al insertar: los pedidos se registran antes que sus despachos).
CREATE FUNCTION pedido_completado_sin_pendiente() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_requerida INTEGER; v_despachada BIGINT; v_rechazada BIGINT;
BEGIN
    SELECT cantidad_requerida INTO v_requerida FROM solicitudes_de_compra WHERE solicitud_id = NEW.solicitud_id;
    SELECT coalesce(sum(dl.cantidad_tomada), 0) INTO v_despachada
    FROM despachos d JOIN despachos_lote dl ON dl.despacho_id = d.despacho_id WHERE d.id_pedido = NEW.id_pedido;
    SELECT coalesce(sum(r.cantidad_rechazada), 0) INTO v_rechazada
    FROM despachos d JOIN rechazos_de_despacho r ON r.despacho_id = d.despacho_id WHERE d.id_pedido = NEW.id_pedido;
    IF v_despachada - v_rechazada < v_requerida THEN
        RAISE EXCEPTION 'El pedido % no puede completarse: requerido %, despachado % y rechazado %',
            NEW.id_pedido, v_requerida, v_despachada, v_rechazada
            USING ERRCODE = '23514', CONSTRAINT = 'pedido_completado_sin_pendiente', TABLE = 'pedidos';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER pedido_completado_sin_pendiente
    BEFORE UPDATE OF estado ON pedidos
    FOR EACH ROW WHEN (NEW.estado = 'completado' AND OLD.estado IS DISTINCT FROM NEW.estado)
    EXECUTE FUNCTION pedido_completado_sin_pendiente();

-- RN-10: lo clasificado de un lote dentro de una entrega (aceptado + rechazado + en revision) no supera lo recibido
-- de ese lote en esa entrega. Candado por (entrega, lote): dos sesiones que clasifican el ultimo saldo se serializan.
CREATE FUNCTION resultados_no_exceden_lo_recibido() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_recibida INTEGER; v_otros BIGINT; v_propia TID := NULL;
BEGIN
    IF TG_OP = 'UPDATE' THEN
        v_propia := OLD.ctid;
    END IF;
    PERFORM pg_advisory_xact_lock(hashtext('recibido:' || NEW.id_entrega || '/' || NEW.lote_id));
    SELECT cantidad_recibida INTO v_recibida FROM entregas_lote WHERE id_entrega = NEW.id_entrega AND lote_id = NEW.lote_id;
    SELECT coalesce(sum(cantidad_clasificada), 0) INTO v_otros
    FROM resultados
    WHERE id_entrega = NEW.id_entrega AND lote_id = NEW.lote_id AND (v_propia IS NULL OR ctid <> v_propia);
    IF v_recibida IS NOT NULL AND v_otros + NEW.cantidad_clasificada > v_recibida THEN
        RAISE EXCEPTION 'Entrega % lote %: se recibieron % y ya hay % clasificados; no se pueden clasificar % mas',
            NEW.id_entrega, NEW.lote_id, v_recibida, v_otros, NEW.cantidad_clasificada
            USING ERRCODE = '23514', CONSTRAINT = 'resultados_no_exceden_lo_recibido', TABLE = 'resultados';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER resultados_no_exceden_lo_recibido
    BEFORE INSERT OR UPDATE ON resultados
    FOR EACH ROW EXECUTE FUNCTION resultados_no_exceden_lo_recibido();

-- RN-10 (otro sentido): no se puede bajar la cantidad recibida por debajo de lo ya clasificado.
CREATE FUNCTION recibida_no_menor_a_lo_clasificado() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_clasificada BIGINT;
BEGIN
    PERFORM pg_advisory_xact_lock(hashtext('recibido:' || NEW.id_entrega || '/' || NEW.lote_id));
    SELECT coalesce(sum(cantidad_clasificada), 0) INTO v_clasificada
    FROM resultados WHERE id_entrega = NEW.id_entrega AND lote_id = NEW.lote_id;
    IF NEW.cantidad_recibida < v_clasificada THEN
        RAISE EXCEPTION 'Entrega % lote %: ya hay % clasificados y no se puede bajar lo recibido a %',
            NEW.id_entrega, NEW.lote_id, v_clasificada, NEW.cantidad_recibida
            USING ERRCODE = '23514', CONSTRAINT = 'recibida_no_menor_a_lo_clasificado', TABLE = 'entregas_lote';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER recibida_no_menor_a_lo_clasificado
    BEFORE UPDATE OF cantidad_recibida ON entregas_lote
    FOR EACH ROW EXECUTE FUNCTION recibida_no_menor_a_lo_clasificado();

-- Diccionario (cantidad_recibida): la suma de lo recibido de un mismo lote en todas sus entregas no puede
-- superar la cantidad_original_de_producto del lote. Candado por lote para dos recepciones simultaneas.
CREATE FUNCTION recibido_no_excede_el_lote() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_original INTEGER; v_otros BIGINT; v_propia TID := NULL;
BEGIN
    IF TG_OP = 'UPDATE' THEN
        v_propia := OLD.ctid;
    END IF;
    PERFORM pg_advisory_xact_lock(hashtext('recibido_lote:' || NEW.lote_id));
    SELECT cantidad_original_de_producto INTO v_original FROM lotes WHERE lote_id = NEW.lote_id;
    SELECT coalesce(sum(cantidad_recibida), 0) INTO v_otros
    FROM entregas_lote WHERE lote_id = NEW.lote_id AND (v_propia IS NULL OR ctid <> v_propia);
    IF v_otros + NEW.cantidad_recibida > v_original THEN
        RAISE EXCEPTION 'Lote %: la cantidad original es % y ya se recibieron %; no se pueden recibir % mas',
            NEW.lote_id, v_original, v_otros, NEW.cantidad_recibida
            USING ERRCODE = '23514', CONSTRAINT = 'recibido_no_excede_el_lote', TABLE = 'entregas_lote';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER recibido_no_excede_el_lote
    BEFORE INSERT OR UPDATE OF cantidad_recibida, lote_id ON entregas_lote
    FOR EACH ROW EXECUTE FUNCTION recibido_no_excede_el_lote();

-- Unidad (Supuesto 19; diccionario: la unidad se mantiene consistente): el resultado se expresa en la unidad
-- de la cosecha del lote; no se mezclan ni convierten magnitudes. Un lote sin cosecha todavia no tiene unidad.
CREATE FUNCTION resultado_en_la_unidad_del_lote() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_unidad TEXT;
BEGIN
    SELECT unidad INTO v_unidad FROM cosechas WHERE lote_id = NEW.lote_id;
    IF v_unidad IS NOT NULL AND v_unidad <> NEW.unidad THEN
        RAISE EXCEPTION 'El lote % se cosecho en % y el resultado viene en %', NEW.lote_id, v_unidad, NEW.unidad
            USING ERRCODE = '23514', CONSTRAINT = 'resultado_en_la_unidad_del_lote', TABLE = 'resultados';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER resultado_en_la_unidad_del_lote
    BEFORE INSERT OR UPDATE ON resultados
    FOR EACH ROW EXECUTE FUNCTION resultado_en_la_unidad_del_lote();

-- ----------------------------------
-- Las mismas reglas, tambien al MODIFICAR o BORRAR (no solo al insertar)
-- Los triggers anteriores revisan la fila que entra. Estos revisan la otra direccion: un UPDATE o un DELETE que,
-- sin insertar nada, dejaria una regla ya establecida incumplida. No son reglas nuevas.
-- ----------------------------------

-- RN-03 (al achicar la finca): el area de la finca no puede quedar por debajo de lo que ya usan sus ciclos simultaneos.
CREATE FUNCTION fincas_area_cubre_los_ciclos() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    PERFORM pg_advisory_xact_lock(hashtext('ciclos:' || NEW.productor_id || '/' || NEW.finca_id));
    IF EXISTS (
        SELECT 1
        FROM ciclos x
        JOIN ciclos o ON o.productor_id = x.productor_id AND o.finca_id = x.finca_id AND o.situacion <> 'cancelado'
                     AND o.fecha_de_siembra <= x.fecha_estimada_de_cosecha AND x.fecha_de_siembra <= o.fecha_estimada_de_cosecha
        WHERE x.productor_id = NEW.productor_id AND x.finca_id = NEW.finca_id AND x.situacion <> 'cancelado'
        GROUP BY x.ciclo_id
        HAVING sum(o.area_utilizada) > NEW.area_aproximada
    ) THEN
        RAISE EXCEPTION 'La finca % del productor % no puede bajar a % m2: sus ciclos simultaneos usan mas',
            NEW.finca_id, NEW.productor_id, NEW.area_aproximada
            USING ERRCODE = '23514', CONSTRAINT = 'fincas_area_cubre_los_ciclos', TABLE = 'fincas';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER fincas_area_cubre_los_ciclos
    BEFORE UPDATE OF area_aproximada ON fincas
    FOR EACH ROW WHEN (NEW.area_aproximada < OLD.area_aproximada)
    EXECUTE FUNCTION fincas_area_cubre_los_ciclos();

-- Diccionario (cantidad_recibida), al bajar la cantidad original: no puede quedar por debajo de lo ya recibido del lote.
CREATE FUNCTION lotes_original_cubre_lo_recibido() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_recibido BIGINT;
BEGIN
    PERFORM pg_advisory_xact_lock(hashtext('recibido_lote:' || NEW.lote_id));
    SELECT coalesce(sum(cantidad_recibida), 0) INTO v_recibido FROM entregas_lote WHERE lote_id = NEW.lote_id;
    IF v_recibido > NEW.cantidad_original_de_producto THEN
        RAISE EXCEPTION 'Lote %: ya se recibieron % y la cantidad original no puede bajar a %',
            NEW.lote_id, v_recibido, NEW.cantidad_original_de_producto
            USING ERRCODE = '23514', CONSTRAINT = 'lotes_original_cubre_lo_recibido', TABLE = 'lotes';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER lotes_original_cubre_lo_recibido
    BEFORE UPDATE OF cantidad_original_de_producto ON lotes
    FOR EACH ROW WHEN (NEW.cantidad_original_de_producto < OLD.cantidad_original_de_producto)
    EXECUTE FUNCTION lotes_original_cubre_lo_recibido();

-- RN-05 (al cambiar o borrar una revision): lo aceptado de un lote no puede quedar por debajo de lo ya despachado y perdido.
-- Se ejecuta DESPUES del cambio, para ver el estado resultante. Mismo candado por lote que lote_no_excede_lo_aceptado.
CREATE FUNCTION lo_aceptado_cubre_lo_tomado() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_lotes VARCHAR[]; v_lote VARCHAR; v_aceptado BIGINT; v_tomado BIGINT; v_perdido BIGINT;
BEGIN
    v_lotes := ARRAY[OLD.lote_id];
    IF TG_OP = 'UPDATE' AND NEW.lote_id <> OLD.lote_id THEN
        v_lotes := v_lotes || NEW.lote_id;
    END IF;
    FOREACH v_lote IN ARRAY v_lotes LOOP
        PERFORM pg_advisory_xact_lock(hashtext('lote:' || v_lote));
        SELECT coalesce(sum(cantidad_clasificada), 0) INTO v_aceptado FROM resultados WHERE lote_id = v_lote AND resolucion = 'aceptada';
        SELECT coalesce(sum(cantidad_tomada), 0) INTO v_tomado FROM despachos_lote WHERE lote_id = v_lote;
        SELECT coalesce(sum(cantidad_perdida), 0) INTO v_perdido FROM perdidas WHERE lote_id = v_lote;
        IF v_tomado + v_perdido > v_aceptado THEN
            RAISE EXCEPTION 'El lote % quedaria con % aceptados y % despachados y % perdidos', v_lote, v_aceptado, v_tomado, v_perdido
                USING ERRCODE = '23514', CONSTRAINT = 'lo_aceptado_cubre_lo_tomado', TABLE = 'resultados';
        END IF;
    END LOOP;
    RETURN NULL;
END $$;
CREATE TRIGGER lo_aceptado_cubre_lo_tomado
    AFTER DELETE OR UPDATE OF resolucion, cantidad_clasificada, lote_id ON resultados
    FOR EACH ROW EXECUTE FUNCTION lo_aceptado_cubre_lo_tomado();

-- Unidad, al cambiar la cosecha: la unidad de la cosecha de un lote no puede quedar distinta a la de sus resultados.
CREATE FUNCTION cosecha_en_la_unidad_de_sus_resultados() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM resultados WHERE lote_id = NEW.lote_id AND unidad <> NEW.unidad) THEN
        RAISE EXCEPTION 'El lote % ya tiene resultados en otra unidad distinta de %', NEW.lote_id, NEW.unidad
            USING ERRCODE = '23514', CONSTRAINT = 'cosecha_en_la_unidad_de_sus_resultados', TABLE = 'cosechas';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER cosecha_en_la_unidad_de_sus_resultados
    BEFORE UPDATE OF unidad, lote_id ON cosechas
    FOR EACH ROW EXECUTE FUNCTION cosecha_en_la_unidad_de_sus_resultados();

-- RN-07 (al cambiar el origen de un lote): cambiar el productor de un ciclo, o el ciclo de una cosecha, no puede dejar
-- una entrega con lotes de dos productores. Se ejecuta DESPUES del cambio. Mismo candado por entrega que RN-07.
CREATE FUNCTION origen_de_lote_sin_entregas_mixtas() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_entregas VARCHAR[]; v_entrega VARCHAR;
BEGIN
    IF TG_TABLE_NAME = 'ciclos' THEN
        SELECT array_agg(DISTINCT el.id_entrega ORDER BY el.id_entrega) INTO v_entregas
        FROM cosechas co JOIN entregas_lote el ON el.lote_id = co.lote_id WHERE co.ciclo_id = NEW.ciclo_id;
    ELSE
        SELECT array_agg(DISTINCT el.id_entrega ORDER BY el.id_entrega) INTO v_entregas
        FROM entregas_lote el WHERE el.lote_id IN (OLD.lote_id, NEW.lote_id);
    END IF;
    FOREACH v_entrega IN ARRAY coalesce(v_entregas, ARRAY[]::VARCHAR[]) LOOP
        PERFORM pg_advisory_xact_lock(hashtext('entrega:' || v_entrega));
        IF (SELECT count(DISTINCT ci.productor_id)
            FROM entregas_lote el JOIN cosechas co ON co.lote_id = el.lote_id JOIN ciclos ci ON ci.ciclo_id = co.ciclo_id
            WHERE el.id_entrega = v_entrega) > 1 THEN
            RAISE EXCEPTION 'El cambio dejaria la entrega % con lotes de mas de un productor', v_entrega
                USING ERRCODE = '23514', CONSTRAINT = 'origen_de_lote_sin_entregas_mixtas', TABLE = TG_TABLE_NAME;
        END IF;
    END LOOP;
    RETURN NULL;
END $$;
CREATE TRIGGER origen_de_lote_sin_entregas_mixtas
    AFTER UPDATE OF productor_id ON ciclos
    FOR EACH ROW EXECUTE FUNCTION origen_de_lote_sin_entregas_mixtas();
CREATE TRIGGER origen_de_lote_sin_entregas_mixtas
    AFTER UPDATE OF ciclo_id, lote_id ON cosechas
    FOR EACH ROW EXECUTE FUNCTION origen_de_lote_sin_entregas_mixtas();

-- RN-16 (despues de completado): un pedido 'completado' sigue cubierto (despachado - rechazado >= requerido) aunque
-- luego se modifique o borre un despacho, un rechazo o la cantidad requerida. Se comprueba al confirmar la transaccion
-- (DEFERRABLE INITIALLY DEFERRED), porque el pedido puede registrarse antes que sus despachos (ver pedido_completado_sin_pendiente).
CREATE FUNCTION pedido_completado_sigue_cubierto() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_despachos VARCHAR[] := ARRAY[]::VARCHAR[]; v_pedidos VARCHAR[]; v_pedido VARCHAR;
        v_requerida INTEGER; v_despachada BIGINT; v_rechazada BIGINT;
BEGIN
    IF TG_TABLE_NAME = 'solicitudes_de_compra' THEN
        SELECT array_agg(id_pedido) INTO v_pedidos FROM pedidos WHERE solicitud_id = NEW.solicitud_id;
    ELSIF TG_TABLE_NAME = 'despachos' THEN
        v_pedidos := ARRAY[]::VARCHAR[];
        IF TG_OP <> 'INSERT' THEN v_pedidos := v_pedidos || OLD.id_pedido; END IF;
        IF TG_OP <> 'DELETE' THEN v_pedidos := v_pedidos || NEW.id_pedido; END IF;
    ELSE
        IF TG_OP <> 'INSERT' THEN v_despachos := v_despachos || OLD.despacho_id; END IF;
        IF TG_OP <> 'DELETE' THEN v_despachos := v_despachos || NEW.despacho_id; END IF;
        SELECT array_agg(DISTINCT id_pedido) INTO v_pedidos FROM despachos WHERE despacho_id = ANY (v_despachos);
    END IF;
    FOREACH v_pedido IN ARRAY coalesce(v_pedidos, ARRAY[]::VARCHAR[]) LOOP
        SELECT s.cantidad_requerida INTO v_requerida
        FROM pedidos p JOIN solicitudes_de_compra s ON s.solicitud_id = p.solicitud_id
        WHERE p.id_pedido = v_pedido AND p.estado = 'completado';
        CONTINUE WHEN v_requerida IS NULL;
        SELECT coalesce(sum(dl.cantidad_tomada), 0) INTO v_despachada
        FROM despachos d JOIN despachos_lote dl ON dl.despacho_id = d.despacho_id WHERE d.id_pedido = v_pedido;
        SELECT coalesce(sum(r.cantidad_rechazada), 0) INTO v_rechazada
        FROM despachos d JOIN rechazos_de_despacho r ON r.despacho_id = d.despacho_id WHERE d.id_pedido = v_pedido;
        IF v_despachada - v_rechazada < v_requerida THEN
            RAISE EXCEPTION 'El pedido % esta completado y quedaria con pendiente: requerido %, despachado % y rechazado %',
                v_pedido, v_requerida, v_despachada, v_rechazada
                USING ERRCODE = '23514', CONSTRAINT = 'pedido_completado_sigue_cubierto', TABLE = TG_TABLE_NAME;
        END IF;
    END LOOP;
    RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER pedido_completado_sigue_cubierto
    AFTER INSERT OR UPDATE OR DELETE ON despachos_lote
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION pedido_completado_sigue_cubierto();
CREATE CONSTRAINT TRIGGER pedido_completado_sigue_cubierto
    AFTER INSERT OR UPDATE OR DELETE ON rechazos_de_despacho
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION pedido_completado_sigue_cubierto();
CREATE CONSTRAINT TRIGGER pedido_completado_sigue_cubierto
    AFTER INSERT OR UPDATE OR DELETE ON despachos
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION pedido_completado_sigue_cubierto();
CREATE CONSTRAINT TRIGGER pedido_completado_sigue_cubierto
    AFTER UPDATE OF cantidad_requerida ON solicitudes_de_compra
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION pedido_completado_sigue_cubierto();

-- RN-02, Supuestos 12 a 14: el responsable actual de la finca (fincas.responsable_id) es el del registro abierto
-- (sin fecha de salida) de su historial; si no hay registro abierto, la finca no tiene responsable actual.
-- Se comprueba al confirmar la transaccion (DEFERRABLE INITIALLY DEFERRED), para que el cambio de responsable y
-- su registro historico se hagan juntos: un fallo no deja un actual sin antecedente ni un antecedente sin actual.
CREATE FUNCTION responsable_actual_coherente() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_productor VARCHAR; v_finca VARCHAR; v_actual VARCHAR; v_abierto VARCHAR; v_existe BOOLEAN;
BEGIN
    IF TG_TABLE_NAME = 'fincas' THEN
        v_productor := NEW.productor_id; v_finca := NEW.finca_id;
    ELSIF TG_OP = 'DELETE' THEN
        v_productor := OLD.productor_id; v_finca := OLD.finca_id;
    ELSE
        v_productor := NEW.productor_id; v_finca := NEW.finca_id;
    END IF;
    SELECT true, responsable_id INTO v_existe, v_actual FROM fincas WHERE productor_id = v_productor AND finca_id = v_finca;
    IF v_existe IS NULL THEN
        RETURN NULL; -- la finca ya no existe
    END IF;
    SELECT r.responsable_id INTO v_abierto
    FROM registro_en_historial r
    WHERE r.productor_id = v_productor AND r.finca_id = v_finca AND r.fecha_de_salida_como_responsable IS NULL;
    IF v_actual IS DISTINCT FROM v_abierto THEN
        RAISE EXCEPTION 'La finca % del productor %: responsable actual % pero registro abierto en el historial %',
            v_finca, v_productor, coalesce(v_actual, 'ninguno'), coalesce(v_abierto, 'ninguno')
            USING ERRCODE = '23514', CONSTRAINT = 'responsable_actual_coherente', TABLE = TG_TABLE_NAME;
    END IF;
    RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER responsable_actual_coherente
    AFTER INSERT OR UPDATE OF responsable_id ON fincas
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION responsable_actual_coherente();
CREATE CONSTRAINT TRIGGER responsable_actual_coherente
    AFTER INSERT OR UPDATE OR DELETE ON registro_en_historial
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION responsable_actual_coherente();

-- Cambio de responsable de una finca (G11-P01): cierra el registro abierto (su salida es la fecha efectiva), abre el
-- del nuevo responsable con esa fecha de ingreso y actualiza el responsable actual, todo en la transaccion del que llama.
-- p_responsable_id NULL deja la finca sin responsable (periodo sin responsable, Supuesto 13). Toma el candado de la fila
-- de la finca: dos sesiones que cambian el responsable de la misma finca se ejecutan una despues de la otra.
CREATE PROCEDURE cambiar_responsable_de_finca(
    p_productor_id VARCHAR, p_finca_id VARCHAR, p_responsable_id VARCHAR, p_fecha DATE
) LANGUAGE plpgsql AS $$
DECLARE v_historial VARCHAR; v_actual VARCHAR;
BEGIN
    SELECT responsable_id INTO v_actual FROM fincas WHERE productor_id = p_productor_id AND finca_id = p_finca_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La finca % del productor % no existe', p_finca_id, p_productor_id USING ERRCODE = 'P0002';
    END IF;
    SELECT historial_responsables_id INTO v_historial
    FROM historiales_responsable WHERE productor_id = p_productor_id AND finca_id = p_finca_id;
    IF v_historial IS NULL THEN
        RAISE EXCEPTION 'La finca % del productor % no tiene historial de responsables', p_finca_id, p_productor_id
            USING ERRCODE = 'P0002';
    END IF;
    IF v_actual IS NOT DISTINCT FROM p_responsable_id THEN
        RAISE EXCEPTION 'El responsable actual de la finca ya es %', coalesce(p_responsable_id, 'ninguno') USING ERRCODE = '22023';
    END IF;
    UPDATE registro_en_historial SET fecha_de_salida_como_responsable = p_fecha
    WHERE historial_responsables_id = v_historial AND fecha_de_salida_como_responsable IS NULL;
    IF p_responsable_id IS NOT NULL THEN
        INSERT INTO registro_en_historial (
            historial_responsables_id, productor_id, finca_id, responsable_id, fecha_de_ingreso_como_responsable
        ) VALUES (v_historial, p_productor_id, p_finca_id, p_responsable_id, p_fecha);
    END IF;
    UPDATE fincas SET responsable_id = p_responsable_id WHERE productor_id = p_productor_id AND finca_id = p_finca_id;
END $$;

COMMIT;