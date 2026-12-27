"""datos.py · lo grabado en inglés, frente a lo grabado en español: los mismos programas con otros nombres dan lo mismo.

    python3 en/comprobaciones/datos.py [-v]

De cada traza: el programa inglés es el español pasado por codigo.py (sin contar espacios ni comentarios), y las dos tienen los mismos
pasos, etapas, columnas, filas, tipos y errores. Las filas se comparan sin mirar el orden: «Física» va antes que «Matemáticas» y «Physics»
va después de «Math». Si el orden cambia, se dice (·), porque el texto del capítulo tiene que contarlo como sale en inglés.
"""
import json, re, sys
from collections import Counter
from pathlib import Path

EN = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(EN))
from codigo import TEXTOS, traduce  # noqa: E402

RAIZ = EN.parent
CAP = {p.name[:2]: p.stem for p in (EN / "chapters").glob("[0-9]*.md")}
V = "-v" in sys.argv
PALABRAS = {a[1:-1]: b[1:-1] for a, b in TEXTOS.items() if re.fullmatch(r"'[^\W\d_]+'", a)}
PALABRAS |= {"lunes": "Monday", "martes": "Tuesday", "miércoles": "Wednesday", "jueves": "Thursday", "viernes": "Friday"}
DOMINIOS = {"aula.test": "school.test", "buzon.test": "mail.test", "aula": "school"}
EXPLICADAS = {}
f = EN / "diferencias.txt"
if f.exists():
    for l in f.read_text(encoding="utf-8").split("\n"):
        x = [y.strip() for y in l.split("|")]
        if len(x) >= 3 and x[1] == "datos":
            EXPLICADAS[x[0]] = x[2]


def junto(s):
    s = re.sub(r"--[^\n]*", "", s)
    return re.sub(r"\s+", " ", s).strip()


def valor(v, cap):
    if not isinstance(v, str):
        return v
    if v in DOMINIOS or v in PALABRAS:
        return DOMINIOS.get(v) or PALABRAS[v]
    t = traduce("'" + v.replace("'", "''") + "'", cap, alinea=False)[1:-1].replace("''", "'")
    if t == v:                                    # un texto hecho de otros: «Fracciones → Ecuaciones», «Física 2A», «lunes», «Alumno 0007»
        t = re.sub(r"[^\W\d_]+", lambda m: PALABRAS.get(m.group(0), m.group(0)), re.sub(r"^Alumno (?=\d)", "Pupil #", v))
    return t


def numeros(s):
    return Counter(re.findall(r"\d+(?:\.\d+)?", s or ""))


def compara(a, b, cap):
    mal, orden = [], []
    if len(a["pasos"]) != len(b["pasos"]):
        return ["número de pasos"], []
    for i, (p, q) in enumerate(zip(a["pasos"], b["pasos"]), 1):
        if numeros(p.get("salida")) != numeros(q.get("salida")):
            mal.append(f"paso {i}: cifras de la salida")
        elif len((p.get("salida") or "").split("\n")) != len((q.get("salida") or "").split("\n")):
            mal.append(f"paso {i}: líneas de la salida")
        if bool(p.get("error")) != bool(q.get("error")):
            mal.append(f"paso {i}: error")
        ea, eb = p.get("etapas") or [], q.get("etapas") or []
        if [e.get("etapa") for e in ea] != [e.get("etapa") for e in eb]:
            mal.append(f"paso {i}: etapas")
            continue
        for e, g in zip(ea, eb):
            if [c["tipo"] for c in e.get("columnas", [])] != [c["tipo"] for c in g.get("columnas", [])]:
                mal.append(f"paso {i}, {e['etapa']}: tipos de columna")
            # el número de grupo, de partición o de fila sigue el orden de los nombres, que cambia con el idioma
            deja = [k for k, c in enumerate(e.get("columnas", [])) if not c["nombre"].startswith("__")]
            fa = [tuple(valor(x[k], cap) for k in deja) for x in e.get("filas", [])]
            fb = [tuple(x[k] for k in deja) for x in g.get("filas", [])]
            if e.get("total") != g.get("total") or len(fa) != len(fb):
                mal.append(f"paso {i}, {e['etapa']}: número de filas")
            elif Counter(fa) != Counter(fb):
                sin = lambda t: Counter(tuple(v if v is None or not re.search(r"[^\W\d_]{2}", v) else "" for v in x) for x in t)
                mal.append(f"paso {i}, {e['etapa']}: " + ("filas" if sin(fa) != sin(fb) else "textos"))
            elif fa != fb:
                orden.append(f"paso {i}, {e['etapa']}")
    return mal, orden


malos = n = 0
for f in sorted((RAIZ / "datos" / "trazas").glob("*.json")):
    cap, k = f.name[:2], f.stem.rsplit("-", 1)[1]
    g = EN / "datos" / "trazas" / f"{CAP[cap]}-{k}.json"
    n += 1
    if not g.exists():
        print(f"✗ {g.name}: no está"); malos += 1; continue
    a, b = json.loads(f.read_text(encoding="utf-8")), json.loads(g.read_text(encoding="utf-8"))
    mal, orden = compara(a, b, int(cap))
    if a.get("lenguaje") is None and junto(traduce(a["codigo"], int(cap))) != junto(b["codigo"]):
        mal.insert(0, "programa")
        if V:
            print("   es:", junto(traduce(a["codigo"], int(cap)))[:900], "\n   en:", junto(b["codigo"])[:900])
    if mal and g.name in EXPLICADAS:
        print(f"· {g.name}: {'; '.join(mal)} — {EXPLICADAS[g.name]}")
    elif mal:
        malos += 1
        print(f"✗ {g.name}: {'; '.join(mal[:6])}")
    if orden:
        print(f"· {g.name}: otro orden en {', '.join(orden)}")
print(f"{n} grabaciones; {malos} diferencias sin explicar")
raise SystemExit(1 if malos else 0)
