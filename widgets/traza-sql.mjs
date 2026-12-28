// traza-sql.mjs · el visualizador de SQL (AC Institut · anywidget)
// Enseña una consulta etapa a etapa, en el orden en que PostgreSQL la hace de verdad: FROM, WHERE,
// GROUP BY, HAVING, SELECT, DISTINCT, ORDER BY, LIMIT. En cada etapa, la tabla que hay en ese momento,
// con el nombre y el tipo de cada columna. Al final, lo que escribe psql.
// Todo lo que se ve sale de datos/trazas/NOMBRE.json, que escribe herramientas/trazar.py con
// PostgreSQL: el visualizador no calcula nada, solo lo cuenta.
const ESTILOS = `
.tq{ --acento:#7A1F36; --suave:#F6F0EE; --oscuro:#5A1628; --banda:#6B6B6B; --filete:#9A9A9A; --fila:#D4D4D4;
  --fondo:#F4F4F4; --sub:#333; --tinta:#111; --si:#2D5A48; --sisuave:#E6EFEA;
  --titulo:"Montserrat","Helvetica Neue",Arial,sans-serif; --texto:"Arimo","Liberation Sans",Arial,sans-serif;
  --mono:"IBM Plex Mono",ui-monospace,Menlo,monospace;
  font:400 15px/1.55 var(--texto); color:var(--tinta); background:#fff; display:flex; flex-direction:column; gap:16px;
  padding:16px; border:1px solid var(--fila); border-radius:10px; margin:1.25rem 0; }
.tq *{ box-sizing:border-box; min-width:0; }
.tq p{ margin:0; }
.tq-cab{ display:flex; justify-content:space-between; align-items:baseline; gap:10px; flex-wrap:wrap; }
.tq-tit{ font:700 18px/1.2 var(--titulo); }
.tq-etq{ font:600 10.5px/1 var(--titulo); letter-spacing:.1em; text-transform:uppercase; color:var(--acento);
  border:1.5px solid var(--acento); border-radius:6px; padding:5px 8px; }
.tq-idea{ border-left:4px solid var(--acento); padding:2px 0 2px 12px; color:var(--sub); }
.tq-caja{ border:2px solid var(--tinta); background:#fff; }
.tq-barra{ background:var(--acento); color:#fff; padding:6px 12px; font:600 10.5px/1.2 var(--titulo); letter-spacing:.12em;
  text-transform:uppercase; display:flex; justify-content:space-between; gap:2px 8px; flex-wrap:wrap; }
.tq-barra > *{ white-space:nowrap; }
.tq-barra .tq-tabla-tit{ white-space:normal; }
.tq-barra.negro{ background:var(--tinta); }
pre.tq-codigo{ margin:0; font:400 14px/1.85 var(--mono); overflow-x:auto; background:var(--fondo); padding:6px 0; border:0; }
.tq .ln{ display:flex; align-items:center; white-space:pre; padding-right:12px; border-left:4px solid transparent; min-width:max-content; }
.tq .ln .fl{ width:20px; flex:none; text-align:center; font-size:11px; color:transparent; }
.tq .ln .no{ width:2.4ch; flex:none; text-align:right; color:var(--filete); margin-right:12px; }
.tq .ln.activa{ border-left-color:var(--acento); }
.tq .ln.activa .fl{ color:var(--acento); }
.tq .ln.error{ background:#F3E3E6; }
.tq .marca{ background:#F2DDE2; box-shadow:0 0 0 2px #F2DDE2; border-radius:2px; }
.tq .marca .kw{ color:var(--oscuro); }
.tq .kw{ color:var(--acento); font-weight:600; } .tq .str{ color:#4A5A2A; } .tq .num{ color:#1E4A6B; } .tq .com{ color:var(--filete); font-style:italic; }
.tq-tubo{ display:flex; flex-wrap:wrap; gap:6px; align-items:center; }
.tq-tubo .et{ font:600 12px/1 var(--mono); padding:7px 9px; border:1.5px solid var(--fila); border-radius:6px; color:var(--banda); background:#fff; }
.tq-tubo .et.hecha{ border-color:var(--acento); color:var(--acento); }
.tq-tubo .et.ahora{ background:var(--acento); border-color:var(--acento); color:#fff; }
.tq-tubo .et.falla{ background:#F3E3E6; border-color:var(--acento); color:var(--acento); text-decoration:line-through; }
.tq-tubo .fle{ color:var(--filete); font-size:12px; }
.tq-tabla-env{ overflow-x:auto; max-height:420px; overflow-y:auto; }
.tq table{ border-collapse:collapse; font:500 13.5px/1.3 var(--mono); width:max-content; min-width:100%; }
.tq th{ position:sticky; top:0; background:#fff; text-align:left; padding:6px 10px 5px; border-bottom:2px solid var(--tinta); vertical-align:bottom; }
.tq th .nc{ display:block; font:700 13.5px/1.2 var(--mono); }
.tq th .tc{ display:block; font:500 10.5px/1.2 var(--titulo); letter-spacing:.04em; color:var(--acento); margin-top:3px; }
.tq td{ padding:5px 10px; border-bottom:1px solid var(--fila); white-space:pre; }
.tq td.n{ text-align:right; }
.tq td .vacio{ font:500 12px/1 var(--mono); color:var(--banda); }
.tq td .nulo{ font:600 10.5px/1 var(--titulo); letter-spacing:.06em; color:var(--banda); border:1px dashed var(--filete); border-radius:3px; padding:2px 4px; }
.tq tr.fuera td{ color:#AAA; text-decoration:line-through; text-decoration-color:#CCC; }
.tq tr.fuera td .ver{ text-decoration:none; }
.tq tr.fuera td.gr{ text-decoration:none; color:var(--acento); }
.tq td.vd{ white-space:nowrap; }
.tq .ver{ display:inline-block; font:700 11px/1 var(--titulo); padding:4px 6px; border-radius:4px; }
.tq .ver.t{ background:var(--sisuave); color:var(--si); }
.tq .ver.f{ background:#F3E3E6; color:var(--acento); }
.tq .ver.u{ background:var(--fondo); color:var(--banda); border:1px dashed var(--filete); }
.tq tr.g1 td{ background:#fff; } .tq tr.g2 td{ background:#FAF6F4; }
.tq tr.ini td{ border-top:2px solid var(--acento); }
.tq tr.toca td{ background:#F2DDE2; }
.tq tr.sola td{ background:#FBF0D5; }
.tq tr.sola td:first-child{ box-shadow:inset 4px 0 0 #B8862B; }
.tq tr.nueva td{ background:var(--sisuave); }
.tq td.cambia{ background:#CFE3D8 !important; font-weight:700; color:var(--si); }
.tq tbody tr.clic{ cursor:pointer; }
.tq tr.marco td{ background:#F2DDE2; }
.tq tr.elegida td{ background:#E6BCC7; font-weight:700; }
.tq tr.elegida td:first-child{ box-shadow:inset 4px 0 0 var(--acento); }
.tq td.fv{ color:var(--oscuro); font-weight:700; }
.tq td.gr{ font:700 11px/1 var(--titulo); color:var(--acento); white-space:nowrap; }
.tq-pie{ font:500 12px/1.3 var(--texto); color:var(--banda); padding:6px 12px 8px; }
.tq-narr{ min-height:4.4em; padding:10px 12px; background:var(--suave); border-left:4px solid var(--acento); }
.tq-narr code{ font:500 13px/1 var(--mono); background:#fff; padding:2px 5px; border-radius:4px; }
.tq-narr.error{ background:#F3E3E6; }
pre.tq-psql{ margin:0; padding:10px 12px; font:400 13px/1.35 var(--mono); background:#1B1B1B; color:#EDEDED; overflow-x:auto; min-height:3em; white-space:pre; }
pre.tq-psql .err{ color:#F2A7B6; }
pre.tq-psql .prompt{ color:#9A9A9A; }
.tq-mandos{ display:flex; gap:8px; flex-wrap:wrap; align-items:center; }
.tq-mandos button{ font:600 14px/1 var(--titulo); min-height:40px; padding:0 14px; border:2px solid var(--tinta); background:#fff; color:var(--tinta); border-radius:6px; cursor:pointer; }
.tq-mandos button.pri{ background:var(--acento); border-color:var(--acento); color:#fff; }
.tq-mandos button:disabled{ opacity:.4; cursor:default; }
.tq-mandos button:focus-visible{ outline:3px solid var(--acento); outline-offset:2px; }
.tq-cuenta{ font:500 12.5px/1 var(--mono); color:var(--banda); margin-left:auto; }
.tq-vacio{ font-size:14px; color:var(--banda); font-style:italic; padding:12px; }
`;

const PLANTILLA = `
<div class="tq-cab"><p class="tq-tit"></p><span class="tq-etq"></span></div>
<p class="tq-idea"></p>
<div class="tq-caja"><div class="tq-barra"><span>Programa</span><span class="tq-donde"></span></div><pre class="tq-codigo"></pre></div>
<div class="tq-tubo" aria-label="Etapas de la consulta"></div>
<div class="tq-caja tq-bloque-tabla"><div class="tq-barra negro"><span class="tq-tabla-tit">Tabla</span><span class="tq-tabla-tam"></span></div>
  <div class="tq-tabla-env"></div><p class="tq-pie"></p></div>
<p class="tq-narr" aria-live="polite"></p>
<div class="tq-caja"><div class="tq-barra negro"><span>Ventana de psql</span><span>lo que escribe PostgreSQL</span></div><pre class="tq-psql"></pre></div>
<div class="tq-mandos"><button class="atras" aria-label="Paso atrás">◀</button><button class="pri paso">Paso ▶</button>
  <button class="repro">Reproducir</button><button class="reini">Reiniciar</button><span class="tq-cuenta"></span></div>
`;

const PALABRAS = new Set(("select from where group by having order limit offset distinct as and or not null is in between like ilike " +
  "join left right full inner outer cross on using union intersect except all case when then else end asc desc nulls first last " +
  "insert into values update set delete create table primary key references unique check default drop alter add column " +
  "with recursive over partition window filter true false exists any some cast integer text numeric boolean date varchar " +
  "begin commit rollback index explain analyze view function returns language " +
  "replace option rename to return atomic immutable stable volatile strict materialized refresh cascade do assert raise exception declare constraint").split(" "));
// palabras que también son nombres de funciones (replace(…)): solo son palabras clave si no van seguidas de un paréntesis
const SI_NO_FUNCION = new Set(["replace"]);

const esc = s => String(s).replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));

// el coloreado de una línea de SQL, carácter a carácter (para poder marcar trozos dentro)
function clases(texto) {
  const out = new Array(texto.length).fill("");
  const re = /(--[^\n]*)|('(?:[^']|'')*')|(\b\d+(?:\.\d+)?\b)|([A-Za-z_][A-Za-z_0-9]*)/g;
  let m;
  while ((m = re.exec(texto))) {
    let c = "";
    if (m[1]) c = "com"; else if (m[2]) c = "str"; else if (m[3]) c = "num";
    else if (PALABRAS.has(m[4].toLowerCase()) && !(SI_NO_FUNCION.has(m[4].toLowerCase()) && /^\s*\(/.test(texto.slice(m.index + m[0].length)))) c = "kw";
    if (c) for (let i = m.index; i < m.index + m[0].length; i++) out[i] = c;
  }
  return out;
}

const NOMBRES = { "SUBCONSULTA": "subconsulta", "FROM": "FROM", "JOIN": "JOIN", "ON": "ON", "WHERE": "WHERE", "GROUP BY": "GROUP BY", "HAVING": "HAVING", "SELECT": "SELECT",
  "DISTINCT": "DISTINCT", "ORDER BY": "ORDER BY", "LIMIT": "LIMIT" };
// dónde está en el texto lo que hace cada etapa
const TRAMO = { "FROM": ["FROM"], "WHERE": ["WHERE"], "GROUP BY": ["GROUP BY"], "HAVING": ["HAVING"], "SELECT": ["SELECT"],
  "DISTINCT": ["SELECT"], "ORDER BY": ["ORDER BY"], "LIMIT": ["LIMIT", "OFFSET"] };
// el nombre corto de lo que se junta: la tabla sin su alias, o el alias de una lista VALUES o una subconsulta
// el nombre de una etapa en el tubo: las de UNION, INTERSECT y EXCEPT llevan su número o su operación
const nombreEtapa = e => e.etapa === "JOIN" ? "JOIN " + nombreTabla(e.tabla) : e.etapa === "CONSULTA" ? "consulta " + e.rama :
  e.etapa === "CONJUNTO" ? e.op : e.etapa === "RESULTADO" ? "resultado" : e.etapa === "WITH" ? "WITH " + e.nombre :
  e.etapa === "VUELTA" ? "vuelta " + e.vuelta : e.etapa === "VENTANA" ? (e.ventanas > 1 ? "ventana " + e.ventana : "ventana") : e.etapa === "DISTINCT" && e.en ? "DISTINCT ON" : (NOMBRES[e.etapa] || e.etapa);
const nombreTabla = s => s.startsWith("(") ? ((s.match(/\)\s+AS\s+(\w+)/i) || [])[1] || "subconsulta") : s.split(" ")[0];
const NUMERICOS = /^(integer|bigint|smallint|numeric|real|double precision)/;

// los números grandes, con espacio entre los millares, como en el texto (20 000)
const num = n => typeof n === "number" && n >= 10000 ? String(n).replace(/\B(?=(\d{3})+(?!\d))/g, "\u202f") : String(n);
const filas = n => num(n) + (n === 1 ? " fila" : " filas");
const cols = n => n + (n === 1 ? " columna" : " columnas");
const quedan = n => (n === 1 ? "Queda " : "Quedan ") + filas(n);
const enLista = xs => xs.length < 3 ? xs.join(" y ") : xs.slice(0, -1).join(", ") + " y " + xs[xs.length - 1];

function render({ model, el }) {
  const C = model.get("config") || {};
  const archivo = model.get("archivo");
  if (!archivo) { el.textContent = "Falta la traza: ejecuta herramientas/trazar.py sobre este programa."; return; }
  el.innerHTML = '<p style="font:500 13px/1.4 sans-serif;color:#6B6B6B;margin:0;padding:12px 0">Cargando el visualizador…</p>';
  return fetch(new URL("../" + archivo, import.meta.url))
    .then(r => { if (!r.ok) throw new Error(r.status); return r.json(); })
    .then(t => { el.innerHTML = ""; dibuja(el, C, t); })
    .catch(() => { el.textContent = "No se ha podido cargar el visualizador (" + archivo + ")."; });
}

function dibuja(el, C, D) {
  el.innerHTML = "<style>" + ESTILOS + '</style><div class="tq">' + PLANTILLA + "</div>";
  const q = s => el.querySelector(s);
  const T = D.codigo.replace(/\n$/, "");
  const colTexto = clases(T);
  const lineaDe = pos => T.slice(0, pos).split("\n").length;

  // los pasos: cada etapa de cada SELECT es un paso; las demás instrucciones, uno cada una
  const pasos = [];
  D.pasos.forEach((p, i) => {
    if (p.tipo === "select") {
      p.etapas.forEach((e, j) => pasos.push({ p, i, e, j, ultima: j === p.etapas.length - 1 && !p.error }));
      if (p.error) pasos.push({ p, i, error: true });
    } else if (p.antes && (p.tipo === "update" || p.tipo === "delete")) {
      // primero, las filas que cumplen el WHERE; después, la tabla cambiada
      pasos.push({ p, i, fase: "antes" });
      pasos.push({ p, i, fase: "despues", ultima: !p.error, error: !!p.error });
    } else pasos.push({ p, i, fase: "despues", ultima: !p.error, error: !!p.error });
  });

  q(".tq-tit").textContent = C.titulo || "";
  q(".tq-etq").textContent = C.etiqueta || "";
  q(".tq-idea").textContent = C.idea || "";
  if (!C.idea) q(".tq-idea").style.display = "none";
  let k = -1, timer = null;
  let elegida = null, etapaVentana = null;     // la fila de la ventana que se está mirando
  const colDe = (e, n) => e.columnas.findIndex(c => c.nombre === n);
  // la fila que se elige al llegar a una ventana: una cuya ventana enseñe algo
  function primeraElegida(e) {
    const iR = colDe(e, "__rn"), iH = colDe(e, "__hasta");
    if (e.tipo === "desplaza") return Math.min(1, e.filas.length - 1);
    if (e.tipo === "marco") {
      const i = e.filas.findIndex(f => Number(f[iH]) > Number(f[iR]));
      return i >= 0 && !e.marco ? i : Math.min(2, e.filas.length - 1);
    }
    return 0;
  }
  // qué filas forman la ventana de la fila elegida, contado en palabras
  function cuentaVentana(e, i) {
    const f = e.filas[i]; if (!f) return "";
    const iP = colDe(e, "__particion"), iR = colDe(e, "__rn"), iD = colDe(e, "__desde"), iH = colDe(e, "__hasta");
    const vis = e.columnas.map((c, j) => ({ ...c, j })).filter(c => !c.nombre.startsWith("__"));
    const cq = vis.find(c => c.nombre === "nombre") || vis[0];
    const valor = g => g[cq.j] === null ? "NULL" : g[cq.j];
    const quien = cq.nombre === "nombre" ? valor(f) : cq.nombre + " = " + valor(f);
    const tam = e.filas.filter(g => g[iP] === f[iP]).length;
    const d = Number(f[iD]), h = Number(f[iH]), r = Number(f[iR]);
    let t = (cq.nombre === "nombre" ? "La fila de " : "La fila con ") + quien + " (la " + r + ".ª de su partición): ";
    if (e.tipo === "desplaza") {
      const otra = e.filas.find(g => g[iP] === f[iP] && Number(g[iR]) === d);
      t += otra ? "mira la fila " + d + ", " + (cq.nombre === "nombre" ? "la de " + valor(otra) : "la que tiene " + cq.nombre + " = " + valor(otra)) + "." : "no hay fila " + d + " en su partición, y por eso da NULL.";
    } else if (e.tipo === "orden") t += "su puesto se cuenta con el orden de " + (tam === 1 ? "la única fila" : "las " + tam + " filas") + " de su partición.";
    else if (d === 1 && h === tam) t += "su ventana es la partición entera, " + filas(tam) + ".";
    else t += (d === h ? "su ventana es la fila " + d : "su ventana son las filas " + d + " a " + h) + " de su partición (" + filas(h - d + 1) + ").";
    return t + " Toca otra fila para ver la suya.";
  }

  function pintaCodigo(marca, activa, error) {
    // marca = [ini, fin] del trozo que se resalta (o una lista de trozos); activa = [ini, fin] de la instrucción
    const trozos = !marca ? [] : Array.isArray(marca[0]) ? marca : [marca];
    const lineas = T.split("\n");
    let pos = 0;
    q(".tq-codigo").innerHTML = lineas.map((l, n) => {
      const ini = pos; pos += l.length + 1;
      let html = "", abierta = null;
      for (let c = 0; c < l.length; c++) {
        const g = ini + c, cl = colTexto[g], m = trozos.some(r => g >= r[0] && g < r[1]);
        html += (m ? '<span class="marca">' : "") + (cl ? '<span class="' + cl + '">' + esc(l[c]) + "</span>" : esc(l[c])) + (m ? "</span>" : "");
      }
      const dentro = activa && !(pos - 1 < activa[0] || ini > activa[1]);
      return '<span class="ln' + (dentro ? " activa" : "") + (dentro && error ? " error" : "") + '"><span class="fl">' + (dentro ? "▶" : "") +
        '</span><span class="no">' + (n + 1) + "</span><span>" + (html || " ") + "</span></span>";
    }).join("");
  }

  function pintaTubo(paso) {
    const tubo = q(".tq-tubo");
    if (!paso || paso.p.tipo !== "select") { tubo.innerHTML = ""; tubo.style.display = "none"; return; }
    tubo.style.display = "";
    const ets = paso.p.etapas.map(nombreEtapa);
    const ahora = paso.error ? -1 : paso.j;
    // la etapa en la que PostgreSQL se para, si no tiene tabla: al final, tachada
    const ult = paso.p.etapas.length ? paso.p.etapas[paso.p.etapas.length - 1].etapa : null;
    const falla = paso.error && paso.p.error && paso.p.error.etapa && paso.p.error.etapa !== ult ? paso.p.error.etapa : null;
    tubo.innerHTML = ets.map((e, j) => '<span class="et' + (j < ahora || paso.error ? " hecha" : "") + (j === ahora ? " ahora" : "") + '">' + esc(e) + "</span>")
      .concat(falla ? ['<span class="et falla">' + esc(falla) + "</span>"] : [])
      .join('<span class="fle" aria-hidden="true">→</span>');
  }

  function celda(v, tipo, cambia, fv) {
    const cl = [NUMERICOS.test(tipo) ? "n" : "", cambia ? "cambia" : "", fv ? "fv" : ""].filter(Boolean).join(" ");
    if (v === null) return "<td" + (cambia ? ' class="cambia"' : "") + '><span class="nulo">NULL</span></td>';
    // un texto vacío no es NULL: se marca para que no parezca una celda sin nada
    if (v === "") return "<td" + (cl ? ' class="' + cl + '"' : "") + '><span class="vacio" title="texto vacío">\'\'</span></td>';
    return "<td" + (cl ? ' class="' + cl + '"' : "") + ">" + esc(v) + "</td>";
  }
  const veredicto = v => v === "t" ? '<span class="ver t">verdadero</span>' : v === "f" ? '<span class="ver f">falso</span>' : '<span class="ver u">NULL</span>';

  function pintaTabla(e, modo) {
    // modo: {tipo, fase, antes} cuando la tabla es la de una instrucción que cambia datos
    const env = q(".tq-tabla-env"), pie = q(".tq-pie");
    if (!e) { q(".tq-bloque-tabla").style.display = "none"; return; }
    q(".tq-bloque-tabla").style.display = "";
    const especial = new Set(["__where", "__on", "__grupo", "__having", "__nueva", "__sin_pareja", "__de", "__queda", "__vuelta", "__particion", "__rn", "__pares", "__desde", "__hasta", "__primera"]);
    const iS = e.columnas.findIndex(c => c.nombre === "__sin_pareja");
    const iN = e.columnas.findIndex(c => c.nombre === "__nueva");
    const cambio = modo && modo.fase;   // la tabla de un INSERT, UPDATE o DELETE
    // en un UPDATE, la fila de antes con la misma primera columna, para ver qué celdas cambian
    const previas = {};
    if (modo && (modo.tipo === "update" || modo.tipo === "delete") && modo.antes) modo.antes.filas.forEach(f => { previas[f[0]] = f; });
    const vis = e.columnas.map((c, i) => ({ ...c, i })).filter(c => !especial.has(c.nombre));
    const iO = e.columnas.findIndex(c => c.nombre === "__on");
    const iW = iO >= 0 ? iO : e.columnas.findIndex(c => c.nombre === "__where");
    const iG = e.columnas.findIndex(c => c.nombre === "__grupo");
    const iH = e.columnas.findIndex(c => c.nombre === "__having");
    const iV = e.columnas.findIndex(c => c.nombre === "__vuelta");
    const iD = e.columnas.findIndex(c => c.nombre === "__de"), iQ = e.columnas.findIndex(c => c.nombre === "__queda");
    const iP1 = e.columnas.findIndex(c => c.nombre === "__primera");
    const pregunta = cambio ? (modo.tipo === "delete" ? "¿se borra?" : "¿se cambia?") : "¿pasa?";
    const extra = e.etapa === "VENTANA" ? (e.particion.length ? "<th><span class='nc'>partición</span><span class='tc'>" + esc(e.particion.join(", ")) + "</span></th>" : "") : iV >= 0 ? "<th><span class='nc'>vuelta</span><span class='tc'>&nbsp;</span></th>" : iQ >= 0 ? "<th><span class='nc'>" + esc(e.op) + "</span><span class='tc'>¿queda?</span></th><th><span class='nc'>de</span><span class='tc'>&nbsp;</span></th>" :
      iO >= 0 ? "<th><span class='nc'>ON</span><span class='tc'>¿encaja?</span></th>" :
      iW >= 0 ? "<th><span class='nc'>WHERE</span><span class='tc'>" + pregunta + "</span></th>" :
      iH >= 0 ? "<th><span class='nc'>HAVING</span><span class='tc'>¿pasa?</span></th>" :
      iG >= 0 ? "<th><span class='nc'>grupo</span><span class='tc'>&nbsp;</span></th>" :
      iP1 >= 0 ? "<th><span class='nc'>DISTINCT ON</span><span class='tc'>¿queda?</span></th>" : "";
    let previo = null;
    const cuerpo = e.filas.map(f => {
      let cl = "", ex = "";
      if (iW >= 0) { if (cambio) { if (f[iW] === "t") cl = "toca"; } else if (f[iW] !== "t") cl = "fuera"; ex = '<td class="vd">' + veredicto(f[iW]) + "</td>"; }
      if (iS >= 0 && f[iS] === "t") cl = (cl ? cl + " " : "") + "sola";
      if (e.etapa === "VENTANA") {
        const iP = colDe(e, "__particion"), iR = colDe(e, "__rn"), iDe = colDe(e, "__desde"), iHa = colDe(e, "__hasta");
        const s = e.filas[elegida], p = f[iP];
        const dentro = s && p === s[iP] && Number(f[iR]) >= Number(s[iDe]) && Number(f[iR]) <= Number(s[iHa]);
        cl = "clic" + (f === s ? " elegida" : dentro ? " marco" : e.particion.length ? (Number(p) % 2 ? " g1" : " g2") : "") + (e.particion.length && previo !== null && p !== previo ? " ini" : "");
        ex = e.particion.length ? '<td class="gr">' + (p !== previo ? "partición " + esc(p) : "") + "</td>" : "";
        previo = p;
        return '<tr class="' + cl + '" data-i="' + e.filas.indexOf(f) + '">' + ex + vis.map(c => celda(f[c.i], c.tipo, false, e.funciones.includes(c.nombre))).join("") + "</tr>";
      }
      if (iV >= 0) {
        const v = f[iV];
        cl = f[iN] === "t" ? "nueva" : (Number(v) % 2 ? "g2" : "g1") + (previo !== null && v !== previo ? " ini" : "");
        ex = '<td class="gr">' + (v !== previo ? "vuelta " + esc(v) : "") + "</td>";
        previo = v;
        return '<tr class="' + cl + '">' + ex + vis.map(c => celda(f[c.i], c.tipo)).join("") + "</tr>";
      }
      if (iN >= 0 && f[iN] === "t") {
        cl = "nueva";
        const ant = previas[f[0]];
        if (ant) return '<tr class="nueva">' + vis.map(c => celda(f[c.i], c.tipo, ant[c.i] !== f[c.i])).join("") + "</tr>";
      }
      if (iH >= 0) { if (f[iH] !== "t") cl = "fuera"; ex = '<td class="vd">' + veredicto(f[iH]) + "</td>"; }
      // DISTINCT ON: de cada grupo con las mismas claves, solo queda la primera según el ORDER BY
      if (iP1 >= 0) { if (f[iP1] !== "t") cl = "fuera"; ex = '<td class="vd">' + (f[iP1] === "t" ? '<span class="ver t">sí</span>' : '<span class="ver f">no</span>') + "</td>"; }
      if (iQ >= 0) {
        const d = f[iD];
        cl = (Number(d) % 2 ? "g1" : "g2") + (previo !== null && d !== previo ? " ini" : "") + (f[iQ] === "t" ? "" : " fuera");
        ex = '<td class="vd">' + (f[iQ] === "t" ? '<span class="ver t">sí</span>' : '<span class="ver f">no</span>') + '</td><td class="gr">' + (d !== previo ? "consulta " + esc(d) : "") + "</td>";
        previo = d;
      }
      if (iG >= 0) { const g = f[iG]; cl = (Number(g) % 2 ? "g1" : "g2") + (previo !== null && g !== previo ? " ini" : ""); ex = '<td class="gr">' + (g !== previo ? "grupo " + esc(g) : "") + "</td>"; previo = g; }
      return '<tr class="' + cl + '">' + ex + vis.map(c => celda(f[c.i], c.tipo)).join("") + "</tr>";
    }).join("");
    env.innerHTML = vis.length || extra
      ? "<table><thead><tr>" + extra + vis.map(c => "<th><span class='nc'>" + esc(c.nombre) + "</span><span class='tc'>" + (c.origen ? esc(c.origen) + " · " : "") + esc(c.tipo) + "</span></th>").join("") +
        "</tr></thead><tbody>" + cuerpo + "</tbody></table>"
      : '<p class="tq-vacio">Una tabla sin columnas.</p>';
    if (!e.filas.length) env.insertAdjacentHTML("beforeend", '<p class="tq-vacio">Ninguna fila.</p>');
    // en una pantalla estrecha, que se vea la primera celda que ha cambiado
    const nulo = env.querySelector("tr.sola .nulo");
    const td = env.querySelector("td.cambia") || (nulo && nulo.closest("td"));
    env.scrollLeft = td ? Math.max(0, td.offsetLeft + td.offsetWidth - env.clientWidth + 12) : 0;
    const nombre = e.etapa === "JOIN" ? "JOIN " + nombreTabla(e.tabla) + (e.cruzado ? "" : " (todas las parejas)") : (NOMBRES[e.etapa] || e.etapa);
    q(".tq-tabla-tit").textContent = cambio
      ? (modo.creaVista ? "Vista " + modo.tabla + ": lo que da ahora" :
        (modo.vista ? "Vista " : "Tabla ") + modo.tabla + (modo.fase === "antes" ? " antes del " : modo.fase === "error" ? ", sin cambios" : " después del ") + (modo.fase === "error" ? "" : (modo.tipo === "create" ? "CREATE TABLE" : modo.tipo.toUpperCase())))
      : e.etapa === "SUBCONSULTA" ? "Resultado de la subconsulta" : e.etapa === "CONSULTA" ? "Resultado de la consulta " + e.rama :
        e.etapa === "CONJUNTO" ? "Las " + e.ramas + " consultas, una debajo de otra" : e.etapa === "RESULTADO" ? "Resultado de " + e.op :
        e.etapa === "VENTANA" ? "Las filas, cada una con su ventana" + (e.ventanas > 1 ? " (" + e.ventana + " de " + e.ventanas + ")" : "") :
        e.etapa === "WITH" ? "Resultado de WITH " + e.nombre : e.etapa === "VUELTA" ? e.nombre + (e.vuelta ? ": hasta la vuelta " + e.vuelta : ": la vuelta 0") :
        "Tabla después de " + nombre;
    q(".tq-tabla-tam").textContent = iH >= 0 ? num(e.total) + (e.total === 1 ? " grupo" : " grupos") : filas(e.total) + " × " + cols(vis.length);
    pie.textContent = e.total > e.filas.length ? "Se ven las " + e.filas.length + " primeras de " + num(e.total) + " filas." : "";
    if (e.etapa === "VENTANA") { etapaVentana = e; pie.textContent = cuentaVentana(e, elegida); } else etapaVentana = null;
    pie.style.display = pie.textContent ? "" : "none";
  }

  const textoDe = (p, nombre) => { const r = p.tramos && p.tramos[nombre]; return r ? T.slice(r[0], r[1]).replace(/\s+/g, " ") : ""; };
  const codigo = s => "<code>" + esc(s) + "</code>";

  function narra(paso) {
    const p = paso.p;
    if (paso.error && p.tipo === "select") {
      const en = p.error.etapa ? " en la etapa " + codigo(p.error.etapa) : "";
      let t = "PostgreSQL se para" + en + ": " + esc(p.error.mensaje) + ".";
      // un nombre del SELECT usado antes de que exista (WHERE, HAVING), y el ORDER BY después de DISTINCT
      const falta = (p.error.mensaje.match(/^column "([^"]+)" does not exist$/) || [])[1];
      const sel = textoDe(p, "SELECT");
      if (falta && /^(WHERE|HAVING)$/.test(p.error.etapa) && new RegExp("\\bAS\\s+" + falta + "\\b", "i").test(sel))
        t += " " + codigo(falta) + " es el nombre de una columna del SELECT, y el SELECT va después del " + p.error.etapa + ": en esta etapa ese nombre todavía no existe.";
      if (/^for SELECT DISTINCT, ORDER BY expressions must appear in select list/.test(p.error.mensaje))
        t += " El ORDER BY va después del DISTINCT, y el DISTINCT ya ha juntado las filas repetidas: de cada una solo quedan las columnas del SELECT, y no hay un solo valor de lo demás para ordenarla.";
      return t + " No hay resultado, y psql escribe el error.";
    }
    if (p.tipo !== "select") return narraCambio(paso);
    const e = paso.e, previa = paso.j > 0 ? p.etapas[paso.j - 1] : null;
    const vis = e.columnas.filter(c => !c.nombre.startsWith("__")).length;
    let t = "";
    // cuántas veces sale verdadero, falso y NULL en una columna de veredictos
    const recuento = (nombre, quien) => {
      const i = e.columnas.findIndex(c => c.nombre === nombre);
      if (i < 0) return "";
      const v = e.filas.map(f => f[i]);
      const r = e.recuentos && e.recuentos[nombre];   // con todas las filas, aunque no se vean todas
      const n = x => r ? r[x === null ? "nulo" : x] : v.filter(y => y === x).length;
      const pl = (x, s, p) => num(x) + " " + (x === 1 ? s : p);
      return " Al lado de cada fila, lo que vale para ella " + quien + ": " + pl(n("t"), "verdadera", "verdaderas") + (n(null) ? ", " : " y ") + pl(n("f"), "falsa", "falsas") +
        (n(null) ? " y " + num(n(null)) + " NULL (no se sabe)" : "") + ".";
    };
    const multi = p.etapas.some(x => x.etapa === "JOIN" || x.etapa === "ON");
    // las subconsultas correlacionadas que hay dentro de una cláusula: se calculan una vez por fila
    const subs = p.subconsultas || [];
    const correlDentro = nombre => { const r = p.tramos && p.tramos[nombre]; return r && subs.some(s => s.correlacionada && s.inicio >= r[0] && s.fin <= r[1]); };
    const notaCorrel = " La subconsulta mira la fila de fuera, así que no se puede calcular de una vez: PostgreSQL la calcula otra vez para cada fila, con los datos de esa fila.";
    // la condición del WHERE se ve en la última etapa antes de él: el FROM o, si hay JOIN, su ON
    const condicionWhere = () => { const r = recuento("__where", "la condición del WHERE"); return r && r + (correlDentro("WHERE") ? notaCorrel : ""); };
    switch (e.etapa) {
      case "SUBCONSULTA": {
        const sub = subs[e.sub - 1] || {};
        const vals = e.filas.map(f => f[0]);
        const lista = vals.slice(0, 8).map(v => v === null ? "NULL" : v).join(", ") + (e.total > 8 ? "…" : "");
        t = (paso.j > 0 && previa.etapa !== "SUBCONSULTA" ? "Antes del FROM" : "Antes de nada") + ", PostgreSQL calcula la subconsulta, <b>una sola vez</b>: no depende de ninguna fila de fuera.";
        if (sub.tipo === "valor") t += e.total === 1 ? " Da un solo valor, " + codigo(vals[0] === null ? "NULL" : vals[0]) + ", y en el resto de la consulta la subconsulta vale eso." :
          " Da " + filas(e.total) + ", pero donde está hace falta un solo valor.";
        else if (sub.tipo === "lista") {
          t += " Da una lista de " + (e.total === 1 ? "un valor" : e.total + " valores") + (e.total ? ": " + lista : "") + ". Para cada fila, se mira si su valor está en esa lista.";
          if (vals.includes(null)) t += " Ojo: <b>la lista tiene un NULL</b>.";
        } else if (sub.tipo === "exists") t += " Da " + filas(e.total) + ": a EXISTS solo le importa si hay alguna.";
        break;
      }
      case "CONSULTA": {
        const k = e.rama;
        t = (k === 1 ? "PostgreSQL hace primero cada consulta por separado, con todas sus etapas. La " : "La ") + (["", "primera", "segunda", "tercera", "cuarta", "quinta"][k] || "consulta " + k) +
          ", sola, da " + filas(e.total) + " y " + cols(vis) + ".";
        if (k === 1) t += " Las columnas del resultado se llamarán como las de esta primera consulta.";
        else {
          const primera = p.etapas[0];
          if (e.columnas.some((c, i) => primera.columnas[i] && c.nombre !== primera.columnas[i].nombre))
            t += " Sus columnas se llaman distinto que las de la primera, pero da igual: se emparejan por su posición, la primera con la primera.";
        }
        break;
      }
      case "CONJUNTO": {
        const iD = e.columnas.findIndex(c => c.nombre === "__de"), iQ = e.columnas.findIndex(c => c.nombre === "__queda");
        const base = e.op.split(" ")[0], todo = / ALL$/.test(e.op);
        const ops = Object.keys(p.tramos).filter(x => x.startsWith("OP·")).map(x => textoDe(p, x));
        const suma = p.etapas.filter(x => x.etapa === "CONSULTA").map(x => num(x.total)).join(" + ");   // también las que no dan ninguna fila
        t = codigo(ops[0]) + ": pone las filas de " + (e.ramas === 2 ? "las dos consultas" : "las " + e.ramas + " consultas") + " una debajo de otra (" + suma + " = " + filas(e.total) + ")";
        if (base === "UNION") t += todo ? ". Con <b>ALL</b> no quita nada: se quedan todas." : " y quita las repetidas, como DISTINCT: de cada fila, se queda la primera vez que sale. " + quedan(e.quedan) + ".";
        else if (base === "INTERSECT") t += ". Se queda con las filas de la primera que también salen en la segunda" + (todo ? ": con ALL, tantas veces como salgan en las dos." : ", sin repetir.") +
          " Las de la segunda solo sirven para comparar. " + quedan(e.quedan) + ".";
        else t += ". Se queda con las filas de la primera que <b>no</b> salen en la segunda" + (todo ? ": con ALL, cada vez que sale en la segunda se quita una copia." : ", sin repetir.") +
          " Las de la segunda solo sirven para comparar. " + quedan(e.quedan) + ".";
        // un NULL que hay que comparar: aquí cuenta como un valor más
        const conNulo = e.filas.filter(f => f.slice(0, iD).includes(null));
        const clave = f => JSON.stringify(f.slice(0, iD));
        const importa = base === "UNION" ? !todo && conNulo.some(f => conNulo.filter(g => clave(g) === clave(f)).length > 1) : conNulo.some(f => f[iD] === "1");
        if (importa) t += " Para comparar filas, " + codigo("NULL") + " cuenta como un valor más: es igual a otro " + codigo("NULL") + " y distinto de todo lo demás, como en DISTINCT. No es como " + codigo("=") + ", que daría NULL.";
        break;
      }
      case "VENTANA": {
        const iP = colDe(e, "__particion");
        const np = new Set(e.filas.map(f => f[iP])).size;
        const nombres = e.texto.map(x => (x.match(/\b(\w+)\s*\(/g) || []).map(y => y.replace(/\s*\($/, "").toLowerCase())).flat().filter(y => /^(avg|sum|count|min|max|rank|dense_rank|row_number|lag|lead|ntile|percent_rank|cume_dist|first_value|last_value|nth_value)$/.test(y));
        const fn = enLista([...new Set(nombres)].map(codigo)), una = new Set(nombres).size === 1;
        t = (e.ventanas > 1 ? "Ventana " + e.ventana + " de " + e.ventanas + ". " : "") + (una ? "La función de ventana (" + fn + ") se calcula" : "Las funciones de ventana (" + fn + ") se calculan") + " ahora, después del FROM" + (p.tramos && p.tramos.WHERE ? " y el WHERE" : "") + " y antes del SELECT.";
        t += e.particion.length ? " " + codigo("PARTITION BY " + e.particion.join(", ")) + " reparte las filas en " + np + (np === 1 ? " partición" : " particiones") + ", pero <b>no las junta</b>: siguen siendo " + filas(e.total) + "." :
          " Sin PARTITION BY, todas las filas forman una sola partición, y <b>no se juntan</b>: siguen siendo " + filas(e.total) + ".";
        if (e.orden) t += (e.particion.length ? " Dentro de cada partición, se ordenan: " : " Se ordenan: ") + codigo(e.orden) + ".";
        if (e.tipo === "particion") t += " Sin ORDER BY, la ventana de cada fila es <b>su partición entera</b>: todas las filas de una partición reciben el mismo valor.";
        else if (e.tipo === "orden") t += (una ? " Esta función no resume valores: da" : " Estas funciones no resumen valores: dan") + " a cada fila su <b>puesto</b> en ese orden.";
        else if (e.tipo === "desplaza") t += (una ? " No resume nada: copia" : " No resumen nada: copian") + " el valor de <b>otra fila</b> de la partición, en ese orden. Si esa fila no existe, el resultado es NULL.";
        else if (e.marco) t += " Con " + codigo(e.marco) + ", la ventana de cada fila son esas filas de su partición, contadas una a una.";
        else t += " Con ORDER BY, la ventana de cada fila va <b>del principio de su partición hasta ella</b>, y también las que empatan con ella en el orden.";
        t += (e.funciones.length === 1 ? " En color, la columna de la función." : " En color, las columnas de las funciones.");
        break;
      }
      case "WITH": {
        t = codigo("WITH " + e.nombre + " AS (…)") + ": PostgreSQL calcula primero esta consulta, y su resultado se llama " + codigo(e.nombre) + ": " + filas(e.total) + " y " + cols(vis) + ".";
        t += " En lo que viene después, " + codigo(e.nombre) + " se usa como una tabla más" + (e.cte > 1 ? ", igual que los WITH de antes." : ".");
        if (/\b(corr|regr_\w+|covar_\w+)\s*\(/i.test(textoDe(p, "WITH·" + e.cte))) t += " " + codigo("corr") + " y las funciones " + codigo("regr_…") + " miran parejas de valores: una fila a la que le falte uno de los dos no cuenta.";
        break;
      }
      case "VUELTA": {
        const ant = previa && previa.etapa === "VUELTA" ? previa.nuevas : 0;
        if (e.vuelta === 0) t = codigo("WITH RECURSIVE " + e.nombre) + ": empieza por la parte de arriba del " + codigo(e.todo ? "UNION ALL" : "UNION") + ", " + codigo(textoDe(p, "ANCLA·" + e.cte)) +
          ", que no usa " + codigo(e.nombre) + ": da " + filas(e.nuevas) + ". Es la vuelta 0.";
        else if (e.nuevas) t = "Vuelta " + e.vuelta + ": " + (e.vuelta === 1 ? "la parte de abajo, " + codigo(textoDe(p, "RECURSIVA·" + e.cte)) + ", se ejecuta con " + codigo(e.nombre) +
          " valiendo solo lo de la vuelta anterior (" + filas(ant) + "), no todo." : "otra vez la parte de abajo, ahora con " + codigo(e.nombre) + " valiendo las filas de la vuelta " + (e.vuelta - 1) + " (" + filas(ant) + ").") + " Da " + (e.nuevas === 1 ? "1 fila nueva" : e.nuevas + " filas nuevas") + ", en color" +
          (e.todo ? "" : " (con UNION, sin ALL, las que ya estaban no cuentan como nuevas)") + ". Ya van " + filas(e.total) + ".";
        else t = "Vuelta " + e.vuelta + ": con " + (ant === 1 ? "la fila" : "las " + filas(ant)) + " de la vuelta anterior, la parte de abajo ya no da ninguna fila. Ahí se para. " +
          codigo(e.nombre) + " tiene " + filas(e.total) + ": las de todas las vueltas, una debajo de otra.";
        break;
      }
      case "RESULTADO": t = "Lo que da " + codigo(e.op) + ": " + filas(e.total) + "."; break;
      case "FROM": {
        // una función en el FROM (generate_series…) no lee nada: fabrica sus filas
        const funcion = (textoDe(p, "FROM").match(/^FROM\s+(\w+)\s*\(/i) || [])[1];
        const propia = funcion && (p.funciones || []).includes(funcion);
        const esVista = (p.vistas || []).includes((textoDe(p, "FROM").match(/^FROM\s+(\w+)/i) || [])[1]);
        t = codigo(textoDe(p, "FROM")) + ": PostgreSQL empieza por aquí, no por el SELECT. " +
          (propia ? "No lee ninguna tabla directamente: " + codigo(funcion) + " es una función creada con " + codigo("CREATE FUNCTION") + ". PostgreSQL ejecuta su consulta con los valores que van entre paréntesis, y lo que devuelve es la tabla que lee el resto: " :
           funcion ? "No lee ninguna tabla: la función " + codigo(funcion) + " fabrica " : (multi ? (esVista ? "Lee la primera vista" : "Lee la primera tabla") : (esVista ? "Lee la vista entera" : "Lee la tabla entera")) + ": ") + filas(e.total) + " y " + cols(vis) + ".";
        const leida = (textoDe(p, "FROM").match(/^FROM\s+(\w+)/i) || [])[1];
        if (leida && (p.vistas || []).includes(leida)) t += " " + codigo(leida) + " no es una tabla guardada: es una <b>vista</b>. PostgreSQL pone en su lugar la consulta de la vista y la ejecuta ahora, con los datos de este momento.";
        if (leida && (p.ctes || []).includes(leida)) t += " " + codigo(leida) + " no es una tabla guardada: es el resultado del WITH.";
        if (subs.some(s => s.tipo === "tabla")) t += " Lo que hay en el FROM es una subconsulta: PostgreSQL la calcula primero, y su resultado es la tabla que lee el resto de la consulta.";
        t += condicionWhere();
        break;
      }
      case "JOIN": {
        const izq = previa ? previa.total : 0, der = izq ? Math.round(e.total / izq) : 0;
        t = der === 1
          ? codigo(textoDe(p, "JOIN·" + e.join)) + ": " + codigo(nombreTabla(e.tabla)) + " tiene una sola fila, y se pega a cada una de las " + filas(izq) + " que hay: " + izq + " × 1 = " + e.total + " parejas."
          : codigo(textoDe(p, "JOIN·" + e.join)) + ": junta cada una de las " + filas(izq) + " que hay con cada una de las " + der + " de " + codigo(nombreTabla(e.tabla)) +
          ": " + izq + " × " + der + " = " + e.total + " parejas, todas las combinaciones.";
        if ((p.vistas || []).includes(e.tabla)) t += " " + codigo(e.tabla) + " es una vista: sus filas salen de ejecutar ahora su consulta.";
        if (e.cruzado) t += " Sin ON, se quedan todas." + condicionWhere();
        else t += recuento("__on", "el ON");
        break;
      }
      case "ON": {
        const antes = previa ? previa.total : e.total;
        const solas = e.sin_pareja || 0, encajan = e.total - solas;
        t = codigo(textoDe(p, "ON·" + e.join)) + ": de las " + antes + " parejas, se queda con " + (encajan === 1 ? "la única en la que" : "las " + encajan + " en las que") + " el ON es <b>verdadero</b>.";
        if (e.lado) {
          const quien = { LEFT: "de la izquierda (lo que había antes del JOIN)", RIGHT: "de " + codigo(nombreTabla(e.tabla)) + ", la tabla de la derecha", FULL: "de los dos lados" }[e.lado];
          const vacias = { LEFT: "las columnas de " + codigo(nombreTabla(e.tabla)), RIGHT: "las columnas de la izquierda", FULL: "las columnas del otro lado" }[e.lado];
          t += " Por ser " + codigo(e.lado + " JOIN") + ", añade además " + (solas === 1 ? "la fila " : "las " + solas + " filas ") + quien + " que no " + (solas === 1 ? "tiene" : "tienen") +
            " ninguna pareja, en color, con NULL en " + vacias + ". Quedan " + filas(e.total) + ".";
          if (!solas) t = t.replace(/añade además .*? Quedan/, "no tiene que añadir nada: todas las filas tienen pareja. Quedan");
        } else t += " Las demás no llegan al resultado.";
        t += condicionWhere();
        break;
      }
      case "WHERE": {
        const antes = previa ? previa.total : e.total;
        t = codigo(textoDe(p, "WHERE")) + ": se queda solo con las filas en las que la condición es <b>verdadera</b>: " + num(e.total) + " de " + num(antes) + ".";
        if (previa) {
          const iW = previa.columnas.findIndex(c => c.nombre === "__where");
          const rec = previa.recuentos && previa.recuentos.__where;                        // con todas las filas, aunque no se vean todas
          const nulos = rec ? rec.nulo : previa.filas.filter(f => f[iW] === null).length;
          if (nulos) t += " Las que dan NULL tampoco pasan: NULL no es verdadero.";
        }
        break;
      }
      case "GROUP BY": {
        const iG = e.columnas.findIndex(c => c.nombre === "__grupo");
        const g = e.grupos || new Set(e.filas.map(f => f[iG])).size;
        t = e.total === 0
          ? codigo(textoDe(p, "GROUP BY")) + ": no queda ninguna fila que repartir. Sin filas no hay grupos, y sin grupos no habrá ninguna fila."
          : codigo(textoDe(p, "GROUP BY")) + ": reparte las " + filas(e.total) + " en " + (g === 1 ? "un solo grupo" : g + " grupos") + ", uno por cada valor distinto. A partir de aquí, cada grupo será una sola fila.";
        const enGB = (p.funciones || []).filter(f => new RegExp("\\b" + f + "\\s*\\(").test(textoDe(p, "GROUP BY")));
        if (enGB.length && e.total) t += " Para saber de qué grupo es cada fila, PostgreSQL ejecuta " + enLista(enGB.map(codigo)) + " con los valores de la fila: los grupos son los resultados distintos.";
        // un NULL en la clave: todos los NULL van juntos, en un grupo propio
        const sinComillas = k => k.trim().replace(/^"(.*)"$/, "$1");
        const iK = (e.claves || []).map(k => e.columnas.findIndex(c => c.nombre === sinComillas(k))).filter(i => i >= 0);
        // si no se ven todas las filas, se mira en el resultado: una clave que está en el SELECT, por su nombre o por su número
        const res = e.total > e.filas.length && !p.tramos.HAVING && p.etapas.find(x => x.etapa === "SELECT");
        const enRes = res ? textoDe(p, "GROUP BY").replace(/^GROUP BY/i, "").split(",").map(sinComillas)
          .map(k => /^\d+$/.test(k) ? Number(k) - 1 : res.columnas.findIndex(c => c.nombre === k)).filter(i => i >= 0) : [];
        if (iK.some(i => e.filas.some(f => f[i] === null)) || enRes.some(i => res.filas.some(f => f[i] === null)))
          t += " Las filas con NULL en la clave van todas juntas, en un grupo propio: para agrupar, como en DISTINCT, todos los NULL cuentan como iguales.";
        break;
      }
      case "HAVING": {
        const iH = e.columnas.findIndex(c => c.nombre === "__having");
        const si = e.filas.filter(f => f[iH] === "t").length;
        t = codigo(textoDe(p, "HAVING")) + ": la condición se mira en cada grupo, no en cada fila. " + (si === 1 ? "Pasa " : "Pasan ") + si + " de " + e.total + (e.total === 1 ? " grupo." : " grupos.");
        break;
      }
      case "SELECT": {
        const sel = textoDe(p, "SELECT");
        if (!p.tramos || !p.tramos.FROM) t = codigo(sel) + ": sin FROM no hay tabla que leer. PostgreSQL calcula una sola fila con lo que le pides.";
        else if (p.tramos["GROUP BY"]) t = codigo(sel) + ": ahora, y no antes, se calculan las columnas pedidas, una fila por grupo: las funciones como count o avg resumen las filas de cada grupo. " + (e.total === 1 ? "Queda " : "Quedan ") + filas(e.total) + " y " + cols(vis) + ".";
        else if (p.agrega) t = codigo(sel) + ": las funciones de agregado (count, sum, avg…) resumen todas las filas en una. Sin GROUP BY, la tabla entera es un solo grupo, y sale una sola fila" +
          (previa && previa.total === 0 ? ", aunque no quede ninguna: count da 0" + (/\b(sum|avg|min|max)\s*\(/i.test(sel) ? ", y sum, avg, min o max dan NULL." : ".") : ".");
        else t = codigo(sel) + ": ahora, y no antes, se calculan las columnas pedidas, fila a fila. " + (vis === 1 ? "Queda " : "Quedan ") + cols(vis) + ".";
        // funciones de estadística: las que necesitan orden y las que miran parejas
        if (/\bWITHIN\s+GROUP\b/i.test(sel)) t += " Las funciones con " + codigo("WITHIN GROUP (ORDER BY …)") + " ordenan antes las filas que resumen: la mediana, los percentiles y la moda necesitan ese orden para encontrar su valor.";
        if (/\b(corr|regr_\w+|covar_\w+)\s*\(/i.test(sel)) t += " " + codigo("corr") + " y las funciones " + codigo("regr_…") + " miran parejas de valores: una fila a la que le falte uno de los dos no cuenta.";
        // una función del SELECT que devuelve varias filas (regexp_matches con 'g', unnest…): las filas se multiplican
        if (p.tramos && p.tramos.FROM && !p.tramos["GROUP BY"] && !p.agrega && previa && e.total > previa.total)
          t += " Pero ahora hay más filas que antes: de " + previa.total + " salen " + e.total + ". Una función del SELECT devuelve varios valores para una misma fila, y cada valor sale en una fila propia, con el resto de la fila repetido.";
        const enSel = (p.funciones || []).filter(f => new RegExp("\\b" + f + "\\s*\\(").test(sel));
        if (enSel.length && !p.tramos["GROUP BY"]) t += " " + enLista(enSel.map(codigo)) + (enSel.length === 1 ? " es una función propia" : " son funciones propias") + ": para cada fila, PostgreSQL ejecuta su cuerpo con los valores de esa fila.";
        if (correlDentro("SELECT")) t += notaCorrel;
        break;
      }
      case "DISTINCT": t = e.en ? codigo("DISTINCT ON (" + e.en.join(", ") + ")") + ": de cada grupo de filas con " + (e.en.length === 1 ? "el mismo " + e.en[0] : "las mismas " + e.en.join(", ")) +
          ", se queda solo con la primera, la que el ORDER BY ha puesto delante. Las demás no tienen por qué ser iguales: se pierden igual. De " + (previa ? previa.total : "?") + " quedan " + e.total + "." :
          codigo("DISTINCT") + ": quita las filas repetidas. De " + (previa ? previa.total : "?") + " quedan " + e.total + "."; break;
      case "ORDER BY": {
        const ob = textoDe(p, "ORDER BY");
        t = codigo(ob) + ": ordena las filas. Hasta ahora, su orden no estaba garantizado.";
        if (p.conjunto) t += " Va al final y ordena el resultado entero, no solo la última consulta.";
        if (e.distinto_en) t += " Con " + codigo("DISTINCT ON") + ", el ORDER BY va antes de quitar filas: decide cuál es la primera de cada grupo con " +
          (e.distinto_en.length === 1 ? "el mismo " + e.distinto_en[0] : "las mismas " + e.distinto_en.join(", ")) + ". Al lado, la que se queda.";
        // un NULL en una columna por la que se ordena (por su nombre o por su número)
        const porNulo = e.columnas.some((c, i) => e.filas.some(f => f[i] === null) &&
          (new RegExp("\\b" + c.nombre.replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + "\\b").test(ob.replace(/^ORDER BY/i, "")) || new RegExp("(^|[\\s,])" + (i + 1) + "(\\s|,|$)").test(ob.replace(/^ORDER BY/i, ""))));
        if (!/NULLS/i.test(ob) && porNulo)
          t += " Para ordenar, un NULL cuenta como mayor que cualquier valor: va al final de menor a mayor y al principio con DESC.";
        break;
      }
      case "LIMIT": t = codigo((textoDe(p, "LIMIT") + " " + textoDe(p, "OFFSET")).trim()) + ": se queda con " + filas(e.total) + " de " + (previa ? previa.total : "?") + "."; break;
    }
    if (paso.ultima) t += " Es el resultado: debajo, lo que escribe psql.";
    return t;
  }

  function narraCambio(paso) {
    const p = paso.p, tabla = p.tabla ? codigo(p.tabla) : "";
    const n = p.filas_afectadas;
    const de = (k, s, pl) => k + " " + (k === 1 ? s : pl);
    // DO: un bloque de PL/pgSQL que se ejecuta una vez, sin guardarse; las pruebas del capítulo 23
    const bloque = T.slice(p.inicio, p.fin);
    if (/^\s*DO\b/i.test(bloque)) {
      const intro = codigo("DO") + " ejecuta un bloque de PL/pgSQL, el lenguaje de procedimientos de PostgreSQL, una sola vez y sin guardarlo. ";
      const asserts = (bloque.match(/\bASSERT\b/gi) || []).length;
      const captura = (bloque.match(/\bEXCEPTION\s+WHEN\s+(\w+)/i) || [])[1];
      if (p.error) {
        const ctx = (p.salida || "").match(/line (\d+) at (ASSERT|RAISE|EXECUTE|SQL statement)/);
        const msg = esc(p.error.mensaje);
        // PL/pgSQL cuenta las líneas desde el $$: la línea del programa es la del $$ más (n - 1)
        const dolar = T.indexOf("$$", p.inicio);
        const enPrograma = ctx && dolar >= 0 ? T.slice(0, dolar).split("\n").length + Number(ctx[1]) - 1 : 0;
        if (ctx && ctx[2] === "ASSERT")
          return intro + "Un " + codigo("ASSERT") + " no se cumple, el de la línea " + ctx[1] + " del bloque, contando desde el " + codigo("$$") + (enPrograma ? " (la " + enPrograma + " del programa)" : "") + ": su condición es falsa, o NULL. PL/pgSQL para el bloque ahí, sin mirar lo que viene detrás, y da un error con el mensaje del " + codigo("ASSERT") + ": <b>" + msg + "</b>." +
            (msg === "assertion failed" ? " Es el mensaje de siempre, porque ese " + codigo("ASSERT") + " no tiene uno propio." : "") +
            " psql escribe el error y un " + codigo("CONTEXT") + " que dice dónde ha saltado. <b>La prueba falla.</b>";
        if (ctx && ctx[2] === "RAISE")
          return intro + "La instrucción que debía fallar no ha fallado, así que el bloque ha seguido hasta " + codigo("RAISE EXCEPTION") + ", que da un error a propósito: <b>" + msg + "</b>." +
            (captura ? " El " + codigo("EXCEPTION WHEN " + captura) + " no lo recoge, porque es otro error." : "") + " psql lo escribe con un " + codigo("CONTEXT") + " que dice la línea" + (enPrograma ? ": la " + ctx[1] + " del bloque, la " + enPrograma + " del programa" : "") + ". <b>La prueba falla.</b>";
        return intro + "Dentro del bloque, PostgreSQL da un error: <b>" + msg + "</b>. El bloque se para ahí y no cambia nada. psql escribe el error.";
      }
      if (captura)
        return intro + "Dentro, la instrucción que se prueba falla con " + codigo(captura) + ", como debía. El " + codigo("EXCEPTION WHEN " + captura) +
          " recoge ese error: deshace lo que había hecho el bloque y termina sin error, así que el " + codigo("RAISE EXCEPTION") + " de después no llega a ejecutarse. psql escribe solo " + codigo("DO") + ": <b>la prueba pasa.</b>";
      if (asserts)
        return intro + (asserts === 1 ? "Su " + codigo("ASSERT") + " comprueba una condición" : "Cada uno de sus " + asserts + " " + codigo("ASSERT") + " comprueba una condición") +
          ": si es falsa o NULL, el bloque se para con un error. " + (asserts === 1 ? "Se cumple" : "Se cumplen todas") + ", así que no pasa nada: psql escribe solo " + codigo("DO") + ". <b>La prueba pasa.</b>";
      return intro + "Termina sin error, y psql escribe " + codigo("DO") + ".";
    }
    // ¿hay una transacción abierta? (la última de BEGIN, COMMIT o ROLLBACK antes de este paso es un BEGIN)
    const previas = D.pasos.filter(x => x.inicio < p.inicio && ["transaction", "commit", "rollback"].includes(x.tipo));
    const abierta = previas.length > 0 && previas[previas.length - 1].tipo === "transaction";
    const desde = abierta ? previas[previas.length - 1].inicio : null;
    if (p.error && paso.fase !== "antes") return "PostgreSQL rechaza la instrucción: " + esc(p.error.mensaje) + ". No cambia nada" + (tabla ? " en " + tabla : "") + ", y psql escribe el error." +
      (abierta ? " Como hay una transacción abierta, queda <b>rota</b>: PostgreSQL no hará nada más en ella hasta un " + codigo("ROLLBACK") + "." : "") +
      (/violates exclusion constraint/.test(p.error.mensaje) ? " Es una restricción de <b>exclusión</b>: no deja guardar una fila que choque con otra que ya está. Una clave con " + codigo("WITHOUT OVERLAPS") + " es una de ellas: la misma clave con dos rangos que se solapan, choca." : "") +
      (/is violated by some row/.test(p.error.mensaje) ? " Una regla no se puede añadir si alguna fila de la tabla ya la incumple: PostgreSQL las mira todas antes de aceptarla." :
       /generation expression is not immutable/.test(p.error.mensaje) ? " Una columna calculada tiene que dar siempre lo mismo para la misma fila, y esta expresión depende de algo que cambia, como el día de hoy." :
       /violates check option for view/.test(p.error.mensaje) ? " La vista se creó con " + codigo("WITH CHECK OPTION") + ": no deja guardar a través de ella una fila que ella misma no vería, porque no cumple su WHERE." :
       /because other objects depend on it/.test(p.error.mensaje) ? " Otros objetos dependen de ella, como una vista que lee de ella o una clave foránea que la señala, y PostgreSQL no deja borrar algo que otros usan. Con " + codigo("CASCADE") + " los borraría también: por eso hay que pensárselo antes." : "");
    switch (p.tipo) {
      case "create": {
        // CREATE VIEW: se guarda la consulta, no sus filas (capítulo 22)
        const ins = T.slice(p.inicio, p.fin).replace(/\s+/g, " ");
        if (p.crea_vista)
          return codigo(/OR REPLACE/i.test(ins) ? "CREATE OR REPLACE VIEW" : "CREATE VIEW") + " guarda la consulta con el nombre " + tabla + ": es una <b>vista</b>. No guarda ninguna fila: cada vez que se use " + tabla +
            ", PostgreSQL ejecutará la consulta con los datos de ese momento. Debajo, lo que da ahora: " + filas(p.despues ? p.despues.total : 0) + " y " + cols(p.despues ? p.despues.columnas.length : 0) + "." +
            (/OR REPLACE/i.test(ins) ? " Con " + codigo("OR REPLACE") + ", cambia la vista que ya había con ese nombre." : "") +
            (/WITH CHECK OPTION/i.test(ins) ? " Con " + codigo("WITH CHECK OPTION") + ", además, no dejará guardar a través de ella una fila que no cumpla su WHERE." : "") +
            " psql escribe " + codigo(p.estado) + ".";
        const fn = ins.match(/CREATE (?:OR REPLACE )?FUNCTION (\w+)\s*\(([^)]*)\)/i);
        if (p.estado === "CREATE FUNCTION" && fn) {
          const params = fn[2].split(",").map(x => x.trim().split(/\s+/)[0]).filter(Boolean);
          if (/OR REPLACE/i.test(ins))
            return codigo("CREATE OR REPLACE FUNCTION") + " cambia la función " + codigo(fn[1]) + " que ya había por esta otra, con el mismo nombre y los mismos parámetros. Desde ahora, todas las consultas que la usan usan la nueva, sin tocarlas." +
              " psql escribe " + codigo(p.estado) + ".";
          return codigo("CREATE FUNCTION") + " guarda la función " + codigo(fn[1]) + (params.length ? ", con " + (params.length === 1 ? "el parámetro " : "los parámetros ") + params.map(codigo).join(" y ") : "") +
            ": un cálculo con nombre. No ejecuta nada todavía: se ejecutará cada vez que una consulta la use, con los valores que se le den." +
            (/RETURNS TABLE/i.test(ins) ? " Devuelve una tabla, así que se usará en el FROM, como una tabla con parámetros." : "") +
            (/\bIMMUTABLE\b/.test(ins) ? " " + codigo("IMMUTABLE") + " promete que con los mismos valores da siempre lo mismo." : /\bSTABLE\b/.test(ins) ? " " + codigo("STABLE") + " dice que lee datos: dentro de una consulta da siempre lo mismo, pero puede cambiar si cambian las tablas." : "") +
            " psql escribe " + codigo(p.estado) + ".";
        }
        // CREATE TABLE … AS SELECT …: la tabla nace con el resultado de la consulta
        if (/^SELECT \d+$/.test(p.estado || "") && p.despues)
          return codigo("CREATE TABLE … AS") + " guarda el resultado de la consulta como una tabla nueva, " + tabla + ": " + filas(p.despues.total) + " y " + cols(p.despues.columnas.length) +
            ". Desde ahora es una tabla más: si cambian las tablas de las que sale, ella no se entera. psql escribe " + codigo(p.estado) + ", las filas que ha guardado.";
        // CREATE INDEX nombre ON tabla (columnas): no hay tabla que enseñar
        const ix = T.slice(p.inicio, p.fin).match(/CREATE\s+(UNIQUE\s+)?INDEX\s+(\w+)\s+ON\s+(\w+)\s*\(([\s\S]*)\)/i);
        if (p.estado === "CREATE INDEX" && ix)
          return codigo("CREATE INDEX") + " crea el índice " + codigo(ix[2]) + " sobre " + codigo(ix[3]) + ": una estructura aparte, ordenada por " + codigo(ix[4].trim()) +
            ", que guarda para cada valor dónde están sus filas. No cambia ninguna fila de la tabla, pero ocupa sitio, y desde ahora los cambios en la tabla dan más trabajo, porque hay que tener al día el índice. psql escribe " + codigo("CREATE INDEX") + ".";
      }
      // falls through
      case "create_tabla":
        return "<code>CREATE TABLE</code> crea la tabla " + tabla + ", con " + cols(p.despues ? p.despues.columnas.length : 0) +
          " y ninguna fila. Cada columna tiene un tipo, y PostgreSQL no dejará guardar en ella un valor de otro tipo.";
      case "insert": {
        const nuevas = p.despues ? p.despues.filas.filter(f => f[f.length - 1] === "t") : [];
        if (p.vista_de && !nuevas.length)
          return codigo("INSERT") + " guarda " + de(n, "fila", "filas") + " a través de la vista " + tabla + ": " + (n === 1 ? "la guarda" : "las guarda") + " en " + p.vista_de.map(codigo).join(" y ") +
            ", la tabla de la que sale. Pero la vista sigue con " + filas(p.despues ? p.despues.total : 0) + ": la fila nueva no cumple el WHERE de la vista, y desde ella no se ve. psql escribe " + codigo(p.estado) + ".";
        let s = "<code>INSERT</code> añade " + de(n, "fila", "filas") + " a " + tabla + ", en color. Ahora tiene " + filas(p.despues ? p.despues.total : 0) + ".";
        if (p.vista_de) s += " " + tabla + " es una vista: la fila se guarda en " + p.vista_de.map(codigo).join(" y ") + ", la tabla de la que sale.";
        const instr = T.slice(p.inicio, p.fin);
        // INSERT … SELECT … ON CONFLICT DO NOTHING: las filas que chocan con una clave se saltan, sin error
        if (/\bON\s+CONFLICT\b[\s\S]*\bDO\s+NOTHING\b/i.test(instr))
          s += " Con " + codigo("ON CONFLICT … DO NOTHING") + ", cada fila que chocaría con la clave (una que ya está, o una que acaba de entrar en esta misma instrucción) se salta, sin error.";
        else if (nuevas.some(f => f.slice(0, -1).includes(null)))
          s += /^\s*INSERT\s+INTO\s+\w+\s+VALUES\b/i.test(instr) && /\bNULL\b/i.test(instr) ? " Un " + codigo("NULL") + " escrito en los " + codigo("VALUES") + " es un valor más: deja esa casilla vacía." : " Aquí, las columnas que no se dan quedan en NULL.";
        return s + " psql escribe " + codigo(p.estado) + ": el último número son las filas añadidas (el 0 de en medio es de versiones antiguas y ya no significa nada).";
      }
      case "update":
      case "delete": {
        const verbo = p.tipo === "update" ? "cambiar" : "borrar";
        if (paso.fase === "antes") {
          const v = p.antes.filas.map(f => f[f.length - 1]);
          const si = v.filter(x => x === "t").length, nulos = v.filter(x => x === null).length;
          if (!p.con_where) return "Sin <code>WHERE</code>, la instrucción va a " + verbo + " <b>todas</b> las filas de " + tabla + ": " + p.antes.total + ".";
          return codigo(textoDe(p, "WHERE")) + ": primero se buscan las filas que hay que " + verbo + ", como en un SELECT. La condición es verdadera en " +
            si + " de " + p.antes.total + "." + (nulos ? " Donde da NULL, la fila no se toca: NULL no es verdadero." : "");
        }
        if (p.tipo === "update") {
          // columnas que cambian sin estar en el SET: las calculadas (GENERATED), capítulo 21
          const set = textoDe(p, "SET"), puestas = (set.match(/(\w+)\s*=/g) || []).map(x => x.replace(/\s*=$/, ""));
          // se comparan los valores de cada columna en las filas tocadas, antes y después (sin depender del orden)
          const iWa = p.antes ? p.antes.columnas.findIndex(c => c.nombre === "__where") : -1;
          const iNu = p.despues ? p.despues.columnas.findIndex(c => c.nombre === "__nueva") : -1, solas = new Set();
          if (iWa >= 0 && iNu >= 0) {
            const antes = p.antes.filas.filter(f => f[iWa] === "t"), desp = p.despues.filas.filter(f => f[iNu] === "t");
            const lista = (fs, j) => fs.map(f => String(f[j])).sort().join("|");
            p.despues.columnas.forEach((c, j) => {
              if (!c.nombre.startsWith("__") && !puestas.includes(c.nombre) && lista(antes, j) !== lista(desp, j)) solas.add(c.nombre); });
          }
          return codigo(set) + ": cambia " + (n === 1 ? "esa fila" : "esas " + filas(n)) + ". En color, lo que ha cambiado; las demás filas siguen igual." +
            (solas.size ? " Y cambia también " + [...solas].map(codigo).join(" y ") + ", que el " + codigo("SET") + " no nombra: " + (solas.size === 1 ? "es una columna calculada, y" : "son columnas calculadas, y") + " PostgreSQL la vuelve a calcular con la fila nueva." : "") +
            (p.vista_de ? " " + tabla + " es una vista: el cambio se hace en " + p.vista_de.map(codigo).join(" y ") + ", la tabla de la que sale, y la vista lo ve porque lee de ella." : "") +
            " psql escribe " + codigo(p.estado) + ".";
        }
        const quedan = p.despues ? p.despues.total : 0;
        const iNu = p.despues ? p.despues.columnas.findIndex(c => c.nombre === "__nueva") : -1;
        const otras = iNu >= 0 ? p.despues.filas.filter(f => f[iNu] === "t").length : 0;
        return (n === 1 ? "Se borra esa fila" : "Se borran esas " + filas(n)) + ": " + tabla + (quedan ? " se queda con " + filas(quedan) : " se queda vacía, sin ninguna fila") + "." +
          (otras ? " Pero además " + (otras === 1 ? "cambia otra fila, en color: señalaba" : "cambian otras " + filas(otras) + ", en color: señalaban") + " a la que se ha borrado, y su clave foránea dice qué hacer entonces" +
            (/ON\s+DELETE\s+SET\s+NULL/i.test(T) ? ": con " + codigo("ON DELETE SET NULL") + ", poner NULL" : "") + ". psql no lo cuenta: " : " psql escribe ") + codigo(p.estado) + ".";
      }
      case "explain":
        if (/^\s*EXPLAIN\s*\([^)]*\bANALYZE\b/i.test(T.slice(p.inicio, p.fin))) {
          // las vueltas del paso que más se repite: lo primero que hay que mirar (capítulo 25)
          const vueltas = Math.max(1, ...[...(p.salida || "").matchAll(/loops=(\d+)/g)].map(m => +m[1]));
          const cuenta = vueltas > 1 ? " Aquí, el paso que más se repite se hace " + (vueltas >= 10000 ? String(vueltas).replace(/\B(?=(\d{3})+(?!\d))/g, " ") : String(vueltas)) + " veces (" + codigo("loops=" + vueltas) + ")." :
            " Aquí, cada paso se hace una sola vez (" + codigo("loops=1") + ").";
          const antes = D.pasos.some(x => x.tipo === "explain" && x.inicio < p.inicio && /^\s*EXPLAIN\s*\([^)]*\bANALYZE\b/i.test(T.slice(x.inicio, x.fin)));
          if (antes) return "Otra vez " + codigo("EXPLAIN ANALYZE") + ": ejecuta la consulta y escribe su plan con lo que pasó de verdad." + cuenta;
          return "Con " + codigo("ANALYZE") + ", " + codigo("EXPLAIN") + " sí ejecuta la consulta, y en cada paso del plan escribe lo que pasó de verdad: " + codigo("actual rows") +
            " son las filas que salieron de ese paso, y " + codigo("loops") + " cuántas veces se hizo. psql lo escribe debajo, y se lee de las líneas más metidas hacia fuera." + cuenta +
            (/\bCOSTS\s+OFF\b/i.test(T.slice(p.inicio, p.fin)) ? "" : " Sin " + codigo("COSTS OFF") + ", cada paso lleva además lo que el planificador esperaba antes de empezar: " +
              codigo("cost") + ", su cálculo del coste, y " + codigo("rows") + ", las filas que creía que saldrían. Se compara con " + codigo("actual rows") + ".");
        }
        return "<code>EXPLAIN</code> no ejecuta la consulta: enseña su <b>plan</b>, el camino que va a seguir PostgreSQL para encontrar las filas. psql lo escribe debajo, y se lee de las líneas más metidas hacia fuera." +
          (p.vistas ? " En el plan no sale " + p.vistas.map(codigo).join(" ni ") + ": es una vista, y PostgreSQL la cambia por su consulta antes de planear. Por eso salen las tablas de las que lee." : "");
      case "alter": {
        const ins = T.slice(p.inicio, p.fin).replace(/\s+/g, " ");
        const en = tabla ? " a " + tabla : "";
        let m;
        if ((m = ins.match(/\bADD (?:CONSTRAINT (\w+) )?CHECK\b/i)))
          return codigo("ALTER TABLE") + " le pone" + en + " una regla" + (m[1] ? ", " + codigo(m[1]) : "") + ": una condición que PostgreSQL mirará en cada fila que se guarde. " +
            (/\bNOT VALID\b/i.test(ins) ? "Con " + codigo("NOT VALID") + ", no mira las filas que ya hay: solo las que se guarden a partir de ahora." :
              "Antes de aceptarla, comprueba que la cumplen todas las filas que ya hay. No cambia ninguna.") + " psql escribe " + codigo(p.estado || "ALTER TABLE") + ".";
        if ((m = ins.match(/\bADD (?:CONSTRAINT (\w+) )?FOREIGN KEY\b/i))) {
          const acc = (ins.match(/\bON DELETE (SET NULL|SET DEFAULT|CASCADE|RESTRICT|NO ACTION)\b/i) || [])[1];
          const que = { "SET NULL": "poner NULL en las filas que la señalan", "SET DEFAULT": "poner su valor por defecto en las filas que la señalan",
            "CASCADE": "borrar también las filas que la señalan", "RESTRICT": "no dejarlo, sin esperar", "NO ACTION": "no dejarlo" }[acc ? acc.toUpperCase() : ""];
          return codigo("ALTER TABLE") + " le pone" + en + " una clave foránea" + (m[1] ? ", " + codigo(m[1]) : "") + ". Comprueba que las filas que ya hay la cumplen; no cambia ninguna." +
            (que ? " Con " + codigo("ON DELETE " + acc.toUpperCase()) + ", lo que hará al borrar una fila señalada es " + que + "." : "") + " psql escribe " + codigo(p.estado || "ALTER TABLE") + ".";
        }
        if ((m = ins.match(/\bADD COLUMN (\w+) [^;]*?\bGENERATED ALWAYS AS\b/i)))
          return codigo("ALTER TABLE") + " le añade" + en + " la columna " + codigo(m[1]) + ", <b>calculada</b>: PostgreSQL la saca de las otras columnas de la misma fila, y nadie puede escribirla a mano. " +
            (/\bSTORED\b/i.test(ins) ? "Con " + codigo("STORED") + ", la calcula al guardar cada fila y la guarda." : "Sin " + codigo("STORED") + ", es virtual: no se guarda, se calcula cada vez que se lee.") +
            " psql escribe " + codigo(p.estado || "ALTER TABLE") + ".";
        if ((m = ins.match(/^\s*ALTER TABLE (\w+) RENAME TO (\w+)/i)))
          return codigo("ALTER TABLE") + " le cambia el nombre a la tabla " + codigo(m[1]) + ": desde ahora se llama " + codigo(m[2]) + ". Las filas, las columnas, las reglas y las claves foráneas que la señalan siguen con ella. El nombre " +
            codigo(m[1]) + " queda libre. psql escribe " + codigo(p.estado || "ALTER TABLE") + ".";
        if ((m = ins.match(/\bDROP COLUMN (\w+)/i)))
          return codigo("ALTER TABLE") + " le quita" + en + " la columna " + codigo(m[1]) + ", con todos sus valores. Las filas siguen ahí, con una columna menos. psql escribe " + codigo(p.estado || "ALTER TABLE") + ".";
        if ((m = ins.match(/\bDROP CONSTRAINT (\w+)/i)))
          return codigo("ALTER TABLE") + " le quita" + en + " la regla " + codigo(m[1]) + ". No cambia ninguna fila: desde ahora, esa regla ya no se mira. psql escribe " + codigo(p.estado || "ALTER TABLE") + ".";
        if ((m = ins.match(/\bVALIDATE CONSTRAINT (\w+)/i)))
          return codigo("VALIDATE CONSTRAINT") + " comprueba ahora todas las filas de " + tabla + " con la regla " + codigo(m[1]) + ", que se añadió con " + codigo("NOT VALID") +
            ". Todas la cumplen: desde ahora, la regla vale para la tabla entera. psql escribe " + codigo(p.estado || "ALTER TABLE") + ".";
        if ((m = ins.match(/\bALTER CONSTRAINT (\w+) DEFERRABLE\b/i)))
          return codigo("ALTER TABLE") + " dice que la regla " + codigo(m[1]) + " <b>se puede aplazar</b>: dentro de una transacción, se podrá pedir que no se mire hasta el " + codigo("COMMIT") +
            ". Si nadie lo pide, se sigue mirando en cada instrucción. psql escribe " + codigo(p.estado || "ALTER TABLE") + ".";
        return "<code>ALTER TABLE</code> cambia cómo es la tabla" + (tabla ? " " + tabla : "") + ": sus columnas o sus reglas. No toca ninguna fila. psql escribe " + codigo(p.estado || "ALTER TABLE") + ".";
      }
      case "set":
      case "command": {
        const m = T.slice(p.inicio, p.fin).replace(/\s+/g, " ").match(/^\s*SET CONSTRAINTS (.+?) DEFERRED/i);
        if (m) return codigo("SET CONSTRAINTS") + " aplaza la regla " + codigo(m[1]) + " en esta transacción: no se mirará en cada instrucción, sino al " + codigo("COMMIT") + ". psql escribe " + codigo(p.estado || "SET CONSTRAINTS") + ".";
        const ins = T.slice(p.inicio, p.fin).replace(/\s+/g, " ");
        let c;
        if ((c = ins.match(/^\s*CREATE STATISTICS (\w+) \((\w+)\) ON (.+?) FROM (\w+)/i)))
          return codigo("CREATE STATISTICS") + " le pide a PostgreSQL una estadística más sobre " + codigo(c[4]) + ", " + codigo(c[1]) + ": cuánto depende una columna de la otra entre " +
            c[3].split(/\s*,\s*/).map(codigo).join(" y ") + ". Todavía no ha medido nada: lo medirá el próximo " + codigo("ANALYZE") + ". psql escribe " + codigo(p.estado || "CREATE STATISTICS") + ".";
        if ((c = ins.match(/^\s*SET (\w+) (?:=|TO) '?([^';]+)'?/i)))
          return codigo("SET") + " cambia un ajuste del servidor, solo para esta sesión: " + codigo(c[1]) + " pasa a valer " + codigo(c[2]) + "." +
            (/^work_mem$/i.test(c[1]) ? " " + codigo("work_mem") + " es la memoria que puede usar cada paso que ordena o prepara una tabla hash; si no le basta, usa el disco. Por defecto son 4MB." : "") +
            " psql escribe " + codigo(p.estado || "SET") + ".";
        if ((c = ins.match(/^\s*RESET (\w+)/i)))
          return codigo("RESET") + " devuelve " + codigo(c[1]) + " a su valor de siempre. psql escribe " + codigo(p.estado || "RESET") + ".";
        break;
      }
      case "analyze": {
        const ins = T.slice(p.inicio, p.fin).replace(/\s+/g, " ");
        const t = (ins.match(/^\s*ANALYZE (\w+)/i) || [])[1];
        const ext = t && new RegExp("CREATE STATISTICS \\w+ \\(\\w+\\) ON [^;]*? FROM " + t + "\\b", "i").test(T.slice(0, p.inicio).replace(/\s+/g, " "));
        return codigo("ANALYZE") + " mira las filas de " + (t ? codigo(t) : "la base de datos") + " y guarda sus <b>estadísticas</b>: cuántas filas hay, cuántos valores distintos tiene cada columna, cuáles se repiten más. " +
          "Con ellas, el planificador calcula cuántas filas saldrán de cada paso. No cambia ninguna fila." +
          (ext ? " Esta vez mide también la estadística que se le pidió con " + codigo("CREATE STATISTICS") + "." : "") + " psql escribe " + codigo(p.estado || "ANALYZE") + ".";
      }
      case "transaction": return "<code>BEGIN</code> abre una transacción: desde aquí, los cambios son provisionales hasta un <code>COMMIT</code>, que los guarda, o un <code>ROLLBACK</code>, que los deshace.";
      case "rollback": {
        // los ALTER y CREATE de dentro también se deshacen (capítulo 27); y una transacción rota solo admite ROLLBACK
        const dentro = D.pasos.filter(x => x.inicio > (desde ?? -1) && x.inicio < p.inicio);
        const cambia = dentro.some(x => (x.tipo === "alter" || x.tipo === "create") && !x.error);
        const rota = dentro.some(x => x.error);
        return "<code>ROLLBACK</code> deshace todo lo hecho desde el <code>BEGIN</code>, como si no hubiera pasado nada." +
          (cambia ? " También los cambios en las tablas: en PostgreSQL, un " + codigo("ALTER TABLE") + " o un " + codigo("CREATE") + " van dentro de la transacción, como un " + codigo("INSERT") + "." : "") +
          (rota ? " Con una transacción rota, es lo único que se puede hacer." : "");
      }
      case "commit": return "<code>COMMIT</code> guarda para siempre todo lo hecho desde el <code>BEGIN</code>." +
        (/\bSET\s+CONSTRAINTS\b[^;]*\bDEFERRED\b/i.test(T) && !p.error ? " Antes, mira las reglas aplazadas con la base de datos tal como queda: ahora se cumplen." : "");
    }
    return "PostgreSQL ejecuta la instrucción. psql escribe " + codigo(p.estado || "") + ".";
  }

  function pintaPsql(n) {
    // lo que ha escrito psql hasta ahora: la salida de cada instrucción terminada
    let html = "";
    pasos.slice(0, n + 1).forEach(x => {
      if (!(x.ultima || x.error)) return;
      const s = x.p.salida.replace(/\n+$/, "");
      html += (html ? "\n\n" : "") + (/^ERROR:/.test(s) ? '<span class="err">' + esc(s) + "</span>" :
        esc(s).replace(/^(ERROR:.*|LINE \d+:.*|HINT:.*|DETAIL:.*)$/gm, '<span class="err">$1</span>'));
    });
    q(".tq-psql").innerHTML = html || '<span class="prompt">(psql aún no ha escrito nada)</span>';
  }

  function ve(n) {
    k = n;
    elegida = pasos[n] && pasos[n].e && pasos[n].e.etapa === "VENTANA" ? primeraElegida(pasos[n].e) : null;
    const paso = pasos[n];
    if (!paso) {
      pintaCodigo(null, null, false); pintaTubo(null); pintaTabla(null);
      q(".tq-narr").innerHTML = "Pulsa <b>Paso ▶</b> para ejecutar la primera instrucción.";
      q(".tq-narr").classList.remove("error");
      q(".tq-donde").textContent = "";
      pintaPsql(-1);
    } else {
      const p = paso.p;
      let marca = null;
      if (p.tipo === "select" && paso.e) {
        if (paso.e.etapa === "SUBCONSULTA" && p.subconsultas) { const s = p.subconsultas[paso.e.sub - 1]; marca = [s.inicio, s.fin]; }
        const e = paso.e;
        if (e.etapa === "CONSULTA") marca = p.tramos["CONSULTA·" + e.rama];
        if (e.etapa === "WITH") marca = p.tramos["WITH·" + e.cte];
        if (e.etapa === "VENTANA" && e.trozos && e.trozos.length) marca = e.trozos;
        if (e.etapa === "VUELTA") marca = p.tramos[(e.vuelta === 0 ? "ANCLA·" : "RECURSIVA·") + e.cte];
        if (e.etapa === "CONJUNTO") marca = Object.keys(p.tramos).filter(x => x.startsWith("OP·")).map(x => p.tramos[x]);
        const nombres = paso.e.join ? [(paso.e.etapa === "ON" ? "ON·" : "JOIN·") + paso.e.join] : (TRAMO[paso.e.etapa] || []);
        const rs = nombres.map(x => p.tramos[x]).filter(Boolean);
        if (rs.length && !marca) marca = [Math.min(...rs.map(r => r[0])), Math.max(...rs.map(r => r[1]))];
      }
      if (p.tipo !== "select" && p.tramos) {
        const r = paso.fase === "antes" ? p.tramos.WHERE : (p.tipo === "update" ? p.tramos.SET : null);
        if (r) marca = r;
      }
      pintaCodigo(marca || [p.inicio, p.fin], [p.inicio, p.fin], !!paso.error);
      pintaTubo(paso);
      if (p.tipo === "select") pintaTabla(paso.e || null);
      else {
        const fase = p.error && paso.fase !== "antes" ? "error" : paso.fase;
        const tab = fase === "antes" || fase === "error" ? p.antes : p.despues;
        pintaTabla(tab || null, tab ? { tipo: p.tipo, fase, tabla: p.tabla, antes: p.antes, vista: !!p.vista_de, creaVista: !!p.crea_vista } : null);
      }
      q(".tq-narr").innerHTML = narra(paso);
      q(".tq-narr").classList.toggle("error", !!paso.error);
      const l1 = lineaDe(p.inicio), l2 = lineaDe(p.fin);
      q(".tq-donde").textContent = "instrucción " + (paso.i + 1) + " · " + (l1 === l2 ? "línea " + l1 : "líneas " + l1 + "–" + l2);
      pintaPsql(n);
    }
    q(".tq-cuenta").textContent = "paso " + (n + 1) + " de " + pasos.length;
    q(".atras").disabled = n < 0;
    q(".paso").disabled = n >= pasos.length - 1;
  }

  // tocar una fila de una ventana: se ve su ventana
  q(".tq-tabla-env").addEventListener("click", ev => {
    const tr = ev.target.closest("tr[data-i]");
    if (!tr || !etapaVentana) return;
    elegida = Number(tr.dataset.i);
    const izq = q(".tq-tabla-env").scrollLeft;
    pintaTabla(etapaVentana);
    q(".tq-tabla-env").scrollLeft = izq;
  });
  const para = () => { if (timer) { clearInterval(timer); timer = null; q(".repro").textContent = "Reproducir"; } };
  q(".paso").addEventListener("click", () => { para(); if (k < pasos.length - 1) ve(k + 1); });
  q(".atras").addEventListener("click", () => { para(); if (k >= 0) ve(k - 1); });
  q(".reini").addEventListener("click", () => { para(); ve(-1); });
  q(".repro").addEventListener("click", () => {
    if (timer) return para();
    if (k >= pasos.length - 1) ve(-1);
    q(".repro").textContent = "Pausa";
    timer = setInterval(() => { if (k >= pasos.length - 1) return para(); ve(k + 1); }, 1800);
  });
  ve(-1);
}

export default { render };
