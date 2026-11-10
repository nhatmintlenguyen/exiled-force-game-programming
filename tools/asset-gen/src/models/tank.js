// M-4 Scrapper dựng từ khối cơ bản, low-poly sáng với viền đậm.
// Đơn vị: 1 đơn vị = 1 đơn vị logic của game (khung 32x32). Mặt trước hướng +X (góc 0 trong Godot), nhìn từ trên xuống (+Y).
import { PALETTE } from '../palette.js';
import { mat, outlined, box } from './common.js';

/** Màu theo người chơi: 1 hoặc 2. */
function colors(player) {
  return player === 2
    ? { body: PALETTE.p2, dark: PALETTE.p2Dark, light: PALETTE.p2Light }
    : { body: PALETTE.p1, dark: PALETTE.p1Dark, light: PALETTE.p1Light };
}

/** Thân xe + hai dải xích (không có tháp pháo). */
export function buildHull(THREE, player = 1) {
  const c = colors(player);
  const g = new THREE.Group();
  for (const side of [-1, 1]) {
    g.add(box(THREE, 19, 4, 5, PALETTE.track, 0, 2, side * 7.5));
    for (let i = -7; i <= 7; i += 3.5) {
      g.add(box(THREE, 1.2, 4.8, 5.2, PALETTE.trackRidge, i, 2, side * 7.5, false));
    }
  }
  g.add(box(THREE, 18, 5, 10, c.body, 0, 5, 0));                 // thân chính
  g.add(box(THREE, 5, 3.5, 8, c.dark, 10, 4, 0));                // mũi xe thấp
  g.add(box(THREE, 5, 2, 7, c.dark, -7, 8.5, 0));              // tấm động cơ
  return g;
}

/** Tháp pháo + nòng, xoay quanh tâm; nòng hướng +X, dài đúng 14 đơn vị tính từ tâm (Constants.BARREL_LENGTH). */
export function buildTurret(THREE, player = 1) {
  const c = colors(player);
  const g = new THREE.Group();
  const dome = new THREE.Mesh(new THREE.CylinderGeometry(6.2, 7.2, 4, 8), mat(THREE, c.light));
  dome.position.y = 10;
  g.add(outlined(THREE, dome));
  g.add(box(THREE, 3.6, 1.6, 3.6, PALETTE.accent, -1.5, 12.6, 0));   // nắp hầm màu vàng
  g.add(box(THREE, 11.5, 3, 3.2, PALETTE.barrel, 8, 10, 0));        // nòng, kết thúc ở x ~ 13.75
  g.add(box(THREE, 2, 4, 4.2, PALETTE.muzzle, 13.4, 10, 0));        // đầu giảm giật
  return g;
}
