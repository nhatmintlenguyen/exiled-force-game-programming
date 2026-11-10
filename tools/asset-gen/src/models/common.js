// Hàm dựng khối dùng chung cho mọi model (low-poly sáng, viền navy bằng kỹ thuật "inverted hull").
// Quy ước: 1 đơn vị = 1 đơn vị logic của game; mặt trước hướng +X; nhìn từ trên xuống (+Y là chiều cao).
import { PALETTE } from '../palette.js';

export const OUTLINE = 0.55; // độ dày viền (đơn vị logic): 2,2 px khi lấy mẫu 4x

export function mat(THREE, color) {
  return new THREE.MeshLambertMaterial({ color, flatShading: true });
}

/** Màu phẳng không phụ thuộc ánh sáng (dùng cho đạn để màu đúng bảng màu, phục vụ VER-04). */
export function flat(THREE, color) {
  return new THREE.MeshBasicMaterial({ color });
}

// Viền: bản sao của hình, vẽ mặt sau, phóng nhẹ. Trả về Group đặt ở vị trí ban đầu của mesh.
export function outlined(THREE, mesh, thickness = OUTLINE) {
  const g = new THREE.Group();
  g.position.copy(mesh.position);
  mesh.position.set(0, 0, 0);
  g.add(mesh);
  const o = new THREE.Mesh(mesh.geometry, new THREE.MeshBasicMaterial({ color: PALETTE.outline, side: THREE.BackSide }));
  mesh.geometry.computeBoundingBox();
  const size = new THREE.Vector3();
  mesh.geometry.boundingBox.getSize(size);
  o.scale.set(1 + (2 * thickness) / size.x, 1 + (2 * thickness) / size.y, 1 + (2 * thickness) / size.z);
  o.rotation.copy(mesh.rotation); // viền phải xoay cùng mesh (bản scale tính theo trục cục bộ của hình)
  g.add(o);
  return g;
}

export function box(THREE, w, h, d, color, x = 0, y = 0, z = 0, line = true) {
  const m = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), mat(THREE, color));
  m.position.set(x, y, z);
  return line ? outlined(THREE, m) : m;
}

/** Hình trụ thẳng đứng (trục Y) với `seg` cạnh: seg 8 cho vòm bát giác, 4 cho khối vuông vát. */
export function cyl(THREE, rTop, rBottom, h, color, x = 0, y = 0, z = 0, seg = 8, line = true, rotY = 0, thickness = OUTLINE) {
  const m = new THREE.Mesh(new THREE.CylinderGeometry(rTop, rBottom, h, seg), mat(THREE, color));
  m.position.set(x, y, z);
  m.rotation.y = rotY;
  return line ? outlined(THREE, m, thickness) : m;
}

/**
 * Khối vuông có mặt trên vát (hình chóp cụt 4 cạnh), cạnh dưới `wBottom`, cạnh trên `wTop`.
 * Mặt vát nghiêng nên nhận ánh sáng khác mặt phẳng: tạo vẻ low-poly dù camera nhìn thẳng xuống.
 */
export function bevel(THREE, wBottom, wTop, h, color, x = 0, y = 0, z = 0, line = true) {
  const k = Math.SQRT1_2; // bán kính ngoại tiếp của hình vuông cạnh 1
  // viền tính trên đường chéo nên nhân căn 2 để cạnh vuông được viền đúng bằng OUTLINE
  return cyl(THREE, wTop * k, wBottom * k, h, color, x, y, z, 4, line, Math.PI / 4, OUTLINE * Math.SQRT2);
}

/** Đặt một nòng/thanh dài `len` bắt đầu ở (x0, z0) theo hướng góc `angDeg` quanh trục Y (0 = +X, dương quay về -Z). */
export function bar(THREE, len, h, thick, color, x0, y, z0, angDeg = 0, line = true) {
  const a = (angDeg * Math.PI) / 180;
  const g = box(THREE, len, h, thick, color, x0 + (len / 2) * Math.cos(a), y, z0 - (len / 2) * Math.sin(a), line);
  g.rotation.y = a;
  return g;
}
