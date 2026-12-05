#!/usr/bin/env python3
"""Convierte las salidas de ejecutar_pruebas_B.sh en evidencias/B_resultados.md.

Uso: python3 resultados_b_md.py <carpeta evidencias/B>   (escribe en stdout)
Mismo formato que resultados_a_md.py: solo da formato a lo observado.
"""
import csv, io, pathlib, re, sys

OUT = pathlib.Path(sys.argv[1])
CONC = OUT.parent / 'concurrencia'
GUIONES = [
    ('B_integridad_catalogo', 'Integridad del catálogo (7 relaciones)'),
    ('B_integridad_operativa', 'Integridad de la planificación operativa (6 relaciones)'),
    ('B_integridad_complemento', 'Integridad complementaria (categorías sin evidencia propia)'),
    ('B_P02_aceptacion', 'G07-P02 · aceptación (V, I, L y atomicidad)'),
    ('B_P03_aceptacion', 'G07-P03 · aceptación (V, I, L y atomicidad)'),
    ('B_permisos', 'Permisos del rol nexo_operador (operaciones de B)'),
]
ESCENARIOS = [
    ('P02', 'Dos sesiones comprometen el mismo espacio y el mismo recurso. La sesión 1 reserva y '
            'confirma la Sala A y la consola, y retiene la transacción 5 s; la sesión 2 pide el '
            'espacio completo y la misma consola en un periodo que se traslapa.',
     ['P02_1_sesion1.txt', 'P02_2_sesion2.txt'], 'P02_3_verificar.txt'),
    ('P03', 'Tres sesiones. La sesión 1 asigna a una persona y cambia el horario de una actividad, '
            'y retiene la transacción; la sesión 2 asigna a la misma persona en otro evento con '
            'periodo traslapado; la sesión 3 intenta cambiar la misma actividad partiendo de la '
            'versión anterior.',
     ['P03_1_sesion1.txt', 'P03_2_sesion2.txt', 'P03_3_sesion3.txt'], 'P03_4_verificar.txt'),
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
w('# Evidencias de pruebas · Persona B\n')
w('Generado por `pruebas/ejecutar_pruebas_B.sh` a partir de lo **observado** en la base. '
  'Salidas completas en `evidencias/B/` y `evidencias/concurrencia/`.\n')
version = (OUT / 'version.txt').read_text().strip() if (OUT / 'version.txt').exists() else 'no registrada'
w(f'Motor: `{version}`\n')
w('| Guion | Pruebas | Pasan | Fallan |')
w('|---|---|---|---|')
todo = []
for nombre, titulo in GUIONES:
    filas, resumen, errores = leer(nombre)
    todo.append((nombre, titulo, filas, errores))
    p, ok, ko = resumen if resumen else ('—', '—', '—')
    w(f'| `{nombre}.sql` | {p} | {ok} | {ko} |')
w('')
w('Los rechazos esperados se registran dentro de cada guion como pruebas; las líneas `ERROR` que '
  'aparecen abajo serían errores **fuera** de las pruebas.\n')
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

for clave, descripcion, sesiones, verificar in ESCENARIOS:
    w(f'## Concurrencia G07-{clave} (sesiones psql reales)\n')
    w(descripcion + '\n')
    w('| Sesión | Marcas de tiempo | Resultado |')
    w('|---|---|---|')
    for archivo in sesiones:
        ruta = CONC / archivo
        t = ruta.read_text(encoding='utf-8') if ruta.exists() else ''
        marcas = re.findall(r'^\s*(s\d_\w+)\s*\n-+\n\s*(\S+)', t, re.M)
        errs = [l.split('ERROR:', 1)[1].strip() for l in t.splitlines() if 'ERROR:' in l]
        resultado = ' · '.join(f'`{celda(e)}`' for e in errs) if errs else ('COMMIT' if 'COMMIT' in t else 'sin error')
        w(f'| {archivo.split("_")[1]} | {", ".join(f"{k} {v}" for k, v in marcas)} | {resultado} |')
    w('')
    v = (CONC / verificar).read_text(encoding='utf-8') if (CONC / verificar).exists() else ''
    w(f'Estado final leído en una sesión nueva (`{verificar}`):\n')
    w('```')
    w(v.strip())
    w('```\n')
