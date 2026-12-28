"""codigo.py · traduce el SQL del libro (programas, datos, comprobaciones y código dentro del texto) con nombres.txt.

Solo cambia nombres y textos entre comillas; no toca las palabras de SQL, los números ni los comentarios, y vuelve a
alinear las columnas que estaban alineadas. Así cada programa inglés es el español con otros nombres, y se puede comprobar.

    python3 en/codigo.py ARCHIVO [CAPITULO]       escribe la traducción
    from codigo import traduce                    traduce(sql, capitulo, avisa=lista)
"""
import re
import sys
from pathlib import Path

EN = Path(__file__).resolve().parent
TROZO = re.compile(r"(--[^\n]*)|('(?:[^']|'')*')|(\"[^\"\n]*\")|([A-Za-z_áéíóúüñÁÉÍÓÚÜÑ][\wáéíóúüñÁÉÍÓÚÜÑ]*)|(\s+)|(\d+(?:\.\d+)?)|(.)", re.S)
# el alias de una letra o dos de cada tabla
ALIAS = {"alumnos": "s", "notas": "g", "asignaturas": "sub", "grupos": "c", "matriculas": "en", "clases": "co", "horario": "sc",
         "franjas": "sl", "aulas": "r", "fichas": "r", "profesores": "te", "p_alumnos": "s", "p_notas": "g", "p_asignaturas": "sub",
         "p_grupos": "c", "medias": "a", "antes": "b", "despues": "a", "historico": "h", "examenes": "e", "temas": "t", "alumnos_nota": "v", "hoja": "sh"}
AS = re.compile(r"\b(" + "|".join(ALIAS) + r")\s+(?:AS\s+)?([a-z]{1,2}\d?)\b(?!\s*\()(?<!\bon)(?<!\bas)", re.I)


def lee():
    nombres, textos, propios = {}, {}, {}
    for l in (EN / "nombres.txt").read_text(encoding="utf-8").splitlines():
        if not l.strip() or l.startswith("#"):
            continue
        a, b = l.split("⟹")
        if m := re.match(r"\[(\d+)\] (.*)", a):
            propios.setdefault(int(m.group(1)), {})[m.group(2)] = b
        elif a.startswith("'"):
            textos[a] = b
        else:
            nombres[a] = b
    return nombres, textos, propios


NOMBRES, TEXTOS, PROPIOS = lee()
COLA = {"pkey", "fkey", "key", "idx", "check", "not", "null", "tabla", "vista", "id", "seq", "p", "excl"}
MAIL = [("@aula.test", "@school.test"), ("@AULA.test", "@SCHOOL.test"), ("@buzon.test", "@mail.test"), ("@academia.test", "@academy.test"), ("@aula", "@school")]


def alias_de(texto):
    """Los alias de este trozo: {"a": "s", "n": "g"…}. Si una tabla sale con dos alias, se dejan los suyos."""
    por_tabla = {}
    for m in AS.finditer(texto):
        t, a = m.group(1).lower(), m.group(2)
        if a not in ("on", "as", "is", "in", "or", "to", "by"):
            por_tabla.setdefault(t, set()).add(a)
    out = {}
    for t, s in por_tabla.items():
        if len(s) == 1:
            (a,) = s
            if len(a) <= 2 and not a[-1].isdigit():
                out[a] = ALIAS[t]
    if "FROM …" in texto:                          # una consulta cortada con «…» usa los alias de siempre
        out |= {"a": "s", "n": "g"}
    # si dos alias acaban siendo el mismo, el segundo se queda como estaba
    vistos = set()
    for a in list(out):
        if out[a] in vistos:
            del out[a]
        else:
            vistos.add(out[a])
    return out


def partido(w, tabla):
    """notas_alumno_id_fkey → grades_student_id_fkey: nombres que pone PostgreSQL, o hechos de otros."""
    partes, out, i, algo = w.split("_"), [], 0, False
    while i < len(partes):
        for j in range(len(partes), i, -1):
            t = "_".join(partes[i:j])
            if t in tabla:
                out.append(tabla[t]); i = j; algo = True
                break
        else:
            if partes[i] not in COLA and not partes[i].isdigit():
                return None
            out.append({"tabla": "table", "vista": "view"}.get(partes[i], partes[i])); i += 1
    return "_".join(out) if algo else None


def texto(t, tabla, alias, avisa):
    if t in TEXTOS:
        return TEXTOS[t]
    n = re.sub(r"\b([Aa])lumno (?=[\d%_])", lambda m: ("P" if m.group(1) == "A" else "p") + "upil #", t)
    for a, b in MAIL:
        n = re.sub(re.escape(a) + r"(?![\w.])", b, n)
    if n != t:
        return n
    dentro = t[1:-1]
    if re.search(r"\b(SELECT|EXPLAIN|INSERT|UPDATE|DELETE)\b", dentro):
        return "'" + traduce(dentro, None, avisa, tabla, alias) + "'"
    if re.fullmatch(r"[a-z_0-9]+", dentro) and (dentro in tabla or partido(dentro, tabla)):
        return "'" + (tabla.get(dentro) or partido(dentro, tabla)) + "'"
    if avisa is not None and re.search(r"[a-záéíóúñ]{4,}", dentro):
        avisa.append(t)
    return t


def traduce(t, capitulo=None, avisa=None, tabla=None, alias=None, alinea=True):
    if tabla is None:
        tabla = {**NOMBRES, **PROPIOS.get(capitulo, {})}
    # los alias valen dentro de su instrucción: se buscan en cada trozo que acaba en punto y coma
    fuera, tramos, ini = alias or {}, [], 0
    for m in re.finditer(r";[ \t]*(?:--[^\n]*)?(?:\n|$)", t):
        tramos.append((m.end(), {**fuera, **alias_de(t[ini:m.end()])})); ini = m.end()
    tramos.append((len(t) + 1, {**fuera, **alias_de(t[ini:])}))
    piezas, tramo = [], 0
    for m in TROZO.finditer(t):
        while m.start() >= tramos[tramo][0]:
            tramo += 1
        alias = tramos[tramo][1]
        com, cad, com2, nom, esp, num, otro = m.groups()
        s = m.group(0)
        if esp:
            continue
        n = s
        if cad:
            n = texto(s, tabla, alias, avisa)
        elif com2:
            d = s[1:-1]
            if d[1:] == d[1:].lower() and d.lower() in tabla and d != d.lower():
                n = f'"{tabla[d.lower()].capitalize()}"'                # "Notas", con comillas, no es notas
            else:
                n = f'"{tabla.get(d) or partido(d, tabla)}"' if (d in tabla or partido(d, tabla)) else s
        elif nom:
            punto = t[m.end():m.end() + 1] == "."
            if s in alias and (punto or len(s) <= 2):
                n = alias[s]
            elif s in tabla:
                n = tabla[s]
            elif s == s.lower():
                n = partido(s, tabla) or s
            elif s[1:] == s[1:].lower() and s.lower() in tabla:
                n = tabla[s.lower()].capitalize()
        elif com and avisa is not None:
            avisa.append(s)
        piezas.append([m.start(), m.end(), n])
    return coloca(t, piezas, alinea)


def coloca(t, piezas, alinea):
    """Vuelve a escribir el texto. Donde varias líneas seguidas tenían algo en la misma columna, lo siguen teniendo."""
    lineas, ini = [], 0
    for l in t.split("\n"):
        lineas.append((ini, ini + len(l))); ini += len(l) + 1
    por_linea, k = [[] for _ in lineas], 0
    for p in piezas:
        while p[0] > lineas[k][1]:
            k += 1
        por_linea[k].append([p[0] - lineas[k][0], p[1] - lineas[k][0], p[2], None])
    if not alinea:
        return "".join(t[(piezas[i - 1][1] if i else 0):p[0]] + p[2] for i, p in enumerate(piezas)) + (t[piezas[-1][1]:] if piezas else t)
    col = {}
    for i, ps in enumerate(por_linea):
        for j, p in enumerate(ps):
            hueco = p[0] - (ps[j - 1][1] if j else 0)
            col[(i, p[0])] = (j, hueco)
    hecho = set()
    for c in sorted({c for _, c in col}):
        filas = [i for i in range(len(lineas)) if (i, c) in col]
        for i in filas:
            if (i, c) in hecho:
                continue
            j, h = col[(i, c)]
            # las líneas seguidas que tienen algo en esta columna, con un hueco delante
            bloque = []
            if j and h >= 1:
                a = i
                while (a - 1, c) in col and col[(a - 1, c)][0] and col[(a - 1, c)][1] >= 1:
                    a -= 1
                while (a, c) in col and col[(a, c)][0] and col[(a, c)][1] >= 1:
                    bloque.append(a); a += 1
            # una línea con otro margen que solo coincide por casualidad (la de CREATE TABLE …) no cuenta
            margen = {por_linea[b][0][0] for b in bloque if col[(b, c)][1] > 1}
            if any(por_linea[b][0][0] not in margen for b in bloque):
                bloque = [b for b in bloque if por_linea[b][0][0] in margen] if por_linea[i][0][0] in margen else [i]

            def natural(i, j, h):
                ps = por_linea[i]
                return h if not j else ps[j - 1][3] + len(ps[j - 1][2].split("\n")[-1]) + h
            if len(bloque) > 1 and any(col[(b, c)][1] > 1 for b in bloque):
                minimo = min(col[(b, c)][1] for b in bloque)
                donde = max(natural(b, col[(b, c)][0], minimo) for b in bloque)
                for b in bloque:
                    por_linea[b][col[(b, c)][0]][3] = donde; hecho.add((b, c))
            else:
                por_linea[i][j][3] = natural(i, j, h); hecho.add((i, c))
    out = []
    for i, ps in enumerate(por_linea):
        s = ""
        for p in ps:
            s += " " * max(0, p[3] - len(s.split("\n")[-1])) + p[2]
        out.append(s)
    return "\n".join(out)


PROGRAMA = {"filas": "rows", "tabla": "table", "consulta": "query", "cambio": "change", "mira": "look", "dos_a": "two_a", "Notas": "Grades"}


def traduce_programa(t):
    """Un programa de Python o de R (capítulo 24): los mismos nombres, también dentro de los textos con SQL."""
    t = re.sub(r"[A-Za-z_áéíóúñ]\w*", lambda m: PROGRAMA.get(m.group(0)) or NOMBRES.get(m.group(0), m.group(0)), t)
    t = t.replace("Sesión", "Session")
    return re.sub(r"'(?:[^'\n]|'')*'", lambda m: TEXTOS.get(m.group(0), m.group(0)), t.replace("PostgreSQL dice:", "PostgreSQL says:"))


if __name__ == "__main__":
    avisos = []
    f = Path(sys.argv[1])
    cap = int(sys.argv[2]) if len(sys.argv) > 2 else None
    sys.stdout.write(traduce(f.read_text(encoding="utf-8"), cap, avisos))
    for a in avisos:
        print("·", a, file=sys.stderr)
