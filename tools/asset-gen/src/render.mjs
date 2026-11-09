// Dùng: node src/render.mjs tank
// Dựng sprite bằng three.js trong Chrome headless và lưu PNG vào out/.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import puppeteer from 'puppeteer-core';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const OUT = path.join(ROOT, 'out');
const CHROME = process.env.CHROME_PATH || '/usr/bin/google-chrome';
const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.json': 'application/json' };

const JOBS = {
  tank: [
    // xe M-4 Scrapper: thân xe 8 hướng (mỗi 45 độ), tháp pháo 1 khung (Godot tự xoay 360 độ)
    // Mỗi khung 128 px hiển thị 32 đơn vị logic (lấy mẫu dư 4x để hình ảnh sắc nét).
    { kind: 'tank-hull', file: 'm4_scrapper_hull_8dir.png', frame: 128, count: 8, stepDeg: 45 },
    { kind: 'tank-turret', file: 'm4_scrapper_turret.png', frame: 128, count: 1, stepDeg: 0 },
    // Xe người chơi 2 (xanh dương)
    { kind: 'tank-hull', file: 'm4_scrapper_p2_hull_8dir.png', frame: 128, count: 8, stepDeg: 45, player: 2 },
    { kind: 'tank-turret', file: 'm4_scrapper_p2_turret.png', frame: 128, count: 1, stepDeg: 0, player: 2 },
  ],
};

const job = process.argv[2];
if (!JOBS[job]) {
  console.error('Việc không hợp lệ. Dùng: ' + Object.keys(JOBS).join(', '));
  process.exit(2);
}

const server = http.createServer((req, res) => {
  const p = path.join(ROOT, decodeURIComponent(req.url.split('?')[0]));
  if (!p.startsWith(ROOT) || !fs.existsSync(p) || fs.statSync(p).isDirectory()) { res.writeHead(404); res.end(); return; }
  res.writeHead(200, { 'Content-Type': MIME[path.extname(p)] || 'application/octet-stream' });
  fs.createReadStream(p).pipe(res);
});
await new Promise((r) => server.listen(0, '127.0.0.1', r));
const port = server.address().port;

fs.mkdirSync(OUT, { recursive: true });
const browser = await puppeteer.launch({
  executablePath: CHROME,
  headless: true,
  args: ['--no-sandbox', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
});
try {
  const page = await browser.newPage();
  page.on('pageerror', (e) => console.error('page error:', e.message));
  await page.goto(`http://127.0.0.1:${port}/src/page.html`);
  await page.waitForFunction('window.ready === true', { timeout: 20000 });
  for (const j of JOBS[job]) {
    const dataUrl = await page.evaluate((spec) => window.renderSheet(spec), j);
    const buf = Buffer.from(dataUrl.split(',')[1], 'base64');
    fs.writeFileSync(path.join(OUT, j.file), buf);
    console.log(`đã ghi out/${j.file} (${j.frame * j.count}x${j.frame}, ${buf.length} byte)`);
  }
} finally {
  await browser.close();
  server.close();
}
