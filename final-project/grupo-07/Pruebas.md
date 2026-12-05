# Pruebas · Grupo 07

**Resultado de la versión entregada**, en una base nueva:
- **A:** 129 de 129.
- **B:** 169 de 169.
- **Concurrencia:** los tres escenarios terminan con el rechazo esperado.

El detalle está en `evidencias/A_resultados.md` y `evidencias/B_resultados.md`.

## Cómo está hecha cada prueba

Cada prueba registra siete campos en la tabla temporal `resultado_prueba` (`00_utilidades_pruebas.sql`):

| Campo | Qué guarda |
|---|---|
| Identificador | ID de la prueba |
| Regla | La regla que verifica |
| Tipo | Positiva, Negativa, Frontera, Estado o Atomicidad |
| Acción | Lo que se ejecuta |
| Esperado | **Escrito antes de ejecutar** |
| Observado | Lo que pasó de verdad |
| Conclusión | PASA o FALLA |

- **Rechazos.** `esperar_rechazo` compara el SQLSTATE **y** el nombre de la restricción. Un error distinto cuenta como FALLA. Si la sentencia se acepta cuando no debía, se deshace y también es FALLA.
- **Efectos.** Después de los rechazos importantes, una prueba de tipo Estado comprueba que no quedó nada.
- **Persistencia.** Los guiones `*_lectura_posterior.sql` se corren en una sesión nueva y leen lo que se confirmó.
- **Repetición.**
  - Integridad y permisos terminan en ROLLBACK.
  - Aceptación y concurrencia crean solicitudes nuevas en cada corrida.
  - Por eso todo se puede repetir sin limpiar.
- **Concurrencia.** Se usan sesiones psql reales (`concurrencia/ejecutar_P0x.sh`, o a mano en dos terminales).
  - La sesión 1 retiene su transacción unos segundos.
  - La sesión 2 espera el bloqueo y termina con el rechazo.
  - Una sesión nueva verifica el estado final.

Cada prueba aparece en `modelo/Matriz_trazabilidad.md` junto a su regla y su categoría.

## Guiones

| Guion | Qué cubre | Pruebas |
|---|---|---|
| `A_P01_aceptacion` | G07-P01: casos V, I, L y atomicidad | 24 |
| `A_integridad` | 17 relaciones de A: identidad, referencias, dominios, contexto y reglas entre filas | 86 |
| `A_finanzas_reutilizado` | Rutinas de cobro del Lab03 con los datos actuales | 11 |
| `A_permisos` | El operador lee, no escribe directo y ejecuta las operaciones | 8 |
| `B_integridad_catalogo` | 7 relaciones del catálogo | 46 |
| `B_integridad_operativa` | Reservas (`RS`, `RR`), personal (`AP`) y cronograma (`CR`) | 63 |
| `B_integridad_complemento` | Categorías que no tenían evidencia propia | 9 |
| `B_P02_aceptacion` | G07-P02 | 23 |
| `B_P03_aceptacion` | G07-P03 | 23 |
| `B_permisos` | Permisos de las operaciones de B | 5 |
| `*_lectura_posterior` | Lectura en sesión nueva (P01, P02 y P03) | consultas |
| `concurrencia/` | P01: misma solicitud · P02: mismo espacio y recurso · P03: misma persona y misma actividad | 3 escenarios |

## Notas

- **Restricciones diferidas.** Las reglas del cronograma se revisan al COMMIT. Los guiones que terminan en ROLLBACK las fuerzan antes con `SET CONSTRAINTS ALL IMMEDIATE`.
- **Hora real.** El vencimiento de las reservas usa la hora real y dos pruebas esperan unos segundos.
- **Fecha límite.** `B_integridad_operativa` debe correrse antes del 16 de enero de 2027.
- **IDs fijos.** Las pruebas usan los identificadores de datos de `modelo/Decisiones.md` §3.
