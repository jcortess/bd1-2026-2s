#!/usr/bin/env python3
"""Convierte las salidas de ejecutar_pruebas_A.sh en evidencias/A_resultados.md.

Uso: python3 resultados_a_md.py <carpeta evidencias/A>   (escribe en stdout)
Lee los CSV de cada guion (tabla resultado_prueba y resumen) y las salidas de
la prueba de concurrencia. No ejecuta SQL: solo da formato a lo observado.
"""
import csv, io, pathlib, re, sys

OUT = pathlib.Path(sys.argv[1])
CONC = OUT.parent / 'concurrencia'
GUIONES = [
    ('A_P01_aceptacion', 'G07-P01 · aceptación (V, I, L y atomicidad)'),
    ('A_integridad', 'Integridad de las 17 relaciones de A'),
    ('A_finanzas_reutilizado', 'Finanzas reutilizadas de Lab03'),
    ('A_permisos', 'Permisos del rol nexo_operador'),
]
CABECERA = 'id_prueba,regla,tipo,accion,esperado,observado,conclusion'


def leer(nombre):
    texto = (OUT / f'{nombre}.csv').read_text(encoding='utf-8')
    filas, resumen = [], None
    if CABECERA in texto:
        bloque = texto.split(CABECERA, 1)[1].split('pruebas,pasan,fallan', 1)
        filas = list(csv.reader(io.StringIO(bloque[0].strip())))
        resumen = bloque[1].strip().splitlines()[0].split(',') if len(bloque) > 1 else None
    errores = [l for l in texto.splitlines() if l.startswith('psql:') and 'ERROR' in l]
    return filas, resumen, errores


def celda(s):
    return s.replace('|', '\\|').replace('\n', ' ')


w = print
w('# Evidencias de pruebas · Persona A\n')
w('Generado por `pruebas/ejecutar_pruebas_A.sh` a partir de lo **observado** en la base. '
  'Salidas completas en `evidencias/A/` y `evidencias/concurrencia/`.\n')
version = (OUT / 'version.txt').read_text().strip() if (OUT / 'version.txt').exists() else 'no registrada'
w(f'Motor: `{version}`\n')
if list((OUT.parent.parent / 'integracion').glob('*_STUB.sql')):
    w('> **Corrida con los stubs de la Persona B** (`integracion/*_STUB.sql`). '
      'Se regenera con `ejecutar_pruebas_A.sh` después de integrar los archivos reales de B.\n')
w('| Guion | Pruebas | Pasan | Fallan |')
w('|---|---|---|---|')
todo = []
for nombre, titulo in GUIONES:
    filas, resumen, errores = leer(nombre)
    todo.append((nombre, titulo, filas, errores))
    p, ok, ko = resumen if resumen else ('—', '—', '—')
    w(f'| `{nombre}.sql` | {p} | {ok} | {ko} |')
w('')
for nombre, titulo, filas, errores in todo:
    w(f'## {titulo}\n')
    if errores:
        w('**Errores fuera de las pruebas:**\n')
        for e in errores:
            w(f'- `{celda(e)}`')
        w('')
    w('| ID | Regla | Tipo | Acción | Esperado | Observado | Resultado |')
    w('|---|---|---|---|---|---|---|')
    for f in filas:
        if len(f) == 7:
            w('| ' + ' | '.join(celda(c) for c in f) + ' |')
    w('')

w('## Concurrencia G07-P01 (dos sesiones psql reales)\n')
w('Escenario: la sesión 1 confirma la versión A con la alternativa 1 y mantiene la transacción '
  'abierta 5 s; durante la pausa, la sesión 2 intenta confirmar la versión B con la alternativa 2 '
  'de la **misma** solicitud.\n')


def hora(archivo, etiqueta):
    t = (CONC / archivo).read_text(encoding='utf-8') if (CONC / archivo).exists() else ''
    m = re.search(etiqueta + r'\s*\n-+\n\s*(\S+)', t)
    return m.group(1) if m else '—', t


s1i, t1 = hora('P01_1_sesion1.txt', 's1_inicio')
s1c, _ = hora('P01_1_sesion1.txt', 's1_commit')
s2i, t2 = hora('P01_2_sesion2.txt', 's2_inicio')
s2f, _ = hora('P01_2_sesion2.txt', 's2_fin')
err = next((l.split('ERROR:', 1)[1].strip() for l in t2.splitlines() if 'ERROR:' in l), 'sin error (¡revisar!)')
w('| Sesión | Inicio | Fin | Resultado |')
w('|---|---|---|---|')
w(f'| 1 | {s1i} | {s1c} (COMMIT) | Evento creado |')
w(f'| 2 | {s2i} | {s2f} | Esperó el bloqueo de la solicitud y terminó con `{celda(err)}` |')
w('')
ver = (CONC / 'P01_3_verificar.txt').read_text(encoding='utf-8') if (CONC / 'P01_3_verificar.txt').exists() else ''
w('Estado final leído en una sesión nueva (`P01_3_verificar.txt`):\n')
w('```')
w(ver.strip())
w('```')
