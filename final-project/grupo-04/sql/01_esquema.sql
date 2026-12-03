-- IC-4301 | Segunda entrega | Grupo 04 | Alquileres El Roble
-- Esquema fisico COMPLETO: 29 relaciones del resultado normalizado (Proyecto 1).
-- Objetivo: PostgreSQL 17, base NUEVA y vacia, rol propietario sin superusuario.
-- Una ejecucion por base limpia. No elimina ni reutiliza objetos existentes.
-- Ejecutar: psql -X -v ON_ERROR_STOP=1 -d <base_nueva> -f 01_esquema.sql
--
-- Origen de cada tabla (ver Control_de_Cambios.md):
--   REUTILIZADAS SIN CAMBIO desde lab03/grupo-04/sql/01_esquema.sql (Lab 3):
--     persona, cliente, facultad, autorizacion, autorizacion_facultad.
--   NUEVAS en esta entrega (24): contacto_cliente, suspension_cliente,
--     certificacion_persona, tipo_recurso, certificacion_requerida,
--     accesorio_requerido, unidad, tarifa, reservacion, reserva, detalle_reserva,
--     contrato, asignacion, inspeccion_salida, entrega, devolucion,
--     inspeccion_retorno, garantia, prorroga, incidencia, cargo,
--     cargo_asignacion, cargo_incidencia, mantenimiento.
--
-- Convenciones (DF-01 a DF-04 del Lab 3): snake_case, claves bigint explicitas,
-- textos en text no vacios, instantes en timestamptz (-06), montos numeric(12,2)
-- con moneda de 3 letras mayusculas (formato ISO 4217), FK con RESTRICT.
-- Intervalos de tiempo: [inicio, fin) (DL-01).
--
-- Las condiciones ENTRE tablas (contexto, orden temporal entre hechos, traslapes,
-- minimos de filas hijas, coherencia de estados) NO se expresan aqui: se
-- implementaran en las rutinas/triggers del siguiente paso. Ver lista al final.

BEGIN;

-- ===== Reutilizadas sin cambio (Lab 3) =====
CREATE TABLE public.persona (
    id_persona bigint NOT NULL,
    tipo_identificacion text NOT NULL,
    identificacion text NOT NULL,
    nombre text NOT NULL,
    CONSTRAINT pk_persona PRIMARY KEY (id_persona),
    CONSTRAINT uq_persona_documento UNIQUE (tipo_identificacion, identificacion),
    CONSTRAINT ck_persona_tipo_no_vacio CHECK (btrim(tipo_identificacion) <> ''),
    CONSTRAINT ck_persona_identificacion_no_vacia CHECK (btrim(identificacion) <> ''),
    CONSTRAINT ck_persona_nombre_no_vacio CHECK (btrim(nombre) <> '')
);

CREATE TABLE public.cliente (
    id_cliente bigint NOT NULL,
    tipo_cliente text NOT NULL,
    id_persona bigint,
    identificacion_organizacion text,
    razon_social text,
    direccion text NOT NULL,
    CONSTRAINT pk_cliente PRIMARY KEY (id_cliente),
    CONSTRAINT uq_cliente_persona UNIQUE (id_persona),
    CONSTRAINT uq_cliente_identificacion_org UNIQUE (identificacion_organizacion),
    CONSTRAINT fk_cliente_persona FOREIGN KEY (id_persona)
        REFERENCES public.persona (id_persona)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_cliente_tipo CHECK (tipo_cliente IN ('Física', 'Organización')),
    CONSTRAINT ck_cliente_datos_por_tipo CHECK (
        (tipo_cliente = 'Física'
            AND id_persona IS NOT NULL
            AND identificacion_organizacion IS NULL
            AND razon_social IS NULL)
        OR
        (tipo_cliente = 'Organización'
            AND id_persona IS NULL
            AND identificacion_organizacion IS NOT NULL
            AND razon_social IS NOT NULL)
    ),
    CONSTRAINT ck_cliente_identificacion_org_no_vacia CHECK (
        identificacion_organizacion IS NULL OR btrim(identificacion_organizacion) <> ''
    ),
    CONSTRAINT ck_cliente_razon_social_no_vacia CHECK (
        razon_social IS NULL OR btrim(razon_social) <> ''
    ),
    CONSTRAINT ck_cliente_direccion_no_vacia CHECK (btrim(direccion) <> '')
);

CREATE TABLE public.facultad (
    id_facultad bigint NOT NULL,
    nombre text NOT NULL,
    CONSTRAINT pk_facultad PRIMARY KEY (id_facultad),
    CONSTRAINT uq_facultad_nombre UNIQUE (nombre),
    CONSTRAINT ck_facultad_nombre_no_vacio CHECK (btrim(nombre) <> '')
);

CREATE TABLE public.autorizacion (
    id_autorizacion bigint NOT NULL,
    id_cliente bigint NOT NULL,
    id_persona bigint NOT NULL,
    inicio_vigencia timestamp with time zone NOT NULL,
    fin_vigencia timestamp with time zone,
    CONSTRAINT pk_autorizacion PRIMARY KEY (id_autorizacion),
    CONSTRAINT fk_autorizacion_cliente FOREIGN KEY (id_cliente)
        REFERENCES public.cliente (id_cliente)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_autorizacion_persona FOREIGN KEY (id_persona)
        REFERENCES public.persona (id_persona)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_autorizacion_periodo CHECK (
        fin_vigencia IS NULL OR fin_vigencia > inicio_vigencia
    )
);

CREATE TABLE public.autorizacion_facultad (
    id_autorizacion bigint NOT NULL,
    id_facultad bigint NOT NULL,
    CONSTRAINT pk_autorizacion_facultad PRIMARY KEY (id_autorizacion, id_facultad),
    CONSTRAINT fk_aut_fac_autorizacion FOREIGN KEY (id_autorizacion)
        REFERENCES public.autorizacion (id_autorizacion)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_aut_fac_facultad FOREIGN KEY (id_facultad)
        REFERENCES public.facultad (id_facultad)
        ON DELETE RESTRICT ON UPDATE RESTRICT
);

COMMENT ON TABLE public.persona IS
    'Identidad de personas reutilizada por clientes fisicos, autorizaciones, personal y participantes de los hechos.';
COMMENT ON TABLE public.cliente IS
    'Cliente fisico u organizacion; conserva campos condicionales de AS-01.';
COMMENT ON TABLE public.facultad IS
    'Catalogo administrable de acciones concedibles por organizaciones, conforme a AS-03.';
COMMENT ON TABLE public.autorizacion IS
    'Otorgamiento con vigencia [inicio, fin). Tipo organizacion y minimo de facultades requieren validacion procedimental.';
COMMENT ON TABLE public.autorizacion_facultad IS
    'Facultades de un otorgamiento; la pareja es unica, no cada componente.';
COMMENT ON COLUMN public.autorizacion.fin_vigencia IS
    'Limite excluido segun DL-01; NULL significa sin fin establecido.';

-- ===== Clientes: contactos y suspensiones =====
CREATE TABLE public.contacto_cliente (
    id_cliente bigint NOT NULL,
    tipo_contacto text NOT NULL,
    valor_contacto text NOT NULL,
    CONSTRAINT pk_contacto_cliente PRIMARY KEY (id_cliente, tipo_contacto, valor_contacto),
    CONSTRAINT fk_contacto_cliente FOREIGN KEY (id_cliente)
        REFERENCES public.cliente (id_cliente) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_contacto_tipo_no_vacio CHECK (btrim(tipo_contacto) <> ''),
    CONSTRAINT ck_contacto_valor_no_vacio CHECK (btrim(valor_contacto) <> '')
);

CREATE TABLE public.suspension_cliente (
    id_cliente bigint NOT NULL,
    numero_suspension integer NOT NULL,
    inicio timestamp with time zone NOT NULL,
    fin timestamp with time zone NOT NULL,
    motivo text NOT NULL,
    id_responsable bigint NOT NULL,
    CONSTRAINT pk_suspension_cliente PRIMARY KEY (id_cliente, numero_suspension),
    CONSTRAINT fk_suspension_cliente FOREIGN KEY (id_cliente)
        REFERENCES public.cliente (id_cliente) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_suspension_responsable FOREIGN KEY (id_responsable)
        REFERENCES public.persona (id_persona) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_suspension_numero CHECK (numero_suspension > 0),
    CONSTRAINT ck_suspension_periodo CHECK (fin > inicio),
    CONSTRAINT ck_suspension_motivo CHECK (btrim(motivo) <> '')
);

CREATE TABLE public.certificacion_persona (
    id_certificacion bigint NOT NULL,
    id_persona bigint NOT NULL,
    tipo_certificacion text NOT NULL,
    entidad_emisora text NOT NULL,
    fecha_vencimiento date NOT NULL,
    CONSTRAINT pk_certificacion_persona PRIMARY KEY (id_certificacion),
    CONSTRAINT fk_certificacion_persona FOREIGN KEY (id_persona)
        REFERENCES public.persona (id_persona) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_certificacion_tipo CHECK (btrim(tipo_certificacion) <> ''),
    CONSTRAINT ck_certificacion_emisora CHECK (btrim(entidad_emisora) <> '')
);

-- ===== Catalogo e inventario =====
CREATE TABLE public.tipo_recurso (
    id_tipo bigint NOT NULL,
    nombre text NOT NULL,
    clase_recurso text NOT NULL,
    categoria text NOT NULL,
    caracteristicas text NOT NULL,
    requisitos_operacion text,
    monto_referencia numeric(12,2) NOT NULL,
    moneda_referencia text NOT NULL,
    unidad_cobro_referencia text NOT NULL,
    CONSTRAINT pk_tipo_recurso PRIMARY KEY (id_tipo),
    CONSTRAINT ck_tipo_nombre CHECK (btrim(nombre) <> ''),
    CONSTRAINT ck_tipo_clase CHECK (clase_recurso IN ('Equipo', 'Accesorio')),
    CONSTRAINT ck_tipo_categoria CHECK (btrim(categoria) <> ''),
    CONSTRAINT ck_tipo_caracteristicas CHECK (btrim(caracteristicas) <> ''),
    CONSTRAINT ck_tipo_requisitos CHECK (requisitos_operacion IS NULL OR btrim(requisitos_operacion) <> ''),
    CONSTRAINT ck_tipo_monto CHECK (monto_referencia >= 0),
    CONSTRAINT ck_tipo_moneda CHECK (length(moneda_referencia) = 3 AND moneda_referencia = upper(moneda_referencia)),
    CONSTRAINT ck_tipo_unidad_cobro CHECK (unidad_cobro_referencia IN ('hora', 'día', 'semana'))
);

CREATE TABLE public.certificacion_requerida (
    id_tipo bigint NOT NULL,
    tipo_certificacion text NOT NULL,
    CONSTRAINT pk_certificacion_requerida PRIMARY KEY (id_tipo, tipo_certificacion),
    CONSTRAINT fk_cert_requerida_tipo FOREIGN KEY (id_tipo)
        REFERENCES public.tipo_recurso (id_tipo) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_cert_requerida_tipo CHECK (btrim(tipo_certificacion) <> '')
);

CREATE TABLE public.accesorio_requerido (
    id_tipo_equipo bigint NOT NULL,
    id_tipo_accesorio bigint NOT NULL,
    cantidad integer NOT NULL,
    obligatorio boolean NOT NULL,
    CONSTRAINT pk_accesorio_requerido PRIMARY KEY (id_tipo_equipo, id_tipo_accesorio),
    CONSTRAINT fk_acc_req_equipo FOREIGN KEY (id_tipo_equipo)
        REFERENCES public.tipo_recurso (id_tipo) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_acc_req_accesorio FOREIGN KEY (id_tipo_accesorio)
        REFERENCES public.tipo_recurso (id_tipo) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_acc_req_distintos CHECK (id_tipo_equipo <> id_tipo_accesorio),
    CONSTRAINT ck_acc_req_cantidad CHECK (cantidad > 0)
);

CREATE TABLE public.unidad (
    codigo_inventario text NOT NULL,
    id_tipo bigint NOT NULL,
    numero_serie text,
    fecha_adquisicion date NOT NULL,
    condicion_actual text NOT NULL,
    estado_actual text NOT NULL,
    CONSTRAINT pk_unidad PRIMARY KEY (codigo_inventario),
    CONSTRAINT fk_unidad_tipo FOREIGN KEY (id_tipo)
        REFERENCES public.tipo_recurso (id_tipo) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_unidad_codigo CHECK (btrim(codigo_inventario) <> ''),
    CONSTRAINT ck_unidad_serie CHECK (numero_serie IS NULL OR btrim(numero_serie) <> ''),
    CONSTRAINT ck_unidad_condicion CHECK (btrim(condicion_actual) <> ''),
    CONSTRAINT ck_unidad_estado CHECK (estado_actual IN
        ('disponible', 'reservada', 'entregada', 'en inspección', 'en mantenimiento', 'retirada'))
);

-- ===== Tarifas (versiones inmutables, AS-06) =====
CREATE TABLE public.tarifa (
    id_tarifa_version bigint NOT NULL,
    monto numeric(12,2) NOT NULL,
    moneda text NOT NULL,
    unidad_cobro text NOT NULL,
    inicio_vigencia timestamp with time zone NOT NULL,
    fin_vigencia timestamp with time zone,
    categoria_aplicable text,
    temporada_aplicable text,
    id_cliente_convenio bigint,
    CONSTRAINT pk_tarifa PRIMARY KEY (id_tarifa_version),
    CONSTRAINT fk_tarifa_cliente_convenio FOREIGN KEY (id_cliente_convenio)
        REFERENCES public.cliente (id_cliente) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_tarifa_monto CHECK (monto >= 0),
    CONSTRAINT ck_tarifa_moneda CHECK (length(moneda) = 3 AND moneda = upper(moneda)),
    CONSTRAINT ck_tarifa_unidad CHECK (unidad_cobro IN ('hora', 'día', 'semana')),
    CONSTRAINT ck_tarifa_periodo CHECK (fin_vigencia IS NULL OR fin_vigencia > inicio_vigencia),
    CONSTRAINT ck_tarifa_categoria CHECK (categoria_aplicable IS NULL OR btrim(categoria_aplicable) <> ''),
    CONSTRAINT ck_tarifa_temporada CHECK (temporada_aplicable IS NULL OR btrim(temporada_aplicable) <> '')
);

-- ===== Reservaciones y versiones =====
CREATE TABLE public.reservacion (
    numero_reserva bigint NOT NULL,
    id_cliente bigint NOT NULL,
    CONSTRAINT pk_reservacion PRIMARY KEY (numero_reserva),
    CONSTRAINT fk_reservacion_cliente FOREIGN KEY (id_cliente)
        REFERENCES public.cliente (id_cliente) ON DELETE RESTRICT ON UPDATE RESTRICT
);

CREATE TABLE public.reserva (
    id_reserva_version bigint NOT NULL,
    numero_reserva bigint NOT NULL,
    numero_version integer NOT NULL,
    id_version_anterior bigint,
    fecha_registro timestamp with time zone NOT NULL,
    inicio_solicitado timestamp with time zone NOT NULL,
    fin_solicitado timestamp with time zone NOT NULL,
    lugar_uso text NOT NULL,
    estado text NOT NULL,
    motivo_cambio text,
    id_solicitante bigint NOT NULL,
    id_responsable_registro bigint NOT NULL,
    CONSTRAINT pk_reserva PRIMARY KEY (id_reserva_version),
    CONSTRAINT uq_reserva_numero_version UNIQUE (numero_reserva, numero_version),
    CONSTRAINT uq_reserva_version_anterior UNIQUE (id_version_anterior),
    CONSTRAINT uq_reserva_version_numero UNIQUE (id_reserva_version, numero_reserva),
    CONSTRAINT fk_reserva_reservacion FOREIGN KEY (numero_reserva)
        REFERENCES public.reservacion (numero_reserva) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_reserva_anterior FOREIGN KEY (id_version_anterior, numero_reserva)
        REFERENCES public.reserva (id_reserva_version, numero_reserva) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_reserva_solicitante FOREIGN KEY (id_solicitante)
        REFERENCES public.persona (id_persona) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_reserva_responsable FOREIGN KEY (id_responsable_registro)
        REFERENCES public.persona (id_persona) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_reserva_numero_version CHECK (numero_version >= 1),
    CONSTRAINT ck_reserva_cadena CHECK (
        (numero_version = 1 AND id_version_anterior IS NULL)
        OR (numero_version > 1 AND id_version_anterior IS NOT NULL)),
    CONSTRAINT ck_reserva_no_autoreferencia CHECK (id_version_anterior IS NULL OR id_version_anterior <> id_reserva_version),
    CONSTRAINT ck_reserva_periodo CHECK (fin_solicitado > inicio_solicitado),
    CONSTRAINT ck_reserva_lugar CHECK (btrim(lugar_uso) <> ''),
    CONSTRAINT ck_reserva_estado CHECK (estado IN
        ('solicitada', 'cotizada', 'confirmada', 'cancelada', 'vencida', 'convertida')),
    CONSTRAINT ck_reserva_motivo CHECK (motivo_cambio IS NULL OR btrim(motivo_cambio) <> '')
);

CREATE TABLE public.detalle_reserva (
    id_detalle bigint NOT NULL,
    id_reserva_version bigint NOT NULL,
    id_tipo bigint NOT NULL,
    cantidad integer NOT NULL,
    id_tarifa_cotizada bigint,
    CONSTRAINT pk_detalle_reserva PRIMARY KEY (id_detalle),
    CONSTRAINT fk_detalle_reserva_version FOREIGN KEY (id_reserva_version)
        REFERENCES public.reserva (id_reserva_version) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_detalle_reserva_tipo FOREIGN KEY (id_tipo)
        REFERENCES public.tipo_recurso (id_tipo) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_detalle_reserva_tarifa FOREIGN KEY (id_tarifa_cotizada)
        REFERENCES public.tarifa (id_tarifa_version) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_detalle_cantidad CHECK (cantidad > 0)
);

-- ===== Contratos =====
CREATE TABLE public.contrato (
    numero_contrato bigint NOT NULL,
    id_cliente bigint NOT NULL,
    id_reserva_version bigint,
    fecha_celebracion timestamp with time zone NOT NULL,
    inicio_original timestamp with time zone NOT NULL,
    fin_original timestamp with time zone NOT NULL,
    lugar_uso text NOT NULL,
    referencia_condiciones text NOT NULL,
    fecha_aceptacion timestamp with time zone NOT NULL,
    estado text NOT NULL,
    situacion_saldo text NOT NULL,
    CONSTRAINT pk_contrato PRIMARY KEY (numero_contrato),
    CONSTRAINT uq_contrato_reserva_version UNIQUE (id_reserva_version),
    CONSTRAINT fk_contrato_cliente FOREIGN KEY (id_cliente)
        REFERENCES public.cliente (id_cliente) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_contrato_reserva_version FOREIGN KEY (id_reserva_version)
        REFERENCES public.reserva (id_reserva_version) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_contrato_periodo CHECK (fin_original > inicio_original),
    CONSTRAINT ck_contrato_lugar CHECK (btrim(lugar_uso) <> ''),
    CONSTRAINT ck_contrato_condiciones CHECK (btrim(referencia_condiciones) <> ''),
    CONSTRAINT ck_contrato_estado CHECK (estado IN ('activo', 'cerrado')),
    CONSTRAINT ck_contrato_saldo CHECK (situacion_saldo IN ('sin pendiente', 'pendiente'))
);

-- ===== Asignaciones y hechos por unidad =====
CREATE TABLE public.asignacion (
    id_asignacion bigint NOT NULL,
    codigo_inventario text NOT NULL,
    id_detalle bigint,
    numero_contrato bigint,
    id_tarifa_acordada bigint,
    fecha_asignacion timestamp with time zone NOT NULL,
    estado text NOT NULL,
    id_asignacion_anterior bigint,
    fecha_sustitucion timestamp with time zone,
    motivo_sustitucion text,
    id_responsable_sustitucion bigint,
    id_asignacion_equipo bigint,
    CONSTRAINT pk_asignacion PRIMARY KEY (id_asignacion),
    CONSTRAINT uq_asignacion_anterior UNIQUE (id_asignacion_anterior),
    CONSTRAINT fk_asignacion_unidad FOREIGN KEY (codigo_inventario)
        REFERENCES public.unidad (codigo_inventario) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_asignacion_detalle FOREIGN KEY (id_detalle)
        REFERENCES public.detalle_reserva (id_detalle) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_asignacion_contrato FOREIGN KEY (numero_contrato)
        REFERENCES public.contrato (numero_contrato) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_asignacion_tarifa FOREIGN KEY (id_tarifa_acordada)
        REFERENCES public.tarifa (id_tarifa_version) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_asignacion_anterior FOREIGN KEY (id_asignacion_anterior)
        REFERENCES public.asignacion (id_asignacion) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_asignacion_resp_sustitucion FOREIGN KEY (id_responsable_sustitucion)
        REFERENCES public.persona (id_persona) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_asignacion_equipo FOREIGN KEY (id_asignacion_equipo)
        REFERENCES public.asignacion (id_asignacion) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_asignacion_origen CHECK (id_detalle IS NOT NULL OR numero_contrato IS NOT NULL),
    CONSTRAINT ck_asignacion_estado CHECK (estado IN
        ('asignada', 'sustituida', 'liberada', 'entregada', 'devuelta')),
    CONSTRAINT ck_asignacion_sustitucion CHECK (
        (id_asignacion_anterior IS NULL AND fecha_sustitucion IS NULL
            AND motivo_sustitucion IS NULL AND id_responsable_sustitucion IS NULL)
        OR
        (id_asignacion_anterior IS NOT NULL AND fecha_sustitucion IS NOT NULL
            AND motivo_sustitucion IS NOT NULL AND id_responsable_sustitucion IS NOT NULL)),
    CONSTRAINT ck_asignacion_motivo CHECK (motivo_sustitucion IS NULL OR btrim(motivo_sustitucion) <> ''),
    CONSTRAINT ck_asignacion_no_anterior_propia CHECK (id_asignacion_anterior IS NULL OR id_asignacion_anterior <> id_asignacion),
    CONSTRAINT ck_asignacion_no_equipo_propio CHECK (id_asignacion_equipo IS NULL OR id_asignacion_equipo <> id_asignacion)
);

CREATE TABLE public.inspeccion_salida (
    id_asignacion bigint NOT NULL,
    fecha_inspeccion timestamp with time zone NOT NULL,
    condicion text NOT NULL,
    nivel_combustible_carga numeric(10,2),
    unidad_nivel text,
    horas_uso numeric(10,2),
    danos_preexistentes text NOT NULL,
    id_responsable bigint NOT NULL,
    CONSTRAINT pk_inspeccion_salida PRIMARY KEY (id_asignacion),
    CONSTRAINT fk_insp_salida_asignacion FOREIGN KEY (id_asignacion)
        REFERENCES public.asignacion (id_asignacion) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_insp_salida_responsable FOREIGN KEY (id_responsable)
        REFERENCES public.persona (id_persona) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_insp_salida_condicion CHECK (btrim(condicion) <> ''),
    CONSTRAINT ck_insp_salida_nivel CHECK (nivel_combustible_carga IS NULL OR nivel_combustible_carga >= 0),
    CONSTRAINT ck_insp_salida_nivel_unidad CHECK ((nivel_combustible_carga IS NULL) = (unidad_nivel IS NULL)),
    CONSTRAINT ck_insp_salida_unidad CHECK (unidad_nivel IS NULL OR btrim(unidad_nivel) <> ''),
    CONSTRAINT ck_insp_salida_horas CHECK (horas_uso IS NULL OR horas_uso >= 0),
    CONSTRAINT ck_insp_salida_danos CHECK (btrim(danos_preexistentes) <> '')
);

CREATE TABLE public.entrega (
    id_asignacion bigint NOT NULL,
    fecha_entrega timestamp with time zone NOT NULL,
    id_persona_entrega bigint NOT NULL,
    id_persona_recibe bigint NOT NULL,
    constancia_entrega text NOT NULL,
    constancia_recepcion text NOT NULL,
    CONSTRAINT pk_entrega PRIMARY KEY (id_asignacion),
    CONSTRAINT fk_entrega_inspeccion FOREIGN KEY (id_asignacion)
        REFERENCES public.inspeccion_salida (id_asignacion) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_entrega_persona_entrega FOREIGN KEY (id_persona_entrega)
        REFERENCES public.persona (id_persona) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_entrega_persona_recibe FOREIGN KEY (id_persona_recibe)
        REFERENCES public.persona (id_persona) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_entrega_constancia_entrega CHECK (btrim(constancia_entrega) <> ''),
    CONSTRAINT ck_entrega_constancia_recepcion CHECK (btrim(constancia_recepcion) <> '')
);

CREATE TABLE public.devolucion (
    id_asignacion bigint NOT NULL,
    fecha_devolucion timestamp with time zone NOT NULL,
    id_persona_devuelve bigint NOT NULL,
    id_responsable_registro bigint NOT NULL,
    constancia_recepcion text NOT NULL,
    CONSTRAINT pk_devolucion PRIMARY KEY (id_asignacion),
    CONSTRAINT fk_devolucion_entrega FOREIGN KEY (id_asignacion)
        REFERENCES public.entrega (id_asignacion) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_devolucion_persona_devuelve FOREIGN KEY (id_persona_devuelve)
        REFERENCES public.persona (id_persona) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_devolucion_responsable FOREIGN KEY (id_responsable_registro)
        REFERENCES public.persona (id_persona) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_devolucion_constancia CHECK (btrim(constancia_recepcion) <> '')
);

CREATE TABLE public.inspeccion_retorno (
    id_asignacion bigint NOT NULL,
    fecha_inspeccion timestamp with time zone NOT NULL,
    condicion text NOT NULL,
    horas_uso numeric(10,2),
    nivel_combustible_carga numeric(10,2),
    unidad_nivel text,
    observaciones text,
    id_responsable bigint NOT NULL,
    CONSTRAINT pk_inspeccion_retorno PRIMARY KEY (id_asignacion),
    CONSTRAINT fk_insp_retorno_devolucion FOREIGN KEY (id_asignacion)
        REFERENCES public.devolucion (id_asignacion) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_insp_retorno_responsable FOREIGN KEY (id_responsable)
        REFERENCES public.persona (id_persona) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_insp_retorno_condicion CHECK (btrim(condicion) <> ''),
    CONSTRAINT ck_insp_retorno_horas CHECK (horas_uso IS NULL OR horas_uso >= 0),
    CONSTRAINT ck_insp_retorno_nivel CHECK (nivel_combustible_carga IS NULL OR nivel_combustible_carga >= 0),
    CONSTRAINT ck_insp_retorno_nivel_unidad CHECK ((nivel_combustible_carga IS NULL) = (unidad_nivel IS NULL)),
    CONSTRAINT ck_insp_retorno_unidad CHECK (unidad_nivel IS NULL OR btrim(unidad_nivel) <> ''),
    CONSTRAINT ck_insp_retorno_obs CHECK (observaciones IS NULL OR btrim(observaciones) <> '')
);

-- ===== Garantias y prorrogas =====
CREATE TABLE public.garantia (
    id_garantia bigint NOT NULL,
    id_reserva_version bigint,
    numero_contrato bigint,
    tipo text NOT NULL,
    monto numeric(12,2) NOT NULL,
    moneda text NOT NULL,
    estado text NOT NULL,
    fecha_recepcion timestamp with time zone,
    metodo_recepcion text,
    referencia_comprobante text,
    CONSTRAINT pk_garantia PRIMARY KEY (id_garantia),
    CONSTRAINT fk_garantia_reserva_version FOREIGN KEY (id_reserva_version)
        REFERENCES public.reserva (id_reserva_version) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_garantia_contrato FOREIGN KEY (numero_contrato)
        REFERENCES public.contrato (numero_contrato) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_garantia_vinculo CHECK (id_reserva_version IS NOT NULL OR numero_contrato IS NOT NULL),
    CONSTRAINT ck_garantia_tipo CHECK (tipo IN ('garantía', 'depósito')),
    CONSTRAINT ck_garantia_monto CHECK (monto > 0),
    CONSTRAINT ck_garantia_moneda CHECK (length(moneda) = 3 AND moneda = upper(moneda)),
    CONSTRAINT ck_garantia_estado CHECK (estado IN ('pendiente', 'recibida', 'aplicada')),
    CONSTRAINT ck_garantia_recepcion CHECK (
        (estado = 'pendiente' AND fecha_recepcion IS NULL
            AND metodo_recepcion IS NULL AND referencia_comprobante IS NULL)
        OR
        (estado IN ('recibida', 'aplicada') AND fecha_recepcion IS NOT NULL
            AND metodo_recepcion IS NOT NULL AND referencia_comprobante IS NOT NULL)),
    CONSTRAINT ck_garantia_metodo CHECK (metodo_recepcion IS NULL OR btrim(metodo_recepcion) <> ''),
    CONSTRAINT ck_garantia_referencia CHECK (referencia_comprobante IS NULL OR btrim(referencia_comprobante) <> '')
);

CREATE TABLE public.prorroga (
    id_prorroga bigint NOT NULL,
    id_asignacion bigint NOT NULL,
    fecha_solicitud timestamp with time zone NOT NULL,
    nuevo_fin timestamp with time zone NOT NULL,
    estado text NOT NULL,
    id_tarifa_propuesta bigint NOT NULL,
    id_tarifa_aceptada bigint,
    fecha_decision timestamp with time zone,
    motivo_rechazo text,
    id_solicitante bigint NOT NULL,
    id_responsable_decision bigint,
    CONSTRAINT pk_prorroga PRIMARY KEY (id_prorroga),
    CONSTRAINT fk_prorroga_asignacion FOREIGN KEY (id_asignacion)
        REFERENCES public.asignacion (id_asignacion) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_prorroga_tarifa_propuesta FOREIGN KEY (id_tarifa_propuesta)
        REFERENCES public.tarifa (id_tarifa_version) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_prorroga_tarifa_aceptada FOREIGN KEY (id_tarifa_aceptada)
        REFERENCES public.tarifa (id_tarifa_version) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_prorroga_solicitante FOREIGN KEY (id_solicitante)
        REFERENCES public.persona (id_persona) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_prorroga_responsable FOREIGN KEY (id_responsable_decision)
        REFERENCES public.persona (id_persona) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_prorroga_estado CHECK (estado IN ('solicitada', 'aprobada', 'rechazada')),
    CONSTRAINT ck_prorroga_nuevo_fin CHECK (nuevo_fin > fecha_solicitud),
    CONSTRAINT ck_prorroga_decision_fecha CHECK (fecha_decision IS NULL OR fecha_decision >= fecha_solicitud),
    CONSTRAINT ck_prorroga_motivo CHECK (motivo_rechazo IS NULL OR btrim(motivo_rechazo) <> ''),
    CONSTRAINT ck_prorroga_datos_por_estado CHECK (
        (estado = 'solicitada' AND id_tarifa_aceptada IS NULL AND fecha_decision IS NULL
            AND id_responsable_decision IS NULL AND motivo_rechazo IS NULL)
        OR
        (estado = 'aprobada' AND id_tarifa_aceptada IS NOT NULL AND fecha_decision IS NOT NULL
            AND id_responsable_decision IS NOT NULL AND motivo_rechazo IS NULL)
        OR
        (estado = 'rechazada' AND id_tarifa_aceptada IS NULL AND fecha_decision IS NOT NULL
            AND id_responsable_decision IS NOT NULL AND motivo_rechazo IS NOT NULL))
);

-- ===== Incidencias y cargos =====
CREATE TABLE public.incidencia (
    id_incidencia bigint NOT NULL,
    id_asignacion bigint NOT NULL,
    fecha_deteccion timestamp with time zone NOT NULL,
    tipo text NOT NULL,
    descripcion text NOT NULL,
    comparacion_con_salida text NOT NULL,
    estado text NOT NULL,
    id_responsable_resolucion bigint,
    CONSTRAINT pk_incidencia PRIMARY KEY (id_incidencia),
    CONSTRAINT fk_incidencia_entrega FOREIGN KEY (id_asignacion)
        REFERENCES public.entrega (id_asignacion) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_incidencia_responsable FOREIGN KEY (id_responsable_resolucion)
        REFERENCES public.persona (id_persona) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_incidencia_tipo CHECK (btrim(tipo) <> ''),
    CONSTRAINT ck_incidencia_descripcion CHECK (btrim(descripcion) <> ''),
    CONSTRAINT ck_incidencia_comparacion CHECK (btrim(comparacion_con_salida) <> ''),
    CONSTRAINT ck_incidencia_estado CHECK (estado IN
        ('en revisión', 'atribuida al cliente', 'desgaste normal', 'enviada a mantenimiento')),
    CONSTRAINT ck_incidencia_resolucion CHECK ((estado = 'en revisión') = (id_responsable_resolucion IS NULL))
);

CREATE TABLE public.cargo (
    id_cargo bigint NOT NULL,
    numero_contrato bigint NOT NULL,
    concepto text NOT NULL,
    monto_calculado numeric(12,2) NOT NULL,
    moneda text NOT NULL,
    estado text NOT NULL,
    fecha_objecion timestamp with time zone,
    motivo_objecion text,
    fecha_resolucion timestamp with time zone,
    justificacion_resolucion text,
    monto_resuelto numeric(12,2),
    id_responsable_resolucion bigint,
    CONSTRAINT pk_cargo PRIMARY KEY (id_cargo),
    CONSTRAINT fk_cargo_contrato FOREIGN KEY (numero_contrato)
        REFERENCES public.contrato (numero_contrato) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_cargo_responsable FOREIGN KEY (id_responsable_resolucion)
        REFERENCES public.persona (id_persona) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_cargo_concepto CHECK (btrim(concepto) <> ''),
    CONSTRAINT ck_cargo_monto CHECK (monto_calculado > 0),
    CONSTRAINT ck_cargo_moneda CHECK (length(moneda) = 3 AND moneda = upper(moneda)),
    CONSTRAINT ck_cargo_estado CHECK (estado IN
        ('pendiente', 'objetado', 'confirmado', 'modificado', 'anulado')),
    CONSTRAINT ck_cargo_objecion_par CHECK ((fecha_objecion IS NULL) = (motivo_objecion IS NULL)),
    CONSTRAINT ck_cargo_motivo_objecion CHECK (motivo_objecion IS NULL OR btrim(motivo_objecion) <> ''),
    CONSTRAINT ck_cargo_justificacion CHECK (justificacion_resolucion IS NULL OR btrim(justificacion_resolucion) <> ''),
    CONSTRAINT ck_cargo_monto_resuelto CHECK (monto_resuelto IS NULL OR monto_resuelto >= 0),
    CONSTRAINT ck_cargo_datos_por_estado CHECK (
        (estado = 'pendiente' AND fecha_objecion IS NULL AND fecha_resolucion IS NULL
            AND justificacion_resolucion IS NULL AND monto_resuelto IS NULL
            AND id_responsable_resolucion IS NULL)
        OR
        (estado = 'objetado' AND fecha_objecion IS NOT NULL AND fecha_resolucion IS NULL
            AND justificacion_resolucion IS NULL AND monto_resuelto IS NULL
            AND id_responsable_resolucion IS NULL)
        OR
        (estado IN ('confirmado', 'modificado', 'anulado') AND fecha_resolucion IS NOT NULL
            AND justificacion_resolucion IS NOT NULL AND monto_resuelto IS NOT NULL
            AND id_responsable_resolucion IS NOT NULL)),
    CONSTRAINT ck_cargo_confirmado CHECK (estado <> 'confirmado' OR monto_resuelto = monto_calculado),
    CONSTRAINT ck_cargo_anulado CHECK (estado <> 'anulado' OR monto_resuelto = 0)
);

CREATE TABLE public.cargo_asignacion (
    id_cargo bigint NOT NULL,
    id_asignacion bigint NOT NULL,
    CONSTRAINT pk_cargo_asignacion PRIMARY KEY (id_cargo),
    CONSTRAINT fk_cargo_asig_cargo FOREIGN KEY (id_cargo)
        REFERENCES public.cargo (id_cargo) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_cargo_asig_asignacion FOREIGN KEY (id_asignacion)
        REFERENCES public.asignacion (id_asignacion) ON DELETE RESTRICT ON UPDATE RESTRICT
);

CREATE TABLE public.cargo_incidencia (
    id_cargo bigint NOT NULL,
    id_incidencia bigint NOT NULL,
    CONSTRAINT pk_cargo_incidencia PRIMARY KEY (id_cargo),
    CONSTRAINT fk_cargo_inc_cargo FOREIGN KEY (id_cargo)
        REFERENCES public.cargo (id_cargo) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_cargo_inc_incidencia FOREIGN KEY (id_incidencia)
        REFERENCES public.incidencia (id_incidencia) ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- ===== Mantenimiento =====
CREATE TABLE public.mantenimiento (
    id_mantenimiento bigint NOT NULL,
    codigo_inventario text NOT NULL,
    inicio timestamp with time zone NOT NULL,
    fin_estimado timestamp with time zone,
    fin_real timestamp with time zone,
    motivo text NOT NULL,
    estado text NOT NULL,
    id_responsable_registro bigint NOT NULL,
    CONSTRAINT pk_mantenimiento PRIMARY KEY (id_mantenimiento),
    CONSTRAINT fk_mantenimiento_unidad FOREIGN KEY (codigo_inventario)
        REFERENCES public.unidad (codigo_inventario) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_mantenimiento_responsable FOREIGN KEY (id_responsable_registro)
        REFERENCES public.persona (id_persona) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_mantenimiento_motivo CHECK (btrim(motivo) <> ''),
    CONSTRAINT ck_mantenimiento_estado CHECK (estado IN ('programado', 'en curso', 'finalizado')),
    CONSTRAINT ck_mantenimiento_fin_exigido CHECK (fin_estimado IS NOT NULL OR fin_real IS NOT NULL),
    CONSTRAINT ck_mantenimiento_fin_estimado CHECK (fin_estimado IS NULL OR fin_estimado > inicio),
    CONSTRAINT ck_mantenimiento_fin_real CHECK (fin_real IS NULL OR fin_real > inicio),
    CONSTRAINT ck_mantenimiento_finalizado CHECK ((estado = 'finalizado') = (fin_real IS NOT NULL))
);

-- ===== Pendiente para rutinas/triggers (NO garantizado por este esquema) =====
-- 1. autorizacion: cliente de tipo Organizacion y minimo una facultad (RN-01/02, DL-05).
-- 2. reserva: version consecutiva (n = anterior + 1); cliente fijo por reservacion ya
--    garantizado via reservacion; solo una version vigente (RN-13/14).
-- 3. detalle_reserva: id_tarifa_cotizada obligatoria si la version es cotizada,
--    confirmada o convertida; al menos un detalle por version; cobertura de tarifa.
-- 4. contrato: version de reserva confirmada y del mismo cliente; un contrato por
--    numero_reserva aunque cambie la version (RN-16); al menos una asignacion de equipo.
-- 5. asignacion: detalle y contrato de la misma operacion; unidad compatible con el tipo
--    del detalle; sin traslape de la misma unidad ni durante mantenimiento (RN-08/09);
--    sustituta distinta, compatible y sin ciclos; accesorio ligado a un equipo (no a otro
--    accesorio) y cantidad obligatoria segun accesorio_requerido; clases Equipo/Accesorio
--    en accesorio_requerido.
-- 6. inspeccion_salida/entrega/devolucion/inspeccion_retorno: orden temporal entre hechos;
--    horas/combustible exigidos solo cuando aplican; entrega exige facultad, certificacion
--    vigente de quien recibe (RN-10) y garantia recibida (RN-03).
-- 7. garantia: reserva y contrato (si ambos) de la misma operacion.
-- 8. prorroga: asignacion con contrato, nuevo_fin mayor al fin vigente, disponibilidad.
-- 9. incidencia/cargo: comparacion con salida; contrato coherente entre cargo, asignacion
--    e incidencia; monto_calculado inmutable; cierre de contrato (RN-25, AS-14).
-- 10. unidad.estado_actual coherente con el historial (RN-07).

COMMIT;
