# Uso de IA - Grupo 04, Alquileres El Roble (IC-4301, segunda entrega)

## Herramienta

Asistente de IA Perplexity, con conector de GitHub para leer el repositorio y publicar commits en la rama `grupo-04-proyecto-final`. Brack Rivas lo uso a lo largo del trabajo y Carlos Hidalgo escribio por su cuenta el primer borrador de G04-P03.

## Para que se uso

| Tarea | Prompt (resumen) | Resultado de la IA | Decision del grupo |
|---|---|---|---|
| Contexto | Revisar la rama, el Lab 3, el Proyecto 1 y sus observaciones | Resumen del enunciado, de las 29 relaciones y de las observaciones del profesor | Aceptado; se verifico contra los archivos |
| Esquema y datos | Implementar las 29 tablas y los datos | `01_esquema.sql` y `02_datos.sql` | Aceptado; probado en SQLite |
| Rutinas P01 y P02 | Implementar los dos procesos | `04_rutinas_p01.sql`, `05_rutinas_p02.sql` y sus pruebas | Aceptado con los supuestos S1 a S16, que el grupo aprobo |
| Revision de P03 | Revisar el codigo de Carlos | Dos errores de logica (RN-22 al resolver incidencias y cobro de incidencias no atribuidas) y varias omisiones | Aceptado; corregido en el commit `845489a` |
| Documentacion | README, Control de Cambios, Procesos de Negocio | Borradores en Markdown | Aceptado; el grupo decidio no subir inicialmente Uso de IA ni Defensa |
| Docker | Ejecutar con Docker Compose | Diagnostico del error del rol `grupo04`: el script de inicializacion con CRLF | Aceptado; el grupo aplico la conversion a LF |
| Guion del video | Mejorar el guion y ordenarlo por procesos | Guion con comandos y explicaciones | Adaptado por el grupo |

## Sugerencias rechazadas o ajustadas

- La IA propuso corregir directamente el codigo de Carlos; el grupo exigio coordinar para no pisar sus cambios antes de publicarlo.
- La IA propuso crear la fila de `mantenimiento` al enviar una incidencia a mantenimiento, pero no pudo leer esa tabla; quedo como limite conocido (S26).
- La IA propuso un healthcheck que verifique el rol real y un `.gitattributes` con LF; [COMPLETAR: si se acepto o se dejo pendiente].

## Limites de la IA que reconocemos

- La IA no ejecuto nada en PostgreSQL; sus scripts de rutinas y pruebas se revisaron a mano.
- Algunas lecturas del repositorio llegaron cortadas, y por eso no se verificaron todas las columnas de `incidencia`, `cargo` y `mantenimiento` antes de publicar.
- Los valores esperados de las pruebas se calcularon a mano en el script, no se derivaron de una ejecucion.

## Validacion hecha por el grupo

| Verificacion | Estado |
|---|---|
| Levantar PostgreSQL 17 con `docker compose` y diagnosticar el error del rol | Hecho por Brack; causa: CRLF en `init-db.sh` |
| Convertir `init-db.sh` a LF y recrear el volumen | [COMPLETAR] |
| Ejecutar `05`, `07` y `09` sin `FALLO` | [COMPLETAR] |
| Ejecutar las tres pruebas de concurrencia con dos sesiones | [COMPLETAR] |
| Revisar cada supuesto S1 a S26 | Aprobados S1 a S16 por el grupo; [COMPLETAR S17 a S26] |

## Responsabilidad

Cada integrante puede explicar y defender el codigo y los documentos entregados. Lo que la IA propuso se reviso, se probo o se descarto segun la tabla anterior.
