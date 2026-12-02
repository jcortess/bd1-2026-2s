# Matriz de integridad y correspondencia

Todas las 17 relaciones de partida del Proyecto 1 están físicamente implementadas en el esquema `clinica`, junto con la ampliación mínima `administrativo` (`CC-03`, no una renominación). Las seis relaciones del recorte de Lab03 se conservan o adaptan con sus referencias internas completas; las once restantes se implementan físicamente por primera vez respecto a Lab03. Las pruebas citadas corresponden al [guion ejecutable](../pruebas/05_integridad_procesos.sql) (`142` casos); `A01`–`A08` al [guion de regresión](../pruebas/08_auditoria_regresion.sql); `07`/`07b` a persistencia y `C01`–`C08` a concurrencia.

## Cobertura por relación y categoría de integridad

| Relación física | Procedencia P1 → Lab03 → Final | Fuente / reglas | Identidad | Referencia y modificación/borrado | Dominio / obligatoriedad / frontera | Contexto, temporalidad e historia |
|---|---|---|---|---|---|---|
| `administrativo` | Ampliación nueva (`CC-03`; actor era texto en P1, ausente en Lab03) | RN-15; CC-03 | U05 | F04 / P27 | P85 | P19 / P23 / P58 |
| `cita` | P1 (`CITA`); no implementada en Lab03; ampliada con original, llegada y revisión (`CC-01`, `CC-03`, `CC-11`) | RN-10 a RN-18; RN-27; S-07/09/11; D-01 a D-03 | U17 | F11 / P36 / P40 | P07 / P17 / P26 / P96 / P103 | P01–P40 / P54 / P55 / P69 / P77 / P93 / P101–P103; 07/07b; C01–C08 |
| `consulta` | P1 (`CONSULTA`) → Lab03 (`consulta` sin FKs físicas) → Final con FKs reales a paciente, médico y cita (`CC-01`, `CC-05`) | RN-16 / 17 / 18; S-12 | U11 | P36 / P38 / P40 | P39 / P89 | P29–P40 / P78 / P101; 07/07b; C05–C07 |
| `consulta_diagnostico_nm` | P1 (`CONSULTA_DIAGNOSTICO_NM`) → Lab03 conservada intacta en estructura | RN-20 / 21; S-16 | U14 | F09 / P49 | D04–D05 | P46–P49 |
| `diagnostico` | P1 (`DIAGNOSTICO`) → Lab03 conservada intacta en estructura | AL-14; RN-20 | U13 | F09 / P49 | P88 | P46–P49 |
| `disponibilidad_medico` | P1 (`DISPONIBILIDAD_MEDICO`); no implementada en Lab03 → implementada con `Habitual`/`Adicional`/`Ausencia` | RN-07; S-06 | U09 | F07 | P66–P67 | P12–P13 / P67 |
| `especialidad` | P1 (`ESPECIALIDAD`); no implementada en Lab03 → catálogo sin duración fija | RN-11 / 12; S-07 | U07 / U21 | F11 | P86 | P05 / P06 |
| `historial_cambio_cita` | P1 (`HISTORIAL_CAMBIO_CITA`) → ausente en Lab03 → ampliada con médicos ant/nvo, duraciones, llegadas y `CHECK` de dominio (`CC-03`, `CC-11`) | RN-14 / 15; RN-27; S-10 | U10 | P27 / P58 | D06 / P58 / P94 | P18–P23 / P39 / P58 / P94; 07/07b |
| `medico` | P1 (`MEDICO`); solo entero en Lab03 → subtipo físico de `persona` con código único | AL-04; RN-07 / 08 / 09; S-16 | U04 / U20 | F03 / F06 | D03 / P95 | P05 / P08–P13 / P99–P100 |
| `medico_especialidad_nm` | P1 (`MEDICO_ESPECIALIDAD_NM`); no implementada en Lab03 → vigencia histórica inclusiva | RN-08 / 09 / 12; S-08 | U08 | F06 / P80 | P60 / P84 | P08–P11 / P68–P69 / P99–P100 |
| `medio_contacto` | P1 (`MEDIO_CONTACTO`); no implementada en Lab03 → multivaluado separado de `persona` | RN-03 / 04; S-16 | U02 | F01 / P57 | D02 / P62 | P56 |
| `observacion_clinica` | P1 (`OBSERVACION_CLINICA`) → Lab03 editable por SQL directo → reforzada con índice parcial e inmutabilidad (`CC-04`, `CC-11`) | RN-19; S-13 | U18 | P74 | P41–P45 / P73 / P90 | P41–P45 / P104; A05 / A08 |
| `paciente` | P1 (`PACIENTE`); solo entero en Lab03 → subtipo físico de `persona` | RN-02 / 04 / 05; S-01 / 05 / 16 | U03 | F02 / P57 | P63–P65 / P81–P82 | P14 / P15 / P63 / P81–P82 |
| `persona` | P1 (`PERSONA`); no implementada en Lab03 → entidad base con documento único | RN-01 / 04; S-01 / 16 | U01 / U19 | P57 / F01–F04 | D01 | P56 |
| `recomendacion_seguimiento` | P1 (`RECOMENDACION_SEGUIMIENTO`); no implementada en Lab03 → entidad fuerte con coherencia en alta y reprogramación (`CC-01`, `CC-11`) | RN-22 / 23; S-14; D-03 | U12 | F08 | P91 | P54–P55 / P76 / P102 |
| `responsable_paciente_nm` | P1 (`RESPONSABLE_PACIENTE_NM`); no implementada en Lab03 → períodos históricos con contacto obligatorio | RN-05 / 06 / 10; S-02 / 04 / 15 | U06 | F05 / P79 | P61–P63 / P83 / P87 | P14–P15 / P81–P82 |
| `tratamiento` | P1 v2.1 (`TRATAMIENTO`) → Lab03 con fechas y sustitución → conservada y protegida contra ciclos y cruce de paciente | RN-21 / 25 / 26; S-15 / 16 | U15 | F10 / P53 | P51–P52 / P70–P72 / P97–P98 | P50–P53 / P75 / P97–P98 |
| `tratamiento_diagnostico_nm` | P1 (`TRATAMIENTO_DIAGNOSTICO_NM`) → Lab03 sin contexto de consulta (defecto A2) → corregida con `id_consulta` y dos FKs compuestas (`CC-02`) | RN-21; defecto Lab03 A2 | U16 | P46–P49 | P92 | P46–P50 |

Toda relación posee altas válidas en la semilla confirmada (`02_datos.sql`) y lecturas verificadas en la evidencia; las pruebas negativas de contexto y temporalidad usan referencias existentes válidas para no fallar antes por clave inexistente. En PostgreSQL 17.11, `ON DELETE RESTRICT` reporta SQLSTATE `23503` (mientras que PostgreSQL 18.0 reporta `23001`), verificándose además el nombre exacto de la restricción en `P49` y `P57`.

## Mecanismos por regla de negocio y decisión técnica

| Regla | Representación y mecanismo en PostgreSQL | Prueba actual |
|---|---|---|
| RN-01 | `UNIQUE (tipo_documento, num_documento)` y `PRIMARY KEY (id_persona)` en `persona`; dominio `CHECK` (`S-16`) | U01 / U19 / D01 |
| RN-02 | Columna `direccion text NULL` en `paciente` (`S-05`) | Semilla `100245` / `100246`; U03 |
| RN-03 | Tabla `medio_contacto` con `PRIMARY KEY (id_persona, tipo_medio, valor)` y `CHECK` de tipo | Semilla `100245` con dos medios; U02 / F01 / D02 |
| RN-04 | Todas las FKs clínicas apuntan a `paciente(id_persona)`; actualizar contactos no duplica expediente | P56 / P57 |
| RN-05 | Trigger diferido `verificar_integridad()` exige responsable vigente y con contacto para menor (`< 18 años`, `S-16`) | P14 / P15 / P62 / P63 / P81 / P82 |
| RN-06 | `responsable_paciente_nm.id_responsable` referencia `persona(id_persona)` y `CHECK (id_paciente <> id_responsable)` | P14 / F05 |
| RN-07 | `disponibilidad_medico` + `medico_disponible()` + puerta `pg_advisory_xact_lock` + no traslape `[inicio, fin)` | P04 / P12 / P13 / P66 / P67; C02 / C04 |
| RN-08 / 09 | `PRIMARY KEY (id_medico, id_especialidad, fecha_inicio_autorizacion)`, no solape `daterange(..., '[]')` e historia protegida contra `DELETE` | P08–P11 / P60 / P68 / P80 / P84 / P99 / P100 |
| RN-10 | `CHECK` excluyente (`id_solicitante_persona` vs. tercero puntual) y validación de responsable vigente en menores | P14–P17 / P81 / P82 |
| RN-11 | `id_especialidad NOT NULL`, `id_medico NULL`, `duracion_prevista > 0` propia de `cita` y vistas `v_agenda` / `v_citas_sin_medico` | P01 / P02 / P06 / P07 / F11; 07/07b |
| RN-12 | Verificación de autorización inclusiva en la fecha propuesta y `fn_cerrar_autorizacion` con desasignación futura | P05 / P08–P11 / P21 / P69 / P99 / P100 |
| RN-13 | Bloqueo de traslape `[inicio, fin)` del mismo paciente en citas activas aunque cambie el médico | P03 / P06; C01 |
| RN-14 | Conservación de `id_cita`, `fecha_hora_original` y `duracion_original`; incremento de `revision` y bloqueo de `DELETE` | P18–P22 / P59 / P93; C03 / C04 |
| RN-15 | `historial_cambio_cita` automático desde evento `0`, con FK a `administrativo`, médicos ant/nvo, motivo y `CHECK` de estados | P19 / P23 / P26 / P27 / P58 / P94 / D06; 07/07b |
| RN-16 / 17 | `consulta` con `id_paciente` e `id_medico` obligatorios (`FK`) e `id_cita UNIQUE NULL` para urgencias | P29–P40; 07/07b |
| RN-18 | Equivalencia `cita.estado_actual = 'Atendida'` ↔ existencia de `consulta`; rechazos diferenciados de `Cancelada`/`Ausente`/`Atendida` vs. falta de llegada | P32 / P34 / P35 / P38 / P39 / P77 / P78 / P101; C05–C07 |
| RN-19 | PK con `num_version`, índice parcial `uq_observacion_vigente`, bloqueo de sobrescritura/borrado y única vigente final | P41–P45 / P73 / P74 / P90 / P104; A05 / A08 |
| RN-20 | `diagnostico` y `consulta_diagnostico_nm` con `CHECK` en `tipo_categoria` y `condicion` | U13 / U14 / F09 / D04 / D05; Q01 / Q02 |
| RN-21 | `tratamiento.id_consulta` y dos FKs compuestas en `tratamiento_diagnostico_nm` manteniendo el contexto en `INSERT`/`UPDATE`/`DELETE` | P46–P53 / P92 |
| RN-22 / 23 | `recomendacion_seguimiento` independiente, `cita.id_recomendacion_seguimiento UNIQUE NULL` y validación de paciente y fechas `original`/`propuesta` > consulta origen | P54 / P55 / P76 / P102 / F08 |
| RN-24 | Vista `v_historial_clinico_paciente` (citas, cambios, consultas, notas, diagnósticos, tratamientos y seguimientos) con `ORDER BY` explícito | `03_consultas.sql`; `07b_lectura_posterior.sql` |
| RN-25 | `instrucciones NOT NULL`, `fecha_inicio_prevista NOT NULL`, `CHECK (fecha_fin_prevista >= fecha_inicio_prevista)` y `cantidad_sesiones > 0` | P70–P72 / P75 |
| RN-26 | FK recursiva `id_tratamiento_sustituido UNIQUE`, estado `'Sustituido'`, coherencia de paciente/fechas y detección recursiva de ciclos | P50–P53 / P97 / P98; Q03 |
| RN-27 / D-01 | Dominio cerrado de seis estados, estados finales protegidos sin borrar consulta y prohibición de `Ausente` tras `llegada_en` | P23–P25 / P33 / P34 / P35 / P77 / P103 / D06 |
| D-02 / CC-08 | Revisión esperada evaluada con `IS DISTINCT FROM` (`NULL` o antigua → `40001`) y puerta `pg_advisory_xact_lock` | P22; A01–A08; C03 / C05–C07 |
| D-04 / CC-11 | `REVOKE` de escritura directa a `clinica_operador`, funciones `SECURITY DEFINER` y diferimiento explícito de `integridad_final` en unidades multirregistro | `09_permisos.sql`; P39 / P104 |

## Categorías no aplicables y rutas de escritura admitidas

- **Catálogos puros (`especialidad`, `diagnostico`):** carecen de claves foráneas salientes y de estados/vigencias temporales propias; por ello no les aplica prueba de FK saliente ni transición de estado, pero sí se comprueban identidad, dominios y protección `ON DELETE RESTRICT` desde tablas hijas (`F09`, `F11`, `P49`, `P86`, `P88`).
- **Entidad base (`persona`):** no depende de otra tabla (no aplica FK saliente), pero se comprueban PK, clave alternativa `(tipo_documento, num_documento)`, dominios y protección frente a borrado cuando existen subtipos (`U01`, `U19`, `D01`, `P57`).
- **Atributo multivaluado (`medio_contacto`):** no tiene ciclo de estados ni versionado clínico propio; su modificación conserva intacto el expediente del paciente (`P56`) y se bloquea dejar sin medio de contacto a un responsable vigente (`P62`).
- **Rutas de escritura admitidas:** `clinica_operador` no posee permisos `INSERT`, `UPDATE`, `DELETE`, `TRUNCATE` ni `CREATE` (`42501` comprobado en `09_permisos.sql`); solo ejecuta las seis funciones públicas de los tres procesos asignados (`G01-P01`, `G01-P02`, `G01-P03`). El propietario (`clinica_owner`) carga catálogos/semilla y ejecuta los auxiliares de continuidad (`fn_versionar_observacion`, `fn_cerrar_autorizacion`, `sp_sustituir_tratamiento`), permaneciendo activos todos los `CHECK`, `FOREIGN KEY` y triggers en ambas rutas.
