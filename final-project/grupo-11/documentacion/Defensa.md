# Defensa en video - Cooperativa Valle Verde (Grupo 11)

Curso IC-4301 Bases de datos I · Segunda entrega · Trabajo individual

Este documento es una guía para quien revisa la defensa: identifica a la persona que participa, indica dónde está cada explicación y demostración dentro del video, y dice qué debería verse y con qué documento se puede repetir.

## 1. Participantes

| Participante | Carnet | Rol en el video |
|---|---|---|
| Dilan Andrey Sibaja Ugalde | 2025116585 | Único integrante (trabajo individual). Presenta la totalidad de los dos procesos asignados, G11-P01 «Registrar fincas y responsables» y G11-P02 «Recibir y clasificar entregas», como indica el anexo para trabajo individual |

## 2. Enlace al video

**Enlace:** https://youtu.be/nQCG0LjiIxE?si=gVqweuLDD7Ynmxd1 (también se indica en `README.md`, sección «Defensa en video»).

Condiciones de la grabación: cámara encendida todo el tiempo, buena iluminación, sin cortes ni edición.

## 3. Qué pide la defensa y dónde se cumple

| Requisito de la defensa | Dónde se cumple en el video |
|---|---|
| Participación identificable | Punto 1 (y toda la grabación, con cámara encendida) |
| Explicar una parte sustantiva | Puntos 3 a 5 (G11-P02) y 6 (G11-P01) |
| Relacionar una decisión con su regla | Punto 3: separar `ENTREGA` en `ENTREGA` y `ENTREGA_LOTE` para cumplir RN-05 |
| Recorrer el efecto de una operación sobre los datos | Punto 4: recepción parcial y clasificación de un lote, con el estado antes y después |
| Interpretar una prueba o rechazo | Punto 5: rechazo por clasificar más de lo recibido (prueba P32, RN-10) |
| Reconocer entorno y versión entregada | Punto 2 |
| Ejecución con comprobación de datos | Punto 9 |
| Integridad, transacción y concurrencia pertinente | Puntos 3 a 5 (integridad), 7 (transacción) y 8 (concurrencia) |
| Poder repetir lo mostrado | `README.md` (creación de la base, orden de carga y rutas de pruebas) y la columna «Documento de apoyo» de la sección 4 |

## 4. Índice del video

Los minutos se completan después de grabar.

| # | Minuto | Qué se muestra | Documento de apoyo |
|---|---|---|---|
| 1 | [POR COMPLETAR] | Presentación y alcance: los dos procesos y la versión entregada | este documento |
| 2 | [POR COMPLETAR] | Entorno: contenedor activo, `select version();`, 22 triggers, 32 tablas y los cuatro archivos de `sql/` | `README.md` |
| 3 | [POR COMPLETAR] | Decisión y su regla: separar `ENTREGA` y `ENTREGA_LOTE` (RN-05) | `Control_de_cambios.md` CC-02; `modelo_relacional_final.md` |
| 4 | [POR COMPLETAR] | Recorrido de una operación: recepción parcial repetida y clasificación de un lote (G11-P02) | `Procesos_negocio.md` sección 3; `Pruebas.md` P30 |
| 5 | [POR COMPLETAR] | Interpretación de un rechazo: clasificar más de lo recibido | `Pruebas.md` P32 y P31 |
| 6 | [POR COMPLETAR] | G11-P01: cambio de responsable de una finca y consulta por periodo | `Procesos_negocio.md` sección 2; `Pruebas.md` P26 |
| 7 | [POR COMPLETAR] | Transacción y atomicidad | `Pruebas.md` P20 y P27 |
| 8 | [POR COMPLETAR] | Concurrencia: C6 (último saldo sin clasificar) y C5 (cambio de responsable) | `Pruebas.md`, sección de concurrencia |
| 9 | [POR COMPLETAR] | Ejecución de `tests.sql`, `tests_integridad.sql` y `tests_permisos.sql` y comprobación de los datos | `Evidencias.md` |
| 10 | [POR COMPLETAR] | Cierre: límites declarados | `Matriz_de_integridad.md` sección 8 |

## 5. Qué se explica y qué debería verse en cada punto

### Punto 2. Entorno y versión

Se muestran `docker compose ps`, `select version();`, el conteo de triggers y las tablas. Debe verse PostgreSQL 16.15, **22** triggers no internos y **32** tablas. Los archivos de `sql/` se cargan en este orden al crear el volumen: `01_esquema.sql`, `02_datos.sql`, `03_consultas.sql`, `04_rutinas.sql`.

### Punto 3. Decisión: separar `ENTREGA` y `ENTREGA_LOTE`

- **Antes:** cada entrega apuntaba a un único lote. Un lote solo podía entregarse una vez y completo.
- **Decisión:** `entregas` guarda la cabecera (recepcionista y fecha) y `entregas_lote` guarda una fila por lote recibido, con `cantidad_ofrecida` y `cantidad_recibida` y llave primaria `(id_entrega, lote_id)`.
- **Regla:** RN-05, un lote puede entregarse o despacharse parcialmente. Con la tabla nueva, el mismo lote aparece en varias entregas y una entrega incluye varios lotes del mismo productor (RN-07). La alternativa descartada fue una entrega por lote, porque contradice RN-07 (`Control_de_cambios.md`, CC-02).
- **Qué impide que se rompa:** `recibido_no_excede_el_lote` (lo recibido de un lote en todas sus entregas no supera su cantidad original), `entregas_lote_un_solo_productor` y una llave foránea compuesta de `resultados` hacia `entregas_lote`, que impide atribuir un resultado a un lote que no pertenece a la entrega.
- **Decisión propia declarada:** la cantidad recibida puede ser mayor o menor que la ofrecida (CC-28), para poder registrar lo que realmente llegó.
- En pantalla: `\d entregas_lote`.

### Punto 4. Recorrido de una operación (caso de la prueba P30)

Se ejecuta dentro de una transacción que se revierte al final, para no dejar residuos.

1. **Antes.** `SELECT * FROM cantidades_de_lote('lote_0005');` devuelve cosechada 5000, ofrecida 1500, recibida 1000, no ofrecida 3500, aceptada 1000, rechazada 0, en revisión 0 y sin clasificar 0.
2. **Operación.** Dos recepciones del mismo lote (`entrega_0096`: ofrecidos 200 y recibidos 150; `entrega_0097`: ofrecidos 800 y recibidos 700, más 250 de `lote_0006`) y la clasificación de 700 kg de `lote_0005` en `entrega_0097`: 400 aceptados en calidad alta, 100 rechazados y 50 en revisión.
3. **Después.** La misma consulta devuelve cosechada 5000, **ofrecida 2500, recibida 1850**, no ofrecida 2500, **aceptada 1400, rechazada 100, en revisión 50, sin clasificar 300**. `clasificaciones_de_lote('lote_0005')` lista cada resultado con su entrega, calidad, resolución y empleado.
4. **Qué se interpreta.** Cosechado, ofrecido, recibido y clasificado son cuatro cantidades distintas y se mantienen separadas. El lote existe una sola vez con 5000 kg. En `entrega_0097` se recibieron 700 y se clasificaron 550, así que quedan 150 pendientes de esa entrega.

### Punto 5. Interpretación de un rechazo (prueba P32)

Sobre el mismo estado, se intenta clasificar 151 kg cuando solo quedan 150 de esa entrega. PostgreSQL responde con el código `23514` y el mensaje «se recibieron 700 y ya hay 550 clasificados; no se pueden clasificar 151 mas», emitido por el trigger `resultados_no_exceden_lo_recibido`.

- Es la regla RN-10: lo clasificado de una línea de entrega nunca supera lo recibido en ella. El rechazo es la regla funcionando, no una falla.
- La prueba P32 verifica además que ninguna tabla cambió: compara una huella de toda la base antes y después del intento.
- La frontera se prueba en P31: clasificar exactamente lo recibido (60 + 40 de 100) se acepta.
- Como el error invalida la transacción, se cierra con `ROLLBACK`. Al repetir `cantidades_de_lote('lote_0005')` se ve el estado inicial (recibida 1000).

### Punto 6. Proceso G11-P01

Se ejecuta `CALL cambiar_responsable_de_finca('productor_0001', 'finca_0001', 'responsable_0002', '2026-12-10')` y después `responsables_de_finca_en_periodo` para 2026. Debe devolver dos filas: `responsable_0001` del 2021-03-15 al 2026-12-10, y `responsable_0002` desde el 2026-12-10 con salida vacía (periodo abierto). El pasado no se reescribe (RN-02). Tras el `ROLLBACK` la finca vuelve a tener a `responsable_0001`.

La identidad de la finca incluye al productor, `(productor_id, finca_id)`, por lo que dos productores pueden usar el mismo código local (P21).

### Punto 7. Transacción

P20 muestra atomicidad: una operación compuesta que falla a la mitad no deja nada guardado. En la salida de `tests.sql` aparece un `ERROR` esperado precedido por `[P20]`. P27 muestra que cambiar el responsable de una finca sin su registro en el historial se rechaza al `COMMIT`, por el trigger diferido `responsable_actual_coherente`.

### Punto 8. Concurrencia

Se ejecuta `concurrencia_correr.sh` (ver `README.md`) y se muestra `RESULTADO C1` a `C6` en `sesion_A.log` y `sesion_B.log`. Se explican dos casos:

- **C6 (G11-P02).** Dos sesiones clasifican el último saldo (100 kg) de la misma línea de entrega. A clasifica y no confirma; B espera el candado. Al confirmar A, B falla con `23514`. Resultado final: 100 clasificados de 100 recibidos.
- **C5 (G11-P01).** Dos sesiones cambian el responsable de la misma finca. B espera a A y continúa sobre el estado ya confirmado. Los dos cambios quedan en orden y el responsable actual coincide con el periodo abierto.

### Punto 9. Ejecución completa

Se ejecutan `tests.sql`, `tests_integridad.sql` y `tests_permisos.sql`. Debe verse **41, 466 y 14** resultados `PASS`, 0 `FAIL` y la lista «PRUEBAS FAIL» vacía. Después se comprueba que los datos quedaron como al inicio (por ejemplo, `cantidades_de_lote('lote_0005')` con recibida 1000). El detalle de lo esperado y observado está en `Evidencias.md`.

### Punto 10. Límites declarados

Se mencionan los límites que están documentados en `Matriz_de_integridad.md`, sección 8:

- **Supuesto 15** (L-04): el responsable de una cosecha no se compara con el historial de la finca.
- **RN-11 y RN-14:** no están implementadas.
- **Geografía:** la coherencia provincia-cantón no se valida como pareja.
- **Entrega sin detalle:** el esquema no obliga a que una entrega tenga al menos un detalle (`Procesos_negocio.md`, sección 3.6).
- **PostgreSQL 18:** no se ejecutó en esa versión.

## 6. Cómo repetir lo mostrado

**Preparación** (detalle en `README.md`, secciones 3 a 5): con Docker abierto, en la carpeta `grupo-11`, y con la línea `- ./pruebas:/pruebas:ro` en el servicio `db` del `docker-compose.yml`:

```
docker compose down -v
docker compose up -d
docker exec -it valle-verde-db psql -U postgres -d valle_verde
```

Dentro de psql, antes de empezar: `\pset pager off`. Contraseña, si la pide: `cooperativa123`. Los puntos 4 a 7 se ejecutan dentro de `BEGIN` ... `ROLLBACK`, así que no dejan residuos y pueden repetirse.

### Puntos 2 y 3

```
SELECT version();
SELECT count(*) FROM pg_trigger WHERE NOT tgisinternal;
SELECT count(*) FROM information_schema.tables WHERE table_schema = 'public';
\d entregas_lote
```

### Punto 4 (recorrido de la operación, prueba P30)

```
SELECT * FROM cantidades_de_lote('lote_0005');
BEGIN;
INSERT INTO entregas VALUES ('entrega_0096', 'recepcionista_0001', '2026-11-26');
INSERT INTO entregas_lote VALUES ('entrega_0096', 'lote_0005', 200, 150);
INSERT INTO entregas VALUES ('entrega_0097', 'recepcionista_0001', '2026-11-27');
INSERT INTO entregas_lote VALUES ('entrega_0097', 'lote_0005', 800, 700), ('entrega_0097', 'lote_0006', 300, 250);
INSERT INTO resultados VALUES
 ('resultado_0097', 'entrega_0097', 'lote_0005', 'empleado_0001', 400, 'kg', 'alta',  'aceptada'),
 ('resultado_0098', 'entrega_0097', 'lote_0005', 'empleado_0001', 100, 'kg', 'mala',  'rechazada'),
 ('resultado_0099', 'entrega_0097', 'lote_0005', 'empleado_0002',  50, 'kg', 'media', 'en revision');
SELECT * FROM cantidades_de_lote('lote_0005');
SELECT * FROM clasificaciones_de_lote('lote_0005');
```

### Punto 5 (rechazo, en la misma transacción)

```
INSERT INTO resultados VALUES ('resultado_0090', 'entrega_0097', 'lote_0005', 'empleado_0001', 151, 'kg', 'media', 'aceptada');
ROLLBACK;
SELECT * FROM cantidades_de_lote('lote_0005');
```

### Punto 6 (G11-P01)

```
BEGIN;
CALL cambiar_responsable_de_finca('productor_0001', 'finca_0001', 'responsable_0002', '2026-12-10');
SELECT * FROM responsables_de_finca_en_periodo('2026-01-01', '2026-12-31', 'productor_0001', 'finca_0001');
ROLLBACK;
SELECT responsable_id FROM fincas WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001';
```

### Punto 7 (transacción)

```
BEGIN;
INSERT INTO entregas VALUES ('entrega_0098', 'recepcionista_0001', '2026-12-03');
INSERT INTO entregas_lote VALUES ('entrega_0098', 'lote_0005', 100, 0);
ROLLBACK;
SELECT count(*) AS entregas_con_ese_id FROM entregas WHERE id_entrega = 'entrega_0098';

BEGIN;
UPDATE fincas SET responsable_id = 'responsable_0002' WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001';
COMMIT;
SELECT responsable_id FROM fincas WHERE productor_id = 'productor_0001' AND finca_id = 'finca_0001';
```

El primer bloque falla en el segundo `INSERT` (`entregas_lote_cantidad_recibida_check`) y no deja la cabecera. El segundo se rechaza al `COMMIT` por `responsable_actual_coherente`. Si psql avisa que la transacción está abortada, ejecutar `ROLLBACK;`.

### Punto 8 (concurrencia, dentro del contenedor)

Desde la terminal: `docker exec -it valle-verde-db bash`. Dentro del contenedor:

```
cd /pruebas
T0=$(date -d "+2 seconds" +%s.%N)
psql -U postgres -d valle_verde -v t0=$T0 -f concurrencia_sesion_A.sql > /tmp/A.log 2>&1 &
psql -U postgres -d valle_verde -v t0=$T0 -f concurrencia_sesion_B.sql > /tmp/B.log 2>&1 &
wait
grep RESULTADO /tmp/A.log /tmp/B.log
```

Debe verse `RESULTADO C1: PASS` hasta `RESULTADO C6: PASS`. Otra forma, desde una máquina con `psql` y `python3`, está en `README.md`, sección 5.

### Punto 9 (ejecución completa)

```
docker compose exec db psql -U postgres -d valle_verde -f /pruebas/tests.sql
docker compose exec db psql -U postgres -d valle_verde -f /pruebas/tests_integridad.sql
docker compose exec db psql -U postgres -d valle_verde -f /pruebas/tests_permisos.sql
```

Después, dentro de psql: `SELECT * FROM cantidades_de_lote('lote_0005');` (recibida 1000), `SELECT count(*) FROM entregas;` (9) y el conteo de triggers (22).

La recuperación de errores esperados y la limpieza están en `README.md`, sección 6.
