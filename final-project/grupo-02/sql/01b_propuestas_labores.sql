-- PROYECTO FINAL - TALLER RUTA 27
-- Grupo 02
-- Propuestas, labores y autorizaciones.

-- RN-10: conservar las versiones de las propuestas.

CREATE TABLE propuesta (
    propuesta_id INTEGER PRIMARY KEY
        CHECK (propuesta_id > 0),

    orden_id INTEGER NOT NULL
        REFERENCES orden_trabajo(orden_id),

    version INTEGER NOT NULL
        CHECK (version >= 1),

    fecha_hora TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    observacion TEXT,

    UNIQUE (orden_id, version),
    UNIQUE (propuesta_id, orden_id)
);


-- Permite comprobar que un hallazgo pertenece
-- a la misma orden que la labor.

ALTER TABLE hallazgo
    ADD CONSTRAINT uq_hallazgo_orden
    UNIQUE (hallazgo_id, orden_id);


-- RN-12 y RN-15: trabajos, dependencias y emergencias.

CREATE TABLE labor (
    labor_id INTEGER PRIMARY KEY
        CHECK (labor_id > 0),

    propuesta_id INTEGER NOT NULL,

    orden_id INTEGER NOT NULL,

    hallazgo_id INTEGER,

    descripcion TEXT NOT NULL
        CHECK (TRIM(descripcion) <> ''),

    precio_estimado NUMERIC(12,2) NOT NULL
        CHECK (precio_estimado >= 0),

    estado_labor VARCHAR(20) NOT NULL
        DEFAULT 'Pendiente'
        CHECK (estado_labor IN (
            'Pendiente',
            'En proceso',
            'Completada',
            'Suspendida',
            'Anulada'
        )),

    labor_previa_id INTEGER,

    labor_revisada_id INTEGER
        REFERENCES labor(labor_id),

    emergencia_justificacion TEXT,

    UNIQUE (labor_id, orden_id),
    UNIQUE (labor_id, propuesta_id, orden_id),

    FOREIGN KEY (propuesta_id, orden_id)
        REFERENCES propuesta(propuesta_id, orden_id),

    FOREIGN KEY (hallazgo_id, orden_id)
        REFERENCES hallazgo(hallazgo_id, orden_id),

    FOREIGN KEY (labor_previa_id, orden_id)
        REFERENCES labor(labor_id, orden_id),

    CHECK (
        labor_previa_id IS NULL
        OR labor_previa_id <> labor_id
    ),

    CHECK (
        labor_revisada_id IS NULL
        OR labor_revisada_id <> labor_id
    ),

    CHECK (
        emergencia_justificacion IS NULL
        OR TRIM(emergencia_justificacion) <> ''
    )
);


-- Identificar la facultad exacta utilizada
-- al registrar una autorizacion.

ALTER TABLE facultad_cliente_orden
    ADD CONSTRAINT uq_facultad_contexto
    UNIQUE (facultad_id, orden_id, cliente_id);


-- RN-11: decisiones individuales por labor.

CREATE TABLE autorizacion_labor (
    autorizacion_id INTEGER
        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    labor_id INTEGER NOT NULL,

    propuesta_id INTEGER NOT NULL,

    orden_id INTEGER NOT NULL,

    autorizador_cliente_id INTEGER NOT NULL,

    facultad_id INTEGER NOT NULL,

    decision VARCHAR(15) NOT NULL
        CHECK (decision IN (
            'Aceptada',
            'Rechazada',
            'Pendiente'
        )),

    fecha_hora TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    medio VARCHAR(20) NOT NULL
        CHECK (medio IN (
            'Teléfono',
            'Correo',
            'Mensaje',
            'Presencial',
            'Otro'
        )),

    FOREIGN KEY (labor_id, propuesta_id, orden_id)
        REFERENCES labor(
            labor_id, propuesta_id, orden_id
        ),

    FOREIGN KEY (
        facultad_id,
        orden_id,
        autorizador_cliente_id
    )
        REFERENCES facultad_cliente_orden(
            facultad_id,
            orden_id,
            cliente_id
        ),

    UNIQUE (autorizacion_id, labor_id)
);


-- Identifica la autorizacion que realmente
-- habilito el inicio de una labor.

ALTER TABLE labor
    ADD COLUMN autorizacion_aplicada_id INTEGER;

ALTER TABLE labor
    ADD CONSTRAINT fk_labor_autorizacion_aplicada
    FOREIGN KEY (autorizacion_aplicada_id, labor_id)
    REFERENCES autorizacion_labor(
        autorizacion_id, labor_id
    );


-- Historial de la ejecucion tecnica.

CREATE TABLE historial_labor (
    historial_labor_id INTEGER
        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    labor_id INTEGER NOT NULL
        REFERENCES labor(labor_id),

    estado_anterior VARCHAR(20)
        CHECK (estado_anterior IN (
            'Pendiente',
            'En proceso',
            'Completada',
            'Suspendida',
            'Anulada'
        )),

    estado_nuevo VARCHAR(20) NOT NULL
        CHECK (estado_nuevo IN (
            'Pendiente',
            'En proceso',
            'Completada',
            'Suspendida',
            'Anulada'
        )),

    fecha_hora TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    personal_id INTEGER NOT NULL
        REFERENCES personal(personal_id),

    motivo TEXT NOT NULL
        CHECK (TRIM(motivo) <> ''),

    CHECK (
        estado_anterior
        IS DISTINCT FROM estado_nuevo
    )
);


-- Indices para consultar decisiones e historiales.

CREATE INDEX idx_autorizacion_labor_ultima
    ON autorizacion_labor (
        labor_id,
        fecha_hora DESC,
        autorizacion_id DESC
    );

CREATE INDEX idx_historial_labor_ultimo
    ON historial_labor (
        labor_id,
        fecha_hora DESC,
        historial_labor_id DESC
    );