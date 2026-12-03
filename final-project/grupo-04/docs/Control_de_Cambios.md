# Control de cambios, reutilizaciones y supuestos

## 1. Reutilizado sin cambio del Lab 3

| Elemento | Origen | Uso en esta entrega |
|---|---|---|
| Tablas `persona`, `cliente`, `facultad`, `autorizacion`, `autorizacion_facultad` | `lab03/grupo-04/sql/01_esquema.sql` | Definicion identica en `sql/01_esquema.sql` |
| Datos de esas cinco tablas | Lab 3 | Incluidos en `sql/02_datos.sql` |
| `fn_persona_tiene_facultad`, `fn_contar_autorizaciones_activas`, `sp_registrar_autorizacion`, `sp_preparar_resumen` | `lab03/grupo-04/sql/04_rutinas.sql` | Copia sin cambio en `sql/03_rutinas_autorizacion.sql`; la entrega no depende de la carpeta del Lab 3 |

## 2. Nuevo en esta entrega

- 24 relaciones nuevas hasta completar las 29 del modelo normalizado del Proyecto 1 (`sql/01_esquema.sql`).
- Datos de catalogo y antecedentes: 18 unidades, 6 tarifas, 3 mantenimientos, 2 suspensiones, 5 certificaciones e historial de contratos 2002 y 2003 (`sql/02_datos.sql`). No se precargan resultados de G04-P01 a G04-P03.
- Rutinas y triggers de G04-P01 (`04`), G04-P02 (`05`) y G04-P03 (`06`).
- Pruebas secuenciales y de concurrencia por proceso.

## 3. Observaciones docentes atendidas

| Observacion | Tratamiento |
|---|---|
| Diagrama conceptual del Proyecto 1 poco autosuficiente | Pendiente: se corregira en el modelo consolidado |
| Diccionario con descripciones vagas y restricciones remitidas a otros documentos | Pendiente: diccionario reescrito en el modelo consolidado |
| Discrepancia 26/27 frente a 29 relaciones | El esquema implementa las 29 del modelo normalizado; la correccion del texto esta pendiente |
| Lab 3: inserciones directas permitian autorizar a un cliente fisico o sin facultades | La ruta soportada es `sp_registrar_autorizacion`. Las inserciones directas siguen siendo posibles hasta definir un trigger o revocar permisos (ver seccion 5) |
| Lab 3: la funcion cuenta otorgamientos, no personas distintas | Se conserva y se documenta como decision: cuenta otorgamientos vigentes |
| Lab 3: las pruebas hacen `ROLLBACK` y no acreditan persistencia | Los guiones de concurrencia confirman datos y verifican con una sesion nueva |
| Lab 3: no hay concurrencia real | Un guion de dos sesiones `psql` por proceso |

## 4. Supuestos y decisiones propias

No provienen del enunciado: son decisiones del grupo para completar reglas que el caso deja abiertas.

### G04-P01 (`sql/04_rutinas_p01.sql`)

- **S1.** Una reserva confirmada compromete cantidad por tipo solo si es la ultima version de su reservacion.
- **S2.** Un contrato activo compromete sus asignaciones vigentes mas la cantidad de su reserva de origen aun sin unidad; al convertirse la reserva no se cuenta dos veces.
- **S3.** Una unidad entregada sin devolucion sigue ocupada aunque haya vencido su fin previsto.
- **S4.** Mantenimiento: finalizado bloquea hasta su fin real, programado hasta su fin estimado, en curso hasta el mayor entre su fin estimado y el instante de referencia.
- **S5.** Los periodos son `[inicio, fin)`: dos periodos contiguos no se solapan.
- **S6.** Un cliente suspendido no puede confirmar; si puede solicitar o cotizar.
- **S7.** La garantia no se exige al reservar; se verifica antes de la entrega (RN-03).
- **S8.** Facultad `Reservar` por nombre; un cliente fisico reserva solo por si mismo.

### G04-P02 (`sql/05_rutinas_p02.sql`)

- **S9.** Al formalizar desde una reserva, el periodo del contrato debe coincidir con el de la version confirmada.
- **S10.** Se usa la ultima version, que debe estar confirmada; se agrega una version `convertida` que copia detalles y tarifas. Una segunda conversion se rechaza.
- **S11.** Cada equipo debe corresponder a un tipo reservado y la cantidad por tipo de equipo debe ser exacta; los accesorios solo pueden exceder lo reservado si los exige el equipo.
- **S12.** Cada equipo exige, ligados a su asignacion, los accesorios obligatorios de `accesorio_requerido`; los opcionales pueden omitirse.
- **S13.** La certificacion y la garantia no se exigen al formalizar; se verifican en la entrega.
- **S14.** Tras sustituir un equipo, sus accesorios siguen ligados a la asignacion original; el equipo vigente se obtiene siguiendo `id_asignacion_anterior`.
- **S15.** P01 y P02 no actualizan `unidad.estado_actual`; la ocupacion se deduce del historial. P03 si lo actualiza.
- **S16.** Un cliente suspendido no puede formalizar. Los identificadores se reciben de forma explicita.

### G04-P03 (`sql/06_rutinas_p03.sql`)

- **S17.** La entrega exige garantia recibida (RN-03) y certificacion vigente del receptor (RN-10).
- **S18.** La devolucion es por asignacion entregada; permite devoluciones parciales y anticipadas.
- **S19.** Si la salida midio horas o nivel, el retorno debe registrarlos y las horas no pueden ser menores (RN-21).
- **S20.** No se atribuye al cliente un dano preexistente salvo agravamiento documentado (RN-22), tanto al registrar como al resolver; la deteccion es por contencion de texto.
- **S21.** Tras devolver, la unidad pasa a en inspeccion si hay hallazgo; si no, a disponible.
- **S22.** Un contrato solo se cierra sin unidades asignadas o entregadas, sin incidencias en revision, sin cargos pendientes u objetados y con saldo sin pendiente. Devolver la ultima unidad no lo cierra.
- **S23.** Un contrato cerrado se reabre si luego se registra una incidencia activa o un cargo nuevo.
- **S24.** Saldo sin pendiente significa sin cargos pendientes u objetados; el pago no se modela.
- **S25.** Solo se cobra una incidencia atribuida al cliente; el desgaste normal no se cobra. Los montos deben ser positivos.
- **S26.** Limite conocido: enviar una incidencia a mantenimiento marca la unidad pero no crea la fila de `mantenimiento`, por lo que la disponibilidad no la descuenta hasta registrarla.

## 5. Pendientes conocidos

- Ejecutar todos los scripts en PostgreSQL 17 y corregir lo que falle (aun no hecho).
- Reglas entre tablas del esquema sin trigger: contexto contractual de cargos y garantias, orden temporal entre inspeccion, entrega y devolucion, traslapes de unidades por escritura directa, organizacion y minimo de facultades en `autorizacion`, clase Equipo/Accesorio en `accesorio_requerido`.
- Pruebas de integridad por categoria para las 29 relaciones, incluidas las que ningun proceso modifica.
- Modelo consolidado, diccionario de datos, matriz de reglas y `Pruebas.md` con resultados observados.
- Permisos de aplicacion: no hay roles definidos; las garantias de las rutinas dependen de que no se escriba directamente en las tablas.
