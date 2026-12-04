# Taller Ruta 27 — Proyecto final

## 1. Información general

- Institución: Tecnológico de Costa Rica.
- Escuela: Ingeniería en Computación.
- Curso: IC-4301 Bases de Datos I.
- Profesor: Jonathan Arturo Cortes Seas.
- Grupo: 02.
- Entrega: Segunda entrega del proyecto.
- Versión: 2.0.

### Integrantes

- Jimena Pérez Alfaro.
- Rachel Priscilla Ramírez González.

## 2. Descripción del proyecto

El proyecto consiste en implementar una base de datos relacional para el Taller Ruta 27, utilizando como punto de partida el diseño conceptual y lógico del Proyecto 1 y los componentes desarrollados en el Laboratorio 3.

La implementación permite conservar la información de las visitas de los vehículos, los diagnósticos, las propuestas económicas, las autorizaciones, las reparaciones, las participaciones técnicas y los cambios de estado y fecha prometida.

Se implementan 26 tablas y nueve vistas, junto con restricciones, funciones, procedimientos almacenados y triggers para mantener la integridad de los datos.

## 3. Procesos implementados

| Código | Proceso |
|---|---|
| G02-P01 | Versionar propuestas y autorizar labores. |
| G02-P02 | Ejecutar reparaciones y pruebas técnicas. |
| G02-P03 | Gestionar estados y fecha prometida. |

Las relaciones correspondientes a inventario, proveedores, entrega y garantías forman parte del modelo completo, aunque no se desarrollan como procesos funcionales independientes.

## 4. Entorno utilizado

- PostgreSQL 17.11.
- Cliente psql.
- Ubuntu mediante WSL2.
- Docker Desktop.
- Visual Studio Code.
- Git y GitHub.
- Bash.

La implementación fue desarrollada y probada utilizando el contenedor bd1-semana09.

No se requieren extensiones adicionales de PostgreSQL ni aplicaciones externas para ejecutar los procesos.

## 5. Organización del proyecto

| Archivo o carpeta | Contenido |
|---|---|
| sql/ | Esquema, datos, consultas, rutinas y restricciones. |
| modelo/ | Modelo relacional, diccionario y trazabilidad. |
| diagramas/ | Representación entidad-relación. |
| pruebas/ | Scripts de pruebas funcionales y de integridad. |
| pruebas/concurrencia/ | Scripts para sesiones concurrentes. |
| evidencias/ | Resultados obtenidos durante las pruebas. |
| instalar.sh | Instalación automatizada. |
| Procesos_Negocio.md | Descripción de los procesos y operaciones. |
| Control_de_Cambios.md | Continuidad entre Proyecto 1, Lab03 y segunda entrega. |
| Uso_de_IA.md | Declaración del uso de inteligencia artificial. |
| Defensa.md | Información correspondiente a la defensa. |

## 6. Instalación

Abrir una terminal de Ubuntu y ubicarse en la carpeta final-project/grupo-02 del repositorio.

Comprobar que PostgreSQL está disponible:

```bash
docker exec bd1-semana09 pg_isready
```

Otorgar permiso de ejecución al instalador:

```bash
chmod +x instalar.sh
```

Crear una base independiente:

```bash
./instalar.sh bd1-semana09 taller_ruta27_demostracion
```

El instalador requiere una base nueva y no elimina bases existentes.

### Orden de instalación

1. sql/01_esquema.sql
2. sql/01b_propuestas_labores.sql
3. sql/01c_modelo_complementario.sql
4. sql/07_estados_promesas.sql
5. sql/05_propuestas_autorizaciones.sql
6. sql/06_ejecucion_tecnica.sql
7. sql/08_validaciones_integridad.sql
8. sql/09_validaciones_complementarias.sql
9. sql/11_integridad_final.sql
10. sql/02_datos.sql
11. sql/04_rutinas.sql
12. sql/10_permisos.sql
13. sql/12_ajustes_finales.sql
14. sql/13_proteccion_historica.sql

El orden responde a las dependencias entre los objetos del modelo.

La instalación SQL se ejecuta dentro de una transacción. Si ocurre un error, se revierten los cambios de dicha transacción. La base creada puede permanecer existente, por lo que una repetición requiere otro nombre disponible o una limpieza expresamente autorizada.

## 7. Ejecución de pruebas

Activar el control de errores en Bash:

```bash
set -o pipefail
```

### Pruebas reutilizadas del Lab03

```bash
docker exec -i bd1-semana09 sh -c 'psql -U "${POSTGRES_USER:-postgres}" -d taller_ruta27_demostracion -v ON_ERROR_STOP=1 -P pager=off -f -' < sql/05_pruebas.sql
```

### Consultas reutilizadas

```bash
docker exec -i bd1-semana09 sh -c 'psql -U "${POSTGRES_USER:-postgres}" -d taller_ruta27_demostracion -v ON_ERROR_STOP=1 -P pager=off -f -' < sql/03_consultas.sql
```

### Pruebas de integridad

```bash
docker exec -i bd1-semana09 sh -c 'psql -U "${POSTGRES_USER:-postgres}" -d taller_ruta27_demostracion -v ON_ERROR_STOP=1 -P pager=off -f -' < pruebas/01_integridad_general.sql
```

### Proceso P01

```bash
docker exec -i bd1-semana09 sh -c 'psql -U "${POSTGRES_USER:-postgres}" -d taller_ruta27_demostracion -v ON_ERROR_STOP=1 -P pager=off -f -' < pruebas/02_proceso_P01.sql
```

### Proceso P02

```bash
docker exec -i bd1-semana09 sh -c 'psql -U "${POSTGRES_USER:-postgres}" -d taller_ruta27_demostracion -v ON_ERROR_STOP=1 -P pager=off -f -' < pruebas/03_proceso_P02.sql
```

### Ajustes de participación técnica

```bash
docker exec -i bd1-semana09 sh -c 'psql -U "${POSTGRES_USER:-postgres}" -d taller_ruta27_demostracion -v ON_ERROR_STOP=1 -P pager=off -f -' < pruebas/07_ajustes_finales.sql
```

### Persistencia y concurrencia

Para reproducir las pruebas de persistencia, utilizar una base nueva denominada taller_ruta27_validacion. Este nombre es comprobado por los scripts de preparación.

Ejecutar primero pruebas/05_persistencia.sql y después pruebas/06_verificar_persistencia.sql mediante conexiones independientes.

Las pruebas de concurrencia se encuentran en pruebas/concurrencia/. Su ejecución requiere dos conexiones simultáneas a la misma base.

El orden y los resultados de estas pruebas se detallan en pruebas/Pruebas.md.

No repetir scripts que contienen COMMIT sobre una base donde ya se confirmaron los mismos identificadores.

### Proceso P03

Se incorporaron los scripts y las evidencias de las pruebas funcionales, de atomicidad, persistencia y concurrencia de P03. Los resultados y sus archivos de evidencia se detallan en [Resultados P03](evidencias/Resultados_P03.md).

## 8. Seguridad e integridad

Se utilizan claves primarias, claves foráneas, restricciones UNIQUE, CHECK, NOT NULL y triggers.

Las operaciones autorizadas del taller se ejecutan mediante el rol taller_operador. Este rol tiene permisos de consulta y ejecución de las rutinas habilitadas, pero no de modificación directa de las tablas.

Los procedimientos que requieren escritura utilizan SECURITY DEFINER y una ruta de búsqueda controlada.

El administrador conserva los permisos necesarios para instalar el modelo y preparar datos ficticios de prueba.

## 9. Manejo de errores y limpieza

Los errores esperados se controlan mediante bloques de excepción que comprueban la causa del rechazo.

Los errores inesperados interrumpen la ejecución mediante ON_ERROR_STOP.

Las pruebas funcionales utilizan ROLLBACK para conservar los datos iniciales. Las pruebas de persistencia y concurrencia utilizan COMMIT sobre bases independientes.

Los identificadores generados mediante secuencias pueden avanzar incluso cuando se revierte una transacción. Esto no representa pérdida de integridad ni registros parciales.

## 10. Documentación complementaria

- [Modelo relacional](modelo/Modelo_Relacional.md)
- [Diccionario de datos](modelo/Diccionario_de_Datos.md)
- [Diagrama ER](diagramas/Modelo_ER.md)
- [Matriz de trazabilidad](modelo/Matriz_de_Trazabilidad.md)
- [Procesos de negocio](Procesos_Negocio.md)
- [Pruebas](pruebas/Pruebas.md)
- [Resultados](evidencias/Resultados.md)
- [Control de cambios](Control_de_Cambios.md)
- [Uso de inteligencia artificial](Uso_de_IA.md)
- [Defensa](Defensa.md)

## 11. Defensa

El enlace definitivo de la grabación será incorporado en Defensa.md antes de presentar el Pull Request final.

## 12. Estado de la entrega

Se cuenta con la implementación de los tres procesos asignados y pruebas ejecutadas de P01 y P02.

La entrega permanece en revisión hasta completar las pruebas de P03, la cobertura de integridad de todas las relaciones y la integración final del equipo.
## 13. Validaciones complementarias

Se incorporaron pruebas adicionales de integridad y protección histórica:

- pruebas/08_integridad_complementaria.sql
- pruebas/09_proteccion_historica.sql

La protección histórica permite finalizar períodos de vigencia sin sobrescribir los datos originales de las facultades y especialidades.

Las evidencias correspondientes se encuentran en:

- evidencias/Pruebas_Integridad_Complementaria.txt
- evidencias/Pruebas_Proteccion_Historica.txt


## Defensa grupal del proyecto

Integrantes:

- Jimena Pérez Alfaro.
- Rachel Priscilla Ramírez González.

Video de la defensa:

[Ver defensa del proyecto Taller Ruta 27](https://youtu.be/84dhC6_VBaI)

