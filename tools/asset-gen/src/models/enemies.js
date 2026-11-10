// Ba loại địch Iron Swarm dựng từ khối cơ bản (GDD mục 4.4): Stalker, Guncarrier, Sniper Strider.
// Khung 32x32 đơn vị (128 px). Mặt trước hướng +X, 8 hướng do render xoay thân.
import { PALETTE } from '../palette.js';
import { box, cyl, bevel, bar } from './common.js';

/**
 * Stalker (hitbox 20x20): robot hai chân lao tông. Hai chân dạng càng bên hông, thân gọn,
 * ba lô thuốc nổ ở sau lưng có sọc cảnh báo vàng, kính cảm biến đỏ ở mũi.
 */
export function buildStalker(THREE, { animationFrame } = {}) {
  const g = new THREE.Group();
  // Hai nhịp bước đối nhau. Khi không truyền animationFrame, giữ đúng tư thế tĩnh cũ.
  const gait = animationFrame === undefined ? 0 : (animationFrame === 0 ? -1 : 1);
  for (const s of [-1, 1]) {
    const stride = gait * s * 1.8;
    g.add(box(THREE, 4, 3, 9, PALETTE.stalkerDark, 1 + stride, 2, s * 7.5));       // chân dài
    g.add(box(THREE, 7, 2.2, 5, PALETTE.metalDark, 4 + stride, 1.4, s * 9.5));     // bàn chân đặt về phía trước
    g.add(box(THREE, 3, 2, 3, PALETTE.metal, 0, 4.2, s * 5.2));           // khớp hông
  }
  g.add(bevel(THREE, 12, 9, 5, PALETTE.stalker, 0, 6.5, 0));              // thân vát
  g.add(box(THREE, 3.2, 2, 8, PALETTE.metalDark, 6.5, 6.2, 0));           // dải kính cảm biến
  g.add(box(THREE, 1.6, 1.2, 4.5, PALETTE.lens, 7.4, 7.2, 0, false));     // mắt đỏ
  g.add(box(THREE, 4.6, 3.6, 9, PALETTE.stalkerLight, -5, 10, 0));         // ba lô thuốc nổ (khối vuông, không giống đầu)
  g.add(box(THREE, 1.2, 0.8, 9.2, PALETTE.accent, -4, 12.1, 0, false));     // sọc cảnh báo vàng
  g.add(box(THREE, 1.2, 0.8, 9.2, PALETTE.accent, -6.2, 12.1, 0, false));
  for (const s of [-1, 1]) {
    g.add(bar(THREE, 5, 2, 1.8, PALETTE.metalDark, 8, 5, s * 3.2, s * 18)); // hai càng kẹp phía trước chỉ hướng lao
  }
  return g;
}

/**
 * Guncarrier (hitbox 28x28): xe bánh xích nặng, bệ súng ba nòng xòe quạt ±30° ở mũi.
 * Ba nòng cùng nằm trên một bệ nên đọc rõ hướng khi xe quay.
 */
export function buildGuncarrier(THREE) {
  const g = new THREE.Group();
  for (const s of [-1, 1]) {
    g.add(box(THREE, 25, 4.5, 6, PALETTE.track, -0.5, 2.25, s * 10));
    for (let x = -10; x <= 9; x += 3.8) {
      g.add(box(THREE, 1.2, 5.2, 6.2, PALETTE.trackRidge, x, 2.25, s * 10, false));
    }
  }
  g.add(box(THREE, 22, 5, 15, PALETTE.guncarrier, -0.5, 6, 0));            // thân xe
  g.add(box(THREE, 7, 2, 11, PALETTE.guncarrierDark, -8, 9, 0));          // khoang động cơ
  g.add(bevel(THREE, 11, 8, 3.5, PALETTE.guncarrierLight, 1, 10.2, 0));   // bệ súng vát
  // ba nòng: giữa (0°) và hai bên (±30°); tâm xoay ở mặt trước bệ súng
  g.add(bar(THREE, 8.5, 2.4, 2.4, PALETTE.barrel, 4.5, 12, 0, 0));
  g.add(bar(THREE, 7, 2.4, 2.4, PALETTE.barrel, 4.2, 12, 1.6, 30));
  g.add(bar(THREE, 7, 2.4, 2.4, PALETTE.barrel, 4.2, 12, -1.6, -30));
  g.add(box(THREE, 2.4, 2.8, 2.8, PALETTE.muzzle, 12.7, 12, 0));            // đầu nòng giữa
  g.add(box(THREE, 3, 1.4, 3, PALETTE.accent, -2, 12.6, 0, false));         // đèn hiệu vàng
  return g;
}

/**
 * Sniper Strider (hitbox 24x32): bốn chân nhện cao, thân tròn nhỏ, nòng bắn tỉa rất dài
 * ở phía trước với thấu kính đỏ (cùng màu laser báo trước). Đầu nòng dừng ở x ≈ 15,5 để không bị cắt khung.
 */
export function buildSniper(THREE) {
  const g = new THREE.Group();
  // bốn chân nhện: góc so với +X; mỗi chân là một thanh dài nghiêng ra ngoài kèm bàn chân
  for (const a of [-125, -50, 50, 125]) {
    g.add(bar(THREE, 10, 2.4, 2.6, PALETTE.sniperDark, 0, 3.6, 0, a));
    const r = (a * Math.PI) / 180;
    g.add(box(THREE, 3.6, 1.8, 3.6, PALETTE.metalDark, 10.5 * Math.cos(r), 1.2, -10.5 * Math.sin(r)));
  }
  g.add(cyl(THREE, 6.5, 7.5, 4, PALETTE.sniper, 0, 6.5, 0, 8));            // thân tròn
  g.add(cyl(THREE, 3.4, 4.6, 2.6, PALETTE.sniperLight, -0.5, 9.5, 0, 8));  // vòm cảm biến
  g.add(box(THREE, 12, 2.6, 2.8, PALETTE.barrel, 9.3, 8.2, 0));            // nòng bắn tỉa dài, kết thúc x ≈ 15,3
  g.add(box(THREE, 3, 3.4, 3.4, PALETTE.muzzle, 13.8, 8.2, 0));            // đầu giảm giật
  g.add(box(THREE, 2.6, 1.8, 2.2, PALETTE.lens, 5.2, 10.6, 0, false));     // thấu kính ngắm đỏ
  g.add(box(THREE, 3.2, 1.4, 5.5, PALETTE.accent, -4.2, 9.7, 0, false));   // bảng tín hiệu vàng sau lưng
  return g;
}
