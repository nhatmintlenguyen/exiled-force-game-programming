// Icon HUD và chân dung Handler Vane dạng low-poly relief, render bằng cùng pipeline three.js.
import { PALETTE } from '../palette.js';
import { bar, bevel, box, cyl } from './common.js';

function buildHealth(THREE) {
  const g = new THREE.Group();
  g.add(bevel(THREE, 13, 10.5, 2.4, PALETTE.p1, 0, 1.2, 0));
  g.add(box(THREE, 2.4, 1, 8, PALETTE.panelLight, 0, 3, 0, false));
  g.add(box(THREE, 8, 1, 2.4, PALETTE.panelLight, 0, 3, 0, false));
  return g;
}

function buildAmmo(THREE) {
  const g = new THREE.Group();
  g.add(box(THREE, 9, 3.6, 4.2, PALETTE.playerShell, -1, 2, 0));
  g.add(bevel(THREE, 5.2, 2, 3.8, PALETTE.playerShellLight, 5.5, 2, 0));
  g.add(box(THREE, 2.2, 4.2, 5.2, PALETTE.accent, -6.1, 2.2, 0));
  return g;
}

function buildDash(THREE) {
  const g = new THREE.Group();
  for (const z of [-4, 0, 4]) {
    g.add(bar(THREE, 9, 2.1, 1.7, PALETTE.p2, -5, 2, z, 38));
    g.add(bar(THREE, 9, 2.1, 1.7, PALETTE.p2Light, -5, 2, z, -38));
  }
  return g;
}

function buildBombIcon(THREE) {
  const g = new THREE.Group();
  g.add(cyl(THREE, 5.2, 6.3, 4, PALETTE.bomb, 0, 2, 1, 8));
  g.add(box(THREE, 3.4, 2.5, 3.4, PALETTE.accent, 0, 5, -5));
  g.add(bar(THREE, 5, 1.1, 1.1, PALETTE.fire, 0, 5.8, -6, 40, false));
  return g;
}

function buildRadar(THREE) {
  const g = new THREE.Group();
  g.add(cyl(THREE, 7, 7, 1.4, PALETTE.outline, 0, 0.7, 0, 24, false));
  g.add(cyl(THREE, 5.8, 5.8, 1.2, PALETTE.panel, 0, 1.5, 0, 24, false));
  g.add(bar(THREE, 5.2, 0.8, 0.8, PALETTE.p2, 0, 2.4, 0, -35, false));
  for (const [x, z] of [[-2.8, -2.5], [3.3, 1], [0.6, 4]]) {
    g.add(cyl(THREE, 0.75, 0.75, 0.8, PALETTE.enemyShell, x, 2.5, z, 8, false));
  }
  return g;
}

export function buildHudIcon(THREE, { variant }) {
  if (variant === 'health') return buildHealth(THREE);
  if (variant === 'ammo') return buildAmmo(THREE);
  if (variant === 'dash') return buildDash(THREE);
  if (variant === 'bomb') return buildBombIcon(THREE);
  return buildRadar(THREE);
}

/**
 * Chân dung relief nhìn chính diện: sĩ quan lạnh lùng, mũ kê-pi, cổ áo cao và tai nghe vô tuyến.
 * Mặt ảnh hướng lên trên (-Z), phù hợp khung Comms Transceiver ở góc dưới phải.
 */
export function buildHandlerPortrait(THREE) {
  const g = new THREE.Group();
  g.add(bevel(THREE, 61, 57, 2, PALETTE.outline, 0, 0.8, 0, false));
  g.add(bevel(THREE, 56, 52, 1.5, PALETTE.panel, 0, 2, 0, false));

  // Vai, quân phục và cổ áo.
  g.add(box(THREE, 48, 4, 19, PALETTE.handlerUniform, 0, 4, 21));
  g.add(bevel(THREE, 28, 22, 3.5, PALETTE.handlerUniformLight, 0, 6, 11));
  g.add(bar(THREE, 14, 1.4, 5, PALETTE.panelLight, -1, 8, 10, 58, false));
  g.add(bar(THREE, 14, 1.4, 5, PALETTE.panelLight, 1, 8, 10, 122, false));
  g.add(box(THREE, 3.2, 1.2, 3.2, PALETTE.accent, 0, 9, 17, false));

  // Đầu, tai, tóc và mũ kê-pi.
  const face = cyl(THREE, 12, 13.5, 3.8, PALETTE.handlerSkin, 0, 6, -3, 12);
  face.scale.z = 1.18;
  g.add(face);
  for (const x of [-12.8, 12.8]) {
    g.add(cyl(THREE, 2.4, 2.7, 2.1, PALETTE.handlerSkin, x, 5.5, -2, 8));
  }
  g.add(box(THREE, 25, 3.2, 8, PALETTE.handlerHair, 0, 7.8, -13));
  g.add(box(THREE, 30, 3.8, 7, PALETTE.handlerUniform, 0, 9, -18));
  g.add(box(THREE, 21, 1.5, 4, PALETTE.outline, 0, 11, -14));
  g.add(box(THREE, 4, 1, 4, PALETTE.accent, 0, 12, -18, false));

  // Mắt hẹp, chân mày và nét miệng thẳng để giữ vẻ lạnh lùng ở kích thước nhỏ.
  for (const x of [-5, 5]) {
    g.add(box(THREE, 5, 0.9, 1.2, PALETTE.handlerHair, x, 9.5, -5.5, false));
    const brow = bar(THREE, 5, 0.8, 0.8, PALETTE.outline, x - 2.5, 10.2, -7.8, x < 0 ? -8 : 8, false);
    g.add(brow);
  }
  g.add(box(THREE, 7, 0.8, 0.8, PALETTE.outline, 0, 10, 4.8, false));
  g.add(box(THREE, 1.1, 0.8, 4, PALETTE.handlerSkinLight, 0, 9.8, -0.5, false));

  // Tai nghe và microphone ở phía phải chân dung.
  g.add(box(THREE, 3.8, 2.2, 7, PALETTE.outline, 13.2, 9, -1));
  g.add(bar(THREE, 12, 1.2, 1.2, PALETTE.outline, 12, 9.5, 1, 115, false));
  g.add(cyl(THREE, 1.4, 1.4, 1.2, PALETTE.lens, 7.2, 10, 11.5, 8, false));
  return g;
}
