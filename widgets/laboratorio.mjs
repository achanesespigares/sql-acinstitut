// laboratorio.mjs · el laboratorio de SQL (AC Institut · anywidget)
// PostgreSQL de verdad dentro del navegador: PGlite, PostgreSQL compilado a WebAssembly
// (https://pglite.dev, licencias Apache 2.0 y PostgreSQL). La base de datos del libro
// (datos/academia.sql) se carga al abrir la página; el lector escribe sus consultas y ve
// cada resultado como una tabla, con el nombre y el tipo de cada columna.
const PGLITE = "https://cdn.jsdelivr.net/npm/@electric-sql/pglite@0.6.2/dist/index.js";
const EJEMPLO = "SELECT nombre, edad, nota\nFROM alumnos;";

const ESTILOS = `
.lq{ --acento:#7A1F36; --suave:#F6F0EE; --oscuro:#5A1628; --banda:#6B6B6B; --filete:#9A9A9A; --fila:#D4D4D4; --fondo:#F4F4F4; --tinta:#111;
  --titulo:"Montserrat","Helvetica Neue",Arial,sans-serif; --texto:"Arimo","Liberation Sans",Arial,sans-serif; --mono:"IBM Plex Mono",ui-monospace,Menlo,monospace;
  font:400 15px/1.55 var(--texto); color:var(--tinta); display:flex; flex-direction:column; gap:14px; margin:1rem 0; }
.lq *{ box-sizing:border-box; min-width:0; }
.lq-caja{ border:2px solid var(--tinta); background:#fff; }
.lq-barra{ background:var(--acento); color:#fff; padding:6px 12px; font:600 10.5px/1.2 var(--titulo); letter-spacing:.12em; text-transform:uppercase;
  display:flex; justify-content:space-between; gap:2px 8px; flex-wrap:wrap; }
.lq-barra.negro{ background:var(--tinta); }
.lq textarea{ display:block; width:100%; min-height:150px; border:0; padding:10px 12px; font:400 15px/1.6 var(--mono); background:var(--fondo); resize:vertical; color:var(--tinta); }
.lq textarea:focus{ outline:3px solid var(--acento); outline-offset:-3px; }
.lq-mandos{ display:flex; gap:8px; flex-wrap:wrap; align-items:center; }
.lq-mandos button{ font:600 14px/1 var(--titulo); min-height:40px; padding:0 14px; border:2px solid var(--tinta); background:#fff; color:var(--tinta); border-radius:6px; cursor:pointer; }
.lq-mandos button.pri{ background:var(--acento); border-color:var(--acento); color:#fff; }
.lq-mandos button:disabled{ opacity:.4; cursor:default; }
.lq-estado{ font:500 12.5px/1.3 var(--mono); color:var(--banda); margin-left:auto; }
.lq-res{ display:flex; flex-direction:column; gap:12px; }
.lq-env{ overflow:auto; max-height:420px; }
.lq table{ border-collapse:collapse; font:500 13.5px/1.3 var(--mono); width:max-content; min-width:100%; }
.lq th{ position:sticky; top:0; background:#fff; text-align:left; padding:6px 10px 5px; border-bottom:2px solid var(--tinta); }
.lq th .nc{ display:block; font:700 13.5px/1.2 var(--mono); }
.lq th .tc{ display:block; font:500 10.5px/1.2 var(--titulo); letter-spacing:.04em; color:var(--acento); margin-top:3px; }
.lq td{ padding:5px 10px; border-bottom:1px solid var(--fila); white-space:pre; }
.lq td.n{ text-align:right; }
.lq .nulo{ font:600 10.5px/1 var(--titulo); letter-spacing:.06em; color:var(--banda); border:1px dashed var(--filete); border-radius:3px; padding:2px 4px; }
.lq-msg{ padding:10px 12px; font:500 14px/1.45 var(--texto); }
.lq-msg.error{ background:#F3E3E6; color:var(--oscuro); }
.lq-msg code{ font:500 13px/1 var(--mono); }
`;
const NUMERICOS = /^(integer|bigint|smallint|numeric|real|double precision)/;
const esc = s => String(s).replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));

function render({ el }) {
  el.innerHTML = "<style>" + ESTILOS + `</style><div class="lq">
    <div class="lq-caja"><div class="lq-barra"><span>Tu programa</span><span>PostgreSQL en el navegador</span></div>
      <textarea spellcheck="false" aria-label="Escribe aquí tus instrucciones de SQL"></textarea></div>
    <div class="lq-mandos"><button class="pri ejecuta" disabled>Ejecutar</button><button class="reinicia" disabled>Datos como al principio</button>
      <span class="lq-estado">Cargando PostgreSQL…</span></div>
    <div class="lq-res" aria-live="polite"></div></div>`;
  const q = s => el.querySelector(s);
  const ta = q("textarea"), estado = q(".lq-estado"), res = q(".lq-res");
  ta.value = EJEMPLO;
  let db = null, tipos = new Map();

  // la base de datos entera del libro: academia.sql y lo que añade cada capítulo (academia-NN.sql)
  const ARCHIVOS = ["academia.sql", "academia-06.sql", "academia-08.sql", "academia-11.sql", "academia-13.sql", "academia-14.sql", "academia-15.sql", "academia-18.sql", "academia-19.sql"];
  const datos = () => Promise.all(ARCHIVOS.map(a => fetch(new URL("../datos/" + a, import.meta.url)).then(r => r.text())))
    .then(ts => ts.join("\n"));
  async function nueva() {
    const { PGlite, types } = await import(PGLITE);
    // todos los valores como texto, tal como los escribe PostgreSQL (los mismos que en el libro)
    const parsers = {};
    Object.values(types).forEach(oid => { if (typeof oid === "number") parsers[oid] = v => v; });
    const base = new PGlite({ parsers });
    await base.exec(await datos());
    const r = await base.query("SELECT version() AS v");
    return [base, r.rows[0].v.split(" ").slice(0, 2).join(" ")];
  }
  async function tipo(oid) {
    if (!tipos.has(oid)) tipos.set(oid, (await db.query("SELECT format_type($1, NULL) AS t", [oid])).rows[0].t);
    return tipos.get(oid);
  }
  // PGlite entrega las listas (text[], integer[]…) ya convertidas: se escriben como psql, {u,"a b",NULL}
  const lista = v => !Array.isArray(v) ? v : "{" + v.map(x => x === null ? "NULL" : Array.isArray(x) ? lista(x) :
    (String(x) === "" || /[\s,{}"\\]/.test(String(x)) || /^null$/i.test(String(x)) ? '"' + String(x).replace(/["\\]/g, "\\$&") + '"' : String(x))).join(",") + "}";
  async function pinta(resultados) {
    res.innerHTML = "";
    for (const r of resultados) {
      const caja = document.createElement("div");
      caja.className = "lq-caja";
      if (!r.fields || !r.fields.length) {
        caja.innerHTML = '<div class="lq-barra negro"><span>Hecho</span><span>' + (r.affectedRows != null ? r.affectedRows + (r.affectedRows === 1 ? " fila afectada" : " filas afectadas") : "") + "</span></div>";
        res.appendChild(caja);
        continue;
      }
      const ts = await Promise.all(r.fields.map(f => tipo(f.dataTypeID)));
      const filas = r.rows.map(f => "<tr>" + r.fields.map((c, i) => {
        const v = lista(f[c.name]);
        return v === null || v === undefined ? '<td><span class="nulo">NULL</span></td>' : "<td" + (NUMERICOS.test(ts[i]) ? ' class="n"' : "") + ">" + esc(v) + "</td>";
      }).join("") + "</tr>").join("");
      caja.innerHTML = '<div class="lq-barra negro"><span>Resultado</span><span>' + r.rows.length + (r.rows.length === 1 ? " fila" : " filas") + "</span></div>" +
        '<div class="lq-env"><table><thead><tr>' + r.fields.map((c, i) => "<th><span class='nc'>" + esc(c.name) + "</span><span class='tc'>" + esc(ts[i]) + "</span></th>").join("") +
        "</tr></thead><tbody>" + filas + "</tbody></table></div>";
      res.appendChild(caja);
    }
  }
  async function ejecuta() {
    // sin instrucciones (nada escrito, o solo comentarios y puntos y comas) no hay nada que mandar
    if (!ta.value.replace(/--.*|\/\*[\s\S]*?\*\//g, "").replace(/[\s;]/g, "")) {
      res.innerHTML = '<p class="lq-msg">No hay ninguna instrucción que ejecutar.</p>';
      return;
    }
    q(".ejecuta").disabled = true;
    try {
      // las consultas de una en una no las separa PGlite: exec las ejecuta todas y devuelve un resultado por cada una
      const r = await db.exec(ta.value);
      await pinta(r);
    } catch (e) {
      res.innerHTML = '<p class="lq-msg error"><b>ERROR:</b> ' + esc(e.message) + "</p>";
    }
    q(".ejecuta").disabled = false;
  }
  async function arranca() {
    q(".ejecuta").disabled = q(".reinicia").disabled = true;
    estado.textContent = "Cargando PostgreSQL…";
    try {
      const [base, ver] = await nueva();
      db = base; tipos = new Map();
      estado.textContent = ver + " · base de datos del libro cargada";
      q(".ejecuta").disabled = q(".reinicia").disabled = false;
    } catch (e) {
      estado.textContent = "No se ha podido cargar PostgreSQL: " + e.message;
    }
  }
  q(".ejecuta").addEventListener("click", ejecuta);
  ta.addEventListener("keydown", e => { if ((e.ctrlKey || e.metaKey) && e.key === "Enter") { e.preventDefault(); if (db) ejecuta(); } });
  q(".reinicia").addEventListener("click", async () => { res.innerHTML = ""; await arranca(); });
  arranca();
}

export default { render };
