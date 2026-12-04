-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Participacion tecnica, repuestos, inventario,
-- entregas, garantias y reclamos.


-- RN-13: Participacion de los tecnicos.

CREATE TABLE participacion_tecnica (
    participacion_id INTEGER
        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    labor_id INTEGER NOT NULL
        REFERENCES labor(labor_id),

    tecnico_id INTEGER NOT NULL
        REFERENCES personal(personal_id),

    inicio TIMESTAMP NOT NULL,

    fin TIMESTAMP,

    minutos_dedicados INTEGER NOT NULL
        CHECK (minutos_dedicados >= 0),

    descripcion_participacion TEXT NOT NULL
        CHECK (TRIM(descripcion_participacion) <> ''),

    CHECK (fin IS NULL OR fin >= inicio),

    CHECK (
        fin IS NULL
        OR minutos_dedicados <=
            EXTRACT(EPOCH FROM (fin - inicio)) / 60
    )
);


-- RN-14: Historial de especialidades.

CREATE TABLE especialidad_tecnico (
    especialidad_id INTEGER
        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    tecnico_id INTEGER NOT NULL
        REFERENCES personal(personal_id),

    especialidad VARCHAR(30) NOT NULL
        CHECK (especialidad IN (
            'Electricidad',
            'Frenos',
            'Mecánica general',
            'Otra'
        )),

    fecha_inicio DATE NOT NULL,

    fecha_fin DATE,

    CHECK (
        fecha_fin IS NULL
        OR fecha_fin >= fecha_inicio
    ),

    UNIQUE (
        tecnico_id,
        especialidad,
        fecha_inicio
    )
);


-- RN-16: Pruebas realizadas sobre las labores.
-- La medicion es opcional porque algunas pruebas
-- tienen resultados solamente descriptivos.

CREATE TABLE prueba (
    prueba_id INTEGER
        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    labor_id INTEGER NOT NULL
        REFERENCES labor(labor_id),

    personal_id INTEGER NOT NULL
        REFERENCES personal(personal_id),

    fecha_hora TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    tipo_prueba TEXT NOT NULL
        CHECK (TRIM(tipo_prueba) <> ''),

    medicion TEXT,

    resultado TEXT NOT NULL
        CHECK (TRIM(resultado) <> ''),

    satisfactoria BOOLEAN NOT NULL
);


-- RN-17: Catalogo de repuestos.

CREATE TABLE repuesto (
    repuesto_id VARCHAR(30) PRIMARY KEY
        CHECK (TRIM(repuesto_id) <> ''),

    descripcion TEXT NOT NULL
        CHECK (TRIM(descripcion) <> ''),

    marca VARCHAR(80) NOT NULL
        CHECK (TRIM(marca) <> ''),

    unidad_manejo VARCHAR(15) NOT NULL
        CHECK (unidad_manejo IN (
            'Unidad',
            'Juego',
            'Litro',
            'Metro',
            'Otro'
        ))
);


-- Codigos y precios de referencia por proveedor.

CREATE TABLE proveedor_repuesto (
    proveedor_repuesto_id INTEGER
        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    repuesto_id VARCHAR(30) NOT NULL
        REFERENCES repuesto(repuesto_id),

    proveedor_nombre VARCHAR(150) NOT NULL
        CHECK (TRIM(proveedor_nombre) <> ''),

    codigo_proveedor VARCHAR(60) NOT NULL
        CHECK (TRIM(codigo_proveedor) <> ''),

    precio_referencia NUMERIC(12,2)
        CHECK (precio_referencia >= 0),

    UNIQUE (proveedor_nombre, codigo_proveedor)
);


-- RN-18: Repuestos incluidos en el presupuesto.

CREATE TABLE repuesto_propuesto (
    repuesto_propuesto_id INTEGER
        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    labor_id INTEGER NOT NULL
        REFERENCES labor(labor_id),

    repuesto_id VARCHAR(30) NOT NULL
        REFERENCES repuesto(repuesto_id),

    cantidad_estimada NUMERIC(12,3) NOT NULL
        CHECK (cantidad_estimada > 0),

    precio_unitario_estimado NUMERIC(12,2) NOT NULL
        CHECK (precio_unitario_estimado >= 0)
);


-- RN-18: Repuestos realmente utilizados.
-- Se conserva el precio cargado al cliente.

CREATE TABLE consumo_repuesto (
    consumo_id INTEGER
        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    labor_id INTEGER NOT NULL,

    orden_id INTEGER NOT NULL,

    repuesto_id VARCHAR(30) NOT NULL
        REFERENCES repuesto(repuesto_id),

    cantidad_utilizada NUMERIC(12,3) NOT NULL
        CHECK (cantidad_utilizada > 0),

    precio_unitario_cargado NUMERIC(12,2) NOT NULL
        CHECK (precio_unitario_cargado >= 0),

    fecha_hora TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (labor_id, orden_id)
        REFERENCES labor(labor_id, orden_id),

    UNIQUE (consumo_id, repuesto_id, orden_id)
);


-- RN-19: Movimientos de inventario.
-- Los consumos deben tener un origen identificable.

CREATE TABLE movimiento_inventario (
    movimiento_id INTEGER
        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    repuesto_id VARCHAR(30) NOT NULL
        REFERENCES repuesto(repuesto_id),

    orden_id INTEGER
        REFERENCES orden_trabajo(orden_id),

    tipo_movimiento VARCHAR(20) NOT NULL
        CHECK (tipo_movimiento IN (
            'Entrada',
            'Reserva',
            'Liberación',
            'Consumo',
            'Ajuste'
        )),

    cantidad NUMERIC(12,3) NOT NULL
        CHECK (cantidad > 0),

    fecha_hora TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    consumo_id INTEGER UNIQUE,

    personal_id INTEGER NOT NULL
        REFERENCES personal(personal_id),

    motivo TEXT NOT NULL
        CHECK (TRIM(motivo) <> ''),

    sentido_ajuste SMALLINT,

    FOREIGN KEY (consumo_id, repuesto_id, orden_id)
        REFERENCES consumo_repuesto(
            consumo_id, repuesto_id, orden_id
        ),

    CHECK (
        tipo_movimiento NOT IN (
            'Reserva', 'Liberación', 'Consumo'
        )
        OR orden_id IS NOT NULL
    ),

    CHECK (
        (tipo_movimiento = 'Consumo'
            AND consumo_id IS NOT NULL)
        OR
        (tipo_movimiento <> 'Consumo'
            AND consumo_id IS NULL)
    ),

    CHECK (
        (tipo_movimiento = 'Ajuste'
            AND sentido_ajuste IS NOT NULL
            AND sentido_ajuste IN (-1, 1))
        OR
        (tipo_movimiento <> 'Ajuste'
            AND sentido_ajuste IS NULL)
    )
);


-- Registro de las piezas retiradas del vehiculo.

CREATE TABLE pieza_retirada (
    pieza_retirada_id INTEGER
        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    labor_id INTEGER NOT NULL
        REFERENCES labor(labor_id),

    descripcion TEXT NOT NULL
        CHECK (TRIM(descripcion) <> ''),

    destino VARCHAR(35) NOT NULL
        CHECK (destino IN (
            'Entregada cliente',
            'Desechada autorizada',
            'Conservada temporalmente'
        )),

    fecha_hora TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP
);


-- RN-20: Entrega del vehiculo.
-- Una orden tiene como maximo una entrega final.

CREATE TABLE entrega (
    entrega_id INTEGER
        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    orden_id INTEGER NOT NULL UNIQUE
        REFERENCES orden_trabajo(orden_id),

    retira_cliente_id INTEGER NOT NULL
        REFERENCES cliente(cliente_id),

    facultad_id INTEGER NOT NULL,

    fecha_hora TIMESTAMP NOT NULL,

    kilometraje_salida INTEGER NOT NULL
        CHECK (kilometraje_salida >= 0),

    revision_final TEXT NOT NULL
        CHECK (TRIM(revision_final) <> ''),

    recomendaciones_futuras TEXT,

    conformidad VARCHAR(15) NOT NULL
        CHECK (conformidad IN (
            'Conforme', 'Inconforme'
        )),

    observaciones TEXT,

    FOREIGN KEY (
        facultad_id,
        orden_id,
        retira_cliente_id
    )
        REFERENCES facultad_cliente_orden(
            facultad_id,
            orden_id,
            cliente_id
        )
);


-- RN-21 y RN-22: Garantia otorgada.
-- Se separa la garantia del reclamo para que
-- pueda existir antes de una reclamacion.

CREATE TABLE garantia (
    garantia_id INTEGER
        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    labor_id INTEGER NOT NULL
        REFERENCES labor(labor_id),

    fecha_inicio DATE NOT NULL,

    kilometraje_inicio INTEGER NOT NULL
        CHECK (kilometraje_inicio >= 0),

    periodo_garantia_dias INTEGER
        CHECK (periodo_garantia_dias >= 0),

    kilometraje_garantia INTEGER
        CHECK (kilometraje_garantia >= 0),

    condiciones TEXT NOT NULL
        CHECK (TRIM(condiciones) <> ''),

    CHECK (
        periodo_garantia_dias IS NOT NULL
        OR kilometraje_garantia IS NOT NULL
    ),

    UNIQUE (garantia_id, labor_id)
);


-- Reclamos vinculados con una garantia existente.

CREATE TABLE garantia_reclamo (
    reclamo_id INTEGER
        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    orden_nueva_id INTEGER NOT NULL UNIQUE
        REFERENCES orden_trabajo(orden_id),

    garantia_id INTEGER NOT NULL,

    labor_anterior_id INTEGER NOT NULL,

    evaluacion TEXT NOT NULL
        CHECK (TRIM(evaluacion) <> ''),

    decision VARCHAR(15) NOT NULL
        CHECK (decision IN (
            'Aceptada',
            'Rechazada',
            'Pendiente'
        )),

    justificacion TEXT NOT NULL
        CHECK (TRIM(justificacion) <> ''),

    FOREIGN KEY (garantia_id, labor_anterior_id)
        REFERENCES garantia(garantia_id, labor_id)
);


-- Indices complementarios para las consultas.

CREATE INDEX idx_participacion_labor
    ON participacion_tecnica(labor_id);

CREATE INDEX idx_prueba_labor
    ON prueba(labor_id);

CREATE INDEX idx_repuesto_propuesto_labor
    ON repuesto_propuesto(labor_id);

CREATE INDEX idx_consumo_labor
    ON consumo_repuesto(labor_id);

CREATE INDEX idx_movimiento_repuesto
    ON movimiento_inventario(repuesto_id);

CREATE INDEX idx_garantia_labor
    ON garantia(labor_id);