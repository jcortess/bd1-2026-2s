# Defensa · Grupo 07

**Video:** _enlace pendiente_

| Integrante | Explica |
|---|---|
| Maikel Aguilera (A) | G07-P01 (propuestas y confirmación del evento), integridad de A y finanzas del Lab03 |
| Jostin Calderón (B) | G07-P02 (reservas) y G07-P03 (cronograma y personal), integridad de B |

Una sola grabación, sin cortes y con cámara. Todo lo que se muestra se puede repetir con el `README.md` y los guiones de `pruebas/`.

## Índice

| Min. | Quién | Qué se muestra | Archivo |
|---|---|---|---|
| __:__ | Maikel | Entorno (`SELECT version()`) y base cargada | `README.md` §1 |
| __:__ | Maikel | P01: ejecución de las pruebas; rechazos por cruce de solicitudes (I1) y segundo evento (I2); atomicidad (A1) | `A_P01_aceptacion.sql` |
| __:__ | Maikel | Efecto en los datos, leído en una sesión nueva: versiones intactas, decisiones y solo lo aceptado en el evento | `A_P01_lectura_posterior.sql` |
| __:__ | Maikel | Concurrencia: dos sesiones sobre la misma solicitud; la segunda espera y termina con G7E05 | `concurrencia/P01_*.sql` |
| __:__ | Maikel | Finanzas del Lab03 reutilizadas y tope de pagos en cualquier ruta (FIN-03, INT-RE09) | `A_finanzas_reutilizado.sql` |
| __:__ | Jostin | P02: reserva con montaje y desmontaje, áreas, provisional que vence y cambio de espacio | `B_P02_aceptacion.sql`, `B_P02_lectura_posterior.sql` |
| __:__ | Jostin | Concurrencia P02: mismo espacio y recurso, G7E09 | `concurrencia/P02_*.sql` |
| __:__ | Jostin | P03: cronograma con dependencias, cambio con ajuste aprobado e historial; atomicidad | `B_P03_aceptacion.sql`, `B_P03_lectura_posterior.sql` |
| __:__ | Jostin | Concurrencia P03: misma persona (G7E09) y misma actividad (G7E02) | `concurrencia/P03_*.sql` |

Cada integrante cumple los cuatro puntos del enunciado (§10): explica una parte sustantiva, relaciona una decisión con su regla, muestra el efecto de una operación sobre los datos e interpreta un rechazo.
