// web.cjs · recorre la web inglesa entera a dos anchos: abre cada página, lleva cada visualizador hasta el final y busca
// errores, desbordes y español en pantalla. Con la web servida (python3 -m http.server 8123, desde _build/html):
//     node en/comprobaciones/web.cjs [http://localhost:8123/en]
// laboratorio.cjs, igual, ejecuta consultas en el laboratorio, con PostgreSQL en el navegador.
const { chromium } = require('playwright');
const fs = require('fs');
const S = __dirname, BASE = process.argv[2] || 'http://localhost:8123/en';
const ES = /\b(el|la|los|las|una|unos|que|para|con|por|está|este|esta|más|como|cuando|línea|fila|paso|pasos|vuelta|siguiente|todavía|nuevo|cambia|valor|también|del|se|su|sus|función|programa|página)\b/gi;
(async () => {
  const b = await chromium.launch();
  for (const ancho of [1280, 390]) {
    const ctx = await b.newContext({ viewport: { width: ancho, height: 900 }, deviceScaleFactor: 1 });
    const p = await ctx.newPage();
    const errores = [];
    p.on('pageerror', e => errores.push('pageerror: ' + e.message.slice(0, 160)));
    p.on('console', m => { if (m.type() === 'error') errores.push('console: ' + m.text().slice(0, 160)); });
    p.on('response', r => { if (r.status() >= 400 && r.url().includes('localhost')) errores.push(r.status() + ' ' + r.url()); });
    const paginas = ['', ...fs.readdirSync(S + '/../chapters').filter(f => f.endsWith('.md')).sort().map(f => 'chapters/' + f.replace(/^\d+-|\.md$/g, ''))];
    for (const u of paginas) {
      errores.length = 0;
      await p.goto(BASE + '/' + u, { waitUntil: 'load' });
      await p.waitForTimeout(1200);
      // los visualizadores están en shadow DOM: Playwright los atraviesa
      const n = await p.locator('.tq .paso, .ss .paso, .cx .paso').count();
      let pasos = 0; const textos = new Set(); let falla = '';
      for (let i = 0; i < n; i++) {
        const btn = p.locator('.tq .paso, .ss .paso, .cx .paso').nth(i);
        const r = await btn.evaluate(async el => {
          const raiz = el.getRootNode(); const caja = el.closest('.tq, .ss, .cx');
          let k = 0; const t = [];
          const cuenta = () => caja.querySelector('.tq-cuenta, .ss-cuenta, .cx-cuenta').textContent;
          const coge = () => { t.push(caja.innerText); };
          coge();
          while (!el.disabled && k < 600) { el.click(); k++; coge(); }
          const ancha = caja.scrollWidth > caja.clientWidth + 1;
          const rotas = [...caja.querySelectorAll('img')].filter(x => x.complete && !x.naturalWidth).length;
          return { k, fin: el.disabled, cuenta: cuenta(), t: [...new Set(t.join('\n').split('\n'))], ancha, rotas };
        });
        pasos += r.k; r.t.forEach(x => textos.add(x));
        if (!r.fin) falla += ` visor ${i + 1} no llega al final (${r.cuenta})`;
        if (r.ancha) falla += ` visor ${i + 1} se sale de su caja`;
        if (r.rotas) falla += ` visor ${i + 1} con ${r.rotas} imágenes rotas`;
      }
      const vacios = await p.evaluate(() => { const h = []; const rec = r => r.querySelectorAll('*').forEach(e => { if (e.shadowRoot) { h.push(e.shadowRoot.textContent.trim().length); rec(e.shadowRoot); } }); rec(document); return h.filter(x => x < 40).length; });
      const desborde = await p.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);
      const cuerpo = await p.evaluate(() => document.body.innerText);
      cuerpo.split('\n').forEach(x => textos.add(x));
      const esp = [...textos].filter(x => (x.match(ES) || []).length >= 2 || /[¿¡]/.test(x)).slice(0, 6);
      console.log(ancho, u || '(portada)', 'visores', n, 'pasos', pasos, desborde > 0 ? 'DESBORDA ' + desborde : '', falla, vacios ? 'vacíos ' + vacios : '', [...new Set(errores)].slice(0, 3).join(' | '), esp.length ? '\n    ES? ' + esp.map(x => x.slice(0, 140)).join('\n    ES? ') : '');
    }
    await ctx.close();
  }
  await b.close();
})();
