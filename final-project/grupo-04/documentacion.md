# IC-4301 · Bases de Datos I · Segunda Entrega
## Grupo 04 — Caso: Alquileres El Roble

* **Integrantes:**
  * Brack Roxel Rivas Hernández
  * Carlos Andrés Hidalgo Gutiérrez

  * **Motor y versión:** PostgreSQL 17.x (`psql` CLI), sin extensiones externas requeridas.
* **Enlace a defensa en video:** `[PEGAR_AQUI_ENLACE_ACCESIBLE_SIN_RESTRICCIONES]` (ver índice por minuto en `Defensa.md`).

### 1. Estructura del directorio `grupo-04/`
* `README.md`: Instrucciones de ejecución, orden de carga y rutas de prueba.
* `Control_de_Cambios.md`: Conciliación Proyecto 1 → Lab 03 → Entrega 2 y lista de artefactos reutilizados.
* `Procesos_Negocio.md`: Especificación técnica de `G04-P01`, `G04-P02`, `G04-P03` y rutas de escritura.
* `Uso_de_IA.md`: Declaración explícita de prompts, sugerencias aceptadas/descartadas y validación técnica.
* `Defensa.md`: Distribución de exposición e índice detallado del video.
* `modelo/Modelo_Relacional.md`: Diagrama ER, diccionario de datos completo (30 tablas) y matriz Regla → Mecanismo → Prueba.
* `modelo/diagrama-relacional.png` / `.svg`: Diagrama relacional consolidado.
* `sql/01_esquema.sql`: Definición física completa (DDL, restricciones `CHECK`, triggers de contexto e índices).
* `sql/02_datos.sql`: Datos semilla deterministas (conserva Lab 03 e inicializa escenarios operativos).
* `sql/04_rutinas.sql`: Funciones y procedimientos almacenados (`Lab 03` + procesos `G04-P01..P03`).
* `sql/03_consultas.sql`: Consultas de verificación (`Q-01`..`Q-09`).
* `pruebas/05_pruebas_integridad.sql`: Pruebas automatizadas de identidad, referencias, dominios, contexto y reglas entre filas.
* `pruebas/06_pruebas_procesos.sql`: Pruebas de aceptación (`V`, `I`, `L`, atomicidad y persistencia real entre transacciones).
* `pruebas/07_concurrencia.md`: Guion paso a paso en dos sesiones `psql` para competencia concurrente en `P01`, `P02` y `P03`.
* `evidencias/resultados.md`: Salida real de consola ejecutada en PostgreSQL 17 sobre base limpia.

### 2. Creación de base limpia y orden exacto de ejecución
Ejecutar con un usuario propietario sin permisos de superusuario (`ON_ERROR_STOP=1`):

```bash
psql -U postgres -c "CREATE ROLE el_roble_dev LOGIN PASSWORD 'cambiar_en_local';"
psql -U postgres -c "CREATE DATABASE alquileres_el_roble_g04 OWNER el_roble_dev;"

psql -v ON_ERROR_STOP=1 -U el_roble_dev -d alquileres_el_roble_g04 -f sql/01_esquema.sql
psql -v ON_ERROR_STOP=1 -U el_roble_dev -d alquileres_el_roble_g04 -f sql/02_datos.sql
psql -v ON_ERROR_STOP=1 -U el_roble_dev -d alquileres_el_roble_g04 -f sql/04_rutinas.sql
psql -v ON_ERROR_STOP=1 -U el_roble_dev -d alquileres_el_roble_g04 -f sql/03_consultas.sql
psql -v ON_ERROR_STOP=1 -U el_roble_dev -d alquileres_el_roble_g04 -f pruebas/05_pruebas_integridad.sql
psql -v ON_ERROR_STOP=1 -U el_roble_dev -d alquileres_el_roble_g04 -f pruebas/06_pruebas_procesos.sql
