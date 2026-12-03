# Grupo 04 - Alquileres El Roble: segunda entrega (IC-4301)

Implementacion en PostgreSQL del modelo relacional de 29 relaciones del Proyecto 1 y de los tres procesos evaluados: G04-P01 (reservar cantidades), G04-P02 (formalizar contrato y asignar unidades) y G04-P03 (devoluciones, incidencias, cargos y cierre).

## Requisitos

- PostgreSQL 17 y el cliente `psql`.
- Una base de datos NUEVA y vacia, con un rol propietario sin superusuario.
- Todos los datos son ficticios.

## Ejecucion con Docker

Este paquete contiene la base de datos; no incluye una aplicacion web. Desde
`final-project/grupo-04/`, se puede levantar PostgreSQL 17 con Docker Compose:

```
docker compose up -d
docker compose ps
```

En el primer arranque, Compose crea la base `alquileres` y el rol propietario
`grupo04` (sin superusuario), y ejecuta en orden los seis scripts de `sql/`.
Espera a que el servicio aparezca como `healthy`. La base queda persistida en
el volumen `grupo04_postgres_data`; los siguientes arranques no vuelven a
ejecutar los scripts de inicializacion. El chequeo `healthy` valida que se pueda
conectar a `alquileres` con el rol `grupo04`, no solo que el servidor responda.

Para comprobar la conexion:

```
docker compose exec postgres psql -X -U grupo04 -d alquileres -c "SELECT version();"
```

Las contrasenas predeterminadas son solo para desarrollo local. Se pueden
reemplazar definiendo `POSTGRES_PASSWORD` y `APP_DB_PASSWORD` en el entorno
antes de ejecutar Compose; no se deben exponer estos valores en un servidor
publico. El puerto se publica solo en `localhost`.

Los guiones secuenciales se pueden ejecutar dentro del contenedor, por ejemplo:

```
docker compose exec -T postgres psql -X -v ON_ERROR_STOP=1 -U grupo04 -d alquileres -f /grupo04-pruebas/05_pruebas_p01.sql
```

Los guiones de concurrencia requieren dos sesiones `psql`; abre dos terminales
y ejecuta en cada una `docker compose exec postgres psql -X -U grupo04 -d alquileres`,
luego sigue los pasos T0, T1, ... del guion correspondiente.

Para volver a inicializar desde cero despues de un error en la inicializacion,
primero detén los servicios y elimina el volumen con `docker compose down -v`,
y luego ejecuta `docker compose up -d` otra vez. **Esto elimina los datos de
esa base local. Revisa `docker compose logs postgres` primero; si un script de
inicio falla, reiniciar sin eliminar el volumen no lo vuelve a ejecutar.

## Orden de ejecucion

Desde `final-project/grupo-04/`, con una base nueva `<base>`:

```
psql -X -v ON_ERROR_STOP=1 -d <base> -f sql/01_esquema.sql
psql -X -v ON_ERROR_STOP=1 -d <base> -f sql/02_datos.sql
psql -X -v ON_ERROR_STOP=1 -d <base> -f sql/03_rutinas_autorizacion.sql
psql -X -v ON_ERROR_STOP=1 -d <base> -f sql/04_rutinas_p01.sql
psql -X -v ON_ERROR_STOP=1 -d <base> -f sql/05_rutinas_p02.sql
psql -X -v ON_ERROR_STOP=1 -d <base> -f sql/06_rutinas_p03.sql
```

Cada script es una sola transaccion (`BEGIN`/`COMMIT`). Si uno falla, no deja objetos a medias: se corrige y se vuelve a ejecutar sobre una base nueva, porque los scripts no eliminan ni reutilizan objetos existentes.

## Pruebas

| Archivo | Proceso | Tipo | Efecto sobre los datos |
|---|---|---|---|
| `pruebas/05_pruebas_p01.sql` | G04-P01 | Secuencial (V, I, L) | `ROLLBACK`: repetible |
| `pruebas/06_concurrencia_p01.sql` | G04-P01 | Dos sesiones `psql` | Confirma datos |
| `pruebas/07_pruebas_p02.sql` | G04-P02 | Secuencial (V, I, L) | `ROLLBACK`: repetible |
| `pruebas/08_concurrencia_p02.sql` | G04-P02 | Dos sesiones `psql` | Confirma datos |
| `pruebas/09_pruebas_p03.sql` | G04-P03 | Secuencial (V, I, L) | `ROLLBACK`: repetible |
| `pruebas/10_concurrencia_p03.sql` | G04-P03 | Dos sesiones `psql` | Confirma datos |
| `pruebas/11_consultas.sql` | Apoyo | Consultas sobre datos persistidos | Solo lectura |

- Los guiones secuenciales calculan los valores esperados a mano antes de ejecutar y se detienen con `FALLO` si el valor observado o el SQLSTATE difieren.
- Los guiones de concurrencia indican paso a paso (T0, T1, ...) que sesion ejecuta cada sentencia y cual es el resultado esperado. Terminan con lecturas desde una sesion nueva para comprobar lo persistido.
- Los tres guiones de concurrencia no comparten datos entre si; cada uno puede ejecutarse una vez en la misma base. Para repetir alguno hay que recrear la base.

## Estructura

```
final-project/grupo-04/
  README.md
  docs/Control_de_Cambios.md   Reutilizaciones, supuestos y pendientes
  docs/Procesos_Negocio.md     Operaciones: entradas, efectos, rechazos y concurrencia
  sql/                         Esquema, datos y rutinas
  pruebas/                     Pruebas y consultas
```

## Estado de verificacion

- `01_esquema.sql` y `02_datos.sql` se probaron en SQLite con claves foraneas activas.
- Las rutinas (`03` a `06`) y todas las pruebas **aun no se han ejecutado en PostgreSQL**. Este documento se actualizara con los resultados observados y las correcciones realizadas.
- Los guiones de pruebas contienen valores esperados calculados a mano, no resultados observados.

## Rutas de escritura

Las garantias de las reglas entre tablas (capacidad, doble asignacion, accesorios obligatorios, cierre de contrato) las ofrecen las rutinas descritas en `docs/Procesos_Negocio.md`. Una escritura directa con `INSERT` o `UPDATE` puede eludir parte de ellas. En un despliegue se otorga `EXECUTE` sobre las rutinas y se revocan los permisos directos al rol de operacion; este proyecto no define roles de aplicacion. Ver `docs/Control_de_Cambios.md`.
