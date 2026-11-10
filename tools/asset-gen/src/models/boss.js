// Colossal Fortress (GDD mục 4.4): thân 96x72, khung render 512x384 (128x96 đơn vị logic).
// Một ảnh tĩnh, mặt trước (nòng chính) hướng xuống dưới ảnh (+Z), vì boss đi ngang ở mép trên và bắn xuống đấu trường.
// Biến thể `vent`: pha xả nhiệt, lõi lộ ra sáng rực (lõi nhận +50% sát thương) và các cánh tản nhiệt mở.
import { PALETTE } from '../palette.js';
import { box, cyl, bevel, bar } from './common.js';

export function buildBoss(THREE, { variant = 'normal' } = {}) {
  const vent = variant === 'vent';
  const g = new THREE.Group();

  // Bốn chân nặng ở bốn góc
  for (const sx of [-1, 1]) {
    for (const sz of [-1, 1]) {
      g.add(box(THREE, 17, 5, 15, PALETTE.metalDark, sx * 38, 2.5, sz * 26));
      g.add(box(THREE, 9, 2, 8, PALETTE.metal, sx * 38, 6, sz * 26, false));
    }
  }

  // Thân dưới 92x66 + hai khoang bên có sọc vàng
  g.add(box(THREE, 90, 5, 64, PALETTE.boss, 0, 7, 0));
  for (const sx of [-1, 1]) {
    g.add(box(THREE, 9, 7, 34, PALETTE.bossDark, sx * 47, 8, 0));
    for (const z of [-11, -3.7, 3.7, 11]) {
      g.add(box(THREE, 9.4, 7.6, 1.6, PALETTE.accent, sx * 47, 8, z, false));
    }
  }

  // Sàn giữa vát, giáp phía trên
  g.add(bevel(THREE, 66, 54, 4, PALETTE.bossLight, 0, 11.5, 0));
  g.add(bevel(THREE, 40, 34, 3, PALETTE.boss, 0, 15, 0));

  // Hai ô đẻ robot hộ tống (viền vàng) ở nửa sau
  for (const sx of [-1, 1]) {
    g.add(cyl(THREE, 7, 8, 2.5, PALETTE.accent, sx * 22, 14.5, -17, 8));
    g.add(cyl(THREE, 5, 5.6, 2.8, PALETTE.metalDark, sx * 22, 15.2, -17, 8, false));
  }

  // Cánh tản nhiệt phía sau (-Z): đóng thành tấm vàng, mở ra thành khe hở ở pha xả nhiệt
  for (const x of [-18, -9, 0, 9, 18]) {
    const slat = box(THREE, 6, vent ? 0.8 : 2, 3.2, vent ? PALETTE.fire : PALETTE.accent, x, vent ? 12 : 13.2, -32);
    g.add(slat);
  }

  // Hai pháo chính ở phía trước (+Z), mỗi pháo là bệ tròn + nòng dày + miệng vàng
  for (const sx of [-1, 1]) {
    g.add(cyl(THREE, 6.6, 7.6, 4.5, PALETTE.bossDark, sx * 25, 13.5, 26, 8));
    g.add(bar(THREE, 15, 5, 5.2, PALETTE.barrel, sx * 25, 16.5, 27, -90));
    g.add(box(THREE, 7, 5.6, 3.2, PALETTE.accent, sx * 25, 16.5, 41.5));
  }
  // Pháo phụ ở giữa mặt trước
  g.add(bar(THREE, 9, 3.6, 3.6, PALETTE.barrel, 0, 14.2, 26, -90));

  // Lõi: vành tối + lõi vàng (hoặc trắng nóng khi xả nhiệt)
  g.add(cyl(THREE, 12.5, 13.5, 3, PALETTE.bossDark, 0, 18.2, 0, 8));
  g.add(cyl(THREE, 9, 10, 4, vent ? PALETTE.fire : PALETTE.accent, 0, 20.4, 0, 8));
  g.add(cyl(THREE, 5, 6.2, 3, vent ? PALETTE.heat : PALETTE.fireLight, 0, 23, 0, 8, vent ? true : false));
  return g;
}
