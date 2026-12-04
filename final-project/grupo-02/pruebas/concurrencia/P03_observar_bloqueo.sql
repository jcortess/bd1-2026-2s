\set ON_ERROR_STOP on
SET client_encoding = 'UTF8';
SELECT pid,application_name,wait_event_type,wait_event,pg_blocking_pids(pid) AS bloqueadores FROM pg_stat_activity WHERE application_name IN ('P03_sesion_A','P03_sesion_B') ORDER BY application_name;
DO $$ BEGIN
 IF NOT EXISTS (SELECT 1 FROM pg_stat_activity b JOIN pg_stat_activity a ON a.pid=ANY(pg_blocking_pids(b.pid)) WHERE b.application_name='P03_sesion_B' AND a.application_name='P03_sesion_A') THEN RAISE EXCEPTION 'No se observo el bloqueo: repetir en otra base limpia'; END IF;
 RAISE NOTICE 'BLOQUEO P03 OBSERVADO';
END $$;
