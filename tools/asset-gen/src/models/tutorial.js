// Vật thể riêng của Training Chamber. Tất cả được nhìn từ trên xuống như gameplay,
// nền trong suốt và dùng 4 px cho mỗi đơn vị logic.
import { PALETTE } from '../palette.js';
import { bar, bevel, box, cyl } from './common.js';

function frameOf(opts, count) {
  return (opts.animationFrame ?? opts.frameIndex ?? 0) % count;
}

function checkpoint(THREE, opts) {
  const frame = frameOf(opts, 4);
  const g = new THREE.Group();
  const pulse = [0.82, 0.94, 1.08, 0.94][frame];
  g.add(cyl(THREE, 12, 13.5, 2.2, PALETTE.outline, 0, 1.1, 0, 12, false));
  g.add(cyl(THREE, 9.5 * pulse, 10.5 * pulse, 1.6, PALETTE.hazardCyan, 0, 2.5, 0, 12, false));
  g.add(cyl(THREE, 5.8, 6.8, 2.4, PALETTE.panelLight, 0, 4.2, 0, 8));
  for (let i = 0; i < 3; i++) {
    const a = (i * Math.PI * 2) / 3 + frame * 0.22;
    g.add(box(
      THREE,
      3.2,
      1.2,
      3.2,
      PALETTE.screenGlow,
      Math.cos(a) * 9.5,
      4.5,
      Math.sin(a) * 9.5,
      false,
    ));
  }
  return g;
}

function trainingTarget(THREE, opts) {
  const hit = frameOf(opts, 2) === 1;
  const g = new THREE.Group();
  g.add(box(THREE, 22, 2.2, 7, PALETTE.trackRidge, 0, 1, 8));
  for (const x of [-7, 7]) g.add(box(THREE, 3.2, 5, 13, PALETTE.metalDark, x, 3, 0));
  const board = new THREE.Group();
  board.add(cyl(THREE, 9.5, 10.5, 2.4, hit ? PALETTE.metalDark : PALETTE.panelLight, 0, 6, -2, 16));
  board.add(cyl(THREE, 6.2, 6.5, 1.4, hit ? PALETTE.smoke : PALETTE.enemyShell, 0, 7.5, -2, 16, false));
  board.add(cyl(THREE, 2.6, 2.8, 1.2, hit ? PALETTE.outline : PALETTE.panelLight, 0, 8.5, -2, 12, false));
  if (hit) board.rotation.z = -0.34;
  g.add(board);
  return g;
}

function shutter(THREE, opts) {
  const frame = frameOf(opts, 3);
  const g = new THREE.Group();
  g.add(box(THREE, 18, 3, 38, PALETTE.outline, 0, 1.2, 0, false));
  const panelWidth = frame === 0 ? 14 : frame === 1 ? 8 : 3.2;
  const offset = frame === 0 ? 0 : frame === 1 ? 3.2 : 6.2;
  for (const sx of [-1, 1]) {
    g.add(box(THREE, panelWidth / 2, 5, 35, PALETTE.solidWall, sx * offset, 3, 0));
    for (const z of [-13, -4.5, 4.5, 13]) {
      g.add(box(THREE, panelWidth / 2, 1.2, 2.2, PALETTE.hazardAmber, sx * offset, 6, z, false));
    }
  }
  return g;
}

function trainingTurret(THREE, opts) {
  const armed = frameOf(opts, 2) === 1;
  const g = new THREE.Group();
  g.add(cyl(THREE, 11, 12.5, 3.5, PALETTE.metalDark, 0, 2, 0, 12));
  g.add(bevel(THREE, 17, 12, 4.5, PALETTE.solidWall, 0, 5.5, 0));
  g.add(cyl(THREE, 6.5, 7.5, 3, PALETTE.solidWallLight, 0, 9, 0, 10));
  g.add(bar(THREE, 11, 3, 3.2, armed ? PALETTE.barrel : PALETTE.metal, 3, 10, 0, 0));
  g.add(box(THREE, 3.5, 2.5, 4, PALETTE.muzzle, 14, 10, 0));
  g.add(cyl(THREE, 2, 2, 1.2, armed ? PALETTE.hazardAmber : PALETTE.handlerUniform, -3, 11.5, 0, 10, false));
  return g;
}

function exitGate(THREE, opts) {
  const frame = frameOf(opts, 3);
  const g = new THREE.Group();
  // Viền 40x40 luôn giữ nguyên; hai cánh trượt ra ngoài khi mở.
  for (const sx of [-1, 1]) {
    g.add(box(THREE, 5, 5, 38, PALETTE.outline, sx * 17, 2, 0, false));
    g.add(box(THREE, 6, 6, 6, frame === 2 ? PALETTE.hazardCyan : PALETTE.hazardAmber, sx * 17, 5.5, -15, false));
  }
  g.add(box(THREE, 38, 5, 5, PALETTE.outline, 0, 2, -17, false));
  g.add(box(THREE, 38, 5, 5, PALETTE.outline, 0, 2, 17, false));
  const doorW = frame === 0 ? 15 : frame === 1 ? 9 : 3;
  const doorX = frame === 0 ? 7.5 : frame === 1 ? 11 : 16;
  for (const sx of [-1, 1]) {
    g.add(box(THREE, doorW, 4.5, 29, frame === 2 ? PALETTE.solidWallLight : PALETTE.solidWall, sx * doorX, 3.2, 0));
  }
  return g;
}

function shockFloor(THREE, opts) {
  const frame = frameOf(opts, 4);
  const g = new THREE.Group();
  g.add(bevel(THREE, 19, 18, 1.6, PALETTE.metalDark, 0, 0.8, 0));
  g.add(box(THREE, 14, 0.8, 2.2, PALETTE.hazardAmber, 0, 2, 0, false));
  g.add(box(THREE, 2.2, 0.8, 14, PALETTE.hazardAmber, 0, 2, 0, false));
  const offsets = [
    [[-7, -5], [1, 4], [6, -1]],
    [[-5, 5], [0, -3], [7, 3]],
    [[-7, 1], [2, 6], [5, -5]],
    [[-4, -6], [0, 2], [7, 5]],
  ][frame];
  for (let i = 0; i < offsets.length; i++) {
    const [x, z] = offsets[i];
    g.add(bar(THREE, 7, 1.2, 1.1, PALETTE.hazardCyan, x, 3.2, z, i % 2 === 0 ? 38 : -42, false));
  }
  return g;
}

export function buildTutorialProp(THREE, opts = {}) {
  if (opts.variant === 'target') return trainingTarget(THREE, opts);
  if (opts.variant === 'shutter') return shutter(THREE, opts);
  if (opts.variant === 'turret') return trainingTurret(THREE, opts);
  if (opts.variant === 'exit-gate') return exitGate(THREE, opts);
  return checkpoint(THREE, opts);
}

export function buildTutorialTile(THREE, opts = {}) {
  return shockFloor(THREE, opts);
}
