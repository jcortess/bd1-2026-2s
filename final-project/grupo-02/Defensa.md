# Defensa del proyecto final

## Taller Ruta 27 — Grupo 02

### Información general

- Institución: Tecnológico de Costa Rica.
- Escuela: Ingeniería en Computación.
- Curso: IC-4301 Bases de Datos I.
- Profesor: Jonathan Arturo Cortes Seas.
- Estudiantes:
  - Jimena Pérez Alfaro.
  - Rachel Priscilla Ramírez González.

## 1. Enlace del video

[Ver defensa grupal del proyecto Taller Ruta 27](https://youtu.be/84dhC6_VBaI)

## 2. Participación de las integrantes

### Jimena Pérez Alfaro

- Introducción y presentación del proyecto.
- Repositorio y control de versiones.
- Entorno de trabajo: Ubuntu, WSL, Docker y PostgreSQL.
- Instalación reproducible de la base de datos.
- Demostración de G02-P01: propuestas y autorizaciones.
- Demostración de G02-P02: ejecución técnica y consumos.
- Explicación de atomicidad, persistencia y concurrencia.
- Presentación de resultados y evidencias.

### Rachel Priscilla Ramírez González

- Explicación del modelo relacional.
- Demostración de G02-P03: estados y fechas prometidas.
- Explicación de las restricciones de integridad.
- Protección de antecedentes históricos.
- Demostración de persistencia.
- Explicación y demostración de concurrencia.
- Resultados generales y conclusiones.

## 3. Índice temático de la defensa

| Orden | Tema | Responsable |
|---|---|---|
| 1 | Introducción y presentación | Jimena |
| 2 | Repositorio y entorno de trabajo | Jimena |
| 3 | Instalación desde cero | Jimena |
| 4 | G02-P01: propuestas y autorizaciones | Jimena |
| 5 | G02-P02: ejecución técnica | Jimena |
| 6 | Transacciones y evidencias | Jimena |
| 7 | Modelo relacional | Rachel |
| 8 | G02-P03: estados y fechas prometidas | Rachel |
| 9 | Integridad y protección histórica | Rachel |
| 10 | Persistencia | Rachel |
| 11 | Concurrencia y bloqueos | Rachel |
| 12 | Resultados y conclusiones | Rachel |

## 4. Entorno de demostración

El proyecto se ejecuta directamente en PostgreSQL 17,
mediante psql y Docker.

Los scripts SQL, instrucciones de instalación y pruebas
se encuentran disponibles en el repositorio.

## 5. Decisiones de implementación

El proyecto utiliza restricciones declarativas, funciones,
procedimientos almacenados, triggers y vistas.

Las transacciones permiten revertir operaciones fallidas
sin conservar cambios parciales.

Las pruebas de persistencia comprueban los cambios
confirmados mediante conexiones independientes.

Las pruebas concurrentes permiten verificar el comportamiento
de las operaciones que afectan los mismos datos.

## 6. Evidencias de validación

La instalación grupal y los resultados de los ocho scripts
de pruebas funcionales y de integridad se encuentran en:

- [Instalación grupal](evidencias/Instalacion_Grupal.txt)
- [Validación grupal](evidencias/Validacion_Grupal.txt)
- [Resultados generales](evidencias/Resultados.md)
- [Resultados P03](evidencias/Resultados_P03.md)

Los resultados respaldan los escenarios efectivamente
comprobados y documentados en el proyecto.

## 7. Estado de la defensa

Grabación grupal realizada y publicada mediante el
enlace indicado en la sección 1.

