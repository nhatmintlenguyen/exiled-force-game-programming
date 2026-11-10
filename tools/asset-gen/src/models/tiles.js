// Tile tường 20x20 (khung 80 px). Hình học thu nhỏ vào trong để viền navy nằm trọn trong ô:
// các ô ghép cạnh nhau cho thấy rõ ranh giới từng ô (tường phá được chỉ mất từng ô 20x20).
import { PALETTE } from '../palette.js';
import { box, bevel, cyl, OUTLINE } from './common.js';

const SIZE = 20 - 2 * OUTLINE; // 18,9: cộng viền hai bên vừa đúng 20

/** Tường đặc (không phá được, đạn nảy): xám xanh, bốn đinh tán. */
export function buildSolidWall(THREE) {
  const g = new THREE.Group();
  g.add(bevel(THREE, SIZE, 13.5, 3.2, PALETTE.solidWall, 0, 1.6, 0));
  g.add(bevel(THREE, 13.5, 12, 1.2, PALETTE.solidWallLight, 0, 3.8, 0, false));
  for (const sx of [-1, 1]) {
    for (const sz of [-1, 1]) {
      g.add(box(THREE, 2.2, 1, 2.2, PALETTE.solidWallDark, sx * 4, 4.8, sz * 4, false));
    }
  }
  return g;
}

/** Tường phá được (chỉ bomb phá): cam, thanh ghép chữ thập như thùng gỗ để người chơi phân biệt ngay với tường đặc. */
export function buildBreakWall(THREE) {
  const g = new THREE.Group();
  g.add(bevel(THREE, SIZE, 13.5, 3.2, PALETTE.breakWall, 0, 1.6, 0));
  g.add(bevel(THREE, 13.5, 12, 1.2, PALETTE.breakWallLight, 0, 3.8, 0, false));
  g.add(box(THREE, 12, 0.7, 2, PALETTE.breakWallDark, 0, 4.7, 0, false));
  g.add(box(THREE, 2, 0.7, 12, PALETTE.breakWallDark, 0, 4.7, 0, false));
  for (const sx of [-1, 1]) {
    for (const sz of [-1, 1]) {
      g.add(box(THREE, 1.8, 0.9, 1.8, PALETTE.accent, sx * 4.2, 4.9, sz * 4.2, false));
    }
  }
  return g;
}

/** Ô sàn kim loại sáng, lặp kín 20x20; không có viền đậm để nền không tranh độ rõ với đạn. */
export function buildFloorTile(THREE) {
  const g = new THREE.Group();
  g.add(box(THREE, 20, 0.5, 20, PALETTE.floor, 0, 0, 0, false));
  g.add(box(THREE, 16.8, 0.25, 16.8, PALETTE.floorLight, 0, 0.38, 0, false));
  // Đường ghép chữ L khép kín khi tile lặp và bốn chốt rất nhạt ở góc.
  g.add(box(THREE, 19.5, 0.16, 0.45, PALETTE.floorDark, 0, 0.58, 9.35, false));
  g.add(box(THREE, 0.45, 0.16, 19.5, PALETTE.floorDark, 9.35, 0.58, 0, false));
  for (const x of [-7, 7]) {
    for (const z of [-7, 7]) {
      g.add(cyl(THREE, 0.42, 0.42, 0.18, PALETTE.floorDark, x, 0.62, z, 8, false));
    }
  }
  return g;
}
