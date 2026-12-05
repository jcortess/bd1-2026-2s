# Defensa · Grupo 07

**Video:** https://youtu.be/v3AOb5n9p3Y

| Integrante | Explica |
|---|---|
| Maikel Aguilera (A) | G07-P01 (propuestas y confirmación del evento), integridad de A y finanzas del Lab03 |
| Jostin Calderón (B) | G07-P02 (reservas) y G07-P03 (cronograma y personal), integridad de B |

Dos tramos grabados de corrido, uno por integrante, unidos en un solo video; el único corte está entre la parte de Maikel y la de Jostin. Cámara encendida en ambos.
En la parte de Maikel, la concurrencia de P01 se ejecuta en vivo con dos sesiones psql; los demás guiones (aceptación, lectura posterior y finanzas) se muestran con su salida ya ejecutada y se explican sobre el código. Todo se puede repetir con el README.md y los guiones de pruebas/.

## Índice

| Min. | Quién | Qué se muestra | Archivo |
|---|---|---|---|
| 00:00 | Maikel | P01: resultado de las 24 pruebas de aceptación | `A_P01_aceptacion.sql` |
| 00:32 | Maikel | Rechazos: alternativa de otra solicitud (I1), segundo evento (I2) y atomicidad (A1) | `A_P01_aceptacion.sql` |
| 01:29 | Maikel | Efecto en los datos, leído en una sesión nueva: versión 1 intacta, decisiones y solo lo aceptado en el evento | `A_P01_lectura_posterior.sql` |
| 02:06 | Maikel | Concurrencia en vivo: dos sesiones sobre la misma solicitud; queda un solo evento | `concurrencia/P01_*.sql` |
| 02:56 | Maikel | Finanzas del Lab03 reutilizadas: reparto de un pago, 11 pruebas | `A_finanzas_reutilizado.sql` |
| 03:26 | Jostin | P02: bloqueo de montaje a desmontaje, espacio de terceros, choque con desmontaje, área no divisible, reserva provisional | `B_P02_aceptacion.sql` |
| 06:59 | Jostin | Atomicidad y concurrencia P02: mismo espacio, la sesión 2 espera y se rechaza | `concurrencia/P02_*.sql` |
| 07:41 | Jostin | P03: dependencias múltiples, rechazos del cronograma y del personal, atomicidad | `B_P03_aceptacion.sql` |
| 09:44 | Jostin | Concurrencia P03: misma persona y misma actividad | `concurrencia/P03_*.sql` |

Cada integrante cumple los cuatro puntos del enunciado (§10): explica una parte sustantiva, relaciona una decisión con su regla, muestra el efecto de una operación sobre los datos e interpreta un rechazo.
