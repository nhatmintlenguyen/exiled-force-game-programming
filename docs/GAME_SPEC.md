# Thông số game (rút từ GDD tiếng Việt, bản ngày 2026-11-09)

Nếu GDD thay đổi, cập nhật file này và `docs/CHANGELOG_GDD.md`. Mọi con số dưới đây lấy từ GDD; các mục đánh dấu **(giả định)** là giá trị khởi điểm cần hiệu chỉnh bằng playtest.

## Hệ tọa độ và đấu trường
- Viewport 640x360 px, gốc ở góc trên trái, lưới 32x18 ô, mỗi ô 20x20 px. Camera cố định, không cuộn.
- Tường viền titan dày 20 px (không phá được, phản xạ đạn). Tường đặc: không phá được, đạn nảy 1 lần. Tường phá được: miễn nhiễm với đạn, ghép từ ô 20x20, chỉ bị bomb phá (ô bị phá nếu tâm ô cách tâm bomb ≤ 80 px).

## Xe người chơi M-4 Scrapper
| Thuộc tính | Giá trị |
|---|---|
| HP tối đa | 6 HP (120 máu thô, 1 HP = 20 sát thương); nâng cấp lên 7 |
| Khung bất tử sau khi trúng đòn | 0,5 s (giả định) |
| Tốc độ | 200 px/s, chuẩn hóa vector, không trượt quán tính |
| Xoay tháp pháo | 720°/s, tách rời khỏi thân xe |
| Đạn chính | 450 px/s, nảy 1 lần, 1 HP sát thương, giãn cách bắn tối thiểu 0,25 s |
| Băng đạn | 4 viên, tự nạp sau 1,0 s khi về 0 |
| Dash | 380 px/s trong 0,35 s (khoảng 133 px), bất tử toàn phần; hồi stamina 6 s tuyến tính |
| Bomb | 2 quả mỗi người mỗi trận; nổ sau 2,0 s hoặc ngay khi bị đạn trúng; bán kính 80 px; sát thương D = 3·(1 − 0,5·d/80) HP cho cả đồng minh và địch; hitbox 16x16 |
| Hitbox xe | 24x24 |
| Điều khiển | WASD, chuột (ngắm), chuột trái (bắn), Space (dash), chuột phải (bomb) |

Không có hồi sinh. HP về 0: xe nổ, người chơi bị loại khỏi màn. Solo: thua ngay. Co-op: quan sát đồng đội, thua khi cả hai bị loại.

## Kẻ địch (Iron Swarm)
Hành vi: FSM Spawn/Idle → Chase (A*) → Telegraph → Attack → Recover → Chase; HP ≤ 0 thì Destroyed.

| Đơn vị | Hành vi | Báo hiệu | Ghi chú |
|---|---|---|---|
| Stalker (S) | Robot hai chân, 2 HP, 240 px/s; lao A* tới xe gần nhất; cách ≤ 40 px thì tự nổ gây 2 HP diện rộng (bán kính 80 px) | 1,5 s (còi) | Hitbox 20x20 |
| Guncarrier (G) | Xe bánh xích, 4 HP, 120 px/s, giữ cách khoảng 250 px, bắn quạt 3 viên luân phiên (30°, 200 px/s, 1 HP mỗi viên) | 1,5 s | Hitbox 28x28 |
| Sniper Strider (R) | 3 HP, 60 px/s (gần như đứng yên), tia laser đỏ rồi bắn đạn xuyên 650 px/s gây 2 HP | 2,0 s (laser) | Hitbox 24x32 |
| Colossal Fortress | 200 HP, thân 96x72, xuất hiện ở (320,100); pha 1: đi ngang 60 px/s, 2 quạt 3 viên (40°, 240 px/s) mỗi 2,5 s, đẻ 2 robot hộ tống mỗi 12 s; pha 2 (≤100 HP): 90 px/s, vòng 8 viên 360° mỗi 1,2 s, mỗi 15 s ngừng bắn 5 s xả nhiệt, gọi 2 Guncarrier hoặc 2 Stalker, lõi nhận +50% sát thương | 1,5 đến 3 s | Lúc đầu chỉ có boss, không có robot nào khác |

### Đã chốt (2026-11-09): các mâu thuẫn trước đây trong GDD
Đã thống nhất theo bảng cân bằng (GDD mục 5.7) và sửa lại ma trận thực thể trong GDD cho khớp:
- Stalker: 2 HP, 240 px/s (hạ trong 2 phát đạn, đúng với mô tả "hạ robot hạng nhẹ trong 2 phát").
- Guncarrier: 4 HP, 120 px/s. Sniper Strider: 3 HP, đạn 650 px/s.
- Dash: bất tử 0,35 s. Đồng bộ host: 20 Hz.

## Màn chơi (10 màn)
Thời gian chuẩn P là thời gian hoàn thành trung bình; mốc 3 sao là t ≤ 0,75P, mốc 2 sao là t ≤ 1,25P (giây, làm tròn).

| Màn | Tên | P | Mốc 3★ / 2★ | Địch (wave) |
|---|---|---|---|---|
| 01 | Training Chamber | 2,0 phút | không tính giờ (3★) | Hướng dẫn 3 pha: di chuyển và dash; bắn nảy; đặt bomb |
| 02 | Dropzone Trial | 1,5 | 68 / 113 | 8: 4S; 2S+2G. Đấu trường trống |
| 03 | Crossfire Trenches | 2,0 | 90 / 150 | 10: 3S+2G; 2S+3G |
| 04 | Breach & Clear | 2,0 | 90 / 150 | 12: 4S; 2S+2G; 4G. Rào chữ thập phá được |
| 05 | Laser Sights | 2,0 | 90 / 150 | 11: 1R+2G+2S; 2R+2G+2S |
| 06 | The Scrap Maze | 2,5 | 113 / 188 | 14: 3S+1G; 2S+2G+1R; 2S+2G+1R |
| 07 | Killzone Courtyard | 2,0 | 90 / 150 | 15: 3S+2G; 2S+2G+1R; 1S+2G+2R |
| 08 | Vanguard Siege | 2,5 | 113 / 188 | 16: 2S+3G; 2S+2G+1R; 2S+2G+2R |
| 09 | Fortress Perimeter | 2,5 | 113 / 188 | 18: 3S+3G; 2S+2G+2R; 2S+2G+2R |
| 10 | Colossal Fortress | 3,0 | 135 / 225 | 1 boss |

Tọa độ xuất hiện và bố cục chi tiết từng màn nằm ở GDD mục 6.3 (`docs/gdd/GDD_vi.pdf`). Cấu hình địch cố định, không ngẫu nhiên. Wave đầu luôn ở phía đối diện chỗ xuất hiện của người chơi (không bị vây). Giữa các wave nghỉ 2,0 s (banner).

## Sao, vàng, nâng cấp
- Thời gian t đo từ lúc wave 1 xuất hiện đến khi địch cuối cùng bị phá. Sao theo mốc ở bảng trên. Chơi lại không giới hạn, lưu kết quả tốt nhất.
- Mở màn boss khi tổng sao Màn 1--9 ≥ 19 trên 27.
- Vàng màn n (1 ≤ n ≤ 9): lần đầu B_n + 20·s, với B_n = 60 + 15(n−1); chơi lại ⌊B_n/2⌋ + 20·max(0, s_mới − s_tốt nhất). Màn 10 không trao vàng. (Giả định: các hệ số cần playtest.)
- Nâng cấp (Tier 1: 100 vàng, Tier 2: 250 vàng, tổng 1.900):

| Nhánh | Nâng cấp | Giá | Điều kiện | Tác dụng |
|---|---|---|---|---|
| Firepower | Extended Drum I | 100 | không | Băng đạn 4 → 5 |
| | Extended Drum II | 250 | Drum I | 5 → 6 |
| | Fast-Feed Autoloader | 250 | không | Nạp 1,0 s → 0,75 s |
| | High-Velocity Propellant | 100 | không | Đạn 450 → 540 px/s |
| Mobility | Reinforced Treads | 100 | không | Tốc độ 200 → 230 px/s |
| | Capacitor Surge Coil | 100 | không | Hồi dash 6,0 → 4,5 s |
| | Overdrive Thrusters | 250 | Surge Coil | Dash 133 → 175 px |
| Survivability | Composite Hull Plate | 250 | không | HP 6 → 7 |
| | Demolition Stockpile | 250 | không | Bomb 2 → 3 |
| | Blast Shielding | 250 | không | Sát thương bomb lên chính xe: 3 → 2 HP |

## Mạng (co-op)
Host có thẩm quyền (Player 1 làm host, ENet UDP cổng 7777, tối đa 2 người). Host quyết định sát thương, AI, sinh wave, thắng thua. Client gửi input ở 60 Hz và tự dự đoán di chuyển của chính mình; host gửi vị trí, góc tháp pháo, vận tốc (`unreliable_ordered`); sửa lệch nếu quá 4 px. Đạn, bomb, cập nhật HP, loại người chơi đồng bộ bằng RPC (`sync_fire_projectile`, `sync_deploy_bomb`, `sync_health_update`, `sync_tank_destroyed`). Client rớt: P1 chuyển sang Solo; host rớt: thoát và báo lỗi.

## Nghệ thuật, giao diện, âm thanh (cập nhật 2026-11-09: low-poly sáng và sắc nét)
- Phong cách: low-poly dựng bằng three.js, render ra sprite 2D từ trên xuống. Toàn bộ tông sáng, không dùng nền tối. Mọi sprite có viền navy đậm `#26354A` để tách khỏi nền sáng.
- Hệ tọa độ logic vẫn là 640x360, nhưng game render ở độ phân giải cửa sổ (stretch `canvas_items`, scale mode `fractional`, texture filter Linear Mipmap, import texture có mipmaps). Sprite lấy mẫu dư 4x: khung 128 px hiển thị 32 đơn vị (Sprite2D scale 0,25).
- Màu: sàn `#F4EFE3`; tường đặc `#9FB3C8`; tường phá được `#F2B36B`; P1 xanh lá `#4CB944`; P2 xanh dương `#3D8BFF`; Stalker cam `#FF8A3D`; Guncarrier san hô `#E8546A`; Sniper tím `#9B6BFF`; boss đỏ đậm `#D93A4A` với chi tiết vàng `#FFC83D`.
- Đạn: địch đỏ tươi `#E5173F` (tương phản với sàn khoảng 4,0:1), người chơi xanh dương đậm `#1D5FE0` (khoảng 4,9:1), cùng viền navy. Vùng báo trước AoE: decal đỏ cam bán trong suốt.
- Kích thước sprite (px render, hiển thị theo đơn vị logic): xe và robot 96 đến 128 px mỗi khung (24 đến 32 đơn vị), 8 hướng; boss 512x384 (128x96); tile 80x80 (20x20); đạn và vụ nổ 64x64 (16x16). Tháp pháo là ảnh riêng, Godot tự xoay.
- HUD: thanh HP (trên trái), băng đạn và stamina (dưới trái), mini-radar (trên phải), khung truyền tin Handler Vane (dưới phải), panel sáng với chữ navy.
