# Procesos de negocio

## G03-P01 — Oferta y horarios

Las operaciones se instalan con `08_gestionar_oferta.sql`. Se ejecutan con los permisos del invocador. El entorno de prueba utiliza al propietario `bd1` y las funciones usan `READ COMMITTED`. El bloqueo compartido con P02 y P03 se mantiene hasta el cierre de la transacción.

| Operación | Entradas | Resultado |
| --- | --- | --- |
| `uh_registrar_ventanas_periodo` | Periodo existente y arreglo JSON de ventanas con `id_ventana`, `tipo_ventana`, `inicio` y `fin`. | Devuelve el número de ventanas registradas. Se insertan en una sentencia. Si una ventana no cumple las restricciones, se revierte el lote. |
| `uh_publicar_grupo` | Identificador, número, curso, periodo, sede, cupo, modalidad, docente responsable, arreglo de docentes adicionales, bloques JSON, responsable de la apertura, motivo e instante opcional. | Devuelve el identificador del grupo abierto. El alta de grupo, docentes, bloques y evento de apertura se confirma en una sola transacción. |
| `uh_modificar_oferta` | Grupo, responsable, motivo, un estado o un cupo nuevo e instante opcional. Use `p_estado =>` para abrir, cerrar o cancelar, y `p_cupo =>` para cambiar el cupo. Conserve un instante efectivo explícito para identificar un eventual reintento. | Devuelve el grupo y registra el cambio con fecha, responsable, motivo y valor anterior y nuevo. Repetir el valor vigente no produce otro evento. Reenviar una modificación previamente registrada con los mismos parámetros devuelve el grupo sin modificar nuevamente la oferta ni duplicar su historial. |

Cada bloque recibe `id_bloque`, `dia_semana` (lunes = 1), `hora_inicio`, `hora_fin`, `es_presencial` y, cuando corresponde, `id_espacio`. Las franjas son semiabiertas. Un bloque puede comenzar justo cuando termina otro en la misma aula. El esquema evalúa el traslape según el día semanal y las fechas lectivas en común. Los bloques no presenciales pueden omitir el espacio. La publicación exige un docente responsable, al menos un bloque y un espacio válido para cada actividad presencial.

El cambio de cupo debe respetar las matrículas confirmadas. Si la reducción deja menos plazas que la ocupación, se rechaza y se conserva el cupo anterior. El cierre impide nuevas matrículas y permite reabrir. La cancelación es definitiva. El esquema rechaza cambios posteriores de estado o de cupo, incluidas las escrituras administrativas directas. Las solicitudes y sus historiales se conservan. El espacio de un grupo cancelado deja de bloquear nuevas asignaciones, como establece la validación del esquema.

Las fechas de auditoría usan el reloj de PostgreSQL por defecto. El operador puede indicar instantes efectivos para una ejecución reproducible. Las ventanas operativas se registran por periodo y tipo con el intervalo `[inicio, fin)`. No se les asigna una duración adicional fuera de la configuración del periodo.

**Reintentos de operaciones de oferta.** Antes de modificar una oferta, obtenga y conserve un instante efectivo mediante `SELECT clock_timestamp();` y suminístrelo como `p_instante`. Si se pierde la confirmación, consulte `historial_oferta` por grupo, responsable, motivo, instante y valor solicitado. Reenviar una modificación registrada con esos mismos parámetros devuelve el identificador original sin repetir sus efectos, aunque existan cambios posteriores. Una modificación nueva debe utilizar un instante distinto para distinguirla de una repetición. Las operaciones que no modifican el valor vigente no generan eventos; si no existe un evento correspondiente o no se conservó el instante original, compruebe el estado vigente antes de decidir si corresponde enviar otra operación. Para el registro de ventanas y la publicación de grupos, verifique los identificadores y datos persistidos antes de reenviar una operación cuyo resultado sea incierto; las claves existentes impiden duplicar sus altas.

La vista `uh_oferta_academica` devuelve una fila por grupo con contexto, capacidad, ocupación, plazas libres de oferta, docentes, bloques y ventanas. El atributo `cupos_para_nuevas` representa la diferencia entre capacidad y ocupación cuando el grupo está abierto, y cero cuando está cerrado o cancelado. Constituye un límite superior de plazas potencialmente disponibles, no una garantía de adjudicación: las operaciones de matrícula y cambio de grupo comprueban también las condiciones académicas, temporales, de horario y de prioridad de espera. Se puede filtrar por periodo, sede, curso o docente y consultar por separado el historial:

```sql
SELECT id_grupo, estado_oferta, capacidad, ocupadas, cupos_para_nuevas, docentes, bloques
FROM public.uh_oferta_academica
WHERE id_periodo = 801 AND id_sede = 2 AND codigo_curso = 'UH-PROG1'
  AND docentes @> '[{"id_docente":2}]';

SELECT tipo_cambio, estado_anterior, estado_nuevo, cupo_anterior, cupo_nuevo,
       fecha_cambio, motivo, id_responsable
FROM public.historial_oferta
WHERE id_grupo = 7401
ORDER BY fecha_cambio, id_cambio;
```

Los identificadores del ejemplo pertenecen a las [pruebas de P01](pruebas/Pruebas.md#13-pruebas-de-aceptación-de-g03-p01).

## G03-P02 — Resolver matrícula

`public.uh_resolver_matricula(solicitud, admision, grupo, instante, excepciones)` registra una decisión inicial. Los tres primeros parámetros son identificadores enteros. Por defecto, el instante se obtiene del reloj de PostgreSQL después de adquirir el bloqueo. El parámetro de instante efectivo se reserva al operador de confianza para escenarios reproducibles con fechas ficticias. La función devuelve identificador, estado, motivo, versión del plan evaluado y posición de espera cuando corresponde.

La ventana ordinaria usa el intervalo `[inicio, fin)`. Antes de evaluar antecedentes se comprueban la admisión y la publicación del grupo. La versión se toma de la trayectoria académica en el instante evaluado. La comprobación curricular comparte con la integridad histórica las vías de aprobación, reconocimiento y correquisito matriculado en el periodo. También se verifica la ausencia de una matrícula duplicada o un horario incompatible para el mismo estudiante, incluidas sus otras admisiones. El motivo documenta la primera condición que impide adjudicar.

Una solicitud elegible queda matriculada si hay cupo y ninguna persona que estuviera en espera en el instante efectivo de la adjudicación reúne las condiciones para ocuparlo. Si queda una plaza y la cola tiene prioridad, se registra un rechazo motivado. La plaza se adjudica con la operación de promoción de P03. Las escrituras administrativas directas tampoco pueden desplazar a una persona elegible de la cola ni registrar ingresos en espera sin requisitos satisfechos o excepciones autorizadas, con duplicidad de matrícula del mismo curso y periodo o con choques de horario en el instante efectivo de ingreso. La pérdida posterior de elegibilidad no invalida un ingreso históricamente válido. Si el grupo está lleno, la solicitud elegible ingresa en espera en la posición que le corresponde por fecha efectiva y, si hay empate, por el menor `id_solicitud`. Si entra delante de solicitudes pendientes, sus posiciones se desplazan en la misma transacción. Las solicitudes que ya salieron de la cola conservan su última posición. Una solicitud rechazada conserva su causa y su evento sin ocupar una plaza.

### Uso desde PostgreSQL

Con los datos ficticios del guion de pruebas:

```sql
SELECT * FROM public.uh_resolver_matricula(71003, 1, 7022, '2026-09-24 09:00-06');

SELECT id_solicitud, estado, motivo, id_version_plan_evaluada, orden_espera, capacidad, ocupadas
FROM public.uh_decisiones_matricula
WHERE id_grupo = 7022
ORDER BY id_solicitud;
```

Para adjuntar autorizaciones, pasar un arreglo JSON de objetos con `id_requisito`, `id_autorizador` y `motivo`. Cada objeto debe corresponder a un requisito distinto del curso y versión aplicables y a una persona autorizadora identificada. El instante pasado a la función también se registra como instante efectivo de esas autorizaciones. La excepción se vincula a la solicitud concreta y se puede consultar en `excepcion_requisito` mediante `id_solicitud`. Las referencias inválidas, la reutilización incompatible de un identificador y los errores técnicos abortan la operación.

### Transacción, reintentos y permisos

La operación usa el bloqueo transaccional del esquema para leer después de cualquier escritura competidora. La solicitud, sus autorizaciones y su historia se confirman juntas. En una sesión interactiva se puede ejecutar el `SELECT` bajo el valor predeterminado `READ COMMITTED`. Si la sesión abre explícitamente un `BEGIN`, el resultado queda persistido al ejecutar `COMMIT`.

Cada solicitud nueva requiere un identificador propio. Si se pierde la confirmación, reenviar el mismo identificador con la misma admisión, grupo, instante explícito si se indicó y autorizaciones. El servidor devuelve la decisión inicial ya registrada. Para una decisión de espera, también devuelve la posición vigente o la última posición al salir de espera. La vista muestra el estado vigente. Las pruebas que trabajan con instantes explícitos preparan la cronología académica y de oferta. Un estado o permiso inválido que provoque un error técnico revierte el conjunto de escrituras de la llamada.

La rutina ejecuta con permisos del invocador. El entorno reproducible la usa con la cuenta propietaria `bd1`. La nueva rutina no concede ejecución a `PUBLIC`. El operador propietario tiene acceso de escritura directa para instalación, preparación de los datos ficticios y tareas administrativas. Esas escrituras siguen sujetas a los controles de `05_integridad_avanzada.sql` en el flujo normal. La ruta de P02 es `uh_resolver_matricula`.

### Criterios y guiones

| Criterio | Archivo y comprobación |
| --- | --- |
| AC-G03-P02-01 | `05_p02_aceptacion.sql`: aprobación anterior 71002, reconocimiento 71003 y correquisito al decidir 71004/71006. `06_p02_comprobar.sql`: estado y versión confirmados. |
| AC-G03-P02-02 | `05_p02_aceptacion.sql`: autorización 71007 acotada a la solicitud y requisito, rechazo 71008 y fallo de escritura 71018. `06_p02_comprobar.sql`: razones, autorización, historia y ausencia de efectos parciales. |
| AC-G03-P02-03 | `05_p02_aceptacion.sql`: duplicación entre admisiones 71010, choque 71011, admisión inactiva 71012, ventana en sus extremos 71002/71016 y repetición en otro periodo 71017. La comprobación verifica ocupación persistida. |
| AC-G03-P02-04 | `p02_concurrencia_a.sql`, `p02_concurrencia_b.sql` y `p02_concurrencia_comprobar.sql`: dos sesiones por el último cupo y lectura posterior de matrícula, espera, motivo y ocupación. |

Los pasos y resultados esperados aparecen en [Pruebas](pruebas/Pruebas.md#11-pruebas-de-aceptación-de-g03-p02).

## G03-P03 — Lista de espera, retiros y cambios de grupo

Las operaciones se instalan con `07_gestionar_matricula.sql`. Se ejecutan con los permisos del invocador y el entorno de prueba utiliza al propietario `bd1`. El retiro y el cambio aceptan un instante opcional y, por defecto, usan el reloj de PostgreSQL después de adquirir el bloqueo. La promoción requiere un instante efectivo explícito.

| Operación | Entradas | Resultado |
| --- | --- | --- |
| `uh_retirar_matricula` | Solicitud matriculada e instante opcional | Devuelve el identificador retirado. Registra el motivo y el instante en el historial. |
| `uh_promover_espera` | Grupo e instante efectivo | Devuelve el identificador promovido. Devuelve `NULL` si la oferta está cerrada, no queda cupo o no hay candidatos elegibles. |
| `uh_cambiar_grupo` | Solicitud de origen, grupo de destino, identificador de la nueva solicitud, instante y arreglo de excepciones opcionales | Devuelve el identificador de destino. La nueva solicitud conserva el vínculo con la original. |

**Retiro.** La operación exige una matrícula vigente y una ventana de `retiro` del periodo. Aplica el intervalo `[inicio, fin)`. La promoción es una operación separada y se puede ejecutar después del retiro, incluso en otra transacción. El grupo debe estar abierto al promover.

**Promoción.** La promoción sigue el instante efectivo de ingreso a la cola. Si coincide, se atiende primero el menor `id_solicitud`. Se comprueba de nuevo la oferta, la admisión, el plan aplicable, los requisitos, el horario y la duplicidad. Cada persona inelegible permanece en espera y tiene una evaluación motivada en el historial. Se promueve como máximo a una persona por llamada. Si ninguna es elegible, el cupo queda disponible.

**Reintento de promoción.** Antes de enviar la operación, obtenga y conserve un instante efectivo, por ejemplo con `SELECT clock_timestamp();`. Si pierde la confirmación, consulte el historial por grupo y fecha o reenvíe la llamada con el mismo grupo e instante. Una transición a `matriculada` ya registrada devuelve el identificador original. Si todas las solicitudes que estaban en espera en ese instante fueron evaluadas sin promoción, devuelve `NULL`. Una evaluación parcial no impide completar el recorrido de la cola ni genera evaluaciones duplicadas. Cada evaluación de inelegibilidad se valida al registrarse y se conserva aunque posteriormente cambien las condiciones de la admisión. Si se devolvió `NULL` sin eventos porque el grupo estaba cerrado, lleno o sin cola, compruebe el estado vigente antes de decidir si corresponde una promoción nueva. Use un instante distinto para adjudicar otra plaza.

**Cambio.** El destino debe ser otro grupo abierto del mismo curso y periodo, con cupo que no esté reservado para la lista de espera elegible. Aplica la ventana de `modificacion` bajo el intervalo `[inicio, fin)`. El retiro del grupo original y la adjudicación del destino comparten instante y sentencia. El esquema revalida la admisión, los requisitos según el plan aplicado y el horario. Cuando el destino requiere una excepción, pase `p_excepciones` con los requisitos, autorizadores y motivos correspondientes a la nueva solicitud, en el mismo formato que P02. Las autorizaciones de origen quedan asociadas a esa solicitud. Un error revierte el retiro, la adjudicación y las nuevas autorizaciones. El reintento devuelve el cambio ya registrado si coincide su identificador, contexto y conjunto de autorizaciones.

Las tres operaciones toman el bloqueo transaccional de P02 antes de leer. Se usan con `READ COMMITTED`. Un `BEGIN` explícito conserva el bloqueo hasta el `COMMIT` o `ROLLBACK` de la transacción. Consulte `uh_decisiones_matricula` y `historial_solicitud` para verificar los resultados. Los [guiones de aceptación](pruebas/Pruebas.md#12-pruebas-de-aceptación-de-g03-p03) documentan las llamadas y las comprobaciones.
