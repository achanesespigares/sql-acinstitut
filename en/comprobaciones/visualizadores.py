"""visualizadores.py · los visualizadores de cada capítulo en inglés dicen lo mismo, y en los mismos pasos, que los del original.

    python3 en/comprobaciones/visualizadores.py

Mismo visualizador, mismas opciones, las mismas notas en las mismas líneas (o el mismo número de ellas) y los mismos
trozos en `código`. Los nombres de variables y de archivos cambian, así que se cuentan. Además, cada archivo de datos existe.
"""
import json, re, sys
from pathlib import Path
RAIZ = Path(__file__).resolve().parents[2]
ES, EN = RAIZ / "capitulos", RAIZ / "en" / "chapters"
CLAVES = {}


def saca(t):
    t = re.sub(r"^````.*?^````\s*$", "", t, flags=re.S | re.M)                    # el ejemplo de cómo se escribe uno
    return [(Path(m[1]).name, json.loads(m[2])) for m in re.finditer(r"^```\{anywidget\} (\S+)\n(.*?)^```\s*$", t, re.S | re.M)]


def compara(a, b, donde):
    if type(a) is not type(b):
        return [f"{donde}: {type(a).__name__} / {type(b).__name__}"]
    if isinstance(a, dict):
        ka, kb = [CLAVES.get(k, k) for k in a], list(b)
        if sorted(ka) != sorted(kb):
            return [f"{donde}: solo en español {sorted(set(ka) - set(kb))}, solo en inglés {sorted(set(kb) - set(ka))}"]
        return [x for k, v in a.items() for x in compara(v, b[CLAVES.get(k, k)], f"{donde}.{k}")]
    if isinstance(a, list):
        if len(a) != len(b):
            return [f"{donde}: {len(a)} / {len(b)} elementos"]
        return [x for i, (v, w) in enumerate(zip(a, b)) for x in compara(v, w, f"{donde}[{i}]")]
    if isinstance(a, str):
        return [f"{donde}: {a.count(c)} / {b.count(c)} «{c}»\n      {a}\n      {b}" for c in ("`", "**") if a.count(c) != b.count(c)]
    return [] if a == b else [f"{donde}: {a} / {b}"]


mal = n = 0
for q in sorted(EN.glob("*.md")):
    p = next(ES.glob(q.name[:3] + "*"))
    a, b = saca(p.read_text(encoding="utf-8")), saca(q.read_text(encoding="utf-8"))
    fallos = [] if [x for x, _ in a] == [x for x, _ in b] else [f"visualizadores: {[x for x, _ in a]} / {[x for x, _ in b]}"]
    for i, ((w, x), (_, y)) in enumerate(zip(a, b), 1):
        n += 1
        fallos += compara({k: v for k, v in x.items() if k not in ("archivo", "ruta")}, {k: v for k, v in y.items() if k not in ("archivo", "ruta")}, f"{i} {w}")
        if "archivo" in y and not (RAIZ / "en" / y["archivo"]).exists():
            fallos.append(f"no existe {y['archivo']}")
    print(("✗ " if fallos else "✓ ") + q.name + "".join("\n    " + f for f in fallos)); mal += bool(fallos)
print(n, "visualizadores comparados")
sys.exit(bool(mal))
