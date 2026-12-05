\encoding UTF8
-- =====================================================================
-- Segunda entrega · Grupo 07 · Eventos Nexo
-- 00_extensiones.sql · común (A y B)
-- btree_gist permite combinar igualdad (=) y traslape de rangos (&&) en
-- una misma restricción EXCLUDE. Se usa para vigencias (A) y reservas (B).
-- Viene incluida en PostgreSQL (contrib); no requiere instalación externa.
-- =====================================================================
CREATE EXTENSION IF NOT EXISTS btree_gist;
