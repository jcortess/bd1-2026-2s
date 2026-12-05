# Evidencias — Grupo 08: Envíos Conecta

Esta carpeta guarda la salida real de cada ejecución de la entrega. Cada integrante la genera en su equipo, sobre una base nueva, con los comandos del `README.md` (sección 5). El número al final del nombre de cada registro es la versión de PostgreSQL con que se ejecutó (18 o 19).

## 1. Archivos

| Archivo | Comando que lo genera | Contenido |
|---|---|---|
| `carga_<versión>.log` | Carga de `01_esquema.sql`, `02_datos.sql` y `03_rutinas.sql` | Cada sentencia de la carga y su resultado |
| `consultas_<versión>.log` | `04_consultas.sql` | Resultado de las consultas C1 a C8 y L1 a L6 |
| `pruebas_<versión>.log` | `pruebas/05_pruebas.sql` | Las 160 pruebas de una sesión y, al final, la tabla de resultados con el conteo de aprobadas y fallidas |
| `concurrencia_a_<versión>.log` | `pruebas/concurrencia_a.sql` | Preparación y operaciones de la sesión A, con la hora de cada una |
| `concurrencia_b_<versión>.log` | `pruebas/concurrencia_b.sql` | Operaciones de la sesión B, la lectura final de los datos y la tabla de resultados con la espera de cada escenario |
| `lab03_01.txt` a `lab03_05.txt` | Ejecución del Lab03 | Salida histórica del Lab03, conservada como referencia; no es evidencia de esta entrega |

## 2. Cómo leer los registros

Los registros se generan con la opción `-L` de `psql`, que escribe en UTF-8 cada sentencia (entre líneas de asteriscos) seguida de su resultado. Los mensajes de error y los avisos (`NOTICE`) no se escriben en el registro, solo en la consola. Por eso:

- **Carga.** Que la carga terminó sin errores lo demuestran el código de salida (`$LASTEXITCODE` igual a 0) y que el registro contiene todas las sentencias hasta la última de `03_rutinas.sql`: con `ON_ERROR_STOP=1`, un error detiene la carga y el registro queda cortado.
- **Pruebas.** Cada prueba captura su propio rechazo y lo escribe en la tabla de resultados, con la restricción que actuó y la comprobación de que no quedaron efectos indebidos. La evidencia de cada prueba está en esa tabla, al final de `pruebas_<versión>.log`.
- **Concurrencia.** La tabla de la sesión B muestra, para cada escenario, la operación de B (`Cn-B`) con los segundos que esperó y la lectura final de los datos (`Cn-F`). El registro de la sesión A muestra la hora en que abrió y confirmó cada operación, y permite cotejar que la espera de B coincide con la transacción abierta de A.

Para cada prueba, la preparación y la acción están en el registro como sentencias; el criterio, la descripción, el resultado esperado y el observado están en la tabla de resultados. `pruebas/Pruebas.md` relaciona cada identificador con su criterio del anexo (sección 7) y lo describe en su catálogo (sección 8).

## 3. Registro de ejecuciones

Cada fila corresponde a una ejecución completa sobre una base nueva.

| Fecha | Integrante | Versión del servidor | Carga | `05_pruebas.sql` (aprobadas / fallidas) | Concurrencia (aprobadas / fallidas) | Registros |
|---|---|---|---|---|---|---|
| (completar) | Gherlan Cerdas | 18.x (completar) | (sin errores / con errores) | ___ / ___ | ___ / ___ | `carga_18.log`, `consultas_18.log`, `pruebas_18.log`, `concurrencia_a_18.log`, `concurrencia_b_18.log` |
| (completar) | Eddy Guiltres | 19.0 | (sin errores / con errores) | ___ / ___ | ___ / ___ | `carga_19.log`, `consultas_19.log`, `pruebas_19.log`, `concurrencia_a_19.log`, `concurrencia_b_19.log` |

Resultado esperado en cada ejecución: carga sin errores, 160 aprobadas y 0 fallidas en `05_pruebas.sql`, y 15 aprobadas y 0 fallidas en concurrencia. Si una prueba falla en alguna versión, se anota aquí con su identificador y la causa, y no se presenta como aprobada.
