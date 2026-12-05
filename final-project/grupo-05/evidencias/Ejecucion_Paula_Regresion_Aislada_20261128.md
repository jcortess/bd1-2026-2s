# Regresión del modo aislado de Paula, 28-11-2026

Base nueva `huellas_g05_paula_aislado_20261128`. Se preserva compatibilidad con el instalador histórico 09.


## sql/09_instalar_bloque_paula.sql

Código 0.

```text
BEGIN
CREATE SCHEMA
CREATE EXTENSION
SET
DO
REVOKE
GRANT
CREATE DOMAIN
CREATE DOMAIN
CREATE DOMAIN
CREATE TABLE
CREATE TABLE
CREATE TABLE
CREATE TABLE
CREATE TABLE
CREATE TABLE
CREATE TABLE
CREATE TABLE
CREATE TABLE
CREATE INDEX
CREATE INDEX
CREATE INDEX
CREATE INDEX
CREATE INDEX
COMMIT
BEGIN
SET
CREATE FUNCTION
CREATE FUNCTION
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE FUNCTION
CREATE TRIGGER
CREATE FUNCTION
CREATE TRIGGER
CREATE FUNCTION
CREATE TRIGGER
CREATE FUNCTION
CREATE TRIGGER
CREATE FUNCTION
CREATE TRIGGER
CREATE FUNCTION
CREATE FUNCTION
REVOKE
GRANT
GRANT
COMMIT
BEGIN
SET
SET
INSERT 0 8
INSERT 0 2
INSERT 0 8
INSERT 0 17
INSERT 0 1
INSERT 0 17
INSERT 0 11
INSERT 0 7
COMMIT
BEGIN
SET
CREATE VIEW
CREATE VIEW
CREATE VIEW
GRANT
COMMIT
SET
 id_estancia | animal_codigo | ingreso_id | nombre_descripcion | actor_entrada_id | oferente_hogar 
-------------+---------------+------------+--------------------+------------------+----------------
(0 rows)

 id_estancia | animal_codigo | ingreso_id | ubicacion_id | fecha_inicio_real | fecha_fin_real | fecha_inicio_prevista | fecha_fin_prevista | persona_oferente_id | aprobacion_hogar_id | actor_entrada_id | actor_salida_id | condicion_especial | valoracion_sanitaria | rebasa_oferta 
-------------+---------------+------------+--------------+-------------------+----------------+-----------------------+--------------------+---------------------+---------------------+------------------+-----------------+--------------------+----------------------+---------------
(0 rows)

 id_ubicacion |       nombre_descripcion        |  tipo_ubicacion  | ocupacion | capacidad | saldo_fisico | oferta_vigente 
--------------+---------------------------------+------------------+-----------+-----------+--------------+----------------
            1 | Sala de convivencia             | AREA_INTERNA     |         0 |         2 |            2 | t
            2 | Casa A, primera oferta          | HOGAR_TEMPORAL   |         0 |         1 |            1 | f
            3 | Centro de atención ficticio     | ATENCION_EXTERNA |         0 |           |              | 
            4 | Casa pendiente                  | HOGAR_TEMPORAL   |         0 |         1 |            1 | f
            5 | Casa con participación corta    | HOGAR_TEMPORAL   |         0 |         1 |            1 | f
            6 | Casa A, segunda oferta          | HOGAR_TEMPORAL   |         0 |         1 |            1 | f
            7 | Aislamiento de un cupo          | AREA_INTERNA     |         0 |         1 |            1 | t
            8 | Casa X                          | HOGAR_TEMPORAL   |         0 |         2 |            2 | f
            9 | Casa Y                          | HOGAR_TEMPORAL   |         0 |         2 |            2 | f
           10 | Casa con aprobación al límite   | HOGAR_TEMPORAL   |         0 |         1 |            1 | f
           11 | Casa sin especies por confirmar | HOGAR_TEMPORAL   |         0 |         1 |            1 | f
(11 rows)

BEGIN
SET
CREATE DOMAIN
CREATE TABLE
CREATE TABLE
CREATE TABLE
CREATE INDEX
CREATE INDEX
CREATE INDEX
CREATE TABLE
CREATE TABLE
CREATE TABLE
CREATE INDEX
CREATE TABLE
CREATE INDEX
CREATE TABLE
CREATE TABLE
CREATE INDEX
CREATE INDEX
CREATE TABLE
CREATE INDEX
CREATE INDEX
CREATE INDEX
CREATE INDEX
COMMIT
BEGIN
SET
CREATE FUNCTION
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE TRIGGER
CREATE FUNCTION
CREATE FUNCTION
CREATE FUNCTION
CREATE FUNCTION
CREATE TRIGGER
CREATE FUNCTION
CREATE TRIGGER
CREATE FUNCTION
CREATE TRIGGER
CREATE TRIGGER
CREATE FUNCTION
CREATE TRIGGER
CREATE FUNCTION
CREATE TRIGGER
CREATE FUNCTION
CREATE TRIGGER
CREATE FUNCTION
CREATE TRIGGER
CREATE FUNCTION
CREATE TRIGGER
CREATE FUNCTION
CREATE TRIGGER
CREATE FUNCTION
CREATE TRIGGER
CREATE FUNCTION
CREATE TRIGGER
CREATE FUNCTION
CREATE FUNCTION
CREATE FUNCTION
CREATE FUNCTION
CREATE FUNCTION
CREATE FUNCTION
REVOKE
REVOKE
GRANT
GRANT
COMMIT
BEGIN
SET
SET
INSERT 0 4
INSERT 0 1
 setval 
--------
    104
(1 row)

 setval 
--------
    104
(1 row)

INSERT 0 1
INSERT 0 1
INSERT 0 2
INSERT 0 17
INSERT 0 2
 setval 
--------
   1002
(1 row)

INSERT 0 2
INSERT 0 4
INSERT 0 2
COMMIT
BEGIN
SET
DO
CREATE VIEW
CREATE VIEW
CREATE VIEW
CREATE VIEW
CREATE VIEW
CREATE VIEW
CREATE VIEW
CREATE FUNCTION
REVOKE
GRANT
COMMIT
SET
 id_solicitud | clave_operacion | solicitante_id | fecha_solicitud | informacion_vivienda | integrantes_hogar | experiencia_animales | condiciones_cuidado | decision_id | fecha_decision | estado | responsable_id | razon | es_general 
--------------+-----------------+----------------+-----------------+----------------------+-------------------+----------------------+---------------------+-------------+----------------+--------+----------------+-------+------------
(0 rows)

 solicitud_id | animal_codigo | fecha_interes 
--------------+---------------+---------------
(0 rows)

 id_solicitud | solicitante_id | estado 
--------------+----------------+--------
(0 rows)

 solicitud_id | fecha | id_evento_solicitud | tipo_evento | resultado_actividad | estado_resultante | responsable_id | razon 
--------------+-------+---------------------+-------------+---------------------+-------------------+----------------+-------
(0 rows)

 id_compatibilidad | clave_operacion | solicitud_id | animal_codigo | ingreso_id | fecha | responsable_id | participacion_responsable_id | resultado | valoracion_hogar | razon | observaciones | actividad_contexto_id | solicitante_id | informacion_vivienda | integrantes_hogar | experiencia_animales | condiciones_cuidado | tipo_actividad | resultado_actividad | observaciones_actividad | estado_solicitud | decision_id 
-------------------+-----------------+--------------+---------------+------------+-------+----------------+------------------------------+-----------+------------------+-------+---------------+-----------------------+----------------+----------------------+-------------------+----------------------+---------------------+----------------+---------------------+-------------------------+------------------+-------------
(0 rows)

 rechazada | posterior | solicitante_id 
-----------+-----------+----------------
(0 rows)

 id_evaluacion | animal_codigo | ingreso_id |    fecha_evaluacion    |   tipo_evaluacion    | veterinario_id | registro_veterinario_id |         motivo         |              observaciones               |  peso  |           recomendaciones           |                 diagnosticos                  
---------------+---------------+------------+------------------------+----------------------+----------------+-------------------------+------------------------+------------------------------------------+--------+-------------------------------------+-----------------------------------------------
             1 | HS-01         |          1 | 2026-10-04 08:00:00-06 | INICIAL              |                |                         |                        | Evaluación inicial ficticia al ingreso   |        |                                     | Sin diagnóstico
          1001 | HS-01         |          1 | 2026-10-05 09:00:00-06 | REVISION_VETERINARIA |              7 |                       8 | Control de piel y oído | Lesión leve y oído sensible              | 12.400 | Control profesional según evolución | Dermatitis (CONFIRMADO), Otitis (PROVISIONAL)
          1002 | HS-01         |          1 | 2026-10-06 09:00:00-06 | REVISION_VETERINARIA |              7 |                       8 | Revisión de evolución  | Piel en recuperación; oído sin hallazgos | 12.450 | Mantener seguimiento                | Dermatitis (CONFIRMADO), Otitis (DESCARTADO)
(3 rows)

 codigo_interno | revisiones | registros_confirmados 
----------------+------------+-----------------------
 HS-01          |          2 |                     2
 HS-02          |          0 |                     0
 HS-03          |          0 |                     0
 HS-04          |          0 |                     0
 HS-05          |          0 |                     0
 HS-06          |          0 |                     0
 HS-07          |          0 |                     0
 HS-08          |          0 |                     0
 HS-09          |          0 |                     0
 HS-10          |          0 |                     0
 HS-11          |          0 |                     0
 HS-12          |          0 |                     0
 HS-13          |          0 |                     0
 HS-14          |          0 |                     0
 HS-15          |          0 |                     0
 HS-16          |          0 |                     0
 HS-17          |          0 |                     0
(17 rows)

 id_cambio | animal_codigo | ingreso_id |         fecha          | estado_disponibilidad | responsable_id | participacion_responsable_id |        observacion_general         |                            valoracion_sanitaria                             
-----------+---------------+------------+------------------------+-----------------------+----------------+------------------------------+------------------------------------+-----------------------------------------------------------------------------
         1 | HS-01         |          1 | 2026-10-05 10:00:00-06 | HABILITADO            |              1 |                            1 | Decisión del equipo registrada     | Se considera compatible el cuidado domiciliario con el seguimiento indicado
         2 | HS-02         |          2 | 2026-10-05 10:00:00-06 | HABILITADO            |              1 |                            1 | Habilitación atribuible de ejemplo | Condición valorada por el equipo; sin automatismo por diagnóstico
(2 rows)

 relacion_reserva 
------------------
 
(1 row)


```


## pruebas/02_bloque_paula.sql

Código 0.

```text
SET
SET
CREATE TABLE
GRANT
CREATE FUNCTION
CREATE FUNCTION
 comprueba 
-----------
 
(1 row)

BEGIN
SET
COMMIT
 comprueba 
-----------
 
(1 row)

BEGIN
SET
 asociar_animal 
----------------
 
(1 row)

 asociar_animal 
----------------
 
(1 row)

COMMIT
 comprueba 
-----------
 
(1 row)

 rechaza 
---------
 
(1 row)

BEGIN
SET
COMMIT
 rechaza 
---------
 
(1 row)

BEGIN
SET
COMMIT
 comprueba 
-----------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

BEGIN
SET
COMMIT
 comprueba 
-----------
 
(1 row)

BEGIN
SET
 registrar_actividad 
---------------------
                  13
(1 row)

COMMIT
 comprueba 
-----------
 
(1 row)

 rechaza 
---------
 
(1 row)

 comprueba 
-----------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

BEGIN
SET
 evaluar_compatibilidad 
------------------------
                     10
(1 row)

COMMIT
 rechaza 
---------
 
(1 row)

 comprueba 
-----------
 
(1 row)

BEGIN
 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

UPDATE 1
UPDATE 1
 comprueba 
-----------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

INSERT 0 1
 comprueba 
-----------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

INSERT 0 1
 comprueba 
-----------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

INSERT 0 2
 comprueba 
-----------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 evaluar_compatibilidad 
------------------------
                     11
(1 row)

 comprueba 
-----------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

             codigo             |                         esperado                          |                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       observado                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       
--------------------------------+-----------------------------------------------------------+-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
 H01-diagnostico-delete         | P2001                                                     | {"mensaje": "El hecho histórico es inmutable: diagnostico_revision", "sqlstate": "P2001", "restriccion": ""}
 H01-diagnostico-update         | P2001                                                     | {"mensaje": "El hecho histórico es inmutable: diagnostico_revision", "sqlstate": "P2001", "restriccion": ""}
 H01-disponibilidad-delete      | P2001                                                     | {"mensaje": "El hecho histórico es inmutable: cambio_disponibilidad", "sqlstate": "P2001", "restriccion": ""}
 H01-disponibilidad-update      | P2001                                                     | {"mensaje": "El hecho histórico es inmutable: cambio_disponibilidad", "sqlstate": "P2001", "restriccion": ""}
 H01-evaluacion-delete          | P2001                                                     | {"mensaje": "El hecho histórico es inmutable: evaluacion_salud", "sqlstate": "P2001", "restriccion": ""}
 H01-evaluacion-update          | P2001                                                     | {"mensaje": "El hecho histórico es inmutable: evaluacion_salud", "sqlstate": "P2001", "restriccion": ""}
 H02-compatibilidad-delete      | P2001                                                     | {"mensaje": "El hecho histórico es inmutable: compatibilidad_animal_hogar", "sqlstate": "P2001", "restriccion": ""}
 H02-compatibilidad-update      | P2001                                                     | {"mensaje": "El hecho histórico es inmutable: compatibilidad_animal_hogar", "sqlstate": "P2001", "restriccion": ""}
 H02-evento-delete              | P2001                                                     | {"mensaje": "El hecho histórico es inmutable: evento_solicitud", "sqlstate": "P2001", "restriccion": ""}
 H02-evento-update              | P2001                                                     | {"mensaje": "El hecho histórico es inmutable: evento_solicitud", "sqlstate": "P2001", "restriccion": ""}
 H02-hogar-inmutable            | P2001                                                     | {"mensaje": "El hecho histórico es inmutable: solicitud_adopcion", "sqlstate": "P2001", "restriccion": ""}
 H02-interes-delete             | P2001                                                     | {"mensaje": "El hecho histórico es inmutable: solicitud_animal", "sqlstate": "P2001", "restriccion": ""}
 H02-interes-update             | P2001                                                     | {"mensaje": "El hecho histórico es inmutable: solicitud_animal", "sqlstate": "P2001", "restriccion": ""}
 H02-solicitud-delete           | P2001                                                     | {"mensaje": "El hecho histórico es inmutable: solicitud_adopcion", "sqlstate": "P2001", "restriccion": ""}
 P00-base                       | Valores y vínculos indicados en el guion                  | {"ingresos": 17, "solicitudes": 0, "evaluaciones": 19}
 P01-general                    | Valores y vínculos indicados en el guion                  | {"razon": "Recepción de solicitud", "estado": "RECIBIDA", "es_general": true, "decision_id": 1, "id_solicitud": 1, "fecha_decision": "2026-10-07T08:00:00-06:00", "responsable_id": 1, "solicitante_id": 101, "clave_operacion": "05000000-0000-0000-0000-000000000001", "fecha_solicitud": "2026-10-07T08:00:00-06:00", "integrantes_hogar": "Dos adultos", "condiciones_cuidado": "Tiempo diario y atención veterinaria", "experiencia_animales": "Sin experiencia previa", "informacion_vivienda": "Casa A con patio cerrado"}
 P02-interes-actividad          | Valores y vínculos indicados en el guion                  | {"estado": "RECIBIDA", "interes": [{"solicitud_id": 1, "animal_codigo": "HS-01", "fecha_interes": "2026-10-07T09:00:00-06:00"}, {"solicitud_id": 1, "animal_codigo": "HS-02", "fecha_interes": "2026-10-07T09:00:00-06:00"}], "actividad": {"fecha": "2026-10-07T10:00:00-06:00", "razon": null, "tipo_evento": "ENTREVISTA", "solicitud_id": 1, "observaciones": "Se revisaron condiciones y cuidados; visita no necesaria en este caso", "responsable_id": 7, "clave_operacion": "05000000-0000-0000-0000-000000000002", "estado_resultante": null, "id_evento_solicitud": 2, "resultado_actividad": "Favorable en entrevista", "antecedente_decision_id": null, "participacion_responsable_id": 7}}
 P03-interes-no-compatible      | P2026                                                     | {"mensaje": "Interés o aprobación general no sustituyen compatibilidad favorable concreta vigente", "sqlstate": "P2026", "restriccion": ""}
 P03-sin-aprobacion             | P2024                                                     | {"mensaje": "Se requiere una decisión general de aprobación válida", "sqlstate": "P2024", "restriccion": ""}
 P04-compatibilidades           | Valores y vínculos indicados en el guion                  | [{"fecha": "2026-10-07T12:00:00-06:00", "razon": "Correspondencia favorable para este animal", "resultado": "FAVORABLE", "ingreso_id": 1, "decision_id": 3, "solicitud_id": 1, "animal_codigo": "HS-01", "observaciones": "Evaluación individual, no adjudicación", "responsable_id": 1, "solicitante_id": 101, "tipo_actividad": "ENTREVISTA", "clave_operacion": "05000000-0000-0000-0000-000000000004", "estado_solicitud": "APROBADA", "valoracion_hogar": "Patio cerrado y tiempo compatibles con las necesidades de Luna", "id_compatibilidad": 1, "integrantes_hogar": "Dos adultos", "condiciones_cuidado": "Tiempo diario y atención veterinaria", "resultado_actividad": "Favorable en entrevista", "experiencia_animales": "Sin experiencia previa", "informacion_vivienda": "Casa A con patio cerrado", "actividad_contexto_id": 2, "observaciones_actividad": "Se revisaron condiciones y cuidados; visita no necesaria en este caso", "participacion_responsable_id": 1}, {"fecha": "2026-10-07T12:00:00-06:00", "razon": "Necesidades de este animal diferentes", "resultado": "NO_FAVORABLE", "ingreso_id": 2, "decision_id": 3, "solicitud_id": 1, "animal_codigo": "HS-02", "observaciones": "Se conserva el interés; sin reserva", "responsable_id": 1, "solicitante_id": 101, "tipo_actividad": "ENTREVISTA", "clave_operacion": "05000000-0000-0000-0000-000000000005", "estado_solicitud": "APROBADA", "valoracion_hogar": "El tiempo de acompañamiento ofrecido resulta insuficiente para Milo", "id_compatibilidad": 2, "integrantes_hogar": "Dos adultos", "condiciones_cuidado": "Tiempo diario y atención veterinaria", "resultado_actividad": "Favorable en entrevista", "experiencia_animales": "Sin experiencia previa", "informacion_vivienda": "Casa A con patio cerrado", "actividad_contexto_id": 2, "observaciones_actividad": "Se revisaron condiciones y cuidados; visita no necesaria en este caso", "participacion_responsable_id": 1}]
 P04-etapa-ajena                | P2025                                                     | {"mensaje": "La adjudicación requiere la etapa abierta del animal indicado", "sqlstate": "P2025", "restriccion": ""}
 P04-no-favorable               | P2026                                                     | {"mensaje": "Interés o aprobación general no sustituyen compatibilidad favorable concreta vigente", "sqlstate": "P2026", "restriccion": ""}
 P05-nueva-tras-rechazo         | Valores y vínculos indicados en el guion                  | [{"fecha": "2026-10-08T08:00:00-06:00", "razon": "Recepción de solicitud", "responsable": "Operadora de turno", "tipo_evento": "RECEPCION", "solicitud_id": 3, "observaciones": null, "responsable_id": 1, "solicitante_id": 101, "clave_operacion": "05000000-0000-0000-0000-000000000007", "estado_resultante": "RECIBIDA", "id_evento_solicitud": 5, "resultado_actividad": null, "antecedente_decision_id": null, "participacion_responsable_id": 1}, {"fecha": "2026-10-08T09:00:00-06:00", "razon": "Falta precisar el espacio disponible", "responsable": "Operadora de turno", "tipo_evento": "DECISION", "solicitud_id": 3, "observaciones": null, "responsable_id": 1, "solicitante_id": 101, "clave_operacion": "05000000-0000-0000-0000-000000000008", "estado_resultante": "PENDIENTE_INFORMACION", "id_evento_solicitud": 6, "resultado_actividad": null, "antecedente_decision_id": 5, "participacion_responsable_id": 1}, {"fecha": "2026-10-08T10:00:00-06:00", "razon": null, "responsable": "Operador de relevo", "tipo_evento": "INFORMACION", "solicitud_id": 3, "observaciones": "Se conserva la comunicación y su resultado", "responsable_id": 7, "solicitante_id": 101, "clave_operacion": "05000000-0000-0000-0000-000000000009", "estado_resultante": null, "id_evento_solicitud": 7, "resultado_actividad": "No se completó lo solicitado", "antecedente_decision_id": null, "participacion_responsable_id": 7}, {"fecha": "2026-10-08T11:00:00-06:00", "razon": "La información disponible no acredita condiciones para el cuidado", "responsable": "Operadora de turno", "tipo_evento": "DECISION", "solicitud_id": 3, "observaciones": null, "responsable_id": 1, "solicitante_id": 101, "clave_operacion": "05000000-0000-0000-0000-000000000010", "estado_resultante": "RECHAZADA", "id_evento_solicitud": 8, "resultado_actividad": null, "antecedente_decision_id": 6, "participacion_responsable_id": 1}, {"fecha": "2026-10-09T08:00:00-06:00", "razon": "Recepción de solicitud", "responsable": "Operadora de turno", "tipo_evento": "RECEPCION", "solicitud_id": 4, "observaciones": null, "responsable_id": 1, "solicitante_id": 101, "clave_operacion": "05000000-0000-0000-0000-000000000011", "estado_resultante": "RECIBIDA", "id_evento_solicitud": 9, "resultado_actividad": null, "antecedente_decision_id": null, "participacion_responsable_id": 1}]
 P06-estados                    | Valores y vínculos indicados en el guion                  | {"estados": ["APROBADA", "CANCELADA", "EN_EVALUACION", "PENDIENTE_INFORMACION", "RECHAZADA", "RECIBIDA", "VENCIDA"], "visitas_solicitud_general": 0}
 P07-atomicidad                 | 23503 / solicitud_animal_animal_codigo_fkey               | {"mensaje": "insert or update on table \"solicitud_animal\" violates foreign key constraint \"solicitud_animal_animal_codigo_fkey\"", "sqlstate": "23503", "restriccion": "solicitud_animal_animal_codigo_fkey"}
 P07-sin-parciales              | Valores y vínculos indicados en el guion                  | {"intereses": 4, "recepciones": 5, "solicitudes": 5}
 P08-duplicado-en-alta          | 23505 / solicitud_animal_pkey                             | {"mensaje": "duplicate key value violates unique constraint \"solicitud_animal_pkey\"", "sqlstate": "23505", "restriccion": "solicitud_animal_pkey"}
 P08-fecha-anterior             | P2002                                                     | {"mensaje": "El hecho precede a su solicitud", "sqlstate": "P2002", "restriccion": ""}
 P08-fecha-futura               | P2002                                                     | {"mensaje": "Fecha real ausente, infinita o futura", "sqlstate": "P2002", "restriccion": ""}
 P08-interes-animal-ausente     | 23503 / solicitud_animal_animal_codigo_fkey               | {"mensaje": "insert or update on table \"solicitud_animal\" violates foreign key constraint \"solicitud_animal_animal_codigo_fkey\"", "sqlstate": "23503", "restriccion": "solicitud_animal_animal_codigo_fkey"}
 P08-interes-duplicado          | 23505 / solicitud_animal_pkey                             | {"mensaje": "duplicate key value violates unique constraint \"solicitud_animal_pkey\"", "sqlstate": "23505", "restriccion": "solicitud_animal_pkey"}
 P08-reintento-clave            | 23505 / solicitud_adopcion_clave_operacion_key            | {"mensaje": "duplicate key value violates unique constraint \"solicitud_adopcion_clave_operacion_key\"", "sqlstate": "23505", "restriccion": "solicitud_adopcion_clave_operacion_key"}
 P08-solicitante-fk             | 23503 / solicitud_adopcion_solicitante_id_fkey            | {"mensaje": "insert or update on table \"solicitud_adopcion\" violates foreign key constraint \"solicitud_adopcion_solicitante_id_fkey\"", "sqlstate": "23503", "restriccion": "solicitud_adopcion_solicitante_id_fkey"}
 P08-solicitud-ausente          | P2005                                                     | {"mensaje": "Solicitud inexistente", "sqlstate": "P2005", "restriccion": ""}
 P08-texto-vacio                | 23514 / texto_no_vacio_check                              | {"mensaje": "value for domain texto_no_vacio violates check constraint \"texto_no_vacio_check\"", "sqlstate": "23514", "restriccion": "texto_no_vacio_check"}
 P08-vivienda-nula              | 23502                                                     | {"mensaje": "null value in column \"informacion_vivienda\" of relation \"solicitud_adopcion\" violates not-null constraint", "sqlstate": "23502", "restriccion": ""}
 P09-actividad-sin-observacion  | 23514 / evento_contenido                                  | {"mensaje": "new row for relation \"evento_solicitud\" violates check constraint \"evento_contenido\"", "sqlstate": "23514", "restriccion": "evento_contenido"}
 P09-actividad-sin-resultado    | 23514 / evento_contenido                                  | {"mensaje": "new row for relation \"evento_solicitud\" violates check constraint \"evento_contenido\"", "sqlstate": "23514", "restriccion": "evento_contenido"}
 P09-actor-sin-rol              | P2004                                                     | {"mensaje": "La decisión o actividad requiere personal/voluntario vigente", "sqlstate": "P2004", "restriccion": ""}
 P09-antecedente-viejo          | P2021                                                     | {"mensaje": "Antecedente desactualizado; relea la decisión y no reintente a ciegas", "sqlstate": "P2021", "restriccion": ""}
 P09-estado-invalido            | 23514 / estado_solicitud_check                            | {"mensaje": "value for domain estado_solicitud violates check constraint \"estado_solicitud_check\"", "sqlstate": "23514", "restriccion": "estado_solicitud_check"}
 P09-reintento-actividad        | 23505 / evento_solicitud_clave_operacion_key              | {"mensaje": "duplicate key value violates unique constraint \"evento_solicitud_clave_operacion_key\"", "sqlstate": "23505", "restriccion": "evento_solicitud_clave_operacion_key"}
 P09-responsable-ausente        | P2003                                                     | {"mensaje": "Persona responsable inexistente o ausente", "sqlstate": "P2003", "restriccion": ""}
 P09-responsable-desconocido    | P2003                                                     | {"mensaje": "Persona responsable inexistente o ausente", "sqlstate": "P2003", "restriccion": ""}
 P09-sin-estado                 | 23514 / evento_contenido                                  | {"mensaje": "new row for relation \"evento_solicitud\" violates check constraint \"evento_contenido\"", "sqlstate": "23514", "restriccion": "evento_contenido"}
 P09-sin-razon                  | 23514 / evento_contenido                                  | {"mensaje": "new row for relation \"evento_solicitud\" violates check constraint \"evento_contenido\"", "sqlstate": "23514", "restriccion": "evento_contenido"}
 P09-tipo-no-actividad          | P2023                                                     | {"mensaje": "Tipo de actividad inválido; use decidir_solicitud para estados", "sqlstate": "P2023", "restriccion": ""}
 P10-actividad-otra-solicitud   | 23503 / compatibilidad_actividad_fk                       | {"mensaje": "insert or update on table \"compatibilidad_animal_hogar\" violates foreign key constraint \"compatibilidad_actividad_fk\"", "sqlstate": "23503", "restriccion": "compatibilidad_actividad_fk"}
 P10-decision-no-actividad      | P2022                                                     | {"mensaje": "El contexto debe ser una actividad previa de esa solicitud", "sqlstate": "P2022", "restriccion": ""}
 P10-dominio                    | 23514 / compatibilidad_animal_hogar_resultado_check       | {"mensaje": "new row for relation \"compatibilidad_animal_hogar\" violates check constraint \"compatibilidad_animal_hogar_resultado_check\"", "sqlstate": "23514", "restriccion": "compatibilidad_animal_hogar_resultado_check"}
 P10-evaluacion-antigua         | P2002                                                     | {"mensaje": "Reevaluación anterior a la valoración vigente", "sqlstate": "P2002", "restriccion": ""}
 P10-evaluacion-sin-contexto    | 23502                                                     | {"mensaje": "null value in column \"valoracion_hogar\" of relation \"compatibilidad_animal_hogar\" violates not-null constraint", "sqlstate": "23502", "restriccion": ""}
 P10-ingreso-animal-ajeno       | 23503 / compatibilidad_ingreso_fk                         | {"mensaje": "insert or update on table \"compatibilidad_animal_hogar\" violates foreign key constraint \"compatibilidad_ingreso_fk\"", "sqlstate": "23503", "restriccion": "compatibilidad_ingreso_fk"}
 P10-interes-no-evaluado        | 23503 / compatibilidad_interes_fk                         | {"mensaje": "insert or update on table \"compatibilidad_animal_hogar\" violates foreign key constraint \"compatibilidad_interes_fk\"", "sqlstate": "23503", "restriccion": "compatibilidad_interes_fk"}
 P11-historia-individual        | Valores y vínculos indicados en el guion                  | [{"fecha": "2026-10-07T12:00:00-06:00", "razon": "Correspondencia favorable para este animal", "resultado": "FAVORABLE", "ingreso_id": 1, "solicitud_id": 1, "animal_codigo": "HS-01", "observaciones": "Evaluación individual, no adjudicación", "responsable_id": 1, "clave_operacion": "05000000-0000-0000-0000-000000000004", "valoracion_hogar": "Patio cerrado y tiempo compatibles con las necesidades de Luna", "id_compatibilidad": 1, "actividad_contexto_id": 2, "participacion_responsable_id": 1}, {"fecha": "2026-10-10T00:00:00-06:00", "razon": "Se requiere aclarar el cuidado", "resultado": "PENDIENTE_INFORMACION", "ingreso_id": 1, "solicitud_id": 1, "animal_codigo": "HS-01", "observaciones": "Mantener valoración anterior como historia", "responsable_id": 1, "clave_operacion": "05000000-0000-0000-0000-000000000020", "valoracion_hogar": "Nueva valoración del mismo hogar", "id_compatibilidad": 10, "actividad_contexto_id": null, "participacion_responsable_id": 1}]
 P11-vigente-pendiente          | P2026                                                     | {"mensaje": "Interés o aprobación general no sustituyen compatibilidad favorable concreta vigente", "sqlstate": "P2026", "restriccion": ""}
 R01-reporte-fecha              | 23514 / instante_check                                    | {"mensaje": "value for domain instante violates check constraint \"instante_check\"", "sqlstate": "23514", "restriccion": "instante_check"}
 R01-reporte-persona            | 23503 / reporte_reportante_id_fkey                        | {"mensaje": "insert or update on table \"reporte\" violates foreign key constraint \"reporte_reportante_id_fkey\"", "sqlstate": "23503", "restriccion": "reporte_reportante_id_fkey"}
 R01-reporte-pk                 | 23505 / reporte_pkey                                      | {"mensaje": "duplicate key value violates unique constraint \"reporte_pkey\"", "sqlstate": "23505", "restriccion": "reporte_pkey"}
 R01-reporte-texto              | 23514 / texto_no_vacio_check                              | {"mensaje": "value for domain texto_no_vacio violates check constraint \"texto_no_vacio_check\"", "sqlstate": "23514", "restriccion": "texto_no_vacio_check"}
 R02-animal-ausente             | 23503 / reporte_animal_animal_codigo_fkey                 | {"mensaje": "insert or update on table \"reporte_animal\" violates foreign key constraint \"reporte_animal_animal_codigo_fkey\"", "sqlstate": "23503", "restriccion": "reporte_animal_animal_codigo_fkey"}
 R02-clave-incompleta           | 23502                                                     | {"mensaje": "null value in column \"animal_codigo\" of relation \"reporte_animal\" violates not-null constraint", "sqlstate": "23502", "restriccion": ""}
 R02-padre-delete               | 23503 / reporte_animal_reporte_id_fkey                    | {"mensaje": "update or delete on table \"reporte\" violates foreign key constraint \"reporte_animal_reporte_id_fkey\" on table \"reporte_animal\"", "sqlstate": "23503", "restriccion": "reporte_animal_reporte_id_fkey"}
 R02-padre-update               | 23503 / reporte_animal_reporte_id_fkey                    | {"mensaje": "update or delete on table \"reporte\" violates foreign key constraint \"reporte_animal_reporte_id_fkey\" on table \"reporte_animal\"", "sqlstate": "23503", "restriccion": "reporte_animal_reporte_id_fkey"}
 R02-pareja-duplicada           | 23505 / reporte_animal_pkey                               | {"mensaje": "duplicate key value violates unique constraint \"reporte_animal_pkey\"", "sqlstate": "23505", "restriccion": "reporte_animal_pkey"}
 R02-rectificacion-valida       | Valores y vínculos indicados en el guion                  | [{"id_reporte": 1, "fecha_reporte": "2026-10-04T07:00:00-06:00", "reportante_id": 103, "lugar_aproximado": "Parque ficticio", "situacion_observada": "Dos perros encontrados juntos"}, {"id_reporte": 2, "fecha_reporte": null, "reportante_id": null, "lugar_aproximado": "Lugar ficticio precisado", "situacion_observada": null}]
 R02-reporte-ausente            | 23503 / reporte_animal_reporte_id_fkey                    | {"mensaje": "insert or update on table \"reporte_animal\" violates foreign key constraint \"reporte_animal_reporte_id_fkey\"", "sqlstate": "23503", "restriccion": "reporte_animal_reporte_id_fkey"}
 R03-antes-ingreso              | P2010                                                     | {"mensaje": "Evaluación fuera del periodo de ingreso", "sqlstate": "P2010", "restriccion": ""}
 R03-contexto-ajeno             | 23503 / evaluacion_ingreso_animal_fk                      | {"mensaje": "insert or update on table \"evaluacion_salud\" violates foreign key constraint \"evaluacion_ingreso_animal_fk\"", "sqlstate": "23503", "restriccion": "evaluacion_ingreso_animal_fk"}
 R03-etapa-modificada           | P2014                                                     | {"mensaje": "La modificación del ingreso invalida su contexto clínico/evaluado", "sqlstate": "P2014", "restriccion": ""}
 R03-evaluacion-pk              | 23505 / evaluacion_salud_pkey                             | {"mensaje": "duplicate key value violates unique constraint \"evaluacion_salud_pkey\"", "sqlstate": "23505", "restriccion": "evaluacion_salud_pkey"}
 R03-fin-registro               | P2012                                                     | {"mensaje": "Profesional sin registro veterinario vigente en esa fecha", "sqlstate": "P2012", "restriccion": ""}
 R03-frontera-valida            | Valores y vínculos indicados en el guion                  | {"peso": 0.001, "motivo": "M", "ingreso_id": 3, "animal_codigo": "HS-03", "id_evaluacion": 90001, "observaciones": "O", "veterinario_id": 104, "recomendaciones": "R", "tipo_evaluacion": "REVISION_VETERINARIA", "fecha_evaluacion": "2026-10-06T09:59:59.999999-06:00", "registro_veterinario_id": 104}
 R03-ingreso-ausente            | 23503 / evaluacion_ingreso_animal_fk                      | {"mensaje": "insert or update on table \"evaluacion_salud\" violates foreign key constraint \"evaluacion_ingreso_animal_fk\"", "sqlstate": "23503", "restriccion": "evaluacion_ingreso_animal_fk"}
 R03-inicial-duplicada          | 23505 / evaluacion_inicial_etapa_uq                       | {"mensaje": "duplicate key value violates unique constraint \"evaluacion_inicial_etapa_uq\"", "sqlstate": "23505", "restriccion": "evaluacion_inicial_etapa_uq"}
 R03-peso-cero                  | 23514 / evaluacion_salud_peso_check                       | {"mensaje": "new row for relation \"evaluacion_salud\" violates check constraint \"evaluacion_salud_peso_check\"", "sqlstate": "23514", "restriccion": "evaluacion_salud_peso_check"}
 R03-peso-nan                   | 23514 / evaluacion_salud_peso_check                       | {"mensaje": "new row for relation \"evaluacion_salud\" violates check constraint \"evaluacion_salud_peso_check\"", "sqlstate": "23514", "restriccion": "evaluacion_salud_peso_check"}
 R03-registro-ajeno             | P2012                                                     | {"mensaje": "Profesional sin registro veterinario vigente en esa fecha", "sqlstate": "P2012", "restriccion": ""}
 R03-registro-delete            | 23503 / evaluacion_salud_registro_veterinario_id_fkey     | {"mensaje": "update or delete on table \"participacion\" violates foreign key constraint \"evaluacion_salud_registro_veterinario_id_fkey\" on table \"evaluacion_salud\"", "sqlstate": "23503", "restriccion": "evaluacion_salud_registro_veterinario_id_fkey"}
 R03-registro-historico         | P2015                                                     | {"mensaje": "La participación respalda hechos históricos de Paula", "sqlstate": "P2015", "restriccion": ""}
 R03-sin-motivo                 | 23514 / chk_revision_campos                               | {"mensaje": "new row for relation \"evaluacion_salud\" violates check constraint \"chk_revision_campos\"", "sqlstate": "23514", "restriccion": "chk_revision_campos"}
 R03-sin-observaciones          | 23514 / chk_revision_campos                               | {"mensaje": "new row for relation \"evaluacion_salud\" violates check constraint \"chk_revision_campos\"", "sqlstate": "23514", "restriccion": "chk_revision_campos"}
 R03-sin-peso                   | 23514 / chk_revision_campos                               | {"mensaje": "new row for relation \"evaluacion_salud\" violates check constraint \"chk_revision_campos\"", "sqlstate": "23514", "restriccion": "chk_revision_campos"}
 R03-sin-recomendaciones        | 23514 / chk_revision_campos                               | {"mensaje": "new row for relation \"evaluacion_salud\" violates check constraint \"chk_revision_campos\"", "sqlstate": "23514", "restriccion": "chk_revision_campos"}
 R03-sin-veterinario            | 23514 / chk_revision_campos                               | {"mensaje": "new row for relation \"evaluacion_salud\" violates check constraint \"chk_revision_campos\"", "sqlstate": "23514", "restriccion": "chk_revision_campos"}
 R04-catalogo-nombre            | 23505 / diagnostico_nombre_estandarizado_key              | {"mensaje": "duplicate key value violates unique constraint \"diagnostico_nombre_estandarizado_key\"", "sqlstate": "23505", "restriccion": "diagnostico_nombre_estandarizado_key"}
 R04-catalogo-nulo              | 23502                                                     | {"mensaje": "null value in column \"nombre_estandarizado\" of relation \"diagnostico\" violates not-null constraint", "sqlstate": "23502", "restriccion": ""}
 R04-catalogo-pk                | 23505 / diagnostico_pkey                                  | {"mensaje": "duplicate key value violates unique constraint \"diagnostico_pkey\"", "sqlstate": "23505", "restriccion": "diagnostico_pkey"}
 R04-catalogo-vacio             | 23514 / texto_no_vacio_check                              | {"mensaje": "value for domain texto_no_vacio violates check constraint \"texto_no_vacio_check\"", "sqlstate": "23514", "restriccion": "texto_no_vacio_check"}
 R05-catalogo-delete            | 23503 / diagnostico_revision_diagnostico_id_fkey          | {"mensaje": "update or delete on table \"diagnostico\" violates foreign key constraint \"diagnostico_revision_diagnostico_id_fkey\" on table \"diagnostico_revision\"", "sqlstate": "23503", "restriccion": "diagnostico_revision_diagnostico_id_fkey"}
 R05-catalogo-update            | 23503 / diagnostico_revision_diagnostico_id_fkey          | {"mensaje": "update or delete on table \"diagnostico\" violates foreign key constraint \"diagnostico_revision_diagnostico_id_fkey\" on table \"diagnostico_revision\"", "sqlstate": "23503", "restriccion": "diagnostico_revision_diagnostico_id_fkey"}
 R05-diagnostico-ausente        | 23503 / diagnostico_revision_diagnostico_id_fkey          | {"mensaje": "insert or update on table \"diagnostico_revision\" violates foreign key constraint \"diagnostico_revision_diagnostico_id_fkey\"", "sqlstate": "23503", "restriccion": "diagnostico_revision_diagnostico_id_fkey"}
 R05-estado                     | 23514 / diagnostico_revision_estado_diagnostico_check     | {"mensaje": "new row for relation \"diagnostico_revision\" violates check constraint \"diagnostico_revision_estado_diagnostico_check\"", "sqlstate": "23514", "restriccion": "diagnostico_revision_estado_diagnostico_check"}
 R05-estado-nulo                | 23502                                                     | {"mensaje": "null value in column \"estado_diagnostico\" of relation \"diagnostico_revision\" violates not-null constraint", "sqlstate": "23502", "restriccion": ""}
 R05-no-inicial                 | 23503 / fk_diagnostico_revision_evaluacion                | {"mensaje": "insert or update on table \"diagnostico_revision\" violates foreign key constraint \"fk_diagnostico_revision_evaluacion\"", "sqlstate": "23503", "restriccion": "fk_diagnostico_revision_evaluacion"}
 R05-pareja-pk                  | 23505 / diagnostico_revision_pkey                         | {"mensaje": "duplicate key value violates unique constraint \"diagnostico_revision_pkey\"", "sqlstate": "23505", "restriccion": "diagnostico_revision_pkey"}
 R05-reutilizacion-clinica      | Valores y vínculos indicados en el guion                  | {"conteo": 2, "resumen": {"revisiones": 2, "codigo_interno": "HS-01", "registros_confirmados": 2}, "historia": [{"peso": null, "motivo": null, "ingreso_id": 1, "diagnosticos": "Sin diagnóstico", "animal_codigo": "HS-01", "id_evaluacion": 1, "observaciones": "Evaluación inicial ficticia al ingreso", "veterinario_id": null, "recomendaciones": null, "tipo_evaluacion": "INICIAL", "fecha_evaluacion": "2026-10-04T08:00:00-06:00", "registro_veterinario_id": null}, {"peso": 12.400, "motivo": "Control de piel y oído", "ingreso_id": 1, "diagnosticos": "Dermatitis (CONFIRMADO), Otitis (PROVISIONAL)", "animal_codigo": "HS-01", "id_evaluacion": 1001, "observaciones": "Lesión leve y oído sensible", "veterinario_id": 7, "recomendaciones": "Control profesional según evolución", "tipo_evaluacion": "REVISION_VETERINARIA", "fecha_evaluacion": "2026-10-05T09:00:00-06:00", "registro_veterinario_id": 8}, {"peso": 12.450, "motivo": "Revisión de evolución", "ingreso_id": 1, "diagnosticos": "Dermatitis (CONFIRMADO), Otitis (DESCARTADO)", "animal_codigo": "HS-01", "id_evaluacion": 1002, "observaciones": "Piel en recuperación; oído sin hallazgos", "veterinario_id": 7, "recomendaciones": "Mantener seguimiento", "tipo_evaluacion": "REVISION_VETERINARIA", "fecha_evaluacion": "2026-10-06T09:00:00-06:00", "registro_veterinario_id": 8}]}
 R06-disponibilidad-actor       | P2003                                                     | {"mensaje": "Persona responsable inexistente o ausente", "sqlstate": "P2003", "restriccion": ""}
 R06-disponibilidad-contexto    | 23503 / disponibilidad_ingreso_animal_fk                  | {"mensaje": "insert or update on table \"cambio_disponibilidad\" violates foreign key constraint \"disponibilidad_ingreso_animal_fk\"", "sqlstate": "23503", "restriccion": "disponibilidad_ingreso_animal_fk"}
 R06-disponibilidad-dominio     | 23514 / cambio_disponibilidad_estado_disponibilidad_check | {"mensaje": "new row for relation \"cambio_disponibilidad\" violates check constraint \"cambio_disponibilidad_estado_disponibilidad_check\"", "sqlstate": "23514", "restriccion": "cambio_disponibilidad_estado_disponibilidad_check"}
 R06-disponibilidad-observacion | 23502                                                     | {"mensaje": "null value in column \"observacion_general\" of relation \"cambio_disponibilidad\" violates not-null constraint", "sqlstate": "23502", "restriccion": ""}
 R06-disponibilidad-pk          | 23505 / cambio_disponibilidad_pkey                        | {"mensaje": "duplicate key value violates unique constraint \"cambio_disponibilidad_pkey\"", "sqlstate": "23505", "restriccion": "cambio_disponibilidad_pkey"}
 R06-disponibilidad-valoracion  | 23502                                                     | {"mensaje": "null value in column \"valoracion_sanitaria\" of relation \"cambio_disponibilidad\" violates not-null constraint", "sqlstate": "23502", "restriccion": ""}
 R06-historia-sin-automatismo   | Valores y vínculos indicados en el guion                  | [{"fecha": "2026-10-05T10:00:00-06:00", "id_cambio": 1, "ingreso_id": 1, "animal_codigo": "HS-01", "responsable_id": 1, "observacion_general": "Decisión del equipo registrada", "valoracion_sanitaria": "Se considera compatible el cuidado domiciliario con el seguimiento indicado", "estado_disponibilidad": "HABILITADO", "participacion_responsable_id": 1}, {"fecha": "2026-10-11T00:00:00-06:00", "id_cambio": 8, "ingreso_id": 1, "animal_codigo": "HS-01", "responsable_id": 1, "observacion_general": "Suspensión temporal decidida", "valoracion_sanitaria": "Valoración humana temporal", "estado_disponibilidad": "NO_DISPONIBLE", "participacion_responsable_id": 1}, {"fecha": "2026-10-12T00:00:00-06:00", "id_cambio": 9, "ingreso_id": 1, "animal_codigo": "HS-01", "responsable_id": 1, "observacion_general": "Restablecimiento decidido", "valoracion_sanitaria": "Cuidado posible con seguimiento", "estado_disponibilidad": "HABILITADO", "participacion_responsable_id": 1}]
 R07-solicitud-pk               | 23505 / solicitud_adopcion_pkey                           | {"mensaje": "duplicate key value violates unique constraint \"solicitud_adopcion_pkey\"", "sqlstate": "23505", "restriccion": "solicitud_adopcion_pkey"}
 R08-evento-pk                  | 23505 / evento_solicitud_pkey                             | {"mensaje": "duplicate key value violates unique constraint \"evento_solicitud_pkey\"", "sqlstate": "23505", "restriccion": "evento_solicitud_pkey"}
 R09-compatibilidad-pk          | 23505 / compatibilidad_animal_hogar_pkey                  | {"mensaje": "duplicate key value violates unique constraint \"compatibilidad_animal_hogar_pkey\"", "sqlstate": "23505", "restriccion": "compatibilidad_animal_hogar_pkey"}
 R09-hogares-separados          | Valores y vínculos indicados en el guion                  | [{"fecha": "2026-10-10T00:00:00-06:00", "razon": "Se requiere aclarar el cuidado", "resultado": "PENDIENTE_INFORMACION", "ingreso_id": 1, "decision_id": 3, "solicitud_id": 1, "animal_codigo": "HS-01", "observaciones": "Mantener valoración anterior como historia", "responsable_id": 1, "solicitante_id": 101, "tipo_actividad": null, "clave_operacion": "05000000-0000-0000-0000-000000000020", "estado_solicitud": "APROBADA", "valoracion_hogar": "Nueva valoración del mismo hogar", "id_compatibilidad": 10, "integrantes_hogar": "Dos adultos", "condiciones_cuidado": "Tiempo diario y atención veterinaria", "resultado_actividad": null, "experiencia_animales": "Sin experiencia previa", "informacion_vivienda": "Casa A con patio cerrado", "actividad_contexto_id": null, "observaciones_actividad": null, "participacion_responsable_id": 1}, {"fecha": "2026-10-07T12:00:00-06:00", "razon": "Correspondencia favorable para este animal", "resultado": "FAVORABLE", "ingreso_id": 1, "decision_id": 3, "solicitud_id": 1, "animal_codigo": "HS-01", "observaciones": "Evaluación individual, no adjudicación", "responsable_id": 1, "solicitante_id": 101, "tipo_actividad": "ENTREVISTA", "clave_operacion": "05000000-0000-0000-0000-000000000004", "estado_solicitud": "APROBADA", "valoracion_hogar": "Patio cerrado y tiempo compatibles con las necesidades de Luna", "id_compatibilidad": 1, "integrantes_hogar": "Dos adultos", "condiciones_cuidado": "Tiempo diario y atención veterinaria", "resultado_actividad": "Favorable en entrevista", "experiencia_animales": "Sin experiencia previa", "informacion_vivienda": "Casa A con patio cerrado", "actividad_contexto_id": 2, "observaciones_actividad": "Se revisaron condiciones y cuidados; visita no necesaria en este caso", "participacion_responsable_id": 1}, {"fecha": "2026-10-11T00:00:00-06:00", "razon": "Evaluación de otro hogar", "resultado": "FAVORABLE", "ingreso_id": 1, "decision_id": 4, "solicitud_id": 2, "animal_codigo": "HS-01", "observaciones": "Sin adjudicar el animal", "responsable_id": 1, "solicitante_id": 102, "tipo_actividad": null, "clave_operacion": "05000000-0000-0000-0000-000000000126", "estado_solicitud": "RECIBIDA", "valoracion_hogar": "Apartamento B valorado para Luna", "id_compatibilidad": 11, "integrantes_hogar": "Un adulto", "condiciones_cuidado": "Cuidados declarados", "resultado_actividad": null, "experiencia_animales": "Experiencia con gatos", "informacion_vivienda": "Apartamento B", "actividad_contexto_id": null, "observaciones_actividad": null, "participacion_responsable_id": 1}]
(108 rows)

ROLLBACK
BEGIN
INSERT 0 1
 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

           codigo            | esperado |                                                 observado                                                  
-----------------------------+----------+------------------------------------------------------------------------------------------------------------
 P12-ingreso-sin-inicial     | P2013    | {"mensaje": "El ingreso requiere evaluación inicial al confirmar", "sqlstate": "P2013", "restriccion": ""}
 P12-solicitud-sin-recepcion | P2020    | {"mensaje": "Solicitud sin recepción atribuible", "sqlstate": "P2020", "restriccion": ""}
(2 rows)

ROLLBACK
BEGIN
INSERT 0 1
INSERT 0 1
INSERT 0 1
UPDATE 1
INSERT 0 1
 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

INSERT 0 1
COMMIT
 comprueba 
-----------
 
(1 row)

BEGIN
SET
 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

 rechaza 
---------
 
(1 row)

          codigo           | esperado |                                                   observado                                                    
---------------------------+----------+----------------------------------------------------------------------------------------------------------------
 P14-compatibilidad-delete | 42501    | {"mensaje": "permission denied for table compatibilidad_animal_hogar", "sqlstate": "42501", "restriccion": ""}
 P14-evento-directo        | 42501    | {"mensaje": "permission denied for table evento_solicitud", "sqlstate": "42501", "restriccion": ""}
 P14-primitiva             | 42501    | {"mensaje": "permission denied for function _exigir_compatibilidad", "sqlstate": "42501", "restriccion": ""}
 P14-solicitud-update      | 42501    | {"mensaje": "permission denied for table solicitud_adopcion", "sqlstate": "42501", "restriccion": ""}
 P14-truncate              | 42501    | {"mensaje": "permission denied for table evento_solicitud", "sqlstate": "42501", "restriccion": ""}
(5 rows)

ROLLBACK
BEGIN
 rechaza 
---------
 
(1 row)

     codigo      | esperado |                                         observado                                          
-----------------+----------+--------------------------------------------------------------------------------------------
 P14-aislamiento | P1001    | {"mensaje": "Alojamiento requiere READ COMMITTED", "sqlstate": "P1001", "restriccion": ""}
(1 row)

ROLLBACK
 comprueba 
-----------
 
(1 row)

             codigo             |                      esperado                       |                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               observado                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                
--------------------------------+-----------------------------------------------------+--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
 P00-base                       | Valores y vínculos indicados en el guion            | {"ingresos": 17, "solicitudes": 0, "evaluaciones": 19}
 P01-general                    | Valores y vínculos indicados en el guion            | {"razon": "Recepción de solicitud", "estado": "RECIBIDA", "es_general": true, "decision_id": 1, "id_solicitud": 1, "fecha_decision": "2026-10-07T08:00:00-06:00", "responsable_id": 1, "solicitante_id": 101, "clave_operacion": "05000000-0000-0000-0000-000000000001", "fecha_solicitud": "2026-10-07T08:00:00-06:00", "integrantes_hogar": "Dos adultos", "condiciones_cuidado": "Tiempo diario y atención veterinaria", "experiencia_animales": "Sin experiencia previa", "informacion_vivienda": "Casa A con patio cerrado"}
 P02-interes-actividad          | Valores y vínculos indicados en el guion            | {"estado": "RECIBIDA", "interes": [{"solicitud_id": 1, "animal_codigo": "HS-01", "fecha_interes": "2026-10-07T09:00:00-06:00"}, {"solicitud_id": 1, "animal_codigo": "HS-02", "fecha_interes": "2026-10-07T09:00:00-06:00"}], "actividad": {"fecha": "2026-10-07T10:00:00-06:00", "razon": null, "tipo_evento": "ENTREVISTA", "solicitud_id": 1, "observaciones": "Se revisaron condiciones y cuidados; visita no necesaria en este caso", "responsable_id": 7, "clave_operacion": "05000000-0000-0000-0000-000000000002", "estado_resultante": null, "id_evento_solicitud": 2, "resultado_actividad": "Favorable en entrevista", "antecedente_decision_id": null, "participacion_responsable_id": 7}}
 P03-interes-no-compatible      | P2026                                               | {"mensaje": "Interés o aprobación general no sustituyen compatibilidad favorable concreta vigente", "sqlstate": "P2026", "restriccion": ""}
 P03-sin-aprobacion             | P2024                                               | {"mensaje": "Se requiere una decisión general de aprobación válida", "sqlstate": "P2024", "restriccion": ""}
 P04-compatibilidades           | Valores y vínculos indicados en el guion            | [{"fecha": "2026-10-07T12:00:00-06:00", "razon": "Correspondencia favorable para este animal", "resultado": "FAVORABLE", "ingreso_id": 1, "decision_id": 3, "solicitud_id": 1, "animal_codigo": "HS-01", "observaciones": "Evaluación individual, no adjudicación", "responsable_id": 1, "solicitante_id": 101, "tipo_actividad": "ENTREVISTA", "clave_operacion": "05000000-0000-0000-0000-000000000004", "estado_solicitud": "APROBADA", "valoracion_hogar": "Patio cerrado y tiempo compatibles con las necesidades de Luna", "id_compatibilidad": 1, "integrantes_hogar": "Dos adultos", "condiciones_cuidado": "Tiempo diario y atención veterinaria", "resultado_actividad": "Favorable en entrevista", "experiencia_animales": "Sin experiencia previa", "informacion_vivienda": "Casa A con patio cerrado", "actividad_contexto_id": 2, "observaciones_actividad": "Se revisaron condiciones y cuidados; visita no necesaria en este caso", "participacion_responsable_id": 1}, {"fecha": "2026-10-07T12:00:00-06:00", "razon": "Necesidades de este animal diferentes", "resultado": "NO_FAVORABLE", "ingreso_id": 2, "decision_id": 3, "solicitud_id": 1, "animal_codigo": "HS-02", "observaciones": "Se conserva el interés; sin reserva", "responsable_id": 1, "solicitante_id": 101, "tipo_actividad": "ENTREVISTA", "clave_operacion": "05000000-0000-0000-0000-000000000005", "estado_solicitud": "APROBADA", "valoracion_hogar": "El tiempo de acompañamiento ofrecido resulta insuficiente para Milo", "id_compatibilidad": 2, "integrantes_hogar": "Dos adultos", "condiciones_cuidado": "Tiempo diario y atención veterinaria", "resultado_actividad": "Favorable en entrevista", "experiencia_animales": "Sin experiencia previa", "informacion_vivienda": "Casa A con patio cerrado", "actividad_contexto_id": 2, "observaciones_actividad": "Se revisaron condiciones y cuidados; visita no necesaria en este caso", "participacion_responsable_id": 1}]
 P04-etapa-ajena                | P2025                                               | {"mensaje": "La adjudicación requiere la etapa abierta del animal indicado", "sqlstate": "P2025", "restriccion": ""}
 P04-no-favorable               | P2026                                               | {"mensaje": "Interés o aprobación general no sustituyen compatibilidad favorable concreta vigente", "sqlstate": "P2026", "restriccion": ""}
 P05-nueva-tras-rechazo         | Valores y vínculos indicados en el guion            | [{"fecha": "2026-10-08T08:00:00-06:00", "razon": "Recepción de solicitud", "responsable": "Operadora de turno", "tipo_evento": "RECEPCION", "solicitud_id": 3, "observaciones": null, "responsable_id": 1, "solicitante_id": 101, "clave_operacion": "05000000-0000-0000-0000-000000000007", "estado_resultante": "RECIBIDA", "id_evento_solicitud": 5, "resultado_actividad": null, "antecedente_decision_id": null, "participacion_responsable_id": 1}, {"fecha": "2026-10-08T09:00:00-06:00", "razon": "Falta precisar el espacio disponible", "responsable": "Operadora de turno", "tipo_evento": "DECISION", "solicitud_id": 3, "observaciones": null, "responsable_id": 1, "solicitante_id": 101, "clave_operacion": "05000000-0000-0000-0000-000000000008", "estado_resultante": "PENDIENTE_INFORMACION", "id_evento_solicitud": 6, "resultado_actividad": null, "antecedente_decision_id": 5, "participacion_responsable_id": 1}, {"fecha": "2026-10-08T10:00:00-06:00", "razon": null, "responsable": "Operador de relevo", "tipo_evento": "INFORMACION", "solicitud_id": 3, "observaciones": "Se conserva la comunicación y su resultado", "responsable_id": 7, "solicitante_id": 101, "clave_operacion": "05000000-0000-0000-0000-000000000009", "estado_resultante": null, "id_evento_solicitud": 7, "resultado_actividad": "No se completó lo solicitado", "antecedente_decision_id": null, "participacion_responsable_id": 7}, {"fecha": "2026-10-08T11:00:00-06:00", "razon": "La información disponible no acredita condiciones para el cuidado", "responsable": "Operadora de turno", "tipo_evento": "DECISION", "solicitud_id": 3, "observaciones": null, "responsable_id": 1, "solicitante_id": 101, "clave_operacion": "05000000-0000-0000-0000-000000000010", "estado_resultante": "RECHAZADA", "id_evento_solicitud": 8, "resultado_actividad": null, "antecedente_decision_id": 6, "participacion_responsable_id": 1}, {"fecha": "2026-10-09T08:00:00-06:00", "razon": "Recepción de solicitud", "responsable": "Operadora de turno", "tipo_evento": "RECEPCION", "solicitud_id": 4, "observaciones": null, "responsable_id": 1, "solicitante_id": 101, "clave_operacion": "05000000-0000-0000-0000-000000000011", "estado_resultante": "RECIBIDA", "id_evento_solicitud": 9, "resultado_actividad": null, "antecedente_decision_id": null, "participacion_responsable_id": 1}]
 P06-estados                    | Valores y vínculos indicados en el guion            | {"estados": ["APROBADA", "CANCELADA", "EN_EVALUACION", "PENDIENTE_INFORMACION", "RECHAZADA", "RECIBIDA", "VENCIDA"], "visitas_solicitud_general": 0}
 P07-atomicidad                 | 23503 / solicitud_animal_animal_codigo_fkey         | {"mensaje": "insert or update on table \"solicitud_animal\" violates foreign key constraint \"solicitud_animal_animal_codigo_fkey\"", "sqlstate": "23503", "restriccion": "solicitud_animal_animal_codigo_fkey"}
 P07-sin-parciales              | Valores y vínculos indicados en el guion            | {"intereses": 4, "recepciones": 5, "solicitudes": 5}
 P08-duplicado-en-alta          | 23505 / solicitud_animal_pkey                       | {"mensaje": "duplicate key value violates unique constraint \"solicitud_animal_pkey\"", "sqlstate": "23505", "restriccion": "solicitud_animal_pkey"}
 P08-fecha-anterior             | P2002                                               | {"mensaje": "El hecho precede a su solicitud", "sqlstate": "P2002", "restriccion": ""}
 P08-fecha-futura               | P2002                                               | {"mensaje": "Fecha real ausente, infinita o futura", "sqlstate": "P2002", "restriccion": ""}
 P08-interes-animal-ausente     | 23503 / solicitud_animal_animal_codigo_fkey         | {"mensaje": "insert or update on table \"solicitud_animal\" violates foreign key constraint \"solicitud_animal_animal_codigo_fkey\"", "sqlstate": "23503", "restriccion": "solicitud_animal_animal_codigo_fkey"}
 P08-interes-duplicado          | 23505 / solicitud_animal_pkey                       | {"mensaje": "duplicate key value violates unique constraint \"solicitud_animal_pkey\"", "sqlstate": "23505", "restriccion": "solicitud_animal_pkey"}
 P08-reintento-clave            | 23505 / solicitud_adopcion_clave_operacion_key      | {"mensaje": "duplicate key value violates unique constraint \"solicitud_adopcion_clave_operacion_key\"", "sqlstate": "23505", "restriccion": "solicitud_adopcion_clave_operacion_key"}
 P08-solicitante-fk             | 23503 / solicitud_adopcion_solicitante_id_fkey      | {"mensaje": "insert or update on table \"solicitud_adopcion\" violates foreign key constraint \"solicitud_adopcion_solicitante_id_fkey\"", "sqlstate": "23503", "restriccion": "solicitud_adopcion_solicitante_id_fkey"}
 P08-solicitud-ausente          | P2005                                               | {"mensaje": "Solicitud inexistente", "sqlstate": "P2005", "restriccion": ""}
 P08-texto-vacio                | 23514 / texto_no_vacio_check                        | {"mensaje": "value for domain texto_no_vacio violates check constraint \"texto_no_vacio_check\"", "sqlstate": "23514", "restriccion": "texto_no_vacio_check"}
 P08-vivienda-nula              | 23502                                               | {"mensaje": "null value in column \"informacion_vivienda\" of relation \"solicitud_adopcion\" violates not-null constraint", "sqlstate": "23502", "restriccion": ""}
 P09-actividad-sin-observacion  | 23514 / evento_contenido                            | {"mensaje": "new row for relation \"evento_solicitud\" violates check constraint \"evento_contenido\"", "sqlstate": "23514", "restriccion": "evento_contenido"}
 P09-actividad-sin-resultado    | 23514 / evento_contenido                            | {"mensaje": "new row for relation \"evento_solicitud\" violates check constraint \"evento_contenido\"", "sqlstate": "23514", "restriccion": "evento_contenido"}
 P09-actor-sin-rol              | P2004                                               | {"mensaje": "La decisión o actividad requiere personal/voluntario vigente", "sqlstate": "P2004", "restriccion": ""}
 P09-antecedente-viejo          | P2021                                               | {"mensaje": "Antecedente desactualizado; relea la decisión y no reintente a ciegas", "sqlstate": "P2021", "restriccion": ""}
 P09-estado-invalido            | 23514 / estado_solicitud_check                      | {"mensaje": "value for domain estado_solicitud violates check constraint \"estado_solicitud_check\"", "sqlstate": "23514", "restriccion": "estado_solicitud_check"}
 P09-reintento-actividad        | 23505 / evento_solicitud_clave_operacion_key        | {"mensaje": "duplicate key value violates unique constraint \"evento_solicitud_clave_operacion_key\"", "sqlstate": "23505", "restriccion": "evento_solicitud_clave_operacion_key"}
 P09-responsable-ausente        | P2003                                               | {"mensaje": "Persona responsable inexistente o ausente", "sqlstate": "P2003", "restriccion": ""}
 P09-responsable-desconocido    | P2003                                               | {"mensaje": "Persona responsable inexistente o ausente", "sqlstate": "P2003", "restriccion": ""}
 P09-sin-estado                 | 23514 / evento_contenido                            | {"mensaje": "new row for relation \"evento_solicitud\" violates check constraint \"evento_contenido\"", "sqlstate": "23514", "restriccion": "evento_contenido"}
 P09-sin-razon                  | 23514 / evento_contenido                            | {"mensaje": "new row for relation \"evento_solicitud\" violates check constraint \"evento_contenido\"", "sqlstate": "23514", "restriccion": "evento_contenido"}
 P09-tipo-no-actividad          | P2023                                               | {"mensaje": "Tipo de actividad inválido; use decidir_solicitud para estados", "sqlstate": "P2023", "restriccion": ""}
 P10-actividad-otra-solicitud   | 23503 / compatibilidad_actividad_fk                 | {"mensaje": "insert or update on table \"compatibilidad_animal_hogar\" violates foreign key constraint \"compatibilidad_actividad_fk\"", "sqlstate": "23503", "restriccion": "compatibilidad_actividad_fk"}
 P10-decision-no-actividad      | P2022                                               | {"mensaje": "El contexto debe ser una actividad previa de esa solicitud", "sqlstate": "P2022", "restriccion": ""}
 P10-dominio                    | 23514 / compatibilidad_animal_hogar_resultado_check | {"mensaje": "new row for relation \"compatibilidad_animal_hogar\" violates check constraint \"compatibilidad_animal_hogar_resultado_check\"", "sqlstate": "23514", "restriccion": "compatibilidad_animal_hogar_resultado_check"}
 P10-evaluacion-antigua         | P2002                                               | {"mensaje": "Reevaluación anterior a la valoración vigente", "sqlstate": "P2002", "restriccion": ""}
 P10-evaluacion-sin-contexto    | 23502                                               | {"mensaje": "null value in column \"valoracion_hogar\" of relation \"compatibilidad_animal_hogar\" violates not-null constraint", "sqlstate": "23502", "restriccion": ""}
 P10-ingreso-animal-ajeno       | 23503 / compatibilidad_ingreso_fk                   | {"mensaje": "insert or update on table \"compatibilidad_animal_hogar\" violates foreign key constraint \"compatibilidad_ingreso_fk\"", "sqlstate": "23503", "restriccion": "compatibilidad_ingreso_fk"}
 P10-interes-no-evaluado        | 23503 / compatibilidad_interes_fk                   | {"mensaje": "insert or update on table \"compatibilidad_animal_hogar\" violates foreign key constraint \"compatibilidad_interes_fk\"", "sqlstate": "23503", "restriccion": "compatibilidad_interes_fk"}
 P11-historia-individual        | Valores y vínculos indicados en el guion            | [{"fecha": "2026-10-07T12:00:00-06:00", "razon": "Correspondencia favorable para este animal", "resultado": "FAVORABLE", "ingreso_id": 1, "solicitud_id": 1, "animal_codigo": "HS-01", "observaciones": "Evaluación individual, no adjudicación", "responsable_id": 1, "clave_operacion": "05000000-0000-0000-0000-000000000004", "valoracion_hogar": "Patio cerrado y tiempo compatibles con las necesidades de Luna", "id_compatibilidad": 1, "actividad_contexto_id": 2, "participacion_responsable_id": 1}, {"fecha": "2026-10-10T00:00:00-06:00", "razon": "Se requiere aclarar el cuidado", "resultado": "PENDIENTE_INFORMACION", "ingreso_id": 1, "solicitud_id": 1, "animal_codigo": "HS-01", "observaciones": "Mantener valoración anterior como historia", "responsable_id": 1, "clave_operacion": "05000000-0000-0000-0000-000000000020", "valoracion_hogar": "Nueva valoración del mismo hogar", "id_compatibilidad": 10, "actividad_contexto_id": null, "participacion_responsable_id": 1}]
 P11-vigente-pendiente          | P2026                                               | {"mensaje": "Interés o aprobación general no sustituyen compatibilidad favorable concreta vigente", "sqlstate": "P2026", "restriccion": ""}
 P13-evaluacion-fin-etapa       | P2010                                               | {"mensaje": "Evaluación fuera del periodo de ingreso", "sqlstate": "P2010", "restriccion": ""}
 P13-iniciales-por-etapa        | Valores y vínculos indicados en el guion            | [{"peso": null, "motivo": null, "ingreso_id": 19, "animal_codigo": "PA-ETAPAS", "id_evaluacion": 1016, "observaciones": null, "veterinario_id": null, "recomendaciones": null, "tipo_evaluacion": "INICIAL", "fecha_evaluacion": "2026-10-04T00:00:00-06:00", "registro_veterinario_id": null}, {"peso": null, "motivo": null, "ingreso_id": 20, "animal_codigo": "PA-ETAPAS", "id_evaluacion": 1019, "observaciones": null, "veterinario_id": null, "recomendaciones": null, "tipo_evaluacion": "INICIAL", "fecha_evaluacion": "2026-10-05T00:00:00-06:00", "registro_veterinario_id": null}]
 P13-revision-sin-inicial-etapa | P2011                                               | {"mensaje": "La revisión requiere evaluación inicial previa en esta etapa", "sqlstate": "P2011", "restriccion": ""}
 P15-final                      | Valores y vínculos indicados en el guion            | {"reserva": null, "solicitudes": 5, "evaluaciones": 21, "compatibilidades": 3, "disponibilidades": 2}
(46 rows)

 id_solicitud | solicitante_id |  estado   | decision_id | es_general 
--------------+----------------+-----------+-------------+------------
            1 |            101 | APROBADA  |           3 | f
            2 |            102 | RECIBIDA  |           4 | f
            3 |            101 | RECHAZADA |           8 | t
            4 |            101 | RECIBIDA  |           9 | t
            5 |            102 | VENCIDA   |          16 | t
(5 rows)

 solicitud_id | animal_codigo | ingreso_id |       resultado       |         fecha          
--------------+---------------+------------+-----------------------+------------------------
            1 | HS-01         |          1 | PENDIENTE_INFORMACION | 2026-10-10 00:00:00-06
            1 | HS-02         |          2 | NO_FAVORABLE          | 2026-10-07 12:00:00-06
(2 rows)


```
