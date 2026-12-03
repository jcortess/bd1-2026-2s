-- =============================================================================
-- Proyecto 2 · Grupo 6 · Hotel Mirador del Valle
-- pruebas/10_integridad.sql — Integridad del modelo COMPLETO (enunciado §4, anexo §C)
--
-- Cubre las 23 relaciones, incluidas las que no participan en los procesos asignados,
-- en las categorías: identidad, referencias, dominios/obligatoriedad, contexto y reglas
-- entre filas o relaciones. Cada prueba indica la regla y el rechazo ESPERADO
-- (SQLSTATE + etiqueta de la regla o nombre de la restricción).
--
-- Estado inicial: base recién creada con sql/ejecutar_todo.sql (datos de 04_datos.sql).
-- Todas las pruebas de este archivo se REVIERTEN: la base queda igual y el archivo se
-- puede repetir. Las operaciones confirmadas y su lectura posterior están en
-- 20_aceptacion.sql.
-- =============================================================================
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET client_min_messages = notice;
SET pruebas.bloque = 'integridad';

DO $$
BEGIN
    IF (SELECT count(*) FROM hotel.reservacion) <> 10 OR (SELECT count(*) FROM hotel.estancia) <> 3
       OR (SELECT estado FROM hotel.estancia WHERE id_estancia = 3) <> 'abierta' THEN
        RAISE EXCEPTION 'La base no está en el estado inicial de 04_datos.sql. Reiníciela: 99_reiniciar_base.sql y ejecutar_todo.sql';
    END IF;
END $$;

-- =============================================================================
-- PERSONA
-- =============================================================================
CALL pruebas.neg('I-PER-10','persona','dominio','C-59','Frontera: fecha de nacimiento mañana (futura)',
 $$INSERT INTO persona(tipo_documento,numero_documento,nombre,apellido1,fecha_nacimiento,nacionalidad) VALUES ('pasaporte','P-T-0010','Futura','Test',CURRENT_DATE + 1,'Chile')$$, 'HM007','[C-59]');
CALL pruebas.pos('I-PER-11','persona','dominio','C-59','Frontera: fecha de nacimiento hoy (se acepta)',
 $$INSERT INTO persona(tipo_documento,numero_documento,nombre,apellido1,fecha_nacimiento,nacionalidad) VALUES ('pasaporte','P-T-0011','Recién','Nacida',CURRENT_DATE,'Chile')$$,
 $$SELECT count(*)=1, 'personas P-T-0011: '||count(*) FROM persona WHERE numero_documento='P-T-0011'$$, 'queda registrada');
CALL pruebas.pos('I-PER-01','persona','identidad','RN-01','Alta válida de una persona (sin segundo apellido)',
 $$INSERT INTO persona(tipo_documento,numero_documento,nombre,apellido1,fecha_nacimiento,nacionalidad) VALUES ('pasaporte','P-T-0001','Tina','Test','1990-01-01','Chile')$$,
 $$SELECT count(*)=1, 'filas con P-T-0001: '||count(*) FROM persona WHERE numero_documento='P-T-0001'$$, 'la persona queda registrada');
CALL pruebas.neg('I-PER-02','persona','identidad','RN-01 uq_persona_documento','Mismo tipo y número de documento que la persona 1',
 $$INSERT INTO persona(tipo_documento,numero_documento,nombre,apellido1,fecha_nacimiento,nacionalidad) VALUES ('cédula nacional','1-0001-0001','Otra','Persona','1990-01-01','Costa Rica')$$,
 '23505','uq_persona_documento');
CALL pruebas.pos('I-PER-03','persona','identidad','RN-01','Mismo número con OTRO tipo de documento es otra identidad',
 $$INSERT INTO persona(tipo_documento,numero_documento,nombre,apellido1,fecha_nacimiento,nacionalidad) VALUES ('pasaporte','1-0001-0001','Laura','Mora','1985-03-14','Costa Rica')$$,
 $$SELECT count(*)=2, 'personas con número 1-0001-0001: '||count(*) FROM persona WHERE numero_documento='1-0001-0001'$$, 'se aceptan dos tipos distintos');
CALL pruebas.neg('I-PER-04','persona','dominio','obligatoriedad','Persona sin nombre',
 $$INSERT INTO persona(tipo_documento,numero_documento,apellido1,fecha_nacimiento,nacionalidad) VALUES ('pasaporte','P-T-0002','Test','1990-01-01','Chile')$$,
 '23502','column "nombre"');
CALL pruebas.neg('I-PER-05','persona','dominio','ck_persona_textos','Nombre formado solo por espacios',
 $$INSERT INTO persona(tipo_documento,numero_documento,nombre,apellido1,fecha_nacimiento,nacionalidad) VALUES ('pasaporte','P-T-0003','   ','Test','1990-01-01','Chile')$$,
 '23514','ck_persona_textos');
CALL pruebas.neg('I-PER-06','persona','dominio','fecha válida','Fecha de nacimiento que no existe (30 de febrero)',
 $$INSERT INTO persona(tipo_documento,numero_documento,nombre,apellido1,fecha_nacimiento,nacionalidad) VALUES ('pasaporte','P-T-0004','Tina','Test','2000-02-30','Chile')$$,
 '22008',NULL);
CALL pruebas.neg('I-PER-07','persona','dominio','ck_persona_nacimiento','Frontera: nacimiento 1899-12-31 (fuera)',
 $$INSERT INTO persona(tipo_documento,numero_documento,nombre,apellido1,fecha_nacimiento,nacionalidad) VALUES ('pasaporte','P-T-0005','Tina','Test','1899-12-31','Chile')$$,
 '23514','ck_persona_nacimiento',NULL,NULL,'frontera');
CALL pruebas.pos('I-PER-08','persona','dominio','ck_persona_nacimiento','Frontera: nacimiento 1900-01-01 (dentro)',
 $$INSERT INTO persona(tipo_documento,numero_documento,nombre,apellido1,fecha_nacimiento,nacionalidad) VALUES ('pasaporte','P-T-0006','Tina','Test','1900-01-01','Chile')$$,
 $$SELECT count(*)=1, 'filas: '||count(*) FROM persona WHERE numero_documento='P-T-0006'$$, 'se acepta', NULL, 'frontera');
CALL pruebas.neg('I-PER-09','persona','referencias','fk_reservacion_persona (RESTRICT)','Eliminar a la persona 1, responsable de reservaciones',
 $$DELETE FROM persona WHERE id_persona = 1$$, '23503','fk_reservacion_persona');

-- =============================================================================
-- MEDIO_CONTACTO_PERSONA
-- =============================================================================
CALL pruebas.pos('I-MCP-01','medio_contacto_persona','identidad','RN-03','Alta válida de un correo para la persona 8',
 $$INSERT INTO medio_contacto_persona(id_persona,tipo_contacto,valor) VALUES (8,'correo','diego@correo.example')$$,
 $$SELECT count(*)=1, 'contactos de la persona 8: '||count(*) FROM medio_contacto_persona WHERE id_persona=8$$, 'queda registrado');
CALL pruebas.neg('I-MCP-02','medio_contacto_persona','referencias','fk_medio_contacto_persona','Contacto para una persona inexistente',
 $$INSERT INTO medio_contacto_persona(id_persona,tipo_contacto,valor) VALUES (9999,'telefono','+506 0000-0000')$$, '23503','fk_medio_contacto_persona');
CALL pruebas.neg('I-MCP-03','medio_contacto_persona','dominio','ck_medio_contacto_correo','Correo sin arroba',
 $$INSERT INTO medio_contacto_persona(id_persona,tipo_contacto,valor) VALUES (8,'correo','diego.correo.example')$$, '23514','ck_medio_contacto_correo');
CALL pruebas.neg('I-MCP-04','medio_contacto_persona','dominio','ck_medio_contacto_tipo','Tipo de contacto fuera del dominio',
 $$INSERT INTO medio_contacto_persona(id_persona,tipo_contacto,valor) VALUES (8,'fax','2222-2222')$$, '23514','ck_medio_contacto_tipo');
CALL pruebas.neg('I-MCP-05','medio_contacto_persona','identidad','uq_medio_contacto_valor','Repetir el mismo correo de la persona 1',
 $$INSERT INTO medio_contacto_persona(id_persona,tipo_contacto,valor) VALUES (1,'correo','laura.mora@correo.example')$$, '23505','uq_medio_contacto_valor');
CALL pruebas.neg('I-MCP-06','medio_contacto_persona','reglas','RN-03','Borrar el único contacto de Jorge (responsable de la reservación 6, vigente)',
 $$DELETE FROM medio_contacto_persona WHERE id_persona = 5$$, 'HM006','[RN-03]');
CALL pruebas.pos('I-MCP-07','medio_contacto_persona','referencias','ON DELETE CASCADE','Al borrar una persona sin historia se borran sus contactos',
 $$WITH p AS (INSERT INTO persona(tipo_documento,numero_documento,nombre,apellido1,fecha_nacimiento,nacionalidad) VALUES ('pasaporte','P-T-0007','Tina','Test','1990-01-01','Chile') RETURNING id_persona),
        c AS (INSERT INTO medio_contacto_persona(id_persona,tipo_contacto,valor) SELECT id_persona,'telefono','+506 1111-1111' FROM p RETURNING id_persona)
   SELECT 1;
   DELETE FROM persona WHERE numero_documento='P-T-0007'$$,
 $$SELECT NOT EXISTS (SELECT 1 FROM medio_contacto_persona WHERE valor='+506 1111-1111'), 'contactos de la persona borrada que quedan: '||(SELECT count(*) FROM medio_contacto_persona WHERE valor='+506 1111-1111')$$,
 'persona y contactos eliminados');

-- =============================================================================
-- EMPRESA
-- =============================================================================
CALL pruebas.pos('I-EMP-01','empresa','identidad','C-19','Alta válida de una empresa',
 $$INSERT INTO empresa(cedula_juridica,nombre,medio_contacto) VALUES ('3-101-999999','Turismo Test S.A.','info@test.example')$$,
 $$SELECT count(*)=1, 'filas: '||count(*) FROM empresa WHERE cedula_juridica='3-101-999999'$$, 'queda registrada');
CALL pruebas.neg('I-EMP-02','empresa','identidad','C-19 uq_empresa_cedula','Cédula jurídica repetida',
 $$INSERT INTO empresa(cedula_juridica,nombre,medio_contacto) VALUES ('3-101-123456','Otra S.A.','x@y.example')$$, '23505','uq_empresa_cedula');
CALL pruebas.neg('I-EMP-03','empresa','dominio','RN-03 obligatoriedad','Empresa sin medio de contacto',
 $$INSERT INTO empresa(cedula_juridica,nombre) VALUES ('3-101-888888','Sin Contacto S.A.')$$, '23502','column "medio_contacto"');
CALL pruebas.neg('I-EMP-04','empresa','referencias','fk_reservacion_empresa (RESTRICT)','Eliminar la empresa 2 (responsable de la reservación 8)',
 $$DELETE FROM empresa WHERE id_empresa = 2$$, '23503','fk_reservacion_empresa');
CALL pruebas.neg('I-EMP-05','empresa','referencias','fk_tarifa_empresa (RESTRICT)','Eliminar la empresa 1 (tiene tarifas de convenio)',
 $$DELETE FROM empresa WHERE id_empresa = 1$$, '23503','fk_tarifa_empresa');

-- =============================================================================
-- CATEGORIA_HABITACION
-- =============================================================================
CALL pruebas.pos('I-CAT-01','categoria_habitacion','identidad','RN-09','Alta válida de una categoría',
 $$INSERT INTO categoria_habitacion(nombre,capacidad_habitual) VALUES ('Junior Suite',3)$$,
 $$SELECT count(*)=1, 'filas: '||count(*) FROM categoria_habitacion WHERE nombre='Junior Suite'$$, 'queda registrada');
CALL pruebas.neg('I-CAT-02','categoria_habitacion','identidad','uq_categoria_habitacion_nombre','Nombre de categoría repetido',
 $$INSERT INTO categoria_habitacion(nombre,capacidad_habitual) VALUES ('Suite',2)$$, '23505','uq_categoria_habitacion_nombre');
CALL pruebas.neg('I-CAT-03','categoria_habitacion','dominio','ck_categoria_capacidad','Frontera: capacidad habitual 0',
 $$INSERT INTO categoria_habitacion(nombre,capacidad_habitual) VALUES ('Vacía',0)$$, '23514','ck_categoria_capacidad',NULL,NULL,'frontera');
CALL pruebas.neg('I-CAT-04','categoria_habitacion','referencias','fk_habitacion_categoria (RESTRICT)','Eliminar la categoría Estándar (tiene habitaciones)',
 $$DELETE FROM categoria_habitacion WHERE id_categoria = 1$$, '23503',NULL);

-- =============================================================================
-- HABITACION
-- =============================================================================
CALL pruebas.pos('I-HAB-01','habitacion','identidad','RN-09','Alta válida de la habitación 105',
 $$INSERT INTO habitacion VALUES (105,1,2,'disponible',1)$$,
 $$SELECT count(*)=1, 'filas: '||count(*) FROM habitacion WHERE numero_habitacion=105$$, 'queda registrada');
CALL pruebas.neg('I-HAB-02','habitacion','identidad','pk_habitacion','Número de habitación repetido (101)',
 $$INSERT INTO habitacion VALUES (101,1,2,'disponible',1)$$, '23505','pk_habitacion');
CALL pruebas.neg('I-HAB-03','habitacion','referencias','fk_habitacion_categoria','Habitación de una categoría inexistente',
 $$INSERT INTO habitacion VALUES (106,1,2,'disponible',99)$$, '23503','fk_habitacion_categoria');
CALL pruebas.neg('I-HAB-04','habitacion','dominio','C-14 ck_habitacion_condicion','Guardar «ocupada» como condición (es derivada)',
 $$INSERT INTO habitacion VALUES (107,1,2,'ocupada',1)$$, '23514','ck_habitacion_condicion');
CALL pruebas.neg('I-HAB-05','habitacion','dominio','ck_habitacion_capacidad','Frontera: capacidad máxima 0',
 $$INSERT INTO habitacion VALUES (108,1,0,'disponible',1)$$, '23514','ck_habitacion_capacidad',NULL,NULL,'frontera');
CALL pruebas.neg('I-HAB-06','habitacion','reglas','RN-12 / C-35','Cambiar la categoría de la 301 (ya entregada como sustitución)',
 $$UPDATE habitacion SET id_categoria = 1 WHERE numero_habitacion = 301$$, 'HM005','[RN-12]');

-- =============================================================================
-- CARACTERISTICA_HABITACION
-- =============================================================================
CALL pruebas.pos('I-CAR-01','caracteristica_habitacion','identidad','RN-09','Característica particular válida para la 102',
 $$INSERT INTO caracteristica_habitacion VALUES (102,'vista al jardín')$$,
 $$SELECT count(*)=1, 'características de la 102: '||count(*) FROM caracteristica_habitacion WHERE numero_habitacion=102$$, 'queda registrada');
CALL pruebas.neg('I-CAR-02','caracteristica_habitacion','identidad','pk_caracteristica_habitacion','Característica repetida en la misma habitación',
 $$INSERT INTO caracteristica_habitacion VALUES (203,'cama adicional')$$, '23505','pk_caracteristica_habitacion');
CALL pruebas.neg('I-CAR-03','caracteristica_habitacion','referencias','fk_caracteristica_habitacion','Característica de una habitación inexistente',
 $$INSERT INTO caracteristica_habitacion VALUES (999,'balcón')$$, '23503','fk_caracteristica_habitacion');
CALL pruebas.neg('I-CAR-05','caracteristica_habitacion','dominio','ck_caracteristica_texto','Característica vacía',
 $$INSERT INTO caracteristica_habitacion VALUES (102,'  ')$$, '23514','ck_caracteristica_texto');
CALL pruebas.pos('I-CAR-04','caracteristica_habitacion','referencias','ON DELETE CASCADE','Al borrar una habitación sin historia se borran sus características',
 $$INSERT INTO habitacion VALUES (109,1,2,'disponible',1); INSERT INTO caracteristica_habitacion VALUES (109,'balcón'); DELETE FROM habitacion WHERE numero_habitacion=109$$,
 $$SELECT NOT EXISTS (SELECT 1 FROM caracteristica_habitacion WHERE numero_habitacion=109), 'características de la 109: 0'$$, 'eliminadas en cascada');

-- =============================================================================
-- BLOQUEO
-- =============================================================================
CALL pruebas.pos('I-BLO-01','bloqueo','identidad','RN-10','Bloqueo futuro válido de la 102 (sin compromisos)',
 $$INSERT INTO bloqueo(numero_habitacion,fecha_inicio,fecha_fin,motivo) VALUES (102,'2027-02-01','2027-02-03','Cambio de alfombra')$$,
 $$SELECT count(*)=1, 'bloqueos de la 102: '||count(*) FROM bloqueo WHERE numero_habitacion=102$$, 'queda registrado');
CALL pruebas.neg('I-BLO-02','bloqueo','dominio','ck_bloqueo_periodo','Fin anterior al inicio',
 $$INSERT INTO bloqueo(numero_habitacion,fecha_inicio,fecha_fin,motivo) VALUES (102,'2027-02-03','2027-02-01','x')$$, '23514','ck_bloqueo_periodo');
CALL pruebas.pos('I-BLO-03','bloqueo','dominio','ck_bloqueo_periodo','Frontera: bloqueo de un solo día (inicio = fin)',
 $$INSERT INTO bloqueo(numero_habitacion,fecha_inicio,fecha_fin,motivo) VALUES (102,'2027-02-05','2027-02-05','Fumigación')$$,
 $$SELECT count(*)=1, 'filas: '||count(*) FROM bloqueo WHERE numero_habitacion=102 AND fecha_inicio='2027-02-05'$$, 'se acepta', NULL, 'frontera');
CALL pruebas.neg('I-BLO-04','bloqueo','reglas','RN-10','Bloquear la 203 en noches ya asignadas a la reservación 9',
 $$INSERT INTO bloqueo(numero_habitacion,fecha_inicio,fecha_fin,motivo) VALUES (203,'2026-12-22','2026-12-23','Pintura')$$, 'HM003','[RN-10] No se puede bloquear');
CALL pruebas.neg('I-BLO-05','bloqueo','reglas','RN-10 / C-43','Bloquear la única Suite utilizable cuando la reservación 8 ya la compromete',
 $$INSERT INTO bloqueo(numero_habitacion,fecha_inicio,fecha_fin,motivo) VALUES (301,'2026-12-11','2026-12-11','Revisión eléctrica')$$, 'HM003','[RN-10] Sin disponibilidad');
CALL pruebas.neg('I-BLO-06','bloqueo','referencias','fk_bloqueo_habitacion','Bloqueo de una habitación inexistente',
 $$INSERT INTO bloqueo(numero_habitacion,fecha_inicio,fecha_fin,motivo) VALUES (999,'2027-02-01','2027-02-02','x')$$, '23503','fk_bloqueo_habitacion');

-- =============================================================================
-- PLAN_TARIFARIO
-- =============================================================================
CALL pruebas.pos('I-PLA-01','plan_tarifario','identidad','RN-23','Alta válida de un plan',
 $$INSERT INTO plan_tarifario(nombre,condiciones,vigencia_inicio,porcentaje_adelanto) VALUES ('Plan Test','Sin reembolso','2027-01-01',50)$$,
 $$SELECT count(*)=1, 'filas: '||count(*) FROM plan_tarifario WHERE nombre='Plan Test'$$, 'queda registrado');
CALL pruebas.neg('I-PLA-02','plan_tarifario','dominio','ck_plan_vigencia','Vigencia que termina antes de empezar',
 $$INSERT INTO plan_tarifario(nombre,condiciones,vigencia_inicio,vigencia_fin) VALUES ('Plan X','x','2027-01-02','2027-01-01')$$, '23514','ck_plan_vigencia');
CALL pruebas.neg('I-PLA-03','plan_tarifario','dominio','C-40 ck_plan_adelanto','Frontera: adelanto de 100,01 %',
 $$INSERT INTO plan_tarifario(nombre,condiciones,vigencia_inicio,porcentaje_adelanto) VALUES ('Plan Y','x','2027-01-01',100.01)$$, '23514','ck_plan_adelanto',NULL,NULL,'frontera');
CALL pruebas.neg('I-PLA-05','plan_tarifario','referencias','fk_detalle_plan (RESTRICT)','Eliminar el Plan Básico (lo usan líneas pactadas)',
 $$DELETE FROM plan_tarifario WHERE id_plan = 1$$, '23503',NULL);
CALL pruebas.neg('I-PLA-04','plan_tarifario','identidad','uq_plan_tarifario_nombre','Nombre de plan repetido',
 $$INSERT INTO plan_tarifario(nombre,condiciones,vigencia_inicio) VALUES ('Plan Básico','x','2027-01-01')$$, '23505','uq_plan_tarifario_nombre');

-- =============================================================================
-- TARIFA
-- =============================================================================
CALL pruebas.pos('I-TAR-01','tarifa','identidad','C-01','Misma combinación (T15) en otro periodo sin traslape',
 $$INSERT INTO tarifa(id_plan,id_categoria,temporada,cantidad_ocupantes,precio,vigencia_inicio,vigencia_fin) VALUES (4,2,'alta',4,101000,'2028-12-01','2029-04-30')$$,
 $$SELECT count(*)=3, 'periodos de la combinación plan 4 / Familiar / alta / 4: '||count(*) FROM tarifa WHERE id_plan=4 AND id_categoria=2 AND temporada='alta' AND cantidad_ocupantes=4$$, 'tres periodos distintos');
CALL pruebas.neg('I-TAR-02','tarifa','reglas','C-01 ex_tarifa_vigencia','Precio de la misma combinación con vigencia traslapada (T4)',
 $$INSERT INTO tarifa(id_plan,id_categoria,temporada,cantidad_ocupantes,precio,vigencia_inicio,vigencia_fin) VALUES (1,1,'alta',2,57000,'2026-12-15','2026-12-31')$$, '23P01','ex_tarifa_vigencia');
CALL pruebas.neg('I-TAR-03','tarifa','reglas','C-02','Dos tarifas generales (sin convenio) para la misma combinación y periodo',
 $$INSERT INTO tarifa(id_plan,id_categoria,temporada,cantidad_ocupantes,id_empresa_convenio,precio,vigencia_inicio,vigencia_fin) VALUES (1,1,'baja',1,NULL,46000,'2026-06-01','2026-06-30')$$, '23P01','ex_tarifa_vigencia');
CALL pruebas.pos('I-TAR-04','tarifa','reglas','C-02','Tarifa de convenio de la empresa 2 en el mismo periodo que la general (T2)',
 $$INSERT INTO tarifa(id_plan,id_categoria,temporada,cantidad_ocupantes,id_empresa_convenio,precio,vigencia_inicio,vigencia_fin) VALUES (1,1,'baja',2,2,47000,'2026-05-01','2026-11-30')$$,
 $$SELECT count(*)=3, 'tarifas plan 1 / Estándar / baja / 2 en ese periodo (general + 2 convenios): '||count(*) FROM tarifa WHERE id_plan=1 AND id_categoria=1 AND temporada='baja' AND cantidad_ocupantes=2$$, 'se acepta');
CALL pruebas.neg('I-TAR-05','tarifa','reglas','C-33','Tarifa que sale de la vigencia del plan (Plan Básico termina 2026-12-31)',
 $$INSERT INTO tarifa(id_plan,id_categoria,temporada,cantidad_ocupantes,precio,vigencia_inicio,vigencia_fin) VALUES (1,3,'alta',1,90000,'2026-12-01','2027-01-31')$$, 'HM007','[RN-23]');
CALL pruebas.neg('I-TAR-06','tarifa','reglas','C-33','Tarifa para más ocupantes que la capacidad habitual de la categoría',
 $$INSERT INTO tarifa(id_plan,id_categoria,temporada,cantidad_ocupantes,precio,vigencia_inicio,vigencia_fin) VALUES (3,1,'alta',3,60000,'2026-12-01','2027-01-31')$$, 'HM007','[RN-23]');
CALL pruebas.neg('I-TAR-07','tarifa','dominio','C-20 monto_crc','Precio negativo',
 $$INSERT INTO tarifa(id_plan,id_categoria,temporada,cantidad_ocupantes,precio,vigencia_inicio,vigencia_fin) VALUES (3,1,'baja',1,-1,'2027-05-01','2027-06-30')$$, '23514','monto_crc');
CALL pruebas.neg('I-TAR-08','tarifa','referencias','fk_tarifa_empresa','Convenio con una empresa inexistente',
 $$INSERT INTO tarifa(id_plan,id_categoria,temporada,cantidad_ocupantes,id_empresa_convenio,precio,vigencia_inicio,vigencia_fin) VALUES (3,1,'baja',1,99,40000,'2027-05-01','2027-06-30')$$, '23503','fk_tarifa_empresa');

-- =============================================================================
-- SERVICIO y PLAN_SERVICIO
-- =============================================================================
CALL pruebas.pos('I-SER-01','servicio','identidad','RN-22','Alta válida de un servicio',
 $$INSERT INTO servicio(nombre,unidad_cobro,tipo_concepto,precio_unitario,vigencia_inicio) VALUES ('Masaje','por hora','otro',30000,'2026-01-01')$$,
 $$SELECT count(*)=1, 'filas: '||count(*) FROM servicio WHERE nombre='Masaje'$$, 'queda registrado');
CALL pruebas.neg('I-SER-02','servicio','dominio','ck_servicio_unidad','Unidad de cobro fuera del dominio',
 $$INSERT INTO servicio(nombre,unidad_cobro,tipo_concepto,precio_unitario,vigencia_inicio) VALUES ('Spa','por día','otro',30000,'2026-01-01')$$, '23514','ck_servicio_unidad');
CALL pruebas.neg('I-SER-03','servicio','dominio','C-26 dominio tipo_concepto','Tipo de concepto fuera del dominio compartido',
 $$INSERT INTO servicio(nombre,unidad_cobro,tipo_concepto,precio_unitario,vigencia_inicio) VALUES ('Spa','por hora','bienestar',30000,'2026-01-01')$$, '23514','tipo_concepto');
CALL pruebas.neg('I-SER-04','servicio','dominio','ck_servicio_vigencia','Vigencia invertida',
 $$INSERT INTO servicio(nombre,unidad_cobro,tipo_concepto,precio_unitario,vigencia_inicio,vigencia_fin) VALUES ('Spa','por hora','otro',30000,'2026-02-01','2026-01-01')$$, '23514','ck_servicio_vigencia');
CALL pruebas.neg('I-SER-05','servicio','referencias','fk_consumo_servicio (RESTRICT)','Eliminar la cena a la carta (tiene consumos)',
 $$DELETE FROM servicio WHERE id_servicio = 1$$, '23503',NULL);
CALL pruebas.pos('I-PSE-01','plan_servicio','identidad','RN-22','El Plan Pago Anticipado incluye 1 traslado',
 $$INSERT INTO plan_servicio VALUES (3,4,1)$$,
 $$SELECT count(*)=1, 'filas: '||count(*) FROM plan_servicio WHERE id_plan=3 AND id_servicio=4$$, 'queda registrado');
CALL pruebas.neg('I-PSE-02','plan_servicio','identidad','pk_plan_servicio','Repetir servicio incluido en el mismo plan',
 $$INSERT INTO plan_servicio VALUES (2,2,NULL)$$, '23505','pk_plan_servicio');
CALL pruebas.neg('I-PSE-03','plan_servicio','dominio','ck_plan_servicio_cantidad','Frontera: cantidad incluida 0',
 $$INSERT INTO plan_servicio VALUES (1,2,0)$$, '23514','ck_plan_servicio_cantidad',NULL,NULL,'frontera');
CALL pruebas.neg('I-PSE-04','plan_servicio','referencias','fk_plan_servicio_servicio','Servicio inexistente',
 $$INSERT INTO plan_servicio VALUES (1,99,NULL)$$, '23503','fk_plan_servicio_servicio');

-- =============================================================================
-- RESERVACION y DETALLE_RESERVACION (directo, como propietario)
-- =============================================================================
CALL pruebas.pos('I-RES-01','reservacion, detalle_reservacion','identidad','RN-02, RN-11, L-08','Reservación confirmada válida con su línea (escritura directa del propietario)',
 $$INSERT INTO reservacion(id_reservacion,id_persona_responsable,fecha_solicitud,fecha_entrada_prevista,fecha_salida_prevista,cantidad_huespedes,estado) VALUES (900,2,'2026-12-01','2027-01-10','2027-01-12',1,'confirmada');
   INSERT INTO detalle_reservacion(id_reservacion,id_categoria,id_plan,cantidad_ocupantes,cantidad_habitaciones,precio_pactado,condiciones_pactadas) VALUES (900,1,3,1,1,47000,'x')$$,
 $$SELECT count(*)=1, 'líneas de la reservación 900: '||count(*) FROM detalle_reservacion WHERE id_reservacion=900$$, 'queda confirmada');
CALL pruebas.neg('I-RES-02','reservacion','dominio','RN-02 ck_reservacion_responsable','Reservación sin responsable',
 $$INSERT INTO reservacion(fecha_solicitud,fecha_entrada_prevista,fecha_salida_prevista,cantidad_huespedes) VALUES ('2026-12-01','2027-01-10','2027-01-12',1)$$, '23514','ck_reservacion_responsable');
CALL pruebas.neg('I-RES-03','reservacion','dominio','RN-02 ck_reservacion_responsable','Reservación con persona Y empresa responsables',
 $$INSERT INTO reservacion(id_persona_responsable,id_empresa_responsable,fecha_solicitud,fecha_entrada_prevista,fecha_salida_prevista,cantidad_huespedes) VALUES (1,1,'2026-12-01','2027-01-10','2027-01-12',1)$$, '23514','ck_reservacion_responsable');
CALL pruebas.neg('I-RES-04','reservacion','dominio','ck_reservacion_fechas','Frontera: salida igual a la entrada (0 noches)',
 $$INSERT INTO reservacion(id_persona_responsable,fecha_solicitud,fecha_entrada_prevista,fecha_salida_prevista,cantidad_huespedes) VALUES (1,'2026-12-01','2027-01-10','2027-01-10',1)$$, '23514','ck_reservacion_fechas',NULL,NULL,'frontera');
CALL pruebas.neg('I-RES-05','reservacion','dominio','ck_reservacion_estado','Estado fuera del dominio',
 $$INSERT INTO reservacion(id_persona_responsable,fecha_solicitud,fecha_entrada_prevista,fecha_salida_prevista,cantidad_huespedes,estado) VALUES (1,'2026-12-01','2027-01-10','2027-01-12',1,'pendiente')$$, '23514','ck_reservacion_estado');
CALL pruebas.neg('I-RES-06','reservacion','reglas','C-31 (R-01)','Insertar una reservación ya cancelada (estado final sin historia)',
 $$INSERT INTO reservacion(id_persona_responsable,fecha_solicitud,fecha_entrada_prevista,fecha_salida_prevista,cantidad_huespedes,estado) VALUES (1,'2026-12-01','2027-01-10','2027-01-12',1,'cancelada')$$, 'HM002','[R-01]');
CALL pruebas.neg('I-RES-07','reservacion','reglas','C-31 (R-01)','Reactivar la reservación 4 (cancelada → confirmada)',
 $$UPDATE reservacion SET estado='confirmada' WHERE id_reservacion=4$$, 'HM002','[R-01]',NULL,
 $$SELECT estado='cancelada', 'estado de la reservación 4: '||estado FROM reservacion WHERE id_reservacion=4$$);
CALL pruebas.neg('I-RES-08','reservacion','reglas','L-08','Reservación sin ninguna línea de detalle (al confirmar la transacción)',
 $$INSERT INTO reservacion(id_persona_responsable,fecha_solicitud,fecha_entrada_prevista,fecha_salida_prevista,cantidad_huespedes,estado) VALUES (1,'2026-12-01','2027-01-10','2027-01-12',1,'confirmada')$$, 'HM006','[L-08]');
CALL pruebas.neg('I-RES-09','reservacion','reglas','C-49','6 huéspedes con una sola habitación de 2 ocupantes',
 $$INSERT INTO reservacion(id_reservacion,id_persona_responsable,fecha_solicitud,fecha_entrada_prevista,fecha_salida_prevista,cantidad_huespedes,estado) VALUES (901,2,'2026-12-01','2027-01-10','2027-01-12',6,'confirmada');
   INSERT INTO detalle_reservacion(id_reservacion,id_categoria,id_plan,cantidad_ocupantes,cantidad_habitaciones,precio_pactado,condiciones_pactadas) VALUES (901,1,3,2,1,47000,'x')$$, 'HM007','[C-49]');
CALL pruebas.neg('I-RES-10','reservacion','reglas','RN-15 ck_reservacion_decision_estado','Decisión sobre el adelanto en una reservación confirmada',
 $$UPDATE reservacion SET decision_adelanto='devolver' WHERE id_reservacion=10$$, '23514','ck_reservacion_decision_estado');
CALL pruebas.neg('I-RES-11','reservacion','reglas','C-32 / RN-14','Borrar una reservación (su historia debe conservarse)',
 $$DELETE FROM reservacion WHERE id_reservacion=2$$, 'HM005','[RN-14]');
CALL pruebas.neg('I-RES-12','reservacion','reglas','RN-14 / C-31','Cancelar la reservación 2 sin dejar registro en el historial',
 $$UPDATE reservacion SET estado='cancelada' WHERE id_reservacion=2$$, 'HM006','[RN-14]',NULL,
 $$SELECT estado='confirmada', 'estado de la reservación 2: '||estado FROM reservacion WHERE id_reservacion=2$$);
CALL pruebas.pos('I-RES-13','reservacion, modificacion_reservacion','reglas','RN-14 / C-31','Cancelar la reservación 2 CON su registro de historial',
 $$UPDATE reservacion SET estado='cancelada' WHERE id_reservacion=2;
   INSERT INTO modificacion_reservacion(id_reservacion,tipo_modificacion,solicitante) VALUES (2,'cancelacion','Carlos Rojas Solano')$$,
 $$SELECT r.estado='cancelada' AND count(m.*)=2, 'estado: '||r.estado||'; registros de historial: '||count(m.*) FROM reservacion r JOIN modificacion_reservacion m USING (id_reservacion) WHERE r.id_reservacion=2 GROUP BY r.estado$$,
 'cancelada y con historial');
CALL pruebas.neg('I-RES-14','reservacion','reglas','RN-15','Decidir «penalizar» sin registrar el cargo de penalización',
 $$UPDATE reservacion SET estado='cancelada', decision_adelanto='penalizar' WHERE id_reservacion=10;
   INSERT INTO modificacion_reservacion(id_reservacion,tipo_modificacion,solicitante) VALUES (10,'cancelacion','Emily Carter')$$, 'HM006','[RN-15]');
CALL pruebas.neg('I-RES-15','reservacion','reglas','RN-03','Persona responsable sin medio de contacto (Diego, persona 8)',
 $$INSERT INTO reservacion(id_reservacion,id_persona_responsable,fecha_solicitud,fecha_entrada_prevista,fecha_salida_prevista,cantidad_huespedes,estado) VALUES (902,8,'2026-12-01','2027-01-10','2027-01-12',1,'confirmada');
   INSERT INTO detalle_reservacion(id_reservacion,id_categoria,id_plan,cantidad_ocupantes,cantidad_habitaciones,precio_pactado,condiciones_pactadas) VALUES (902,1,3,1,1,47000,'x')$$, 'HM006','[RN-03]');
CALL pruebas.neg('I-RES-16','reservacion','referencias','fk_reservacion_persona','Responsable inexistente',
 $$INSERT INTO reservacion(id_persona_responsable,fecha_solicitud,fecha_entrada_prevista,fecha_salida_prevista,cantidad_huespedes) VALUES (9999,'2026-12-01','2027-01-10','2027-01-12',1)$$, '23503','fk_reservacion_persona');

CALL pruebas.neg('I-DET-01','detalle_reservacion','identidad','uq_detalle_linea','Repetir categoría + plan + ocupantes en la reservación 8',
 $$INSERT INTO detalle_reservacion(id_reservacion,id_categoria,id_plan,cantidad_ocupantes,cantidad_habitaciones,precio_pactado,condiciones_pactadas) VALUES (8,1,1,1,1,50000,'x')$$, '23505','uq_detalle_linea');
CALL pruebas.neg('I-DET-02','detalle_reservacion','dominio','ck_detalle_cantidad','Frontera: 0 habitaciones',
 $$UPDATE detalle_reservacion SET cantidad_habitaciones=0 WHERE id_detalle=2$$, '23514','ck_detalle_cantidad',NULL,NULL,'frontera');
CALL pruebas.neg('I-DET-03','detalle_reservacion','referencias','fk_detalle_categoria','Línea de una categoría inexistente',
 $$INSERT INTO detalle_reservacion(id_reservacion,id_categoria,id_plan,cantidad_ocupantes,cantidad_habitaciones,precio_pactado,condiciones_pactadas) VALUES (8,99,1,1,1,50000,'x')$$, '23503','fk_detalle_categoria');
CALL pruebas.neg('I-DET-04','detalle_reservacion','reglas','RN-13','Cambiar el precio pactado de una reservación confirmada sin registrar la modificación',
 $$UPDATE detalle_reservacion SET precio_pactado=1 WHERE id_detalle=2$$, 'HM005','[RN-13]',NULL,
 $$SELECT precio_pactado=55000, 'precio pactado de la línea 2: '||precio_pactado FROM detalle_reservacion WHERE id_detalle=2$$);
CALL pruebas.neg('I-DET-05','detalle_reservacion','reglas','RN-13','Modificar una línea de la reservación 1 (ya convertida en estancia)',
 $$UPDATE detalle_reservacion SET cantidad_habitaciones=2 WHERE id_detalle=1$$, 'HM002','[RN-13]');
CALL pruebas.neg('I-DET-06','detalle_reservacion','dominio','C-40 ck_detalle_adelanto','Porcentaje de adelanto pactado de 150 %',
 $$UPDATE detalle_reservacion SET porcentaje_adelanto_pactado=150 WHERE id_detalle=6$$, '23514','ck_detalle_adelanto');

-- =============================================================================
-- MODIFICACION_RESERVACION
-- =============================================================================
CALL pruebas.pos('I-MOD-01','modificacion_reservacion','identidad','RN-14','Registro de modificación con cambio de precio (identidad compuesta)',
 $$INSERT INTO modificacion_reservacion(id_reservacion,tipo_modificacion,solicitante,genero_cambio_precio,diferencia_precio) VALUES (9,'ocupacion','Laura Mora',TRUE,-5000)$$,
 $$SELECT count(*)=1, 'modificaciones de la reservación 9: '||count(*) FROM modificacion_reservacion WHERE id_reservacion=9$$, 'queda registrada');
CALL pruebas.neg('I-MOD-02','modificacion_reservacion','dominio','C-28 ck_modificacion_precio','Dice que cambió el precio pero no indica la diferencia',
 $$INSERT INTO modificacion_reservacion(id_reservacion,tipo_modificacion,solicitante,genero_cambio_precio) VALUES (9,'fechas','Laura Mora',TRUE)$$, '23514','ck_modificacion_precio');
CALL pruebas.neg('I-MOD-03','modificacion_reservacion','dominio','ck_modificacion_tipo','Tipo de modificación fuera del dominio',
 $$INSERT INTO modificacion_reservacion(id_reservacion,tipo_modificacion,solicitante) VALUES (9,'precio','Laura Mora')$$, '23514','ck_modificacion_tipo');
CALL pruebas.neg('I-MOD-04','modificacion_reservacion','reglas','RN-14 (R-04)','Editar un registro del historial',
 $$UPDATE modificacion_reservacion SET solicitante='Otra persona' WHERE id_reservacion=4$$, 'HM005','[RN-14]');
CALL pruebas.neg('I-MOD-05','modificacion_reservacion','referencias','fk_modificacion_reservacion','Historial de una reservación inexistente',
 $$INSERT INTO modificacion_reservacion(id_reservacion,tipo_modificacion,solicitante) VALUES (9999,'fechas','x')$$, '23503','fk_modificacion_reservacion');

-- =============================================================================
-- ASIGNACION_HABITACION
-- =============================================================================
CALL pruebas.pos('I-ASI-01','asignacion_habitacion','identidad','RN-11 / C-05','Asignar la 101 a una línea Estándar de la reservación 8 antes de la llegada',
 $$INSERT INTO asignacion_habitacion(id_detalle,id_reservacion,numero_habitacion,fecha_desde,fecha_hasta) VALUES (81,8,101,'2026-12-10','2026-12-14')$$,
 $$SELECT count(*)=1, 'asignaciones vigentes de la línea 81: '||count(*) FROM asignacion_habitacion WHERE id_detalle=81 AND estado='vigente'$$, 'queda vigente');
CALL pruebas.neg('I-ASI-09','asignacion_habitacion','referencias','fk_asignacion_habitacion','Asignar una habitación inexistente',
 $$INSERT INTO asignacion_habitacion(id_detalle,id_reservacion,numero_habitacion,fecha_desde,fecha_hasta) VALUES (81,8,999,'2026-12-10','2026-12-14')$$, '23503','fk_asignacion_habitacion');
CALL pruebas.neg('I-ASI-10','asignacion_habitacion','dominio','ck_asignacion_fechas (C-56)','Asignación con fechas invertidas',
 $$INSERT INTO asignacion_habitacion(id_detalle,id_reservacion,numero_habitacion,fecha_desde,fecha_hasta) VALUES (81,8,101,'2026-12-14','2026-12-10')$$, '23514','ck_asignacion_fechas');
CALL pruebas.neg('I-ASI-11','asignacion_habitacion','dominio','ck_asignacion_estado','Estado de asignación fuera del dominio',
 $$UPDATE asignacion_habitacion SET estado='reservada' WHERE id_asignacion=1$$, '23514','ck_asignacion_estado');
CALL pruebas.neg('I-ASI-02','asignacion_habitacion','contexto','C-05 fk_asignacion_detalle','Línea 9 (reservación 9) declarada como de la reservación 8',
 $$INSERT INTO asignacion_habitacion(id_detalle,id_reservacion,numero_habitacion,fecha_desde,fecha_hasta) VALUES (9,8,201,'2026-12-10','2026-12-14')$$, '23503','fk_asignacion_detalle');
CALL pruebas.neg('I-ASI-03','asignacion_habitacion','reglas','RN-11 / C-47','Asignar una 2.ª habitación a la línea 9, que contrató 1 (ya asignada)',
 $$INSERT INTO asignacion_habitacion(id_detalle,id_reservacion,numero_habitacion,fecha_desde,fecha_hasta) VALUES (9,9,201,'2026-12-20','2026-12-27')$$, 'HM004','[RN-11]');
CALL pruebas.neg('I-ASI-04','asignacion_habitacion','contexto','RN-11','Asignación fuera de las fechas de la reservación 8',
 $$INSERT INTO asignacion_habitacion(id_detalle,id_reservacion,numero_habitacion,fecha_desde,fecha_hasta) VALUES (81,8,101,'2026-12-09','2026-12-14')$$, 'HM001','[RN-11]');
CALL pruebas.neg('I-ASI-05','asignacion_habitacion','reglas','RN-10 / C-06','Asignar la 203 a otra reservación en noches ya asignadas a la 9',
 $$INSERT INTO asignacion_habitacion(id_detalle,id_reservacion,numero_habitacion,fecha_desde,fecha_hasta) SELECT d.id_detalle, d.id_reservacion, 203, '2026-12-21', '2026-12-22' FROM detalle_reservacion d WHERE d.id_reservacion = pruebas.v('tmp_res')$$,
 'HM003','[RN-10]',
 $$SELECT pruebas.guardar('tmp_res', (SELECT reservacion_confirmada FROM fn_p01_confirmar_reservacion(2,NULL,'2026-12-21','2026-12-22',4,'[{"categoria":2,"plan":2,"ocupantes":4,"cantidad":1}]'::jsonb,'2026-12-01')))$$);
CALL pruebas.neg('I-ASI-06','asignacion_habitacion','reglas','RN-11','Asignar habitación a una reservación solo solicitada (6)',
 $$INSERT INTO asignacion_habitacion(id_detalle,id_reservacion,numero_habitacion,fecha_desde,fecha_hasta) VALUES (6,6,201,'2026-12-20','2026-12-23')$$, 'HM002','[RN-11]');
CALL pruebas.neg('I-ASI-07','asignacion_habitacion','reglas','C-32','Borrar una asignación (se cancela, no se borra)',
 $$DELETE FROM asignacion_habitacion WHERE id_asignacion=1$$, 'HM005','[RN-12]');
CALL pruebas.pos('I-ASI-08','asignacion_habitacion','reglas','RN-12','Sustitución: línea Estándar (81) asignada a la Familiar 201; contratada y proporcionada se conservan',
 $$INSERT INTO asignacion_habitacion(id_detalle,id_reservacion,numero_habitacion,fecha_desde,fecha_hasta,motivo_sustitucion) VALUES (81,8,201,'2026-12-10','2026-12-14','Mejora sin costo')$$,
 $$SELECT c1.nombre='Estándar' AND c2.nombre='Familiar', 'contratada: '||c1.nombre||'; proporcionada: '||c2.nombre FROM asignacion_habitacion a JOIN detalle_reservacion d USING (id_detalle) JOIN categoria_habitacion c1 ON c1.id_categoria=d.id_categoria JOIN habitacion h ON h.numero_habitacion=a.numero_habitacion JOIN categoria_habitacion c2 ON c2.id_categoria=h.id_categoria WHERE a.numero_habitacion=201 AND a.id_detalle=81$$,
 'Estándar contratada, Familiar proporcionada');

-- =============================================================================
-- ESTANCIA
-- =============================================================================
CALL pruebas.pos('I-EST-00','estancia','identidad','RN-16','Alta válida de una estancia sin reservación',
 $$INSERT INTO estancia(fecha_entrada_real,fecha_salida_prevista) VALUES ('2027-01-05 15:00','2027-01-06')$$,
 $$SELECT count(*)=1, 'estancias del 5-ene-2027: '||count(*) FROM estancia WHERE fecha_entrada_real='2027-01-05 15:00'$$, 'queda abierta');
CALL pruebas.neg('I-EST-10','estancia','referencias','fk_estancia_reservacion','Estancia de una reservación inexistente',
 $$INSERT INTO estancia(id_reservacion,fecha_entrada_real,fecha_salida_prevista) VALUES (9999,'2027-01-05 15:00','2027-01-06')$$, '23503','fk_estancia_reservacion');
CALL pruebas.neg('I-EST-01','estancia','dominio','ck_estancia_salida_prevista','Salida prevista el mismo día de la entrada',
 $$INSERT INTO estancia(fecha_entrada_real,fecha_salida_prevista) VALUES ('2026-12-05 15:00','2026-12-05')$$, '23514','ck_estancia_salida_prevista',NULL,NULL,'frontera');
CALL pruebas.neg('I-EST-02','estancia','reglas','RN-21','Insertar una estancia ya cerrada',
 $$INSERT INTO estancia(fecha_entrada_real,fecha_salida_prevista,fecha_salida_real,estado) VALUES ('2026-12-05 15:00','2026-12-06','2026-12-06 10:00','cerrada')$$, 'HM002','[RN-21]');
CALL pruebas.neg('I-EST-03','estancia','reglas','RN-16','Estancia de la reservación 6 (solo solicitada)',
 $$INSERT INTO estancia(id_reservacion,fecha_entrada_real,fecha_salida_prevista) VALUES (6,'2026-12-20 15:00','2026-12-23')$$, 'HM002','[RN-16]');
CALL pruebas.neg('I-EST-04','estancia','contexto','RN-16','Llegada de la reservación 2 fuera de sus fechas (5 al 9 de dic)',
 $$INSERT INTO estancia(id_reservacion,fecha_entrada_real,fecha_salida_prevista) VALUES (2,'2026-12-10 15:00','2026-12-11')$$, 'HM001','[RN-16]');
CALL pruebas.neg('I-EST-05','estancia','reglas','RN-21','Modificar la estancia 1 (cerrada)',
 $$UPDATE estancia SET fecha_salida_prevista='2026-10-14' WHERE id_estancia=1$$, 'HM002','[RN-21]');
CALL pruebas.neg('I-EST-06','estancia','reglas','C-32','Borrar una estancia',
 $$DELETE FROM estancia WHERE id_estancia=2$$, 'HM005','[RN-08]');
CALL pruebas.neg('I-EST-07','estancia','reglas','RN-21','Cerrar la estancia 3 con habitaciones ocupadas',
 $$UPDATE estancia SET estado='cerrada', fecha_salida_real='2026-12-03 10:00' WHERE id_estancia=3$$, 'HM002','[RN-21]');
CALL pruebas.neg('I-EST-09','estancia, consumo, cargo','reglas','C-57 (RN-19)','Cerrar con saldo 0 y hospedaje liquidado, pero con un consumo aprobado SIN cargo (servicio sin cobrar)',
 $$UPDATE estancia SET estado='cerrada', fecha_salida_real='2027-01-06 10:00' WHERE id_estancia=920$$, 'HM006','[C-57]',
 $$INSERT INTO estancia(id_estancia,fecha_entrada_real,fecha_salida_prevista) VALUES (920,'2027-01-05 15:00','2027-01-06');
   INSERT INTO ocupacion_habitacion(id_estancia,id_ocupacion,numero_habitacion,id_plan,precio_noche,fecha_desde) VALUES (920,920,103,3,47000,'2027-01-05 15:00');
   INSERT INTO huesped_ocupacion VALUES (920,920,16,TRUE);
   INSERT INTO consumo(id_servicio,id_estancia,numero_habitacion,id_persona_solicitante,fecha_hora,cantidad,precio_aplicado,estado) VALUES (1,920,103,16,'2027-01-05 20:00',1,8500,'activo');
   INSERT INTO cargo(id_cargo,id_estancia,tipo,monto,id_ocupacion,noche_desde,noche_hasta,id_persona_pagadora) VALUES (920,920,'hospedaje',47000,920,'2027-01-05','2027-01-06',16);
   INSERT INTO pago(id_pago,monto,fecha,medio,referencia,tipo,id_estancia) VALUES (920,47000,'2027-01-05','efectivo','REC-T-920','pago',920);
   INSERT INTO pago_cargo VALUES (920,920,47000);
   UPDATE ocupacion_habitacion SET fecha_hasta='2027-01-06 10:00' WHERE id_estancia=920$$,
 $$SELECT NOT EXISTS (SELECT 1 FROM estancia WHERE id_estancia=920 AND estado='cerrada'), 'estancias 920 cerradas: '||(SELECT count(*) FROM estancia WHERE id_estancia=920 AND estado='cerrada')$$);
CALL pruebas.neg('I-EST-11','estancia, cargo','reglas','RN-25 / C-46','Cerrar con saldo 0 pero con el hospedaje cobrado de menos (1 colón por una noche de 47 000)',
 $$UPDATE estancia SET estado='cerrada', fecha_salida_real='2027-01-06 10:00' WHERE id_estancia=921$$, 'HM006','[C-46]',
 $$INSERT INTO estancia(id_estancia,fecha_entrada_real,fecha_salida_prevista) VALUES (921,'2027-01-05 15:00','2027-01-06');
   INSERT INTO ocupacion_habitacion(id_estancia,id_ocupacion,numero_habitacion,id_plan,precio_noche,fecha_desde) VALUES (921,921,103,3,47000,'2027-01-05 15:00');
   INSERT INTO huesped_ocupacion VALUES (921,921,16,TRUE);
   INSERT INTO cargo(id_cargo,id_estancia,tipo,monto,id_ocupacion,noche_desde,noche_hasta,id_persona_pagadora) VALUES (921,921,'hospedaje',1,921,'2027-01-05','2027-01-06',16);
   INSERT INTO pago(id_pago,monto,fecha,medio,referencia,tipo,id_estancia) VALUES (921,1,'2027-01-05','efectivo','REC-T-921','pago',921);
   INSERT INTO pago_cargo VALUES (921,921,1);
   UPDATE ocupacion_habitacion SET fecha_hasta='2027-01-06 10:00' WHERE id_estancia=921$$,
 $$SELECT NOT EXISTS (SELECT 1 FROM estancia WHERE id_estancia=921 AND estado='cerrada'), 'estancias 921 cerradas: '||(SELECT count(*) FROM estancia WHERE id_estancia=921 AND estado='cerrada')$$);
CALL pruebas.neg('I-EST-08','estancia','reglas','C-23 / C-43','Ampliar la estancia 3 hasta el 12 de dic: la única Suite utilizable está comprometida con la reservación 8',
 $$UPDATE estancia SET fecha_salida_prevista='2026-12-12' WHERE id_estancia=3$$, 'HM003','[RN-10] Sin disponibilidad de "Suite"');

-- =============================================================================
-- OCUPACION_HABITACION
-- =============================================================================
CALL pruebas.pos('I-OCU-00','ocupacion_habitacion, huesped_ocupacion','identidad','RN-06 / RN-08','Alta válida: ocupación (PK compuesta) con su huésped responsable',
 $$INSERT INTO estancia(id_estancia,fecha_entrada_real,fecha_salida_prevista) VALUES (930,'2027-01-05 15:00','2027-01-06');
   INSERT INTO ocupacion_habitacion(id_estancia,id_ocupacion,numero_habitacion,id_plan,precio_noche,fecha_desde) VALUES (930,930,101,3,47000,'2027-01-05 15:00');
   INSERT INTO huesped_ocupacion VALUES (930,930,16,TRUE)$$,
 $$SELECT count(*)=1, 'ocupaciones (930, 930): '||count(*) FROM ocupacion_habitacion WHERE id_estancia=930 AND id_ocupacion=930$$, 'queda registrada');
CALL pruebas.neg('I-OCU-13','ocupacion_habitacion','referencias','fk_ocupacion_habitacion','Ocupar una habitación inexistente',
 $$INSERT INTO estancia(id_estancia,fecha_entrada_real,fecha_salida_prevista) VALUES (931,'2027-01-05 15:00','2027-01-06');
   INSERT INTO ocupacion_habitacion(id_estancia,numero_habitacion,id_plan,precio_noche,fecha_desde) VALUES (931,999,3,47000,'2027-01-05 15:00')$$, '23503','fk_ocupacion_habitacion');
CALL pruebas.neg('I-OCU-01','ocupacion_habitacion','reglas','RN-10 / C-06','Ocupar la 201, que la estancia 3 tiene ocupada',
 $$INSERT INTO estancia(id_estancia,fecha_entrada_real,fecha_salida_prevista) VALUES (900,'2026-12-01 16:00','2026-12-02');
   INSERT INTO ocupacion_habitacion(id_estancia,numero_habitacion,id_plan,precio_noche,fecha_desde) VALUES (900,201,1,70000,'2026-12-01 16:00')$$, 'HM003','[RN-10]');
CALL pruebas.neg('I-OCU-02','ocupacion_habitacion','contexto','C-04 fk_ocupacion_anterior','Cambio de habitación que apunta a una ocupación de OTRA estancia (2/2)',
 $$INSERT INTO estancia(id_estancia,fecha_entrada_real,fecha_salida_prevista) VALUES (901,'2026-12-05 16:00','2026-12-06');
   INSERT INTO ocupacion_habitacion(id_estancia,id_ocupacion,numero_habitacion,id_plan,precio_noche,fecha_desde,id_ocupacion_anterior,motivo_cambio) VALUES (901,901,101,1,50000,'2026-12-05 16:00',2,'x')$$, '23503','fk_ocupacion_anterior');
CALL pruebas.neg('I-OCU-03','ocupacion_habitacion','dominio','RN-18 ck_ocupacion_cambio','Cambio de habitación sin motivo',
 $$UPDATE ocupacion_habitacion SET fecha_hasta='2026-12-02 10:00' WHERE id_estancia=3 AND id_ocupacion=33;
   INSERT INTO ocupacion_habitacion(id_estancia,numero_habitacion,id_detalle,fecha_desde,id_ocupacion_anterior) VALUES (3,202,32,'2026-12-02 10:00',33)$$, '23514','ck_ocupacion_cambio');
CALL pruebas.neg('I-OCU-04','ocupacion_habitacion','dominio','RN-17 / C-07 ck_ocupacion_excepcion','Excepción de capacidad con motivo pero sin quién autoriza',
 $$UPDATE ocupacion_habitacion SET excepcion_capacidad_motivo='Cuna' WHERE id_estancia=3 AND id_ocupacion=34$$, '23514','ck_ocupacion_excepcion');
CALL pruebas.neg('I-OCU-05','ocupacion_habitacion','dominio','C-13 ck_ocupacion_condiciones','Ocupación sin condiciones (ni línea pactada ni plan/precio)',
 $$INSERT INTO estancia(id_estancia,fecha_entrada_real,fecha_salida_prevista) VALUES (902,'2026-12-05 16:00','2026-12-06');
   INSERT INTO ocupacion_habitacion(id_estancia,numero_habitacion,fecha_desde) VALUES (902,101,'2026-12-05 16:00')$$, '23514','ck_ocupacion_condiciones');
CALL pruebas.neg('I-OCU-06','ocupacion_habitacion','contexto','C-13 fk_ocupacion_detalle','Ocupación de la estancia 3 (reservación 3) con la línea 2 de la reservación 2',
 $$UPDATE ocupacion_habitacion SET fecha_hasta='2026-12-02 10:00' WHERE id_estancia=3 AND id_ocupacion=34;
   INSERT INTO ocupacion_habitacion(id_estancia,numero_habitacion,id_reservacion,id_detalle,fecha_desde,id_ocupacion_anterior,motivo_cambio) VALUES (3,103,3,2,'2026-12-02 10:00',34,'x')$$, '23503','fk_ocupacion_detalle');
CALL pruebas.neg('I-OCU-07','ocupacion_habitacion','reglas','RN-10','Ocupar la 302 (fuera de servicio)',
 $$INSERT INTO estancia(id_estancia,fecha_entrada_real,fecha_salida_prevista) VALUES (903,'2026-12-05 16:00','2026-12-06');
   INSERT INTO ocupacion_habitacion(id_estancia,numero_habitacion,id_plan,precio_noche,fecha_desde) VALUES (903,302,3,120000,'2026-12-05 16:00')$$, 'HM003','fuera de servicio');
CALL pruebas.neg('I-OCU-08','ocupacion_habitacion','reglas','RN-10','Ocupar la 202 durante su bloqueo (15–18 dic)',
 $$INSERT INTO estancia(id_estancia,fecha_entrada_real,fecha_salida_prevista) VALUES (904,'2026-12-16 16:00','2026-12-17');
   INSERT INTO ocupacion_habitacion(id_estancia,numero_habitacion,id_plan,precio_noche,fecha_desde) VALUES (904,202,2,85000,'2026-12-16 16:00')$$, 'HM003','bloqueo');
CALL pruebas.neg('I-OCU-09','ocupacion_habitacion','reglas','RN-08 / C-32','Borrar una ocupación (historia de dónde durmió cada huésped)',
 $$DELETE FROM ocupacion_habitacion WHERE id_estancia=3 AND id_ocupacion=31$$, 'HM005','[RN-08]');
CALL pruebas.neg('I-OCU-10','ocupacion_habitacion','reglas','RN-08','Cambiar la habitación de una ocupación registrada',
 $$UPDATE ocupacion_habitacion SET numero_habitacion=104 WHERE id_estancia=3 AND id_ocupacion=34$$, 'HM005','[RN-08]');
CALL pruebas.neg('I-OCU-11','ocupacion_habitacion','reglas','RN-06','Ocupación sin huéspedes registrados (al confirmar)',
 $$INSERT INTO estancia(id_estancia,fecha_entrada_real,fecha_salida_prevista) VALUES (905,'2026-12-05 16:00','2026-12-06');
   INSERT INTO ocupacion_habitacion(id_estancia,numero_habitacion,id_plan,precio_noche,fecha_desde) VALUES (905,101,3,47000,'2026-12-05 16:00')$$, 'HM006','[RN-06]');
CALL pruebas.neg('I-OCU-12','ocupacion_habitacion','reglas','C-47','Segunda llegada sobre la línea 2 (1 habitación contratada)',
 $$INSERT INTO estancia(id_estancia,id_reservacion,fecha_entrada_real,fecha_salida_prevista) VALUES (906,2,'2026-12-05 15:00','2026-12-09');
   INSERT INTO ocupacion_habitacion(id_estancia,numero_habitacion,id_detalle,fecha_desde) VALUES (906,101,2,'2026-12-05 15:00');
   INSERT INTO huesped_ocupacion VALUES (906,currval('hotel.ocupacion_habitacion_id_ocupacion_seq'),2,TRUE);
   INSERT INTO estancia(id_estancia,id_reservacion,fecha_entrada_real,fecha_salida_prevista) VALUES (907,2,'2026-12-06 15:00','2026-12-09');
   INSERT INTO ocupacion_habitacion(id_estancia,numero_habitacion,id_detalle,fecha_desde) VALUES (907,102,2,'2026-12-06 15:00')$$, 'HM004','[C-47]');

-- =============================================================================
-- HUESPED_OCUPACION
-- =============================================================================
CALL pruebas.neg('I-HUE-01','huesped_ocupacion','referencias','C-03 fk_huesped_ocupacion','Par (estancia, ocupación) incompleto: estancia 3 con la ocupación 2 (que es de la estancia 2)',
 $$INSERT INTO huesped_ocupacion VALUES (3,2,4,FALSE)$$, '23503','fk_huesped_ocupacion');
CALL pruebas.neg('I-HUE-09','huesped_ocupacion','identidad','pk_huesped_ocupacion','Registrar dos veces a la misma persona en la misma ocupación',
 $$INSERT INTO huesped_ocupacion VALUES (3,34,10,FALSE)$$, '23505','pk_huesped_ocupacion');
CALL pruebas.neg('I-HUE-10','huesped_ocupacion','dominio','obligatoriedad','Indicador de responsable nulo',
 $$INSERT INTO huesped_ocupacion VALUES (3,34,4,NULL)$$, '23502','column "es_responsable_adulto"');
CALL pruebas.neg('I-HUE-02','huesped_ocupacion','reglas','RN-07 / C-44','Menor de edad (Diego, 10 años) como responsable',
 $$INSERT INTO huesped_ocupacion VALUES (3,34,8,TRUE)$$, 'HM007','[RN-07]');
CALL pruebas.neg('I-HUE-03','huesped_ocupacion','reglas','RN-07 / C-44','Frontera: Valeria (18 el 2026-12-05) responsable de una ocupación que inicia el 2026-12-04',
 $$INSERT INTO estancia(id_estancia,fecha_entrada_real,fecha_salida_prevista) VALUES (910,'2026-12-04 16:00','2026-12-05');
   INSERT INTO ocupacion_habitacion(id_estancia,id_ocupacion,numero_habitacion,id_plan,precio_noche,fecha_desde) VALUES (910,910,104,3,47000,'2026-12-04 16:00');
   INSERT INTO huesped_ocupacion VALUES (910,910,17,TRUE)$$, 'HM007','[RN-07]',NULL,NULL,'frontera');
CALL pruebas.pos('I-HUE-04','huesped_ocupacion','reglas','RN-07 / C-44','Frontera: Valeria responsable de una ocupación que inicia el 2026-12-05 (cumple 18)',
 $$INSERT INTO estancia(id_estancia,fecha_entrada_real,fecha_salida_prevista) VALUES (911,'2026-12-05 16:00','2026-12-06');
   INSERT INTO ocupacion_habitacion(id_estancia,id_ocupacion,numero_habitacion,id_plan,precio_noche,fecha_desde) VALUES (911,911,104,3,47000,'2026-12-05 16:00');
   INSERT INTO huesped_ocupacion VALUES (911,911,17,TRUE)$$,
 $$SELECT count(*)=1, 'responsables de la ocupación 911: '||count(*) FROM huesped_ocupacion WHERE id_ocupacion=911 AND es_responsable_adulto$$, 'se acepta', NULL, 'frontera');
CALL pruebas.neg('I-HUE-05','huesped_ocupacion','reglas','RN-08','Ricardo (alojado en la 301) registrado a la vez en otra habitación',
 $$INSERT INTO estancia(id_estancia,fecha_entrada_real,fecha_salida_prevista) VALUES (912,'2026-12-01 16:00','2026-12-02');
   INSERT INTO ocupacion_habitacion(id_estancia,id_ocupacion,numero_habitacion,id_plan,precio_noche,fecha_desde) VALUES (912,912,103,3,47000,'2026-12-01 16:00');
   INSERT INTO huesped_ocupacion VALUES (912,912,12,TRUE)$$, 'HM003','[RN-08]');
CALL pruebas.neg('I-HUE-06','huesped_ocupacion','reglas','RN-17','Tercer huésped en la 102 (capacidad 2) sin excepción',
 $$INSERT INTO huesped_ocupacion VALUES (3,34,4,FALSE)$$, 'HM003','[RN-17]');
CALL pruebas.pos('I-HUE-07','huesped_ocupacion','reglas','RN-17 / C-07','Mismo tercer huésped CON excepción documentada (motivo + quién autoriza)',
 $$UPDATE ocupacion_habitacion SET excepcion_capacidad_motivo='Huésped adicional por emergencia', excepcion_capacidad_autorizada_por='Gerencia - R. Solís' WHERE id_estancia=3 AND id_ocupacion=34;
   INSERT INTO huesped_ocupacion VALUES (3,34,4,FALSE)$$,
 $$SELECT count(*)=3, 'huéspedes en la 102 (capacidad 2): '||count(*) FROM huesped_ocupacion WHERE id_estancia=3 AND id_ocupacion=34$$, 'se acepta con excepción');
CALL pruebas.neg('I-HUE-08','huesped_ocupacion','reglas','RN-08 / C-32','Borrar el registro de un huésped de una ocupación pasada',
 $$DELETE FROM huesped_ocupacion WHERE id_estancia=1 AND id_persona=8$$, 'HM005','[RN-08]');

-- =============================================================================
-- CONCEPTO_AUTORIZADO
-- =============================================================================
CALL pruebas.neg('I-CON-01','concepto_autorizado','identidad','RN-04 uq_concepto_autorizado','Repetir la autorización de restaurante de la empresa 1 en la estancia 3',
 $$INSERT INTO concepto_autorizado(id_empresa,id_estancia,tipo_concepto,porcentaje_cobertura) VALUES (1,3,'restaurante',30)$$, '23505','uq_concepto_autorizado');
CALL pruebas.neg('I-CON-06','concepto_autorizado','referencias','fk_concepto_empresa','Autorización de una empresa inexistente',
 $$INSERT INTO concepto_autorizado(id_empresa,id_estancia,tipo_concepto,porcentaje_cobertura) VALUES (99,3,'lavanderia',50)$$, '23503','fk_concepto_empresa');
CALL pruebas.neg('I-CON-02','concepto_autorizado','dominio','ck_concepto_porcentaje','Frontera: cobertura 0 %',
 $$INSERT INTO concepto_autorizado(id_empresa,id_estancia,tipo_concepto,porcentaje_cobertura) VALUES (1,3,'lavanderia',0)$$, '23514','ck_concepto_porcentaje',NULL,NULL,'frontera');
CALL pruebas.neg('I-CON-03','concepto_autorizado','reglas','RN-19','Dos empresas cubrirían 110 % del restaurante',
 $$INSERT INTO concepto_autorizado(id_empresa,id_estancia,tipo_concepto,porcentaje_cobertura) VALUES (2,3,'restaurante',60)$$, 'HM004','[RN-19]');
CALL pruebas.pos('I-CON-04','concepto_autorizado','reglas','RN-19','Frontera: la empresa 2 completa exactamente el 100 % del restaurante',
 $$INSERT INTO concepto_autorizado(id_empresa,id_estancia,tipo_concepto,porcentaje_cobertura) VALUES (2,3,'restaurante',50)$$,
 $$SELECT sum(porcentaje_cobertura)=100, 'cobertura total de restaurante: '||sum(porcentaje_cobertura) FROM concepto_autorizado WHERE id_estancia=3 AND tipo_concepto='restaurante'$$, 'suma 100 %', NULL, 'frontera');
CALL pruebas.neg('I-CON-05','concepto_autorizado','reglas','RN-21','Autorizar conceptos en la estancia 1 (cerrada)',
 $$INSERT INTO concepto_autorizado(id_empresa,id_estancia,tipo_concepto,porcentaje_cobertura) VALUES (1,1,'hospedaje',100)$$, 'HM002','[RN-21]');

-- =============================================================================
-- CONSUMO
-- =============================================================================
CALL pruebas.pos('I-CNS-00','consumo','identidad','RN-24','Alta válida de un consumo pendiente de revisión (cena de Ricardo en la 301)',
 $$INSERT INTO consumo(id_servicio,id_estancia,numero_habitacion,id_persona_solicitante,fecha_hora,cantidad,precio_aplicado) VALUES (1,3,301,12,'2026-12-01 20:00',1,8500)$$,
 $$SELECT count(*)=1, 'consumos de la 301 el 1-dic: '||count(*) FROM consumo WHERE numero_habitacion=301 AND fecha_hora='2026-12-01 20:00'$$, 'queda pendiente de revisión');
CALL pruebas.neg('I-CNS-01','consumo','contexto','RN-24 / C-34','Consumo cargado a la 104, que la estancia 3 no ocupaba',
 $$INSERT INTO consumo(id_servicio,id_estancia,numero_habitacion,fecha_hora,cantidad,precio_aplicado) VALUES (1,3,104,'2026-11-30 20:00',1,8500)$$, 'HM001','[RN-24]');
CALL pruebas.neg('I-CNS-02','consumo','contexto','RN-24 / C-34','Solicitante que no es huésped de la estancia 3 (Laura)',
 $$INSERT INTO consumo(id_servicio,id_estancia,id_persona_solicitante,fecha_hora,cantidad,precio_aplicado) VALUES (1,3,1,'2026-11-30 20:00',1,8500)$$, 'HM001','[RN-24]');
CALL pruebas.neg('I-CNS-03','consumo','reglas','RN-24 / C-34','Servicio no vigente (tour de 2025)',
 $$INSERT INTO consumo(id_servicio,id_estancia,fecha_hora,cantidad,precio_aplicado) VALUES (6,3,'2026-11-30 10:00',1,15000)$$, 'HM007','[RN-24]');
CALL pruebas.neg('I-CNS-04','consumo','reglas','C-09','Sobrescribir la cantidad de un consumo',
 $$UPDATE consumo SET cantidad=5 WHERE id_consumo=3$$, 'HM005','[C-09]');
CALL pruebas.neg('I-CNS-05','consumo','reglas','RN-24','Reactivar un consumo anulado',
 $$UPDATE consumo SET estado='activo', motivo_anulacion=NULL, responsable_anulacion=NULL WHERE id_consumo=4$$, 'HM002','[RN-24]');
CALL pruebas.neg('I-CNS-06','consumo','dominio','RN-24 ck_consumo_anulacion','Anular sin motivo ni responsable',
 $$UPDATE consumo SET estado='anulado' WHERE id_consumo=6$$, '23514','ck_consumo_anulacion');
CALL pruebas.neg('I-CNS-07','consumo','reglas','C-32','Borrar un consumo',
 $$DELETE FROM consumo WHERE id_consumo=4$$, 'HM005','[RN-24]');
CALL pruebas.neg('I-CNS-08','consumo','dominio','ck_consumo_cantidad','Frontera: cantidad 0',
 $$INSERT INTO consumo(id_servicio,id_estancia,fecha_hora,cantidad,precio_aplicado) VALUES (3,3,'2026-12-01 09:00',0,3000)$$, '23514','ck_consumo_cantidad',NULL,NULL,'frontera');
CALL pruebas.neg('I-CNS-09','consumo','reglas','C-09','Registrar la corrección de un consumo que no fue marcado como corregido (3)',
 $$INSERT INTO consumo(id_servicio,id_estancia,fecha_hora,cantidad,precio_aplicado,estado,id_consumo_corregido) VALUES (1,3,'2026-11-29 20:00',1,8500,'activo',3)$$, 'HM002','[C-09]');
CALL pruebas.neg('I-CNS-10','consumo','reglas','C-08','Anular la cena 3 dejando sus cargos vigentes',
 $$UPDATE consumo SET estado='anulado', motivo_anulacion='x', responsable_anulacion='y' WHERE id_consumo=3$$, 'HM002','[C-08]');
CALL pruebas.neg('I-CNS-11','consumo','referencias','fk_consumo_estancia','Consumo de una estancia inexistente',
 $$INSERT INTO consumo(id_servicio,id_estancia,fecha_hora,cantidad,precio_aplicado) VALUES (1,9999,'2026-12-01 09:00',1,8500)$$, '23503','fk_consumo_estancia');

-- =============================================================================
-- CARGO
-- =============================================================================
CALL pruebas.pos('I-CAR-10','cargo','identidad','RN-26','Alta válida de un descuento autorizado',
 $$INSERT INTO cargo(id_estancia,tipo,monto,autorizado_por,id_persona_pagadora) VALUES (3,'descuento',500,'Gerencia',12)$$,
 $$SELECT count(*)=1, 'descuentos de la estancia 3: '||count(*) FROM cargo WHERE id_estancia=3 AND tipo='descuento'$$, 'queda vigente');
CALL pruebas.neg('I-CAR-24','cargo','referencias','fk_cargo_persona','Responsable de pago inexistente',
 $$INSERT INTO cargo(id_estancia,tipo,monto,autorizado_por,id_persona_pagadora) VALUES (3,'descuento',500,'Gerencia',9999)$$, '23503','fk_cargo_persona');
CALL pruebas.neg('I-CAR-11','cargo','dominio','RN-26 ck_cargo_pagador','Cargo con persona Y empresa responsables',
 $$INSERT INTO cargo(id_estancia,tipo,monto,autorizado_por,id_persona_pagadora,id_empresa_pagadora) VALUES (3,'descuento',1,'Gerencia',12,1)$$, '23514','ck_cargo_pagador');
CALL pruebas.neg('I-CAR-12','cargo','dominio','C-16 ck_cargo_pertenencia','Cargo de estancia Y reservación a la vez',
 $$INSERT INTO cargo(id_estancia,id_reservacion,tipo,monto,id_persona_pagadora) VALUES (3,5,'penalizacion',1,4)$$, '23514','ck_cargo_pertenencia');
CALL pruebas.neg('I-CAR-13','cargo','dominio','RN-26 ck_cargo_descuento','Descuento sin quién lo autorizó',
 $$INSERT INTO cargo(id_estancia,tipo,monto,id_persona_pagadora) VALUES (3,'descuento',1000,12)$$, '23514','ck_cargo_descuento');
CALL pruebas.neg('I-CAR-14','cargo','contexto','C-15 fk_cargo_consumo','Cargo del consumo 2 (estancia 1) puesto en la estancia 3',
 $$INSERT INTO cargo(id_estancia,tipo,monto,id_consumo,id_persona_pagadora) VALUES (3,'servicio',100,2,1)$$, '23503','fk_cargo_consumo');
CALL pruebas.neg('I-CAR-15','cargo','reglas','RN-19','Cargos de la cena 3 sumarían más que su valor (17 000)',
 $$INSERT INTO cargo(id_estancia,tipo,monto,id_consumo,id_persona_pagadora) VALUES (3,'servicio',1,3,12)$$, 'HM004','[RN-19]');
CALL pruebas.neg('I-CAR-16','cargo','contexto','RN-25','Hospedaje de noches que la ocupación 31 no ocupó (30-nov)',
 $$INSERT INTO cargo(id_estancia,tipo,monto,id_ocupacion,noche_desde,noche_hasta,id_empresa_pagadora) VALUES (3,'hospedaje',48000,31,'2026-11-29','2026-12-01',1)$$, 'HM001','[RN-25]');
CALL pruebas.neg('I-CAR-17','cargo','reglas','C-30 ex_cargo_hospedaje_noches','Cobrar dos veces la noche del 28-nov de la ocupación 31 a la empresa 1',
 $$INSERT INTO cargo(id_estancia,tipo,monto,id_ocupacion,noche_desde,noche_hasta,id_empresa_pagadora) VALUES (3,'hospedaje',10000,31,'2026-11-28','2026-11-29',1);
   INSERT INTO cargo(id_estancia,tipo,monto,id_ocupacion,noche_desde,noche_hasta,id_empresa_pagadora) VALUES (3,'hospedaje',10000,31,'2026-11-28','2026-11-29',1)$$, '23P01','ex_cargo_hospedaje_noches');
CALL pruebas.neg('I-CAR-25','cargo','reglas','RN-25','Frontera: cobrar 48 000,01 por la noche del 28-nov de la ocupación 31 (precio pactado 48 000)',
 $$INSERT INTO cargo(id_estancia,tipo,monto,id_ocupacion,noche_desde,noche_hasta,id_empresa_pagadora) VALUES (3,'hospedaje',48000.01,31,'2026-11-28','2026-11-29',1)$$, 'HM004','[RN-25]');
CALL pruebas.pos('I-CAR-18','cargo','reglas','RN-19 / C-30','La misma noche dividida entre empresa y huésped (no es doble cobro)',
 $$INSERT INTO cargo(id_estancia,tipo,monto,id_ocupacion,noche_desde,noche_hasta,id_empresa_pagadora) VALUES (3,'hospedaje',24000,31,'2026-11-28','2026-11-29',1);
   INSERT INTO cargo(id_estancia,tipo,monto,id_ocupacion,noche_desde,noche_hasta,id_persona_pagadora) VALUES (3,'hospedaje',24000,31,'2026-11-28','2026-11-29',10)$$,
 $$SELECT count(*)=2, 'cargos de la noche 28-nov: '||count(*) FROM cargo WHERE id_ocupacion=31 AND tipo='hospedaje'$$, 'dos cargos, responsables distintos');
CALL pruebas.neg('I-CAR-19','cargo','reglas','C-08','Anular un cargo que ya tiene un pago aplicado',
 $$UPDATE cargo SET estado='anulado', motivo_anulacion='x', responsable_anulacion='y' WHERE id_cargo=7$$, 'HM002','[C-08]',
 $$INSERT INTO pago(id_pago,monto,fecha,medio,referencia,tipo,id_estancia) VALUES (900,1000,'2026-12-01','efectivo','REC-T-900','pago',3);
   INSERT INTO pago_cargo VALUES (900,7,1000)$$);
CALL pruebas.neg('I-CAR-20','cargo','reglas','RN-15','Penalizar una reservación confirmada (10)',
 $$INSERT INTO cargo(id_reservacion,tipo,monto,id_persona_pagadora) VALUES (10,'penalizacion',1000,3)$$, 'HM002','[RN-15]');
CALL pruebas.neg('I-CAR-21','cargo','reglas','C-32','Borrar un cargo',
 $$DELETE FROM cargo WHERE id_cargo=6$$, 'HM005','[RN-26]');
CALL pruebas.neg('I-CAR-22','cargo','dominio','ck_cargo_monto','Frontera: cargo de monto 0',
 $$INSERT INTO cargo(id_estancia,tipo,monto,autorizado_por,id_persona_pagadora) VALUES (3,'descuento',0,'Gerencia',12)$$, '23514','ck_cargo_monto',NULL,NULL,'frontera');
CALL pruebas.neg('I-CAR-23','cargo','reglas','RN-21','Registrar un cargo en la estancia 1 (cerrada)',
 $$INSERT INTO cargo(id_estancia,tipo,monto,autorizado_por,id_persona_pagadora) VALUES (1,'descuento',10,'Gerencia',1)$$, 'HM002','[RN-21]');

-- =============================================================================
-- PAGO y PAGO_CARGO
-- =============================================================================
CALL pruebas.neg('I-PAG-01','pago','dominio','C-11 ck_pago_pertenencia','Adelanto sin reservación',
 $$INSERT INTO pago(monto,fecha,medio,referencia,tipo,id_estancia) VALUES (1000,'2026-12-01','efectivo','REC-T-1','adelanto',3)$$, '23514','ck_pago_pertenencia');
CALL pruebas.neg('I-PAG-02','pago','dominio','L3 D4 ck_pago_referencia_sin_tarjeta','Referencia que parece un número completo de tarjeta',
 $$INSERT INTO pago(monto,fecha,medio,referencia,tipo,id_estancia) VALUES (1000,'2026-12-01','tarjeta','4111 1111 1111 1111','pago',3)$$, '23514','ck_pago_referencia_sin_tarjeta');
CALL pruebas.neg('I-PAG-03','pago','identidad','C-45 uq_pago_referencia','Misma referencia y medio que el pago 2 (reintento)',
 $$INSERT INTO pago(monto,fecha,medio,referencia,tipo,id_estancia) VALUES (1000,'2026-12-01','tarjeta','AUTH-10002','pago',3)$$, '23505','uq_pago_referencia');
CALL pruebas.neg('I-PAG-04','pago','dominio','ck_pago_medio','Medio de pago fuera del dominio',
 $$INSERT INTO pago(monto,fecha,medio,referencia,tipo,id_estancia) VALUES (1000,'2026-12-01','cheque','CH-1','pago',3)$$, '23514','ck_pago_medio');
CALL pruebas.neg('I-PAG-05','pago','reglas','RN-26 / C-32','Modificar el monto de un pago registrado',
 $$UPDATE pago SET monto=1 WHERE id_pago=6$$, 'HM005','[RN-26]');
CALL pruebas.neg('I-PAG-06','pago','reglas','C-48','Adelanto que excede lo pendiente de la reservación 10 (94 000)',
 $$INSERT INTO pago(monto,fecha,medio,referencia,tipo,id_reservacion) VALUES (94000.01,'2026-12-01','tarjeta','AUTH-T-1','adelanto',10)$$, 'HM004','[C-48]',NULL,NULL,'frontera');
CALL pruebas.pos('I-PAG-07','pago','reglas','C-48','Frontera: adelanto exactamente igual a lo pendiente de la reservación 10',
 $$INSERT INTO pago(monto,fecha,medio,referencia,tipo,id_reservacion) VALUES (94000,'2026-12-01','tarjeta','AUTH-T-2','adelanto',10)$$,
 $$SELECT situacion='completo', 'situación del adelanto: '||situacion||', pendiente '||adelanto_pendiente FROM v_adelantos WHERE id_reservacion=10$$, 'adelanto completo', NULL, 'frontera');
CALL pruebas.neg('I-PAG-08','pago','reglas','C-40','Adelanto para la reservación 2 (Plan Básico, no exige)',
 $$INSERT INTO pago(monto,fecha,medio,referencia,tipo,id_reservacion) VALUES (1000,'2026-12-01','tarjeta','AUTH-T-3','adelanto',2)$$, 'HM002','[C-40]');
CALL pruebas.neg('I-PAG-09','pago','reglas','RN-21','Pago a la estancia 1 (cerrada)',
 $$INSERT INTO pago(monto,fecha,medio,referencia,tipo,id_estancia) VALUES (1000,'2026-12-01','efectivo','REC-T-4','pago',1)$$, 'HM002','[RN-21]');

CALL pruebas.neg('I-PAG-11','pago','dominio','C-59','Frontera: pago de la estancia 3 el 03-ene-2027 (salida prevista 03-dic + 31 días)',
 $$INSERT INTO pago(monto,fecha,medio,referencia,tipo,id_estancia) VALUES (1000,'2027-01-03','efectivo','REC-T-11','pago',3)$$, 'HM007','[C-59]');
CALL pruebas.pos('I-PAG-12','pago','dominio','C-59','Frontera: pago de la estancia 3 el 02-ene-2027 (salida prevista + 30 días, límite declarado S-15)',
 $$INSERT INTO pago(monto,fecha,medio,referencia,tipo,id_estancia) VALUES (1000,'2027-01-02','efectivo','REC-T-12','pago',3)$$,
 $$SELECT count(*)=1, 'pagos REC-T-12: '||count(*) FROM pago WHERE referencia='REC-T-12'$$, 'se acepta en el límite');
CALL pruebas.neg('I-PAG-13','pago','dominio','C-59','Pago de la estancia 3 con fecha anterior a su entrada (27-nov; entró el 28-nov)',
 $$INSERT INTO pago(monto,fecha,medio,referencia,tipo,id_estancia) VALUES (1000,'2026-11-27','efectivo','REC-T-13','pago',3)$$, 'HM007','[C-59]');
CALL pruebas.neg('I-PAG-14','pago','dominio','C-59','Frontera: adelanto de la reservación 9 un día antes de su solicitud (14-nov)',
 $$INSERT INTO pago(monto,fecha,medio,referencia,tipo,id_reservacion) VALUES (1000,'2026-11-14','tarjeta','AUTH-T-14','adelanto',9)$$, 'HM007','[C-59]');
CALL pruebas.neg('I-PAG-15','pago','dominio','C-59','Frontera: adelanto de la reservación 9 un día después de su entrada prevista (21-dic)',
 $$INSERT INTO pago(monto,fecha,medio,referencia,tipo,id_reservacion) VALUES (1000,'2026-12-21','tarjeta','AUTH-T-15','adelanto',9)$$, 'HM007','[C-59]');
CALL pruebas.neg('I-PAG-10','pago','referencias','fk_pago_reservacion','Adelanto de una reservación inexistente',
 $$INSERT INTO pago(monto,fecha,medio,referencia,tipo,id_reservacion) VALUES (1000,'2026-12-01','tarjeta','AUTH-T-9','adelanto',9999)$$, '23503','fk_pago_reservacion');
CALL pruebas.neg('I-PCA-09','pago_cargo','referencias','fk_pago_cargo_cargo','Aplicar un pago a un cargo inexistente',
 $$INSERT INTO pago_cargo VALUES (900,9999,100)$$, '23503','fk_pago_cargo_cargo',
 $$INSERT INTO pago(id_pago,monto,fecha,medio,referencia,tipo,id_estancia) VALUES (900,5000,'2026-12-01','efectivo','REC-T-900','pago',3)$$);
CALL pruebas.neg('I-PCA-10','pago_cargo','dominio','ck_pago_cargo_monto','Frontera: aplicación de monto 0',
 $$INSERT INTO pago_cargo VALUES (900,7,0)$$, '23514','ck_pago_cargo_monto',
 $$INSERT INTO pago(id_pago,monto,fecha,medio,referencia,tipo,id_estancia) VALUES (900,5000,'2026-12-01','efectivo','REC-T-900','pago',3)$$, NULL, 'frontera');
CALL pruebas.neg('I-PCA-01','pago_cargo','contexto','C-11','Pago de la estancia 2 aplicado a un cargo de la estancia 3',
 $$INSERT INTO pago_cargo VALUES (6,7,1)$$, 'HM001','[C-11]');
CALL pruebas.neg('I-PCA-02','pago_cargo','contexto','C-11','Adelanto de la reservación 10 aplicado a un cargo de la estancia 3 (reservación 3)',
 $$INSERT INTO pago_cargo VALUES (8,7,1000)$$, 'HM001','[C-11]');
CALL pruebas.neg('I-PCA-03','pago_cargo','reglas','C-10','Sobrepagar el cargo 7 (8 500)',
 $$INSERT INTO pago_cargo VALUES (900,7,8500.01)$$, 'HM004','[C-10]',
 $$INSERT INTO pago(id_pago,monto,fecha,medio,referencia,tipo,id_estancia) VALUES (900,20000,'2026-12-01','efectivo','REC-T-900','pago',3)$$, NULL, 'frontera');
CALL pruebas.neg('I-PCA-04','pago_cargo','reglas','C-10','Aplicar más de lo que tiene el pago (5 000)',
 $$INSERT INTO pago_cargo VALUES (900,6,3000); INSERT INTO pago_cargo VALUES (900,7,2000.01)$$, 'HM004','[C-10]',
 $$INSERT INTO pago(id_pago,monto,fecha,medio,referencia,tipo,id_estancia) VALUES (900,5000,'2026-12-01','efectivo','REC-T-900','pago',3)$$);
CALL pruebas.neg('I-PCA-05','pago_cargo','reglas','C-10','Aplicar un pago a un descuento',
 $$INSERT INTO cargo(id_cargo,id_estancia,tipo,monto,autorizado_por,id_persona_pagadora) VALUES (900,3,'descuento',500,'Gerencia',12);
   INSERT INTO pago_cargo VALUES (900,900,500)$$, 'HM002','[C-10]',
 $$INSERT INTO pago(id_pago,monto,fecha,medio,referencia,tipo,id_estancia) VALUES (900,5000,'2026-12-01','efectivo','REC-T-900','pago',3)$$);
CALL pruebas.neg('I-PCA-06','pago_cargo','reglas','RN-20','Editar una aplicación de pago',
 $$UPDATE pago_cargo SET monto_aplicado=1 WHERE id_pago=6$$, 'HM005','[RN-20]');
CALL pruebas.neg('I-PCA-07','pago_cargo','identidad','pk_pago_cargo','Repetir la misma aplicación pago → cargo',
 $$INSERT INTO pago_cargo VALUES (900,7,1)$$, '23505','pk_pago_cargo',
 $$INSERT INTO pago(id_pago,monto,fecha,medio,referencia,tipo,id_estancia) VALUES (900,5000,'2026-12-01','efectivo','REC-T-900','pago',3);
   INSERT INTO pago_cargo VALUES (900,7,1000)$$);
CALL pruebas.pos('I-PCA-08','pago_cargo','reglas','RN-20','Un pago cubre varios cargos y un cargo recibe varios pagos',
 $$INSERT INTO pago(id_pago,monto,fecha,medio,referencia,tipo,id_estancia) VALUES (900,10000,'2026-12-01','efectivo','REC-T-900','pago',3),(901,7000,'2026-12-01','efectivo','REC-T-901','pago',3);
   INSERT INTO pago_cargo VALUES (900,6,8500),(900,7,1500),(901,7,7000)$$,
 $$SELECT (SELECT count(*) FROM pago_cargo WHERE id_pago=900)=2 AND (SELECT sum(monto_aplicado) FROM pago_cargo WHERE id_cargo=7)=8500,
          'cargos del pago 900: '||(SELECT count(*) FROM pago_cargo WHERE id_pago=900)||'; pagos del cargo 7: '||(SELECT count(*) FROM pago_cargo WHERE id_cargo=7)||' = '||(SELECT sum(monto_aplicado) FROM pago_cargo WHERE id_cargo=7)$$,
 'N:M');

-- =============================================================================
-- RUTAS DE ESCRITURA Y PERMISOS (enunciado §4)
-- =============================================================================
CALL pruebas.neg('I-PER-R1','todas','reglas','03_permisos','El rol operativo intenta insertar directo en reservacion',
 $$SET LOCAL ROLE hotel_operador; INSERT INTO hotel.reservacion(id_persona_responsable,fecha_solicitud,fecha_entrada_prevista,fecha_salida_prevista,cantidad_huespedes) VALUES (1,'2026-12-01','2027-01-10','2027-01-12',1)$$,
 '42501','reservacion');
CALL pruebas.neg('I-PER-R2','todas','reglas','03_permisos','El rol operativo intenta cerrar una estancia con UPDATE directo',
 $$SET LOCAL ROLE hotel_operador; UPDATE hotel.estancia SET estado='cerrada' WHERE id_estancia=3$$, '42501','estancia');
CALL pruebas.pos('I-PER-R3','todas','reglas','03_permisos','El rol operativo SÍ confirma mediante la operación (y las reglas diferidas corren con privilegios del propietario)',
 $$SET LOCAL ROLE hotel_operador; SELECT * FROM hotel.fn_p01_confirmar_reservacion(2,NULL,'2027-01-10','2027-01-12',1,'[{"categoria":1,"plan":3,"ocupantes":1,"cantidad":1}]','2026-12-01')$$,
 $$SELECT count(*)=1, 'reservaciones del 10-ene-2027: '||count(*) FROM hotel.reservacion WHERE fecha_entrada_prevista='2027-01-10'$$, 'confirmada por la operación');

-- =============================================================================
-- ÍNDICES REUTILIZADOS DE LAB03 (evidencia de funcionamiento)
-- =============================================================================
CALL pruebas.pos('I-IDX-01','reservacion','índices','L3 idx_reservacion_estado_entrada','La consulta de reservaciones por estado y fecha de entrada puede usar el índice de Lab03',
 $$SELECT 1$$,
 $$SELECT position('idx_reservacion_estado_entrada' IN pruebas.plan($q$SELECT id_reservacion FROM hotel.reservacion WHERE estado = 'confirmada' AND fecha_entrada_prevista >= DATE '2026-12-01'$q$)) > 0,
          'plan: '||left(pruebas.plan($q$SELECT id_reservacion FROM hotel.reservacion WHERE estado = 'confirmada' AND fecha_entrada_prevista >= DATE '2026-12-01'$q$), 120)$$,
 'el plan usa idx_reservacion_estado_entrada');
CALL pruebas.pos('I-IDX-02','pago','índices','L3 idx_pago_reservacion','La consulta de adelantos de una reservación puede usar el índice de Lab03',
 $$SELECT 1$$,
 $$SELECT position('idx_pago_reservacion' IN pruebas.plan($q$SELECT sum(monto) FROM hotel.pago WHERE id_reservacion = 10$q$)) > 0,
          'plan: '||left(pruebas.plan($q$SELECT sum(monto) FROM hotel.pago WHERE id_reservacion = 10$q$), 120)$$,
 'el plan usa idx_pago_reservacion');

\echo 'Pruebas de integridad terminadas.'
