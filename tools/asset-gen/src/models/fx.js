// Đạn, bom, vụ nổ (khung 16x16 đơn vị = 64 px; vụ nổ bomb phủ trọn bán kính 80 px nên dùng khung 160x160 = 640 px).
// Đạn dùng vật liệu phẳng không đổ bóng để màu đúng bảng màu GDD (#1D5FE0, #E5173F), phục vụ VER-04.
import { PALETTE } from '../palette.js';
import { mat, flat, outlined, box, cyl } from './common.js';

const HALF_PI = Math.PI / 2;

/** Thân đạn nằm ngang, mũi hướng +X: trụ + chóp. */
function shell(THREE, { len, radius, tipLen, color, light }) {
  const g = new THREE.Group();
  const bodyLen = len - tipLen;
  const body = new THREE.Mesh(new THREE.CylinderGeometry(radius, radius, bodyLen, 8), flat(THREE, color));
  body.rotation.z = -HALF_PI; // trục Y -> +X
  body.position.set(-len / 2 + bodyLen / 2, 1, 0);
  g.add(outlined(THREE, body));
  const tip = new THREE.Mesh(new THREE.CylinderGeometry(0, radius, tipLen, 8), flat(THREE, color));
  tip.rotation.z = -HALF_PI;
  tip.position.set(-len / 2 + bodyLen + tipLen / 2, 1, 0);
  g.add(outlined(THREE, tip));
  // vệt sáng trên thân (cùng tông, sáng hơn) cho thấy hình khối mà không đổi màu chủ đạo
  const glint = new THREE.Mesh(new THREE.BoxGeometry(bodyLen * 0.7, 0.2, radius * 0.5), flat(THREE, light));
  glint.position.set(-len / 2 + bodyLen * 0.45, 3.4, -radius * 0.35);
  g.add(glint);
  return g;
}

export function buildShell(THREE, { variant = 'player' } = {}) {
  if (variant === 'enemy') return shell(THREE, { len: 9, radius: 2.5, tipLen: 3.2, color: PALETTE.enemyShell, light: PALETTE.enemyShellLight });
  if (variant === 'pierce') return shell(THREE, { len: 14.5, radius: 1.5, tipLen: 4.5, color: PALETTE.enemyShell, light: PALETTE.enemyShellLight });
  return shell(THREE, { len: 9, radius: 2.5, tipLen: 3.2, color: PALETTE.playerShell, light: PALETTE.playerShellLight });
}

/** Bom (hitbox 16x16). Khung 0: bình thường; khung 1: nhấp nháy đỏ báo sắp nổ. */
export function buildBomb(THREE, { frameIndex = 0 } = {}) {
  const flash = frameIndex === 1;
  const g = new THREE.Group();
  const body = new THREE.Mesh(new THREE.IcosahedronGeometry(6.3, 1), mat(THREE, flash ? 0x7a2f45 : PALETTE.bomb));
  body.position.y = 5;
  g.add(outlined(THREE, body));
  const ring = new THREE.Mesh(new THREE.TorusGeometry(4.3, 0.8, 4, 12), mat(THREE, flash ? PALETTE.lens : PALETTE.accent));
  ring.rotation.x = HALF_PI;
  ring.position.y = 9.6;
  g.add(ring);
  g.add(cyl(THREE, 1.7, 2.1, 2.2, PALETTE.metal, 0, 11.8, 0, 8));           // đầu kíp
  g.add(box(THREE, 3.6, 0.9, 0.9, PALETTE.metalDark, 2, 13.2, -1.2, false)); // dây cháy
  const spark = new THREE.Mesh(new THREE.IcosahedronGeometry(flash ? 1.5 : 1.0, 0), flat(THREE, flash ? PALETTE.fireHot : PALETTE.fireLight));
  spark.position.set(4.1, 14, -1.6);
  g.add(outlined(THREE, spark, 0.35));
  return g;
}

/**
 * Vụ nổ low-poly: lõi ba lớp (cam, vàng, trắng nóng) nở ra rồi co lại, tám mảnh văng ra, khói tàn ở cuối.
 * `half` là nửa cạnh khung theo đơn vị logic: vụ nổ vừa khít khung (bán kính ngoài ≈ half - 1).
 * Khung cuối chỉ còn vài đốm khói nhỏ để chuyển cảnh mượt, không cần fade alpha.
 */
export function buildExplosion(THREE, { frameIndex = 0, count = 6, half = 8 } = {}) {
  const t = count > 1 ? frameIndex / (count - 1) : 0;
  const R = half - 1;
  const ease = (x) => 1 - (1 - x) * (1 - x);
  const g = new THREE.Group();
  // Lõi gồm các khối dẹt xếp chồng theo độ cao (theo tỷ lệ R) để lớp trong không bị lớp ngoài che mất.
  const blob = (r, color, layer, lined, rotY = 0) => {
    const m = new THREE.Mesh(new THREE.IcosahedronGeometry(Math.max(r, 0.01), 0), mat(THREE, color));
    m.position.y = 1 + layer * 0.1 * R;
    m.rotation.y = rotY;
    const o = lined ? outlined(THREE, m, Math.max(0.35, R * 0.05)) : m;
    o.scale.y = 0.25;
    return o;
  };

  // lõi: đạt cực đại ở t ≈ 0.45 rồi co dần
  const grow = ease(Math.min(1, t / 0.45));
  const shrink = t > 0.45 ? 1 - ((t - 0.45) / 0.55) * 0.75 : 1;
  const rCore = R * (0.3 + 0.62 * grow) * shrink * (t >= 1 ? 0.2 : 1);
  if (t < 1) {
    g.add(blob(rCore, PALETTE.fire, 0, true));
    g.add(blob(rCore * 0.7, PALETTE.fireLight, 1, false, 0.5));
    if (t < 0.7) g.add(blob(rCore * 0.4, PALETTE.fireHot, 2, false, 0.9));
  }

  // tám mảnh văng ra, xoay lệch một chút để không đối xứng cứng
  if (t < 0.95) {
    for (let i = 0; i < 8; i++) {
      const a = (i * Math.PI) / 4 + 0.2;
      const d = R * (0.3 + 0.65 * ease(t));
      const s = R * (i % 2 ? 0.13 : 0.18) * (1 - 0.85 * t * t);
      const m = new THREE.Mesh(new THREE.IcosahedronGeometry(Math.max(s, 0.01), 0), mat(THREE, i % 2 ? PALETTE.fireLight : PALETTE.fire));
      m.position.set(Math.cos(a) * d, 1 + 0.3 * R, Math.sin(a) * d);
      g.add(outlined(THREE, m, Math.max(0.3, R * 0.04)));
    }
  }

  // khói tàn từ t >= 0.5
  if (t >= 0.5) {
    const k = (t - 0.5) / 0.5;
    for (let i = 0; i < 5; i++) {
      const a = (i * 2 * Math.PI) / 5 + 0.6;
      const d = R * (0.2 + 0.45 * k);
      const s = R * (0.22 - 0.12 * k) * (t >= 1 ? 0.55 : 1);
      const m = new THREE.Mesh(new THREE.IcosahedronGeometry(Math.max(s, 0.01), 0), mat(THREE, PALETTE.smoke));
      m.position.set(Math.cos(a) * d, 0.5, Math.sin(a) * d);
      g.add(outlined(THREE, m, Math.max(0.3, R * 0.04)));
    }
  }
  return g;
}
