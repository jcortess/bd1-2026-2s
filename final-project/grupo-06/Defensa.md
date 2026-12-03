# Defensa en video — Proyecto 2 · Grupo 6

| Participante | Carné |
|---|---|
| Fernanda Arce Estrada | 2025116542 |
| Fabián Campos Santamaría | 2025087262 |

**Enlace al video:** *(https://1drv.ms/v/c/7e51439ce456e072/IQCDvGVPmf3gQKdM5RbgBv2bAQ8L54D8NEiyf33m6BEWIPc?e=E4UGgW)*

Condiciones (enunciado §10): sin cortes ni edición, cámara encendida todo el tiempo, buena iluminación, ambos participan de forma
identificable. Cada persona debe: explicar una parte sustantiva, relacionar una decisión con su regla, recorrer el efecto de una
operación sobre los datos e interpretar una prueba o un rechazo.

## Índice del video

> Completar los minutos al terminar la grabación.

| Min. | Quién | Sección | Qué se muestra | Archivo / comando |
|---|---|---|---|---|
| 00:00 | Ambos | Presentación | Nombres, grupo, caso, procesos asignados | `README.md` |
| | Fernanda | Entorno y versión | `SELECT version()` (PostgreSQL 18), base nueva desde cero | `sql/99_reiniciar_base.sql`, `sql/ejecutar_todo.sql` |
| | Fernanda | Modelo e integridad | 23 tablas; un cambio del P1 y su regla (p. ej. C-05 asignación previa o C-01 vigencia de tarifas); un rechazo de integridad | `modelo/Modelo_Relacional.md`, `Control_de_Cambios.md` |
| | Fernanda | G06-P01 en vivo | Confirmar una reserva de 2 categorías; adelanto parcial; cambiar la tarifa y ver que el pacto no cambia; intento sin disponibilidad | Bloque A en `Defensa.md` |
| | Fabián | G06-P02 en vivo | Llegada con reserva y sin reserva; traslado de una persona y `v_huesped_noche`; traslado fallido que conserva el origen | Bloque B |
| | Fabián | G06-P03 en vivo | Liquidar por noches efectivas; pago a varios cargos; residuo 0,01 rechazado; cierre con 0,00 | Bloque C |
| | Ambos | Concurrencia | Dos ventanas: C1 (última Suite) o C4 (dos pagos al mismo cargo); explicar el bloqueo y el estado final | `pruebas/concurrencia/` |
| | Ambos | Pruebas y transacciones | `pruebas/ejecutar_pruebas.sql` y el resumen (0 fallas); qué es atomicidad en una prueba (A-P01-19 o A-P03-14) | `pruebas/Pruebas.md` |
| | Ambos | Cierre | Uso de IA y qué validó cada uno | `Uso_de_IA.md` |

## Guion de comandos para la demostración en vivo

> **IMPORTANTE: este guion funciona solo en una base RECIÉN CREADA** (borrar la base y ejecutar `sql/ejecutar_todo.sql`).
> **No** se puede ejecutar después de `pruebas/ejecutar_pruebas.sql` ni de la concurrencia: los ids que usa
> (reservación 11, estancia 3, ocupación 33, cargos 6–18, consumo 6) dependen de ese estado inicial. Los bloques se
> ejecutan en orden: A → B → C.

Conexión: `psql -U postgres -p 5432 -d hotel_mirador_p2` (o un Query Tool de pgAdmin sobre esa base), y antes
`SET search_path TO hotel; SET ROLE hotel_operador;`.

q q**Bloque A — G06-P01**
```sql
SELECT * FROM fn_disponibilidad('2026-12-15','2026-12-17');
SELECT * FROM fn_p01_confirmar_reservacion(5, NULL, '2026-12-15', '2026-12-17', 6,
  '[{"categoria":1,"plan":2,"ocupantes":2,"cantidad":1},{"categoria":2,"plan":2,"ocupantes":4,"cantidad":1}]', '2026-12-01');
SELECT * FROM v_reservacion_pacto WHERE id_reservacion = 11;          -- pacto congelado
SELECT fn_p01_registrar_adelanto(11, 30000, '2026-12-01', 'tarjeta', 'AUTH-DEMO-1');
SELECT * FROM v_adelantos WHERE id_reservacion = 11;                  -- parcial
RESET ROLE;                                                           -- el tarifario lo mantiene el propietario
UPDATE tarifa SET vigencia_fin = '2026-12-01' WHERE id_tarifa = 11;  -- termina la vigencia del precio de 62 000
INSERT INTO tarifa (id_plan, id_categoria, temporada, cantidad_ocupantes, precio, vigencia_inicio, vigencia_fin)
VALUES (2, 1, 'alta', 2, 70000, '2026-12-02', '2026-12-31');          -- precio nuevo = vigencia nueva (C-01)
SET ROLE hotel_operador;
SELECT categoria, precio_pactado, precio_tarifario_hoy FROM v_reservacion_pacto WHERE id_reservacion = 11;
SELECT * FROM fn_p01_confirmar_reservacion(4, NULL, '2026-12-11', '2026-12-12', 2,
  '[{"categoria":1,"plan":1,"ocupantes":1,"cantidad":2}]', '2026-12-01');   -- rechazo [RN-10]
```

**Bloque B — G06-P02**
```sql
SELECT fn_p02_registrar_ingreso(10, '2026-12-01 15:00', NULL, '[{"habitacion":104,"huespedes":[{"persona":3,"responsable":true}]}]');
SELECT * FROM v_ocupaciones WHERE id_reservacion = 10;
SELECT fn_p02_trasladar(3, 33, 104::smallint, '2026-12-02 10:00', 'Prueba', ARRAY[14]);   -- rechazo: 104 ocupada
SELECT id_ocupacion, numero_habitacion, fecha_hasta FROM ocupacion_habitacion WHERE id_estancia = 3 AND id_ocupacion = 33; -- sigue abierta
SELECT fn_p02_trasladar(3, 33, 202::smallint, '2026-12-02 10:00', 'Solicitud del huésped', ARRAY[14]);
SELECT huesped, noche, numero_habitacion FROM v_huesped_noche WHERE id_estancia = 3 AND id_persona IN (14,15) ORDER BY 1,2;
SELECT fn_p02_registrar_salida(3, '2026-12-03 10:00');
SELECT * FROM v_saldo_estancia WHERE id_estancia = 3;                 -- salida registrada, sigue abierta
```

**Bloque C — G06-P03**
```sql
SELECT fn_p03_cerrar_estancia(3);                                     -- rechazo: consumo pendiente
SELECT fn_p03_revisar_consumo(6, TRUE, 'Recepción');
SELECT fn_p03_liquidar_hospedaje(3);
SELECT id_cargo, tipo, monto, responsable, noche_desde, noche_hasta FROM v_cargos WHERE id_estancia = 3 AND estado = 'vigente';
SELECT * FROM v_saldo_responsable WHERE id_estancia = 3;
SELECT fn_p03_registrar_pago(3, 887000, '2026-12-03', 'transferencia', 'TRF-DEMO-1',
  '[{"cargo":6,"monto":8500},{"cargo":10,"monto":8500},{"cargo":13,"monto":96000},{"cargo":14,"monto":240000},{"cargo":15,"monto":260000},{"cargo":16,"monto":144000},{"cargo":17,"monto":65000},{"cargo":18,"monto":65000}]');   -- la empresa
SELECT fn_p03_registrar_pago(3, 8500, '2026-12-03', 'efectivo', 'REC-DEMO-1', '[{"cargo":7,"monto":8500}]');      -- Ricardo
SELECT fn_p03_registrar_pago(3, 8500, '2026-12-03', 'efectivo', 'REC-DEMO-2', '[{"cargo":11,"monto":8500}]');     -- Andrés
SELECT fn_p03_registrar_pago(3, 8999.99, '2026-12-03', 'efectivo', 'REC-DEMO-3', '[{"cargo":12,"monto":8999.99}]'); -- Pablo deja 0,01
SELECT * FROM v_saldo_responsable WHERE id_estancia = 3;
SELECT fn_p03_cerrar_estancia(3);                                     -- rechazo [C-41]: saldo 0.01
SELECT fn_p03_registrar_pago(3, 0.01, '2026-12-03', 'efectivo', 'REC-DEMO-4', '[{"cargo":12,"monto":0.01}]');
SELECT fn_p03_cerrar_estancia(3);                                     -- devuelve 0.00: estancia cerrada
```

**Concurrencia** — dos ventanas, siguiendo `pruebas/Pruebas.md` §2 (requiere haber ejecutado antes `pruebas/ejecutar_pruebas.sql`).
