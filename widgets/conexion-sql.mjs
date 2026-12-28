// conexion-sql.mjs · el visualizador de un programa que habla con PostgreSQL (AC Institut · anywidget)
// Un programa de Python (psycopg) o de R (DBI y RPostgres) se ejecuta paso a paso, y a su lado se ve
// lo que de verdad le llega a PostgreSQL: el texto entero de una instrucción, o la instrucción con
// $1, $2… y los valores aparte. Lo cuenta el propio servidor (log_statement = all).
// Todo sale de datos/trazas/NOMBRE.json, que escribe herramientas/conexion.py: el visualizador no
// calcula nada, solo lo cuenta.
const ESTILOS = `
.cx{ --acento:#7A1F36; --suave:#F6F0EE; --oscuro:#5A1628; --banda:#6B6B6B; --filete:#9A9A9A; --fila:#D4D4D4; --fondo:#F4F4F4;
  --sub:#333; --tinta:#111; --si:#2D5A48; --sisuave:#E6EFEA; --ambar:#B8862B; --ambarsuave:#FBF0D5; --rojo:#A3243B; --rojosuave:#F8E3E7;
  --titulo:"Montserrat","Helvetica Neue",Arial,sans-serif; --texto:"Arimo","Liberation Sans",Arial,sans-serif;
  --mono:"IBM Plex Mono",ui-monospace,Menlo,monospace;
  font:400 15px/1.55 var(--texto); color:var(--tinta); background:#fff; display:flex; flex-direction:column; gap:16px;
  padding:16px; border:1px solid var(--fila); border-radius:10px; margin:1.25rem 0; }
.cx *{ box-sizing:border-box; min-width:0; }
.cx p{ margin:0; }
.cx-cab{ display:flex; justify-content:space-between; align-items:baseline; gap:10px; flex-wrap:wrap; }
.cx-tit{ font:700 18px/1.2 var(--titulo); }
.cx-etq{ font:600 10.5px/1 var(--titulo); letter-spacing:.1em; text-transform:uppercase; color:var(--acento);
  border:1.5px solid var(--acento); border-radius:6px; padding:5px 8px; }
.cx-idea{ border-left:4px solid var(--acento); padding:2px 0 2px 12px; color:var(--sub); }
.cx-caja{ border:2px solid var(--tinta); background:#fff; }
.cx-barra{ background:var(--acento); color:#fff; padding:6px 12px; font:600 10.5px/1.2 var(--titulo); letter-spacing:.12em;
  text-transform:uppercase; display:flex; justify-content:space-between; gap:2px 8px; flex-wrap:wrap; }
.cx-barra.negro{ background:var(--tinta); }
pre.cx-codigo{ margin:0; font:400 14px/1.85 var(--mono); overflow-x:auto; background:var(--fondo); padding:6px 0; border:0; }
.cx .ln{ display:flex; align-items:center; white-space:pre; padding-right:12px; border-left:4px solid transparent; min-width:max-content; }
.cx .ln.activa{ background:#F2DDE2; border-left-color:var(--acento); }
.cx .ln.error{ background:var(--rojosuave); border-left-color:var(--rojo); }
.cx .ln .no{ width:2.4ch; flex:none; text-align:right; color:var(--filete); margin:0 12px 0 8px; }
.cx .kw{ color:var(--acento); font-weight:600; } .cx .str{ color:#4A5A2A; } .cx .num{ color:#1E4A6B; } .cx .com{ color:var(--filete); font-style:italic; }
.cx .hueco{ color:#fff; background:var(--acento); border-radius:3px; padding:0 2px; font-weight:600; }
.cx-envios{ display:flex; flex-direction:column; gap:10px; padding:12px; max-height:430px; overflow-y:auto; background:#fff; }
.cx-vacio{ font-size:14px; color:var(--banda); font-style:italic; }
.cx-env{ border:1.5px solid var(--fila); border-radius:10px; padding:8px 10px; display:flex; flex-direction:column; gap:6px; background:#fff; opacity:.55; }
.cx-env.ahora{ opacity:1; border-color:var(--acento); box-shadow:0 0 0 2px #F2DDE2; }
.cx-env.rechazada{ border-style:dashed; }
.cx-tipo{ font:700 10.5px/1.2 var(--titulo); letter-spacing:.1em; text-transform:uppercase; color:var(--banda); display:flex; gap:4px 10px; flex-wrap:wrap; }
.cx-tipo .suya{ color:var(--ambar); }
.cx-sql{ font:500 13px/1.45 var(--mono); white-space:pre-wrap; word-break:break-word; }
.cx-sql .str{ background:#EEF1E4; border-radius:3px; }
.cx-params{ display:flex; flex-wrap:wrap; gap:6px; align-items:center; font:500 12.5px/1.3 var(--mono); }
.cx-params .rot{ font:600 10.5px/1 var(--titulo); letter-spacing:.1em; text-transform:uppercase; color:#7A5A12; }
.cx-params .par{ background:var(--ambarsuave); border:1px dashed var(--ambar); border-radius:6px; padding:3px 7px; white-space:pre-wrap; word-break:break-word; }
.cx-resp{ font:600 12.5px/1.3 var(--mono); color:var(--si); }
.cx-resp.err{ color:var(--rojo); }
.cx-narr{ min-height:4.4em; padding:10px 12px; background:var(--suave); border-left:4px solid var(--acento); }
.cx-narr code{ font:500 13px/1 var(--mono); background:#fff; padding:2px 5px; border-radius:4px; word-break:break-word; }
pre.cx-consola{ margin:0; font:400 13px/1.45 var(--mono); background:#1B1B1B; color:#EDEDED; padding:10px 12px; overflow-x:auto; white-space:pre; min-height:3.2em; max-height:300px; overflow-y:auto; }
pre.cx-consola .nuevo{ color:#fff; font-weight:600; }
pre.cx-consola .err{ color:#F2A7B6; }
.cx-mandos{ display:flex; gap:8px; flex-wrap:wrap; align-items:center; }
.cx-mandos button{ font:600 14px/1 var(--titulo); min-height:40px; padding:0 14px; border:2px solid var(--tinta); background:#fff; color:var(--tinta); border-radius:6px; cursor:pointer; }
.cx-mandos button.pri{ background:var(--acento); border-color:var(--acento); color:#fff; }
.cx-mandos button:disabled{ opacity:.4; cursor:default; }
.cx-mandos button:focus-visible{ outline:3px solid var(--acento); outline-offset:2px; }
.cx-cuenta{ font:500 12.5px/1 var(--mono); color:var(--banda); margin-left:auto; }
`;

const PLANTILLA = `
<div class="cx-cab"><p class="cx-tit"></p><span class="cx-etq"></span></div>
<p class="cx-idea"></p>
<div class="cx-caja"><div class="cx-barra"><span class="cx-leng">Programa</span><span class="cx-donde"></span></div><pre class="cx-codigo"></pre></div>
<div class="cx-caja"><div class="cx-barra negro"><span>Lo que recibe PostgreSQL</span><span>lo cuenta el propio servidor</span></div><div class="cx-envios" aria-live="polite"></div></div>
<p class="cx-narr"></p>
<div class="cx-caja"><div class="cx-barra negro"><span>Lo que escribe el programa</span><span class="cx-cons-donde"></span></div><pre class="cx-consola"></pre></div>
<div class="cx-mandos"><button class="atras" aria-label="Paso atrás">◀</button><button class="pri paso">Paso ▶</button>
  <button class="repro">Reproducir</button><button class="reini">Reiniciar</button><span class="cx-cuenta"></span></div>
`;

const CLAVES = {
  python: "import from as for in if else elif try except finally with def return and or not None True False print len",
  r: "library function if else for in TRUE FALSE NULL NA return",
};
const SQL = new Set(("select from where group by having order limit and or not null is in as update set delete insert into values " +
  "begin commit rollback count").split(" "));

const esc = s => String(s).replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
const codigo = s => "<code>" + esc(s) + "</code>";
const lista = xs => xs.length < 2 ? xs.join("") : xs.slice(0, -1).join(", ") + " y " + xs[xs.length - 1];
const huecos = s => esc(s).replace(/(\$\d+|%s|\{\})/g, '<span class="hueco">$1</span>');

// colorea una línea de Python o de R: comentarios, textos (con los huecos $1, %s, {} marcados), números y palabras clave
function colorea(texto, claves) {
  const re = /(#[^\n]*)|([fr]?"(?:[^"\\]|\\.)*"|[fr]?'(?:[^'\\]|\\.)*')|(\b\d+(?:\.\d+)?\b)|([A-Za-z_][A-Za-z_0-9.]*)|([\s\S])/g;
  let m, out = "";
  while ((m = re.exec(texto))) {
    if (m[1]) out += '<span class="com">' + esc(m[1]) + "</span>";
    else if (m[2]) out += '<span class="str">' + huecos(m[2]) + "</span>";
    else if (m[3]) out += '<span class="num">' + esc(m[3]) + "</span>";
    else if (m[4]) out += claves.has(m[4]) ? '<span class="kw">' + esc(m[4]) + "</span>" : esc(m[4]);
    else out += esc(m[5]);
  }
  return out;
}

// el SQL que ha llegado: palabras clave, textos entre comillas simples (con '' dentro) y los $1
function coloreaSQL(texto) {
  const re = /('(?:[^']|'')*'?)|(\$\d+)|([A-Za-z_][A-Za-z_0-9]*)|([\s\S])/g;
  let m, out = "";
  while ((m = re.exec(texto))) {
    if (m[1]) out += '<span class="str">' + esc(m[1]) + "</span>";
    else if (m[2]) out += '<span class="hueco">' + esc(m[2]) + "</span>";
    else if (m[3]) out += SQL.has(m[3].toLowerCase()) ? '<span class="kw">' + esc(m[3]) + "</span>" : esc(m[3]);
    else out += esc(m[4]);
  }
  return out;
}

function render({ model, el }) {
  const C = model.get("config") || {};
  const archivo = model.get("archivo");
  if (!archivo) { el.textContent = "Falta la traza: ejecuta herramientas/conexion.py sobre este programa."; return; }
  el.innerHTML = '<p style="font:500 13px/1.4 sans-serif;color:#6B6B6B;margin:0;padding:12px 0">Cargando el visualizador…</p>';
  return fetch(new URL("../" + archivo, import.meta.url))
    .then(r => { if (!r.ok) throw new Error(r.status); return r.json(); })
    .then(t => { el.innerHTML = ""; dibuja(el, C, t); })
    .catch(() => { el.textContent = "No se ha podido cargar el visualizador (" + archivo + ")."; });
}

function dibuja(el, C, D) {
  el.innerHTML = "<style>" + ESTILOS + '</style><div class="cx">' + PLANTILLA + "</div>";
  const q = s => el.querySelector(s);
  const py = D.lenguaje === "python", L = py ? "Python" : "R", lib = py ? "psycopg" : "RPostgres";
  const claves = new Set(CLAVES[D.lenguaje].split(" "));
  const lineas = D.codigo.replace(/\n$/, "").split("\n");
  const codigoDe = p => lineas.slice(p.lineas[0] - 1, p.lineas[1]).join("\n");
  q(".cx-tit").textContent = C.titulo || "Un programa y PostgreSQL";
  q(".cx-etq").textContent = C.etiqueta || L;
  q(".cx-idea").textContent = C.idea || "";
  q(".cx-leng").textContent = "Programa · " + L;
  const notas = C.notas || {};

  function pintaCodigo(n) {
    const p = n >= 0 ? D.pasos[n] : null;
    q(".cx-codigo").innerHTML = lineas.map((l, i) => {
      const activa = p && i + 1 >= p.lineas[0] && i + 1 <= p.lineas[1];
      const err = p && p.error && p.error.linea === i + 1;
      return '<span class="ln' + (activa ? " activa" : "") + (err ? " error" : "") + '"><span class="no">' + (i + 1) + "</span><span>" + (colorea(l, claves) || " ") + "</span></span>";
    }).join("");
    q(".cx-donde").textContent = p ? (p.lineas[0] === p.lineas[1] ? "línea " + p.lineas[0] : "líneas " + p.lineas[0] + "–" + p.lineas[1]) : "";
  }

  // ¿lo ha escrito el programa, o lo ha mandado la biblioteca por su cuenta?
  const suya = (e, p) => /^(BEGIN|COMMIT|ROLLBACK)$/i.test(e.sql.trim()) ? !new RegExp("[\"']\\s*" + e.sql.trim() + "\\b", "i").test(codigoDe(p))
    : /dbConnect\(/.test(codigoDe(p));

  function tarjeta(e, p, ahora) {
    let tipo;
    if (e.rechazada) tipo = "No la entiende";
    else if (e.preparada && e.preparada !== "<unnamed>") tipo = "Preparada · " + e.preparada;
    else if (e.parametros) tipo = "Instrucción y valores aparte";
    else if (e.preparada) tipo = "Instrucción, sin valores";
    else tipo = "Texto entero";
    const extra = suya(e, p) ? '<span class="suya">la envía ' + lib + " por su cuenta</span>" : "";
    let h = '<div class="cx-env' + (ahora ? " ahora" : "") + (e.rechazada ? " rechazada" : "") + '"><div class="cx-tipo"><span>' + tipo + "</span>" + extra + "</div>" +
      '<div class="cx-sql">' + coloreaSQL(e.sql) + "</div>";
    if (e.parametros) h += '<div class="cx-params"><span class="rot">aparte</span>' + e.parametros.map(([k, v]) => '<span class="par">' + esc(k + " = " + v) + "</span>").join("") + "</div>";
    if (e.error) h += '<div class="cx-resp err">✗ ' + esc(e.error) + "</div>";
    else if (e.respuesta) h += '<div class="cx-resp">→ ' + esc(e.respuesta) + "</div>";
    return h + "</div>";
  }

  function pintaEnvios(n) {
    const caja = q(".cx-envios");
    let h = "";
    D.pasos.forEach((p, i) => { if (i <= n) p.envios.forEach(e => { h += tarjeta(e, p, i === n); }); });
    caja.innerHTML = h || '<p class="cx-vacio">Todavía no ha llegado nada.</p>';
    const ult = caja.querySelector(".ahora");
    if (ult) caja.scrollTop = ult.offsetTop - caja.offsetTop - 8; else caja.scrollTop = caja.scrollHeight;
  }

  function pintaConsola(n) {
    let h = "";
    D.pasos.forEach((p, i) => {
      if (i > n || !p.salida) return;
      let t = esc(p.salida);
      if (p.error) { const k = p.salida.indexOf("Traceback") >= 0 ? p.salida.indexOf("Traceback") : p.salida.indexOf("Error:");
        t = esc(p.salida.slice(0, k)) + '<span class="err">' + esc(p.salida.slice(k)) + "</span>"; }
      h += i === n ? '<span class="nuevo">' + t + "</span>" : t;
    });
    const c = q(".cx-consola");
    c.innerHTML = h;
    c.scrollTop = c.scrollHeight;
  }

  // ¿queda una transacción abierta (un BEGIN sin su COMMIT o ROLLBACK) antes del paso n?
  const abierta = n => { let a = false; D.pasos.slice(0, n).forEach(x => {
    if (/connect\(|\.close\(\)|dbDisconnect\(/.test(codigoDe(x))) a = false;   // otra conexión
    x.envios.forEach(e => { if (/^BEGIN$/i.test(e.sql)) a = true; if (/^(COMMIT|ROLLBACK)$/i.test(e.sql)) a = false; }); }); return a; };

  function narra(n) {
    const p = D.pasos[n], cod = codigoDe(p), partes = [];
    const es = re => re.test(cod);
    const propias = p.envios.filter(e => !suya(e, p)), deSuyo = p.envios.filter(e => suya(e, p));
    if (py && es(/\bconnect\(/) && !p.envios.length)
      partes.push(codigo("psycopg.connect") + " abre una <b>conexión</b> con PostgreSQL: el canal por el que el programa le manda instrucciones y recibe las respuestas. Al abrirla no envía ninguna instrucción.");
    else if (!py && es(/dbConnect\(/))
      partes.push(codigo("dbConnect") + " abre una <b>conexión</b> con PostgreSQL. Y RPostgres, por su cuenta, envía " + deSuyo.length + " instrucciones para prepararla: " +
        lista(deSuyo.map(e => codigo(e.sql))) + ".");
    else if (es(/\.close\(\)|dbDisconnect\(/) && !p.envios.length)
      partes.push((py ? codigo("con.close()") : codigo("dbDisconnect")) + " cierra la conexión. No envía ninguna instrucción." +
        (py && abierta(n) ? " La transacción que había abierto psycopg se queda sin " + codigo("COMMIT") + ": al cerrarse la conexión, PostgreSQL la deshace." : ""));
    else if (!p.envios.length && !p.error && /^\s*def\s+\w+|<-\s*function\s*\(/.test(cod))
      partes.push((py ? codigo("def") + " define la función " + codigo((cod.match(/def\s+(\w+)/) || [])[1] || "") : "Se define una función") +
        ": guarda sus instrucciones, que no se ejecutan hasta que alguien la llame. Todavía no habla con PostgreSQL.");
    else if (!p.envios.length && !p.error)
      partes.push((p.lineas[0] === p.lineas[1] ? "Esta línea no habla con PostgreSQL: es " : "Estas líneas no hablan con PostgreSQL: son ") + L + " de siempre." + (p.salida ? " El programa escribe lo que se ve abajo." : ""));
    const yaBegin = D.pasos.slice(0, n).some(x => x.envios.some(e => e.sql === "BEGIN"));
    if (deSuyo.some(e => e.sql === "BEGIN"))
      partes.push(yaBegin ? "psycopg vuelve a enviar " + codigo("BEGIN") + " por su cuenta: abre otra transacción."
        : "Antes, psycopg envía " + codigo("BEGIN") + " por su cuenta: abre una transacción (capítulo 19). Desde aquí, lo que cambie esta conexión es provisional hasta un " + codigo("COMMIT") + ".");
    const finales = [];
    deSuyo.forEach(e => {
      if (e.sql === "COMMIT") finales.push("Al terminar el " + codigo("with") + ", psycopg envía " + codigo("COMMIT") + ": guarda lo hecho, y cierra la conexión.");
      if (e.sql === "ROLLBACK") finales.push(codigo("rollback()") + " envía " + codigo("ROLLBACK") + ": deshace la transacción, y la conexión queda lista para otra.");
    });
    const conParam = propias.filter(e => e.parametros), texto = propias.filter(e => !e.parametros && !e.rechazada && !/^(BEGIN|COMMIT|ROLLBACK)$/.test(e.sql));
    const rech = propias.filter(e => e.rechazada);
    if (texto.length) {
      const pegado = /f["']|paste0?\(|\+\s*\w+\s*\+/.test(D.codigo);
      partes.push(texto.length === 1 ? "PostgreSQL recibe el <b>texto entero</b> de la instrucción" + (pegado && /'/.test(texto[0].sql) ? ", con el valor ya pegado dentro: " + codigo(texto[0].sql) + "." : ".")
        : "PostgreSQL recibe " + texto.length + " instrucciones, cada una con su texto entero.");
      if (!py && texto.every(e => e.preparada)) partes.push("RPostgres la envía por el camino de los parámetros aunque no lleve ninguno.");
    }
    const yaParam = D.pasos.slice(0, n).some(x => x.envios.some(e => e.parametros));
    if (conParam.length && yaParam && conParam.length === 1)
      partes.push("Otra vez, la instrucción con " + lista(conParam[0].parametros.map(x => codigo(x[0]))) + ", y aparte " + lista(conParam[0].parametros.map(([k, v]) => codigo(k + " = " + v))) + ".");
    else if (conParam.length) {
      const e = conParam[0];
      partes.push((conParam.length === 1 ? "PostgreSQL recibe la instrucción con " : "PostgreSQL recibe " + conParam.length + " veces la misma instrucción, con ") +
        e.parametros.map(x => codigo(x[0])).join(", ") + " en el lugar de " + (e.parametros.length === 1 ? "cada valor" : "los valores") + ", y " +
        (conParam.length === 1 ? (e.parametros.length === 1 ? "el valor" : "los valores") : "cada vez su valor") + " <b>aparte</b>: " +
        conParam.map(x => x.parametros.map(([k, v]) => codigo(k + " = " + v)).join(", ")).join("; ") +
        ". PostgreSQL entiende primero la instrucción, y solo después pone cada valor en su sitio: un valor nunca puede cambiar la instrucción." +
        (py ? " Los " + codigo("%s") + " del programa los ha cambiado psycopg por " + codigo("$1") + ", " + codigo("$2") + "…" : ""));
      if (conParam.some(x => x.preparada && x.preparada !== "<unnamed>"))
        partes.push("Ya no va como " + codigo("<unnamed>") + ": psycopg ha pedido a PostgreSQL que la prepare y la guarde con un nombre, " + codigo(conParam.find(x => x.preparada !== "<unnamed>").preparada) + ".");
    }
    rech.forEach(e => partes.push("PostgreSQL recibe " + codigo(e.sql) + " y no la entiende: <b>" + esc(e.error || "error de sintaxis") + "</b>. No llega a ejecutarla. Ni siquiera la apunta en su registro, por eso aquí sale el texto que mandó el programa."));
    const resp = propias.filter(e => e.respuesta && !e.error);
    if (resp.length === 1 && !conParam.length) partes.push("PostgreSQL contesta " + codigo(resp[0].respuesta) + ".");
    else if (resp.length > 1 || (resp.length && conParam.length)) partes.push("Contesta " + resp.map(e => codigo(e.respuesta)).join(", ") + ".");
    propias.filter(e => e.error && !e.rechazada).forEach(e => partes.push("PostgreSQL contesta con un error: <b>" + esc(e.error) + "</b>."));
    partes.push(...finales);
    if (p.error) partes.push(L + " se para aquí, con el error " + codigo(p.error.tipo) + ", y el resto del programa no se ejecuta." + (py ? " Abajo, lo que escribe Python, sin las líneas de dentro de psycopg." : ""));
    const nota = notas[String(n + 1)];
    if (nota) partes.push(nota);
    return partes.join(" ");
  }

  let k = -1, timer = null;
  function ve(n) {
    k = n;
    pintaCodigo(n); pintaEnvios(n); pintaConsola(n);
    q(".cx-narr").innerHTML = n < 0 ? "El programa, de " + L + ", habla con PostgreSQL a través de " + lib + ". Cada paso es una instrucción del programa; arriba se marca, y en medio sale lo que de verdad le llega a PostgreSQL." : narra(n);
    q(".cx-cuenta").textContent = "paso " + (n + 1) + " de " + D.pasos.length;
    q(".atras").disabled = n < 0;
    q(".paso").disabled = n >= D.pasos.length - 1;
  }
  const para = () => { if (timer) { clearInterval(timer); timer = null; q(".repro").textContent = "Reproducir"; } };
  q(".paso").addEventListener("click", () => { para(); if (k < D.pasos.length - 1) ve(k + 1); });
  q(".atras").addEventListener("click", () => { para(); if (k >= 0) ve(k - 1); });
  q(".reini").addEventListener("click", () => { para(); ve(-1); });
  q(".repro").addEventListener("click", () => {
    if (timer) return para();
    if (k >= D.pasos.length - 1) ve(-1);
    q(".repro").textContent = "Pausa";
    timer = setInterval(() => { if (k >= D.pasos.length - 1) return para(); ve(k + 1); }, 2400);
  });
  ve(-1);
}

export default { render };
