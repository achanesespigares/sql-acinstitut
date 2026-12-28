// laboratorio.cjs · ejecuta en Chromium varias consultas en el laboratorio en inglés, con PostgreSQL (PGlite) en el navegador.
// Con la web servida (python3 -m http.server 8123, desde _build/html):   node en/comprobaciones/laboratorio.cjs [http://localhost:8123/en]
const { chromium } = require('playwright');
const BASE = process.argv[2] || 'http://localhost:8123/en';
const PRUEBAS = [
  [null, /name\s*text.*Lucía.*17.*8\.5/s],                                                     // la del principio
  ["SELECT sub.name, round(avg(g.grade), 2) AS average FROM grades AS g JOIN subjects AS sub ON sub.id = g.subject_id GROUP BY sub.name ORDER BY sub.name;", /Chemistry.*Math.*Physics/s],
  ["SELECT count(*) FROM history;\nSELECT name, seats FROM classes ORDER BY name;", /20000.*2A/s],
  ["SELECT email, phone FROM students ORDER BY id;", /@school\.test/],
  ["SELECT * FROM signups ORDER BY row_no;", /Bruno/],
  ["SELECT nombre FROM alumnos;", /relation "alumnos" does not exist/],
  ["UPDATE students SET grade = 7 WHERE name = 'Nora';", /1 row affected/i],
  ["", /There is no statement to run/],
];
(async () => {
  const b = await chromium.launch(process.env.HTTPS_PROXY ? { proxy: { server: process.env.HTTPS_PROXY, bypass: 'localhost,127.0.0.1' } } : {});
  let mal = 0;
  for (const w of [1280, 390]) {
    const ctx = await b.newContext({ viewport: { width: w, height: 900 }, ignoreHTTPSErrors: true }), p = await ctx.newPage();
    p.on('pageerror', e => { mal++; console.log('  error de la página:', e.message.slice(0, 200)); });
    const boton = p.locator('.lq .ejecuta');
    for (let v = 1; v <= 5; v++) {                                                             // la red puede fallar al bajar PGlite: se vuelve a cargar
      await p.goto(BASE + '/chapters/lab'); await boton.waitFor();
      for (let k = 0; k < 240 && await boton.isDisabled() && !/could not/.test(await p.locator('.lq-estado').textContent()); k++) await p.waitForTimeout(500);
      if (!await boton.isDisabled()) break;
      console.log(w, 'intento', v, (await p.locator('.lq-estado').textContent()).slice(0, 80));
    }
    console.log(w, await p.locator('.lq-estado').textContent());
    for (const [sql, espera] of PRUEBAS) {
      if (sql !== null) await p.locator('.lq textarea').fill(sql);
      await boton.click(); let t = '';
      for (let k = 0; k < 40; k++) { await p.waitForTimeout(150); t = await p.locator('.lq-res').innerText(); if (espera.test(t)) break; }
      const bien = espera.test(t); mal += !bien;
      console.log(bien ? '✓' : '✗', w, JSON.stringify(sql ?? '(la del principio)').slice(0, 70), bien ? '' : t.slice(0, 300));
    }
    await p.locator('.lq .reinicia').click(); await p.waitForTimeout(800); for (let k = 0; k < 240 && await boton.isDisabled(); k++) await p.waitForTimeout(500);
    await p.locator('.lq textarea').fill("SELECT grade IS NULL AS again FROM students WHERE name = 'Nora';"); await boton.click(); await p.waitForTimeout(800);
    const v = /again[\s\S]*\bt\b/.test(await p.locator('.lq-res').innerText()); mal += !v; console.log(v ? '✓' : '✗', w, 'Reset the data');
    const d = await p.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth); mal += d > 0; console.log(w, 'desborde', d);
    await ctx.close();
  }
  await b.close(); process.exit(mal ? 1 : 0);
})();
