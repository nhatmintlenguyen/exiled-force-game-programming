# asset-gen: tạo sprite bằng three.js

Mục tiêu (GDD mục 8.4, Procedural Sprite Pipeline):
1. Dựng model từ khối hình cơ bản với một bảng màu chung (xe M-4 Scrapper, Stalker, Guncarrier, Sniper Strider, Colossal Fortress, tile tường).
2. Render camera trực giao nhìn từ trên xuống, xoay mỗi 45° để ra 8 hướng; nòng súng xuất thành một ảnh riêng.
3. Xuất PNG spritesheet nền trong suốt vào `out/`, rồi chép vào `assets/sprites/`. Lấy mẫu dư 4x: xe và robot 128 px mỗi khung (hiển thị 32 đơn vị), boss 512x384, tile 80x80, đạn 64x64. Có khử răng cưa và viền navy.

## Dùng
```
npm install
npm run render:tank     # ghi out/m4_scrapper_{hull_8dir,turret}.png và bản P2 (xanh dương): thân xe 1024x128, tháp pháo 128x128
```
Cần Chrome/Chromium (đặt `CHROME_PATH` nếu không phải `/usr/bin/google-chrome`). Script chạy một server HTTP cục bộ, mở `src/page.html` bằng Chrome headless (WebGL qua SwiftShader), render từng khung và lưu PNG.

## Cấu trúc
- `src/palette.js`: bảng màu sáng chung (khớp GDD mục 7).
- `src/models/tank.js`: model xe (thân xe, tháp pháo) từ khối cơ bản, có viền (inverted hull). Quy ước: mặt trước hướng +X, 1 đơn vị = 1 đơn vị logic của game.
- `src/page.html`: dựng cảnh, camera trực giao nhìn xuống, ghép spritesheet.
- `src/render.mjs`: server + Puppeteer, danh sách việc (`JOBS`).

Thân xe có 8 khung, khung k quay k*45 độ theo chiều kim đồng hồ (khớp góc Godot). Tháp pháo là một ảnh duy nhất vì Godot tự xoay 360 độ. Màu xe P1 (xanh lá) và P2 (xanh dương) đã có sẵn: tham số `player` trong `JOBS`.

Còn lại: model Stalker, Guncarrier, Sniper Strider, Colossal Fortress, tile tường.
