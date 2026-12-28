"""bloques.py · cada bloque de SQL de los capítulos en inglés es el del español pasado por codigo.py, también los sangrados.
En los {code-block}, que enseñan trozos de los proyectos, los comentarios van traducidos a mano y no se comparan.

    python3 en/comprobaciones/bloques.py [--escribe]      con --escribe, cambia el bloque inglés por el que da codigo.py
"""
import difflib, re, sys
from pathlib import Path

EN = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(EN))
from codigo import traduce  # noqa: E402

RAIZ = EN.parent
BLOQUE = re.compile(r"^( *)(```+)([^\n]*)\n(.*?)^\1\2 *$", re.S | re.M)
AVISO = re.compile(r"-- Sesión ([AB])")
total = mal = 0
es = sorted(p for p in (RAIZ / "capitulos").glob("*.md") if p.name[0].isdigit())
en = sorted(p for p in (EN / "chapters").glob("*.md") if p.name[0].isdigit())
assert [p.name[:2] for p in es] == [p.name[:2] for p in en]
for a, b in zip(es, en):
    x, t = BLOQUE.findall(a.read_text(encoding="utf-8")), b.read_text(encoding="utf-8")
    y = list(BLOQUE.finditer(t))
    if [p[2] for p in x] != [q.group(3) for q in y]:
        print(f"{b.name}: no tiene los mismos bloques que {a.name}"); mal += 1
        continue
    for i, (p, q) in reversed(list(enumerate(zip(x, y), 1))):
        if p[2].strip() == "{code-block} sql":
            total += 1
            junta = lambda s: re.sub(r"\s+", " ", re.sub(r"--[^\n]*", "", s))  # noqa: E731
            u, v = junta(traduce(p[3], int(a.name[:2]))), junta(q.group(4))
            if u != v:
                mal += 1
                print(f"{b.name}, bloque {i} (code-block)\n   hay:  {v}\n   sale: {u}")
            continue
        if p[2].strip() != "sql":
            continue
        total += 1
        n = AVISO.sub(r"-- Session \1", traduce(p[3], int(a.name[:2])))
        if n != q.group(4):
            mal += 1
            print(f"{b.name}, bloque {i}")
            print("\n".join("   " + l for l in difflib.unified_diff(q.group(4).split("\n"), n.split("\n"), "hay", "sale", lineterm="", n=0) if l[:3] not in ("---", "+++")))
            if "--escribe" in sys.argv:
                t = t[:q.start(4)] + n + t[q.end(4):]
    if "--escribe" in sys.argv:
        b.write_text(t, encoding="utf-8")
print(f"{total} bloques de SQL, {mal} distintos")
sys.exit(1 if mal else 0)
