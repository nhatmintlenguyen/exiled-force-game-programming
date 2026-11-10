// Dùng: node src/render.mjs <tank|enemies|boss|tiles|fx|ui|all> [--install]
// --install chép PNG vào assets/sprites/<dest>/ (sau đó chạy godot --headless --path . --import).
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

// Mỗi việc là một spritesheet nằm ngang. `dest` là thư mục con của assets/sprites/ khi dùng --install.
// Quy ước kích thước: 4 px = 1 đơn vị logic (GDD mục 7, lấy mẫu dư 4x).
const JOBS = {
  tank: [
    // xe M-4 Scrapper: thân xe 8 hướng (mỗi 45 độ), tháp pháo 1 khung (Godot tự xoay 360 độ)
    // Mỗi khung 128 px hiển thị 32 đơn vị logic (lấy mẫu dư 4x để hình ảnh sắc nét).
    { kind: 'tank-hull', file: 'm4_scrapper_hull_8dir.png', dest: 'tanks', frame: 128, count: 8, stepDeg: 45 },
    { kind: 'tank-turret', file: 'm4_scrapper_turret.png', dest: 'tanks', frame: 128, count: 1, stepDeg: 0 },
    // Xe người chơi 2 (xanh dương)
    { kind: 'tank-hull', file: 'm4_scrapper_p2_hull_8dir.png', dest: 'tanks', frame: 128, count: 8, stepDeg: 45, player: 2 },
    { kind: 'tank-turret', file: 'm4_scrapper_p2_turret.png', dest: 'tanks', frame: 128, count: 1, stepDeg: 0, player: 2 },
  ],
  enemies: [
    // Stalker / Guncarrier / Sniper Strider: 8 hướng, khung 128 px (32 đơn vị)
    { kind: 'stalker', file: 'stalker_8dir.png', dest: 'enemies', frame: 128, count: 8, stepDeg: 45 },
    // 8 hướng, mỗi hướng có 2 nhịp chân liên tiếp.
    { kind: 'stalker', file: 'stalker_walk_8dir_2f.png', dest: 'enemies', frame: 128, count: 16, stepDeg: 45, animationFrames: 2 },
    { kind: 'guncarrier', file: 'guncarrier_8dir.png', dest: 'enemies', frame: 128, count: 8, stepDeg: 45 },
    { kind: 'sniper', file: 'sniper_strider_8dir.png', dest: 'enemies', frame: 128, count: 8, stepDeg: 45 },
  ],
  boss: [
    // Colossal Fortress: 512x384 (128x96 đơn vị); bản thường và bản xả nhiệt (lõi lộ sáng)
    { kind: 'boss', file: 'colossal_fortress.png', dest: 'enemies', frame: 512, frameH: 384, count: 1 },
    { kind: 'boss', file: 'colossal_fortress_vent.png', dest: 'enemies', frame: 512, frameH: 384, count: 1, variant: 'vent' },
  ],
  tiles: [
    // Tile 80x80 (20x20 đơn vị)
    { kind: 'wall-solid', file: 'wall_solid.png', dest: 'environment', frame: 80, count: 1 },
    { kind: 'wall-break', file: 'wall_break.png', dest: 'environment', frame: 80, count: 1 },
    { kind: 'floor-tile', file: 'floor_panel.png', dest: 'environment', frame: 80, count: 1 },
  ],
  fx: [
    // Đạn 64x64 (16 đơn vị), mũi hướng +X; bom 2 khung (thường, nhấp nháy đỏ)
    { kind: 'shell', file: 'shell_player.png', dest: 'projectiles', frame: 64, count: 1, variant: 'player' },
    { kind: 'shell', file: 'shell_enemy.png', dest: 'projectiles', frame: 64, count: 1, variant: 'enemy' },
    { kind: 'shell', file: 'shell_sniper_pierce.png', dest: 'projectiles', frame: 64, count: 1, variant: 'pierce' },
    { kind: 'bomb', file: 'bomb_2f.png', dest: 'projectiles', frame: 64, count: 2 },
    // Vụ nổ 6 khung: nhỏ 64x64 (đạn chạm, xe nổ), lớn 640x640 = 160 đơn vị = đường kính vùng nổ bomb (bán kính 80)
    { kind: 'explosion', file: 'explosion_small_6f.png', dest: 'fx', frame: 64, count: 6 },
    { kind: 'explosion', file: 'explosion_large_6f.png', dest: 'fx', frame: 640, count: 6 },
  ],
  ui: [
    // Icon 64x64 (hiển thị 16x16) và chân dung Comms 256x256 (hiển thị 64x64).
    { kind: 'hud-icon', file: 'icon_health.png', dest: 'ui', frame: 64, count: 1, variant: 'health' },
    { kind: 'hud-icon', file: 'icon_ammo.png', dest: 'ui', frame: 64, count: 1, variant: 'ammo' },
    { kind: 'hud-icon', file: 'icon_dash.png', dest: 'ui', frame: 64, count: 1, variant: 'dash' },
    { kind: 'hud-icon', file: 'icon_bomb.png', dest: 'ui', frame: 64, count: 1, variant: 'bomb' },
    { kind: 'hud-icon', file: 'icon_radar.png', dest: 'ui', frame: 64, count: 1, variant: 'radar' },
    { kind: 'handler-portrait', file: 'handler_vane.png', dest: 'ui', frame: 256, count: 1 },
  ],
  story: [
    // Năm tranh mở đầu 640x360 đơn vị logic, lấy mẫu dư 4x. Mỗi tranh là file riêng để Godot nạp theo trang.
    { kind: 'story-panel', variant: 'recruitment', file: 'story_01_prosperity_recruitment.png', dest: 'story', frame: 2560, frameH: 1440, count: 1, cameraMode: 'cinematic', transparent: false, clearColor: 0xeaf0f4 },
    { kind: 'story-panel', variant: 'crossing', file: 'story_02_aegis_crossing.png', dest: 'story', frame: 2560, frameH: 1440, count: 1, cameraMode: 'cinematic', transparent: false, clearColor: 0x8996a8 },
    { kind: 'story-panel', variant: 'assignment', file: 'story_03_scrapper_assignment.png', dest: 'story', frame: 2560, frameH: 1440, count: 1, cameraMode: 'cinematic', transparent: false, clearColor: 0x60748c },
    { kind: 'story-panel', variant: 'drop', file: 'story_04_sector_zero_drop.png', dest: 'story', frame: 2560, frameH: 1440, count: 1, cameraMode: 'cinematic', transparent: false, clearColor: 0x8996a8 },
    { kind: 'story-panel', variant: 'handler-order', file: 'story_05_handler_order.png', dest: 'story', frame: 2560, frameH: 1440, count: 1, cameraMode: 'cinematic', transparent: false, clearColor: 0x26354a },
  ],
  tutorial: [
    { kind: 'handler-portrait', variant: 'sheet', file: 'handler_vane_4f.png', dest: 'ui', frame: 256, count: 4, animationFrames: 4 },
    { kind: 'input-prompt', variant: 'mouse', file: 'input_mouse_3f.png', dest: 'ui', frame: 128, count: 3, animationFrames: 3 },
    { kind: 'input-prompt', variant: 'keycap', file: 'input_keycap.png', dest: 'ui', frame: 64, count: 1 },
    { kind: 'input-prompt', variant: 'spacebar', file: 'input_spacebar.png', dest: 'ui', frame: 192, frameH: 64, count: 1 },
    { kind: 'tutorial-prop', variant: 'checkpoint', file: 'checkpoint_beacon_4f.png', dest: 'tutorial', frame: 128, count: 4, animationFrames: 4 },
    { kind: 'tutorial-tile', variant: 'shock', file: 'shock_floor_4f.png', dest: 'tutorial', frame: 80, count: 4, animationFrames: 4 },
    { kind: 'tutorial-prop', variant: 'target', file: 'training_target_2f.png', dest: 'tutorial', frame: 128, count: 2, animationFrames: 2 },
    { kind: 'tutorial-prop', variant: 'shutter', file: 'blast_shutter_3f.png', dest: 'tutorial', frame: 80, frameH: 160, count: 3, animationFrames: 3 },
    { kind: 'tutorial-prop', variant: 'turret', file: 'training_turret_2f.png', dest: 'tutorial', frame: 128, count: 2, animationFrames: 2 },
    { kind: 'tutorial-prop', variant: 'exit-gate', file: 'exit_gate_3f.png', dest: 'tutorial', frame: 160, count: 3, animationFrames: 3 },
  ],
};
JOBS.all = Object.keys(JOBS).flatMap((k) => JOBS[k]);

const job = process.argv[2];
const install = process.argv.includes('--install');
if (!JOBS[job]) {
  console.error('Việc không hợp lệ. Dùng: ' + Object.keys(JOBS).join(', ') + ' [--install]');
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
    console.log(`đã ghi out/${j.file} (${j.frame * j.count}x${j.frameH ?? j.frame}, ${buf.length} byte)`);
    if (install) {
      const dir = path.join(ROOT, '..', '..', 'assets', 'sprites', j.dest);
      fs.mkdirSync(dir, { recursive: true });
      fs.copyFileSync(path.join(OUT, j.file), path.join(dir, j.file));
    }
  }
} finally {
  await browser.close();
  server.close();
}
