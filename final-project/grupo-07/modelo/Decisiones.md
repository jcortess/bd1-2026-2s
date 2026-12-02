# Decisiones de diseño y ambigüedades · Grupo 07

Las decisiones que cambian el modelo del Proyecto 1 o del Lab03 están en `../Control_de_Cambios.md`, cada una con su CC-xx. Aquí van las convenciones, las decisiones que tomamos entre los dos integrantes y los datos que las pruebas dan por fijos.

## 1. Convenciones

| Elemento | Convención |
|---|---|
| Nombres | Tablas y columnas en `snake_case` |
| Restricciones | Prefijos `pk_`, `fk_`, `uq_`, `ck_` y `ex_` (EXCLUDE) |
| Objetos de código | `trg_` triggers, `sp_` procedimientos, `fn_` funciones, `v_` vistas |
| Errores | Los rechazos del negocio usan los códigos G7E01–G7E10 (`../Procesos_Negocio.md`) |
| Contexto | Cuando una fila debe pertenecer al mismo evento, solicitud o espacio que otra, se usa una **FK compuesta** con esa columna, en vez de un trigger |

## 2. Ambigüedades y decisiones entre A y B

| ID | Pregunta | Decisión | Efecto |
|---|---|---|---|
| D-1 | ¿Quién puede decidir y pedir cambios por un cliente? | El titular si el cliente es una persona; si es una organización, un contacto **vigente en esa fecha** (`fn_persona_facultada`) | Se usa igual en P01 y en P03 |
| D-2 | El P1 dice que un ajuste se aprueba «sin conflictos». ¿Dónde se verifica? | Donde el conflicto se materializa: en las reservas y versiones de actividad que nacen del ajuste, con sus EXCLUDE y validaciones | `trg_ajuste_aprobador` solo valida quién aprueba |
| D-3 | ¿Confirmar el evento exige tener ya una reserva? | No. P01 crea el evento y P02 reserva a partir de `evento.id_alternativa` | La reserva provisional puede existir antes del evento: `reserva_espacio.id_evento` es opcional |
| D-4 | ¿Cómo se reparte la numeración? | A: cambios CC-01 a CC-12. B: desde CC-13. Pruebas con prefijos `P01-`, `INT-` (A) y `P02-`, `P03-`, `INT-B-` (B) | — |
| D-5 | ¿Un rol o dos? | Un solo rol `nexo_operador`, con permisos de A (`90`) y de B (`91`) | — |
| A-06 | ¿Se puede confirmar con componentes sin decidir? | Sí. Solo lo Aceptado se compromete y se exige al menos un componente aceptado (CC-04) | Cumple G07-P01-L |
| A-13 | ¿Una actividad tiene una sola predecesora? | No: cero, una o varias (CC-20) | Nueva tabla ACTIVIDAD_DEPENDENCIA |
| RN-01 | ¿Un espacio no divisible puede tener áreas? | Sí, pero no se pueden reservar por separado (CC-14) | Cumple G07-P02-I |

## 3. Datos de prueba que no se deben cambiar

Las pruebas usan estos identificadores de `60_datos_catalogo_B.sql`, `70_datos_A.sql` y `75_datos_operativa_B.sql`. Si cambian, hay que ajustar las pruebas.

| Datos | Filas |
|---|---|
| Espacios | 1 Salón Arenal (divisible) · 2 Finca El Roble y 3 Terraza Mirador (no divisibles). Áreas (1,1) y (1,2) |
| Servicios | 1 Banquete y 5 Coordinación (propios) · 2 Fotografía, 3 Sonido y 4 Decoración (externos) |
| Ofertas | 1 (servicio 2) y 2 (servicio 3), sin fecha de fin · 3 (servicio 4), vigente **solo hasta 2026-12-31**, la usa P01-A1 |
| Eventos de fondo (creados con P01) | E1 (solicitud 1), E2 (solicitud 2, área 1 del espacio 1) y E3 (solicitud 4). La solicitud 3 sigue en evaluación |
| Personal y operativa | E1: personas 5 y 8 asignadas, con una actividad y una reserva de recurso · E2: persona 10 |
