// Năm diorama low-poly dùng cho phần mở đầu. Khác sprite gameplay, các cảnh này được render
// bằng camera cinematic và có nền opaque 16:9; chữ/lời thoại được Godot đặt riêng bên trên.
import { PALETTE } from '../palette.js';
import { bar, bevel, box, cyl } from './common.js';
import { buildHull, buildTurret } from './tank.js';
import { buildStalker, buildGuncarrier } from './enemies.js';
import { buildBoss } from './boss.js';
import { buildHandlerPortrait } from './ui.js';

function addBase(THREE, g, floorColor, wallColor) {
  g.add(box(THREE, 720, 4, 520, floorColor, 0, -3, 30, false));
  g.add(box(THREE, 720, 260, 8, wallColor, 0, 125, -220, false));
}

function addPanel(THREE, g, x, y, z, w, h, color, glow = PALETTE.screenGlow) {
  g.add(box(THREE, w + 8, h + 8, 5, PALETTE.outline, x, y, z, false));
  g.add(box(THREE, w, h, 2, color, x, y, z + 4, false));
  g.add(box(THREE, w * 0.72, 2, 1, glow, x, y + h * 0.28, z + 6, false));
  g.add(box(THREE, w * 0.48, 2, 1, glow, x, y, z + 6, false));
}

function addPerson(THREE, g, { x, z, color, scale = 1, uniform = false }) {
  const p = new THREE.Group();
  p.add(cyl(THREE, 5, 5.5, 9, color, 0, 22, 0, 10));
  p.add(bevel(THREE, 17, 11, 24, color, 0, 8, 0));
  for (const sx of [-1, 1]) {
    p.add(box(THREE, 5, 15, 5, uniform ? PALETTE.handlerUniform : PALETTE.metalDark, sx * 4, -5, 0));
  }
  if (uniform) {
    p.add(box(THREE, 14, 3, 7, PALETTE.handlerUniform, 0, 29, 0));
    p.add(box(THREE, 4, 2, 4, PALETTE.accent, 0, 31, 0, false));
  }
  p.position.set(x, 14, z);
  p.scale.setScalar(scale);
  g.add(p);
}

function addAegisWall(THREE, g, { gateOpen = false, z = -150 } = {}) {
  const gateW = gateOpen ? 100 : 18;
  for (const sx of [-1, 1]) {
    g.add(box(THREE, 245, 150, 28, PALETTE.solidWall, sx * 185, 72, z));
    g.add(box(THREE, 220, 18, 32, PALETTE.solidWallLight, sx * 185, 142, z));
    for (const x of [-265, -205, -145, 145, 205, 265]) {
      if (Math.sign(x) === sx) g.add(box(THREE, 6, 155, 34, PALETTE.solidWallDark, x, 72, z + 1, false));
    }
  }
  g.add(box(THREE, gateW, 132, 18, gateOpen ? PALETTE.outline : PALETTE.metalDark, 0, 62, z + 5));
  g.add(box(THREE, 122, 16, 34, PALETTE.propagandaGold, 0, 143, z, false));
}

function addTank(THREE, g, x, y, z, scale = 2.5, rotationY = 0) {
  const tank = new THREE.Group();
  tank.add(buildHull(THREE, 1));
  tank.add(buildTurret(THREE, 1));
  tank.position.set(x, y, z);
  tank.rotation.y = rotationY;
  tank.scale.setScalar(scale);
  g.add(tank);
  return tank;
}

function recruitment(THREE) {
  const g = new THREE.Group();
  addBase(THREE, g, PALETTE.floor, PALETTE.propagandaBlue);
  addAegisWall(THREE, g, { gateOpen: false, z: -185 });

  // Quầy tuyển mộ và phù hiệu nằm bên phải, để vùng trái đủ sạch cho phụ đề.
  g.add(box(THREE, 190, 10, 82, PALETTE.panelLight, 120, 4, 15));
  g.add(box(THREE, 170, 55, 8, PALETTE.panel, 120, 36, -25));
  g.add(bevel(THREE, 36, 27, 8, PALETTE.propagandaGold, 120, 72, -18));
  g.add(box(THREE, 9, 2, 28, PALETTE.panelLight, 120, 78, -18, false));
  g.add(box(THREE, 28, 2, 9, PALETTE.panelLight, 120, 78, -18, false));
  addPerson(THREE, g, { x: 128, z: 38, color: PALETTE.handlerSkin, scale: 1.15, uniform: true });
  addPerson(THREE, g, { x: 42, z: 80, color: PALETTE.p1Dark, scale: 1.02 });
  addPerson(THREE, g, { x: 82, z: 92, color: PALETTE.handlerUniformLight, scale: 0.82 });
  g.add(box(THREE, 28, 4, 19, PALETTE.sectorDust, 48, 3, 110));
  return g;
}

function crossing(THREE) {
  const g = new THREE.Group();
  addBase(THREE, g, PALETTE.sectorDust, PALETTE.sectorSky);
  // Hai nửa sàn cho thấy chuyển dịch từ Valestia sạch sang Scorchzone lạnh.
  g.add(box(THREE, 330, 4, 500, PALETTE.floor, -180, -1, 25, false));
  g.add(box(THREE, 360, 4, 500, PALETTE.metalDark, 175, -1, 25, false));
  addAegisWall(THREE, g, { gateOpen: true, z: -145 });

  // Xe vận tải đi xuyên qua cổng, đầu xe hướng về vùng tối.
  const convoy = new THREE.Group();
  convoy.add(box(THREE, 70, 28, 112, PALETTE.handlerUniform, 0, 18, 0));
  convoy.add(box(THREE, 54, 22, 28, PALETTE.solidWallLight, 0, 39, -30));
  for (const sx of [-1, 1]) {
    for (const z of [-38, 34]) convoy.add(cyl(THREE, 10, 10, 8, PALETTE.trackRidge, sx * 37, 8, z, 12));
  }
  convoy.position.set(40, 4, 55);
  convoy.rotation.y = -0.18;
  g.add(convoy);
  for (const x of [135, 185, 235]) {
    g.add(box(THREE, 8, 65, 8, PALETTE.outline, x, 30, -92, false));
    g.add(box(THREE, 34, 4, 5, PALETTE.hazardAmber, x, 66, -92, false));
  }
  return g;
}

function assignment(THREE) {
  const g = new THREE.Group();
  addBase(THREE, g, PALETTE.metalDark, PALETTE.handlerUniform);

  // Khung bảo trì, đèn công nghiệp và M-4 Scrapper ở nửa trái.
  for (const x of [-245, 15]) {
    g.add(box(THREE, 14, 145, 14, PALETTE.solidWall, x, 68, -65));
  }
  g.add(box(THREE, 275, 14, 14, PALETTE.solidWallLight, -115, 142, -65));
  for (const x of [-205, -115, -25]) {
    g.add(cyl(THREE, 12, 15, 8, PALETTE.fireHot, x, 132, -52, 12));
  }
  addTank(THREE, g, -115, 12, 8, 3.6, -0.12);
  g.add(cyl(THREE, 78, 86, 9, PALETTE.trackRidge, -115, 0, 8, 24));

  // Bàn nhận dạng ở trái tiền cảnh: thẻ dân sự và mã số không có text bake.
  g.add(box(THREE, 115, 9, 58, PALETTE.panel, -238, 15, 105));
  g.add(box(THREE, 42, 3, 26, PALETTE.panelLight, -263, 22, 102));
  g.add(cyl(THREE, 6, 6, 2, PALETTE.handlerSkin, -274, 25, 102, 12, false));
  for (const x of [-225, -210, -195]) g.add(box(THREE, 7, 3, 32, PALETTE.lens, x, 22, 102, false));

  // Nửa phải ít chi tiết là safe area cho phụ đề.
  addPanel(THREE, g, 210, 85, -120, 120, 95, PALETTE.outline, PALETTE.hazardAmber);
  return g;
}

function drop(THREE) {
  const g = new THREE.Group();
  addBase(THREE, g, PALETTE.sectorDust, PALETTE.sectorSky);

  // Arena thu nhỏ nhìn như một cỗ máy chiến đấu kín.
  g.add(box(THREE, 520, 12, 20, PALETTE.solidWall, 0, 5, -118));
  g.add(box(THREE, 520, 12, 20, PALETTE.solidWall, 0, 5, 145));
  g.add(box(THREE, 20, 12, 280, PALETTE.solidWall, -260, 5, 14));
  g.add(box(THREE, 20, 12, 280, PALETTE.solidWall, 260, 5, 14));
  for (const x of [-200, -130, 130, 200]) {
    g.add(box(THREE, 42, 8, 42, PALETTE.breakWall, x, 4, 40));
  }

  const tank = addTank(THREE, g, -45, 78, 32, 3.0, 0.12);
  for (const sx of [-1, 1]) {
    g.add(box(THREE, 3, 145, 3, PALETTE.panelLight, -45 + sx * 28, 145, 32, false));
  }
  tank.rotation.z = -0.04;

  const stalker = buildStalker(THREE, {});
  stalker.position.set(170, 4, 65);
  stalker.scale.setScalar(2.2);
  stalker.rotation.y = Math.PI;
  g.add(stalker);
  const carrier = buildGuncarrier(THREE);
  carrier.position.set(185, 4, -45);
  carrier.scale.setScalar(2.0);
  carrier.rotation.y = Math.PI;
  g.add(carrier);

  const fortress = buildBoss(THREE, {});
  fortress.position.set(0, 5, -155);
  fortress.scale.setScalar(0.72);
  g.add(fortress);
  return g;
}

function handlerOrder(THREE) {
  const g = new THREE.Group();
  addBase(THREE, g, PALETTE.outline, PALETTE.trackRidge);

  // Bàn điều khiển và các màn hình theo dõi arena.
  g.add(box(THREE, 360, 30, 110, PALETTE.handlerUniform, 120, 24, 85));
  for (const x of [-10, 90, 190, 290]) addPanel(THREE, g, x, 105, -145, 82, 70, PALETTE.metalDark);
  for (const x of [35, 120, 205]) {
    g.add(cyl(THREE, 5, 5, 4, PALETTE.lens, x, 43, 56, 12, false));
    g.add(box(THREE, 42, 3, 5, PALETTE.screenGlow, x, 44, 85, false));
  }

  // Chân dung relief được dựng đứng thành màn hình lớn, giữ đúng thiết kế Handler hiện có.
  g.add(box(THREE, 235, 175, 8, PALETTE.panel, 165, 100, -52, false));
  const portrait = buildHandlerPortrait(THREE, { variant: 'command', frameIndex: 1 });
  portrait.rotation.x = Math.PI / 2;
  portrait.scale.setScalar(2.65);
  portrait.position.set(165, 105, -46);
  g.add(portrait);

  // Vùng trái giữ tối và ít chi tiết cho lời thoại dài.
  g.add(box(THREE, 7, 170, 7, PALETTE.hazardAmber, -85, 80, -110, false));
  return g;
}

export function buildStoryPanel(THREE, { variant } = {}) {
  if (variant === 'crossing') return crossing(THREE);
  if (variant === 'assignment') return assignment(THREE);
  if (variant === 'drop') return drop(THREE);
  if (variant === 'handler-order') return handlerOrder(THREE);
  return recruitment(THREE);
}
