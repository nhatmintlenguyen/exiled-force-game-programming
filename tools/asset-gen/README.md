# asset-gen: tạo sprite bằng three.js

Mục tiêu (GDD mục 8.4, Procedural Sprite Pipeline):
1. Dựng model từ khối hình cơ bản với một bảng màu chung (xe M-4 Scrapper, Stalker, Guncarrier, Sniper Strider, Colossal Fortress, tile tường).
2. Render camera trực giao nhìn từ trên xuống, xoay mỗi 45° để ra 8 hướng; nòng súng xuất thành một ảnh riêng.
3. Xuất PNG spritesheet nền trong suốt vào `out/`, rồi chép vào `assets/sprites/`. Lấy mẫu dư 4x: xe và robot 128 px mỗi khung (hiển thị 32 đơn vị), boss 512x384, tile 80x80, đạn 64x64. Có khử răng cưa và viền navy.

## Dùng
```
npm install
npm run render:all      # render mọi sprite vào out/ (hoặc render:tank|enemies|boss|tiles|fx|ui)
npm run install:all     # như trên, rồi chép vào assets/sprites/<nhóm>/
npm run render:story    # render 5 tranh mở đầu cinematic
npm run render:tutorial # render props Training Chamber và input prompt
```
Sau khi chép, chạy `godot --headless --path . --import` ở thư mục gốc repo. Cần Chrome/Chromium (đặt `CHROME_PATH` nếu không phải `/usr/bin/google-chrome`). Script chạy một server HTTP cục bộ, mở `src/page.html` bằng Chrome headless (WebGL qua SwiftShader), render từng khung và lưu PNG.

## Danh sách asset (4 px = 1 đơn vị logic)
| Nhóm (`dest`) | File | Kích thước | Ghi chú |
|---|---|---|---|
| tanks | `m4_scrapper_{hull_8dir,turret}.png`, bản `p2_` | 1024x128 / 128x128 | Thân 8 hướng, tháp pháo riêng |
| enemies | `stalker_8dir.png` | 1024x128 | 8 hướng; mắt đỏ + hai càng ở mũi, ba lô thuốc nổ vàng ở sau |
| enemies | `stalker_walk_8dir_2f.png` | 2048x128 | 8 hướng x 2 nhịp chân; hai khung của mỗi hướng nằm liền nhau |
| enemies | `guncarrier_8dir.png` | 1024x128 | 8 hướng; bệ súng ba nòng xòe ±30° ở mũi |
| enemies | `sniper_strider_8dir.png` | 1024x128 | 8 hướng; nòng dài, thấu kính đỏ |
| enemies | `colossal_fortress.png`, `colossal_fortress_vent.png` | 512x384 | Một ảnh tĩnh, nòng chính hướng xuống; bản vent: lõi lộ sáng |
| environment | `wall_solid.png`, `wall_break.png` | 80x80 | Viền navy nằm trong ô, ghép thấy ranh từng ô 20x20 |
| environment | `floor_panel.png` | 80x80 | Ô sàn kem sáng lặp 20x20, đường ghép/chốt đủ nhạt để không lấn đạn |
| projectiles | `shell_player.png`, `shell_enemy.png`, `shell_sniper_pierce.png` | 64x64 | Mũi hướng +X; màu phẳng đúng #1D5FE0 / #E5173F |
| projectiles | `bomb_2f.png` | 128x64 | 2 khung: thường, nhấp nháy đỏ |
| fx | `explosion_small_6f.png`, `explosion_large_6f.png` | 384x64, 3840x640 | 6 khung; bản lớn vừa khít bán kính nổ 80 |
| ui | `icon_{health,ammo,dash,bomb,radar}.png` | 64x64 | Icon HUD nền trong suốt, hiển thị 16x16 |
| ui | `handler_vane.png` | 256x256 | Chân dung relief 64x64: mũ sĩ quan, tai nghe vô tuyến, nét mặt lạnh |
| story | `story_01_...` đến `story_05_...` | 2560x1440 mỗi ảnh | 5 tranh mở đầu: tuyển mộ, Aegis Wall, Scrapper, Sector Zero, Handler Vane |
| ui | `handler_vane_4f.png` | 1024x256 | neutral, command, warning, signal-lost |
| ui | `input_mouse_3f.png`, `input_keycap.png`, `input_spacebar.png` | 384x128 / 64x64 / 192x64 | Prompt không bake chữ, dùng được với InputMap |
| tutorial | `checkpoint_beacon_4f.png`, `shock_floor_4f.png` | 512x128 / 320x80 | Checkpoint pulse và tile vùng điện |
| tutorial | `training_target_2f.png`, `training_turret_2f.png` | 256x128 | Bia tập và turret huấn luyện, mỗi loại 2 trạng thái |
| tutorial | `blast_shutter_3f.png`, `exit_gate_3f.png` | 240x160 / 480x160 | Cửa chớp reset arena và cổng hoàn thành |

## Cấu trúc
- `src/palette.js`: bảng màu sáng chung (khớp GDD mục 7).
- `src/models/common.js`: hàm dựng khối (hộp, trụ, khối vát, thanh) kèm viền (inverted hull).
- `src/models/{tank,enemies,boss,tiles,fx,ui}.js`: từng nhóm model. Quy ước: mặt trước hướng +X, 1 đơn vị = 1 đơn vị logic.
- `src/models/story.js`: diorama cinematic có nền opaque cho phần mở đầu.
- `src/models/tutorial.js`: prop và tile nền trong suốt cho Training Chamber.
- `src/page.html`: dựng cảnh, camera trực giao nhìn xuống, ghép spritesheet (mô hình dựng lại ở mỗi khung).
- `src/render.mjs`: server + Puppeteer, danh sách việc (`JOBS`).

Thân và địch có 8 khung, khung k quay k*45 độ theo chiều kim đồng hồ (khớp góc Godot). Tháp pháo là một ảnh duy nhất vì Godot tự xoay 360 độ. Màu xe P1 (xanh lá) và P2 (xanh dương): tham số `player` trong `JOBS`.

Decal báo trước AoE không phải asset tĩnh: vẽ bằng `_draw` trong Godot để đổi bán kính và phần đếm ngược theo thời gian.

Story dùng camera perspective cinematic; mọi job cũ vẫn dùng camera trực giao top-down mặc định. Nội dung chữ và lời thoại không nằm trong PNG mà được Godot đặt bằng `RichTextLabel` để hỗ trợ tiếng Việt và đổi phím.
