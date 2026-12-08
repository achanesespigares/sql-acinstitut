// sesiones-sql.mjs · el visualizador de dos sesiones (AC Institut · anywidget)
// Dos personas trabajan a la vez con la misma base de datos: la sesión A y la sesión B. Cada paso es
// una instrucción de una de las dos, como en una conversación. Al lado, lo que está guardado de
// verdad (lo que ya tiene COMMIT), que es lo que ve cualquiera que llegue de nuevo.
// Todo sale de datos/trazas/NOMBRE.json, que escribe herramientas/sesiones.py con dos conexiones
// a PostgreSQL: el visualizador no calcula nada, solo lo cuenta.
const ESTILOS = `
.ss{ --acento:#7A1F36; --azul:#1E4A6B; --suave:#F6F0EE; --azulsuave:#E8EEF3; --oscuro:#5A1628; --banda:#6B6B6B;
  --filete:#9A9A9A; --fila:#D4D4D4; --fondo:#F4F4F4; --sub:#333; --tinta:#111; --si:#2D5A48; --sisuave:#E6EFEA; --ambar:#B8862B; --ambarsuave:#FBF0D5;
  --titulo:"Montserrat","Helvetica Neue",Arial,sans-serif; --texto:"Arimo","Liberation Sans",Arial,sans-serif;
  --mono:"IBM Plex Mono",ui-monospace,Menlo,monospace;
  font:400 15px/1.55 var(--texto); color:var(--tinta); background:#fff; display:flex; flex-direction:column; gap:16px;
  padding:16px; border:1px solid var(--fila); border-radius:10px; margin:1.25rem 0; }
.ss *{ box-sizing:border-box; min-width:0; }
.ss p{ margin:0; }
.ss-cab{ display:flex; justify-content:space-between; align-items:baseline; gap:10px; flex-wrap:wrap; }
.ss-tit{ font:700 18px/1.2 var(--titulo); }
.ss-etq{ font:600 10.5px/1 var(--titulo); letter-spacing:.1em; text-transform:uppercase; color:var(--acento);
  border:1.5px solid var(--acento); border-radius:6px; padding:5px 8px; }
.ss-idea{ border-left:4px solid var(--acento); padding:2px 0 2px 12px; color:var(--sub); }
.ss-caja{ border:2px solid var(--tinta); background:#fff; }
.ss-barra{ background:var(--acento); color:#fff; padding:6px 12px; font:600 10.5px/1.2 var(--titulo); letter-spacing:.12em;
  text-transform:uppercase; display:flex; justify-content:space-between; gap:2px 8px; flex-wrap:wrap; }
.ss-barra.negro{ background:var(--tinta); }
pre.ss-codigo{ margin:0; font:400 14px/1.85 var(--mono); overflow-x:auto; background:var(--fondo); padding:6px 0; border:0; }
.ss .ln{ display:flex; align-items:center; white-space:pre; padding-right:12px; border-left:4px solid transparent; min-width:max-content; }
.ss .ln.A{ border-left-color:#E6BCC7; } .ss .ln.B{ border-left-color:#B9CADA; }
.ss .ln.activa.A{ background:#F2DDE2; border-left-color:var(--acento); } .ss .ln.activa.B{ background:#DCE6EF; border-left-color:var(--azul); }
.ss .ln .no{ width:2.4ch; flex:none; text-align:right; color:var(--filete); margin:0 12px 0 8px; }
.ss .kw{ color:var(--acento); font-weight:600; } .ss .str{ color:#4A5A2A; } .ss .num{ color:#1E4A6B; } .ss .com{ color:var(--filete); font-style:italic; }
.ss .ln.B .kw{ color:var(--azul); }
.ss-linea{ display:flex; flex-direction:column; gap:10px; padding:12px; max-height:460px; overflow-y:auto; background:#fff; }
.ss-vacio{ font-size:14px; color:var(--banda); font-style:italic; }
.ss-bur{ max-width:88%; border:1.5px solid var(--fila); border-radius:10px; padding:8px 10px; display:flex; flex-direction:column; gap:6px; background:#fff; }
.ss-bur.A{ align-self:flex-start; border-color:#E6BCC7; }
.ss-bur.B{ align-self:flex-end; border-color:#B9CADA; }
.ss-bur.ultima.A{ border-color:var(--acento); box-shadow:0 0 0 2px #F2DDE2; }
.ss-bur.ultima.B{ border-color:var(--azul); box-shadow:0 0 0 2px #DCE6EF; }
.ss-quien{ font:700 10.5px/1 var(--titulo); letter-spacing:.1em; text-transform:uppercase; }
.ss-bur.A .ss-quien{ color:var(--acento); } .ss-bur.B .ss-quien{ color:var(--azul); }
.ss-sql{ font:500 13px/1.45 var(--mono); white-space:pre-wrap; word-break:break-word; }
pre.ss-sal{ margin:0; font:400 12.5px/1.35 var(--mono); background:#1B1B1B; color:#EDEDED; padding:6px 8px; border-radius:6px; overflow-x:auto; white-space:pre; }
pre.ss-sal.err{ color:#F2A7B6; }
.ss-esp{ font:600 12.5px/1.3 var(--titulo); color:#7A5A12; background:var(--ambarsuave); border:1px dashed var(--ambar); border-radius:6px; padding:6px 8px; }
.ss-bur.sigue{ border-style:dashed; }
.ss-tabla-env{ overflow-x:auto; }
.ss table{ border-collapse:collapse; font:500 13.5px/1.3 var(--mono); width:max-content; min-width:100%; }
.ss th{ background:#fff; text-align:left; padding:6px 10px 5px; border-bottom:2px solid var(--tinta); font-weight:700; }
.ss td{ padding:5px 10px; border-bottom:1px solid var(--fila); white-space:pre; }
.ss td.n{ text-align:right; }
.ss td.cambia{ background:#CFE3D8; font-weight:700; color:var(--si); }
.ss-pie{ font:500 12px/1.3 var(--texto); color:var(--banda); padding:6px 12px 8px; }
.ss-narr{ min-height:4.4em; padding:10px 12px; background:var(--suave); border-left:4px solid var(--acento); }
.ss-narr.B{ background:var(--azulsuave); border-left-color:var(--azul); }
.ss-narr code{ font:500 13px/1 var(--mono); background:#fff; padding:2px 5px; border-radius:4px; }
.ss-mandos{ display:flex; gap:8px; flex-wrap:wrap; align-items:center; }
.ss-mandos button{ font:600 14px/1 var(--titulo); min-height:40px; padding:0 14px; border:2px solid var(--tinta); background:#fff; color:var(--tinta); border-radius:6px; cursor:pointer; }
.ss-mandos button.pri{ background:var(--acento); border-color:var(--acento); color:#fff; }
.ss-mandos button:disabled{ opacity:.4; cursor:default; }
.ss-mandos button:focus-visible{ outline:3px solid var(--acento); outline-offset:2px; }
.ss-cuenta{ font:500 12.5px/1 var(--mono); color:var(--banda); margin-left:auto; }
`;

const PLANTILLA = `
<div class="ss-cab"><p class="ss-tit"></p><span class="ss-etq"></span></div>
<p class="ss-idea"></p>
<div class="ss-caja"><div class="ss-barra"><span>Programa</span><span class="ss-donde"></span></div><pre class="ss-codigo"></pre></div>
<div class="ss-caja"><div class="ss-barra negro"><span>Las dos sesiones</span><span>A a la izquierda · B a la derecha</span></div><div class="ss-linea" aria-live="polite"></div></div>
<p class="ss-narr"></p>
<div class="ss-caja"><div class="ss-barra negro"><span class="ss-gtit">Lo guardado</span><span>lo que ve quien llega ahora</span></div>
  <div class="ss-tabla-env"></div><p class="ss-pie"></p></div>
<div class="ss-mandos"><button class="atras" aria-label="Paso atrás">◀</button><button class="pri paso">Paso ▶</button>
  <button class="repro">Reproducir</button><button class="reini">Reiniciar</button><span class="ss-cuenta"></span></div>
`;

const PALABRAS = new Set(("select from where group by having order limit offset distinct as and or not null is in between like " +
  "join on update set delete insert into values begin commit rollback isolation level read committed repeatable serializable " +
  "for share nowait skip locked round avg count sum transaction start lock table").split(" "));

const esc = s => String(s).replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
const codigo = s => "<code>" + esc(s) + "</code>";

function colorea(texto) {
  const re = /(--[^\n]*)|('(?:[^']|'')*')|(\b\d+(?:\.\d+)?\b)|([A-Za-z_][A-Za-z_0-9]*)|([\s\S])/g;
  let m, out = "";
  while ((m = re.exec(texto))) {
    if (m[1]) out += '<span class="com">' + esc(m[1]) + "</span>";
    else if (m[2]) out += '<span class="str">' + esc(m[2]) + "</span>";
    else if (m[3]) out += '<span class="num">' + esc(m[3]) + "</span>";
    else if (m[4]) out += PALABRAS.has(m[4].toLowerCase()) ? '<span class="kw">' + esc(m[4]) + "</span>" : esc(m[4]);
    else out += esc(m[5]);
  }
  return out;
}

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
  el.innerHTML = "<style>" + ESTILOS + '</style><div class="ss">' + PLANTILLA + "</div>";
  const q = s => el.querySelector(s);
  const T = D.codigo.replace(/\n$/, "");
  const nombre = s => "Sesión " + s + (C.nombres && C.nombres[s] ? " · " + C.nombres[s] : "");
  const otra = s => (s === "A" ? "B" : "A");
  const sqlDe = p => T.slice(p.inicio, p.fin).trim();
  q(".ss-tit").textContent = C.titulo || "Dos sesiones";
  q(".ss-etq").textContent = C.etiqueta || "transacciones";
  q(".ss-idea").textContent = C.idea || "";

  // de quién es cada línea del programa
  const lineas = T.split("\n");
  let quien = null, pos = 0;
  const deLinea = lineas.map(l => { const m = l.match(/^\s*--\s*Sesión\s+([AB])\s*$/); if (m) quien = m[1]; const r = { ini: pos, fin: pos + l.length, s: quien }; pos += l.length + 1; return r; });

  // el estado de cada sesión, paso a paso, para la narración
  const estado = [];
  const st = { A: { tx: false, nivel: "READ COMMITTED", rota: false, cambio: false }, B: { tx: false, nivel: "READ COMMITTED", rota: false, cambio: false } };
  const cambia = r => r.estado === "hecho" && /^(UPDATE|DELETE|INSERT)/.test(r.tag || "") && Number((r.tag || "").split(" ").pop()) > 0;
  D.pasos.forEach(p => {
    const s = p.sesion, sql = sqlDe(p).toUpperCase().replace(/\s+/g, " ");
    const antes = JSON.parse(JSON.stringify(st));
    if (/^(BEGIN|START TRANSACTION)/.test(sql) && p.estado === "hecho") { st[s].tx = true; st[s].rota = false; st[s].cambio = false; st[s].nivel = /REPEATABLE READ/.test(sql) ? "REPEATABLE READ" : /SERIALIZABLE/.test(sql) ? "SERIALIZABLE" : "READ COMMITTED"; }
    else if (/^(COMMIT|ROLLBACK|END|ABORT)/.test(sql)) { st[s].tx = false; st[s].rota = false; st[s].cambio = false; st[s].nivel = "READ COMMITTED"; }
    else if (p.estado === "error" && st[s].tx) st[s].rota = true;
    else if (st[s].tx && cambia(p)) st[s].cambio = true;
    (p.sueltas || []).forEach(r => { if (!st[r.sesion].tx) return; if (r.estado === "error") st[r.sesion].rota = true; else if (cambia(r)) st[r.sesion].cambio = true; });
    estado.push({ antes, despues: JSON.parse(JSON.stringify(st)) });
  });

  function explicaFin(r) {
    const sql = sqlDe(D.pasos[r.paso]).toUpperCase();
    if (r.estado === "error" && /check constraint/.test(r.mensaje))
      return "Al seguir, hace la cuenta con la fila tal como ha quedado, y la fila nueva no cumple la regla " + codigo("CHECK") + " de la tabla. PostgreSQL la rechaza: " + esc(r.mensaje) + ".";
    if (r.estado === "error") return "Pero no puede: " + esc(r.mensaje) + ".";
    if (/^UPDATE|^DELETE/.test(sql) && / 0$/.test(r.tag || ""))
      return "Al seguir, vuelve a mirar el " + codigo("WHERE") + " en la fila tal como ha quedado, y ya no lo cumple: " + codigo(r.tag) + ", no cambia nada.";
    if (/^UPDATE|^DELETE/.test(sql))
      return "Al seguir, vuelve a mirar el " + codigo("WHERE") + " en la fila tal como ha quedado; la sigue cumpliendo, y la cambia otra vez: " + codigo(r.tag) + ".";
    if (/^SELECT/.test(sql)) return "Su " + codigo("SELECT") + " termina y lee la fila tal como ha quedado.";
    return "Su instrucción termina: " + codigo(r.tag || "") + ".";
  }

  function narra(i) {
    const p = D.pasos[i], s = p.sesion, sql = sqlDe(p).toUpperCase().replace(/\s+/g, " ");
    const ea = estado[i].antes[s];
    let t = "<b>" + esc(nombre(s)) + ".</b> ";
    if (p.estado === "espera") {
      t += /FOR UPDATE|FOR SHARE/.test(sql)
        ? "Tiene que <b>esperar</b>: quiere bloquear una fila que la sesión " + otra(s) + " ya tiene bloqueada, y su transacción no ha terminado."
        : "Tiene que <b>esperar</b>: la sesión " + otra(s) + " ha cambiado o bloqueado esa fila, y su transacción no ha terminado. PostgreSQL no le contesta hasta entonces.";
      return t;
    }
    if (p.estado === "error") {
      t += "PostgreSQL rechaza la instrucción: " + esc(p.mensaje) + ".";
      if (/could not serialize/.test(p.mensaje)) t += " Con " + codigo(ea.nivel) + ", la sesión no puede cambiar una fila que otra sesión ha cambiado y guardado después de empezar la suya: su foto ya no vale, y tendría que volver a empezar.";
      else if (/current transaction is aborted/.test(p.mensaje)) t += " Después de un error, la transacción está rota: no hará nada más hasta el " + codigo("ROLLBACK") + ".";
      else if (/deadlock/.test(p.mensaje)) t += " Las dos sesiones se esperaban la una a la otra, y ninguna podía seguir: PostgreSQL lo detecta y anula la transacción de una.";
      return t;
    }
    if (/^(BEGIN|START TRANSACTION)/.test(sql)) {
      t += "Abre una transacción. Desde aquí, sus cambios son provisionales: solo los ve ella, hasta el " + codigo("COMMIT") + ".";
      if (/REPEATABLE READ|SERIALIZABLE/.test(sql)) t += " Con " + codigo(/SERIALIZABLE/.test(sql) ? "SERIALIZABLE" : "REPEATABLE READ") + ", toda la transacción verá la base de datos como estaba en su primera consulta.";
    } else if (/^(COMMIT|END)/.test(sql)) {
      t += ea.rota ? "Su transacción estaba rota por un error: el " + codigo("COMMIT") + " no guarda nada, la deshace (psql escribe ROLLBACK)." :
        !ea.cambio ? "Cierra su transacción. No había cambiado ninguna fila, así que no hay nada nuevo que guardar." :
        "Confirma: sus cambios quedan guardados, y desde ahora los ve todo el mundo. Suelta sus bloqueos.";
    } else if (/^(ROLLBACK|ABORT)/.test(sql)) {
      t += "Deshace todo lo que había hecho desde el " + codigo("BEGIN") + " y suelta sus bloqueos. Lo guardado no cambia.";
    } else if (/^(UPDATE|DELETE|INSERT)/.test(sql)) {
      const n = Number((p.tag || "").split(" ").pop());
      if (n === 0) t += "No cambia ninguna fila: ninguna cumple el " + codigo("WHERE") + ".";
      else if (ea.tx) t += "Cambia " + (n === 1 ? "1 fila" : n + " filas") + ", pero dentro de su transacción: ella ya ve el cambio, y la sesión " + otra(s) + " sigue viendo lo de antes. Lo guardado todavía no cambia. Y la fila queda <b>bloqueada</b>: nadie más puede cambiarla hasta que esta sesión termine.";
      else t += "Sin " + codigo("BEGIN") + ", cada instrucción es una transacción entera: el cambio se guarda en el acto, y lo guardado cambia.";
    } else if (/^SELECT/.test(sql)) {
      t += "Lee. ";
      if (/FOR UPDATE/.test(sql)) t += "Con " + codigo("FOR UPDATE") + ", además, <b>bloquea</b> las filas que lee, como si fuera a cambiarlas: nadie más podrá cambiarlas ni bloquearlas hasta que esta sesión termine.";
      else if (ea.tx && ea.nivel !== "READ COMMITTED") t += "Con " + codigo(ea.nivel) + ", ve la base de datos como estaba en la primera consulta de su transacción, aunque después otra sesión haya guardado cambios.";
      else if (ea.tx) t += "Con " + codigo("READ COMMITTED") + ", el nivel de siempre, cada consulta ve lo guardado en ese momento, más los cambios propios sin guardar.";
      else t += "Ve lo guardado en este momento.";
    } else if (/^ALTER TABLE/.test(sql)) {
      t += "Cambia la tabla" + (/ADD CONSTRAINT|CHECK/.test(sql) ? ": le pone una regla que PostgreSQL mirará en cada fila que se guarde, venga de la sesión que venga" : "") + "." + (ea.tx ? "" : " Sin " + codigo("BEGIN") + ", se guarda en el acto.");
    } else t += "psql escribe " + codigo(p.tag || "") + ".";
    (p.sueltas || []).forEach(r => { t += " <b>Entonces, la sesión " + r.sesion + "</b>, que esperaba, sigue. " + explicaFin(r); });
    return t;
  }

  function burbuja(s, cab, sql, cuerpo, clase) {
    return '<div class="ss-bur ' + s + (clase ? " " + clase : "") + '"><span class="ss-quien">' + esc(cab) + "</span>" +
      (sql ? '<span class="ss-sql">' + colorea(sql) + "</span>" : "") + cuerpo + "</div>";
  }
  const salida = r => '<pre class="ss-sal' + (r.estado === "error" ? " err" : "") + '">' + esc((r.salida || "").replace(/\n$/, "")) + "</pre>";

  function pintaLinea(n) {
    if (n < 0) { q(".ss-linea").innerHTML = '<p class="ss-vacio">Pulsa <b>Paso ▶</b>: la primera instrucción es de la sesión ' + D.pasos[0].sesion + ".</p>"; return; }
    let html = "";
    for (let i = 0; i <= n; i++) {
      const p = D.pasos[i], ult = i === n ? "ultima" : "";
      const terminada = D.pasos.slice(i + 1, n + 1).some(x => (x.sueltas || []).some(r => r.paso === i));
      const cuerpo = p.estado === "espera"
        ? '<span class="ss-esp">' + (terminada ? "Esperó… (sigue más abajo)" : "Espera…") + "</span>" : salida(p);
      html += burbuja(p.sesion, nombre(p.sesion), sqlDe(p), cuerpo, ult);
      (p.sueltas || []).forEach(r => { html += burbuja(r.sesion, nombre(r.sesion) + " · sigue", "", salida(r), "sigue " + ult); });
    }
    const L = q(".ss-linea");
    L.innerHTML = html;
    L.scrollTop = L.scrollHeight;
  }

  function pintaGuardado(n) {
    const g = n < 0 ? D.guardado_inicial : D.pasos[n].guardado;
    const prev = n < 0 ? null : (n === 0 ? D.guardado_inicial : D.pasos[n - 1].guardado);
    const env = q(".ss-tabla-env");
    if (!g) { env.innerHTML = ""; q(".ss-pie").textContent = ""; return; }
    q(".ss-gtit").textContent = "Lo guardado · " + g.tabla;
    const num = v => v !== null && /^-?\d+(\.\d+)?$/.test(v);
    env.innerHTML = "<table><thead><tr>" + g.columnas.map(c => "<th>" + esc(c) + "</th>").join("") + "</tr></thead><tbody>" +
      g.filas.map((f, i) => "<tr>" + f.map((v, j) => {
        const cambia = prev && prev.filas[i] && prev.filas[i][j] !== v;
        return '<td class="' + [num(v) ? "n" : "", cambia ? "cambia" : ""].join(" ") + '">' + (v === null ? "" : esc(v)) + "</td>";
      }).join("") + "</tr>").join("") + "</tbody></table>";
    const cambio = prev && JSON.stringify(prev.filas) !== JSON.stringify(g.filas);
    q(".ss-pie").textContent = n < 0 ? "Antes de empezar." : cambio ? "Ha cambiado en este paso: en verde." : "No ha cambiado en este paso.";
  }

  function pintaCodigo(n) {
    const p = n >= 0 ? D.pasos[n] : null;
    q(".ss-codigo").innerHTML = lineas.map((l, i) => {
      const r = deLinea[i];
      const activa = p && r.fin > p.inicio && r.ini < p.fin;
      return '<span class="ln ' + (r.s || "") + (activa ? " activa" : "") + '"><span class="no">' + (i + 1) + "</span><span>" + (colorea(l) || " ") + "</span></span>";
    }).join("");
    q(".ss-donde").textContent = p ? nombre(p.sesion) + " · instrucción " + (n + 1) : "";
  }

  let k = -1, timer = null;
  function ve(n) {
    k = n;
    pintaCodigo(n);
    pintaLinea(n);
    pintaGuardado(n);
    const narr = q(".ss-narr");
    narr.innerHTML = n < 0 ? "Dos sesiones, dos conexiones a la misma base de datos: como dos personas en dos ordenadores. Cada paso es una instrucción de una de las dos." : narra(n);
    narr.classList.toggle("B", n >= 0 && D.pasos[n].sesion === "B");
    q(".ss-cuenta").textContent = "paso " + (n + 1) + " de " + D.pasos.length;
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
    timer = setInterval(() => { if (k >= D.pasos.length - 1) return para(); ve(k + 1); }, 2200);
  });
  ve(-1);
}

export default { render };
