// Bảng màu sáng chung cho mọi sprite (GDD mục 7, "low-poly sáng và sắc nét").
// Mọi sprite có viền navy đậm để tách khỏi nền sáng.
export const PALETTE = {
  outline: 0x26354a,

  // Người chơi
  p1: 0x4cb944,        // xanh lá
  p1Dark: 0x2f8f35,
  p1Light: 0x8fe27f,
  p2: 0x3d8bff,        // xanh dương
  p2Dark: 0x2a63c7,
  p2Light: 0x8fc0ff,

  // Chi tiết chung
  track: 0x5a6578,
  trackRidge: 0x3b4558,
  barrel: 0xd8dde6,
  muzzle: 0x6e7a8c,
  accent: 0xffc83d,

  // Kẻ địch
  stalker: 0xff8a3d,
  stalkerDark: 0xd9631a,
  stalkerLight: 0xffb27a,
  guncarrier: 0xe8546a,
  guncarrierDark: 0xb93349,
  guncarrierLight: 0xff8da0,
  sniper: 0x9b6bff,
  sniperDark: 0x7447d6,
  sniperLight: 0xc3a5ff,
  boss: 0xd93a4a,
  bossDark: 0xa32233,
  bossLight: 0xf26d7a,
  metal: 0x8b97aa,      // chi tiết kim loại trung tính trên địch
  metalDark: 0x4a5568,
  lens: 0xe5173f,       // thấu kính ngắm / mắt cảm biến (đỏ tươi như đạn địch)
  heat: 0xfff0b3,       // lõi boss khi xả nhiệt

  // Môi trường (GDD mục 7)
  solidWall: 0x9fb3c8,
  solidWallLight: 0xc4d3e2,
  solidWallDark: 0x7d92a8,
  breakWall: 0xf2b36b,
  breakWallLight: 0xf9d09a,
  breakWallDark: 0xc77d2a,
  floor: 0xf4efe3,
  floorLight: 0xfffcf5,
  floorDark: 0xd8d0c1,

  // HUD và Handler Vane
  panel: 0xeaf0f4,
  panelLight: 0xffffff,
  handlerSkin: 0xd6a078,
  handlerSkinLight: 0xefc19d,
  handlerHair: 0x3b4558,
  handlerUniform: 0x60748c,
  handlerUniformLight: 0x9fb3c8,

  // Story intro và phòng huấn luyện
  propagandaBlue: 0x79aee8,
  propagandaGold: 0xffd86b,
  sectorDust: 0xb9aa91,
  sectorSky: 0x8996a8,
  hazardCyan: 0x36d9e8,
  hazardAmber: 0xffb020,
  screenGlow: 0x9ee7ff,

  // Đạn, bom, vụ nổ
  playerShell: 0x1d5fe0,
  playerShellLight: 0x7aa7ff,
  enemyShell: 0xe5173f,
  enemyShellLight: 0xff7a93,
  bomb: 0x3b4558,
  fire: 0xff7a1a,
  fireLight: 0xffc83d,
  fireHot: 0xfff4c2,
  smoke: 0x6e7a8c,
};
