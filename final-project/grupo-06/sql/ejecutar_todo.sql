-- =============================================================================
-- Proyecto 2 · Grupo 6 · Hotel Mirador del Valle
-- ejecutar_todo.sql — Construye todo desde una base limpia, en el orden oficial.
--
-- Desde la carpeta raíz del entregable (grupo-06/):
--     psql -U postgres -d postgres -f sql/ejecutar_todo.sql
--
-- Para repetir desde cero:
--     psql -U postgres -d postgres -f sql/99_reiniciar_base.sql
--     psql -U postgres -d postgres -f sql/ejecutar_todo.sql
--
-- \ir resuelve rutas relativas a ESTE archivo, así que funciona sin importar desde
-- qué carpeta se invoque psql. Los archivos están en UTF-8.
-- =============================================================================
\set ON_ERROR_STOP on
\encoding UTF8

\echo '== 00 Crear base nueva =='
\ir 00_crear_base.sql

\set QUIET on
\connect hotel_mirador_p2
\set QUIET off
\encoding UTF8

-- Los siguientes pasos se irán agregando conforme se construyan los archivos:
\echo '== 01 Esquema físico =='
\ir 01_esquema.sql
\echo '== 02 Reglas (triggers) =='
\ir 02_reglas.sql
\echo '== 03 Permisos y rutas de escritura =='
\ir 03_permisos.sql
\echo '== 04 Datos de prueba (preparación) =='
\ir 04_datos.sql
\echo '== 05 Procesos (G06-P01, P02, P03) =='
\ir 05_procesos.sql
\echo '== 06 Consultas (vistas de comprobación) =='
\ir 06_consultas.sql

\echo '== 07 Diccionario (comentarios) =='
\ir 07_diccionario.sql

\echo '== Fin de ejecutar_todo.sql =='
