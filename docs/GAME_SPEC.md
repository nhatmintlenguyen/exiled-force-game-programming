# Thông số game (cập nhật từ `docs/gdd/GDD_vi.pdf`, bản 2026-12-05)

Nếu GDD thay đổi, cập nhật file này và `docs/CHANGELOG_GDD.md`. Mọi con số dưới đây lấy trực tiếp từ `docs/gdd/GDD_vi.pdf`.

## Hệ tọa độ và đấu trường
- Viewport `640x360` px, gốc `(0, 0)` ở góc trên trái, lưới `32x18` ô, mỗi ô `20x20` px. Camera cố định, không cuộn.
- Tường biên titan dày `20` px (không phá được, đạn phản xạ gương). Tường đặc: không phá được, đạn nảy 1 lần.
- Tường phá được: ghép từ ô `20x20` px, miễn nhiễm với đạn, chỉ bị bomb phá (ô bị phá nếu tâm ô cách tâm bomb ≤ `80` px). *(Ghi chú code hiện tại: theo `tests/test_runner.gd`, đạn chạm `BreakWall` đang ricochet 1 lần; GDD mục 7.1 mô tả đạn tan biến không nảy).*

## Xe người chơi M-4 Scrapper
| Thuộc tính | Giá trị |
|---|---|
| HP tối đa | 6 HP (nâng cấp lên 7 HP) |
| Khung bất tử sau khi trúng đòn | 0,5 s (nhấp nháy thân xe); nháy trắng-đỏ 0,1 s khi trúng; viền màn hình nháy đỏ ở 1 HP |
| Tốc độ | 200 px/s, chuẩn hóa vector 8 hướng, không trượt quán tính |
| Xoay tháp pháo | 720°/s, tách rời khỏi thân xe |
| Đạn chính | 450 px/s, nảy 1 lần, 1 HP sát thương (nâng lên 2 HP với Bigger Shells), giãn cách bắn tối thiểu 0,25 s |
| Băng đạn | 4 viên (nâng lên 5), tự nạp sau 1,0 s (nâng xuống 0,75 s) khi về 0 |
| Dash | 380 px/s trong 0,35 s (≈ 133 px), bất tử toàn phần; hồi stamina tuyến tính 6,0 s (nâng xuống 4,5 s) |
| Bomb | 2 quả mỗi người mỗi trận (nâng lên 3); nổ sau 2,0 s hoặc ngay khi bị đạn trúng; bán kính 80 px; sát thương $D = 3 \cdot (1 - 0{,}5 \cdot d/80)$ HP cho cả đồng minh và địch; hitbox 16x16 |
| Hitbox xe | 24x24 |
| Điều khiển | WASD, chuột (ngắm), chuột trái (bắn), Space (dash), chuột phải (bomb) |

Không có hồi sinh. HP về 0: xe nổ, người chơi bị loại khỏi màn. Solo: thua ngay. Co-op: chuyển sang quan sát đồng đội, chỉ thua khi cả hai bị loại.

## Kẻ địch (Iron Swarm)
Hành vi: FSM `Spawn/Idle → Chase (A*) → Telegraph → Attack → Recover → Chase`; `HP ≤ 0` thì `Destroyed`.

| Đơn vị | Ký hiệu | Hành vi | Báo hiệu | Ghi chú |
|---|---|---|---|---|
| Detonator *(code: Stalker)* | D / S | Robot hai chân, 2 HP, 240 px/s; lao A* tới xe gần nhất; cách ≤ 40 px thì tự nổ gây 2 HP diện rộng (bán kính 80 px) | 1,5 s (còi) | Hitbox 20x20 |
| Guncarrier Tank | G | Xe bánh xích, 4 HP, 120 px/s, giữ cách khoảng 250 px, bắn quạt 3 viên luân phiên (30°, 200 px/s, 1 HP mỗi viên) | 1,5 s | Hitbox 28x28 |
| Sniper Strider | R | 3 HP, 60 px/s (gần như đứng yên), chiếu tia laser đỏ rồi bắn đạn xuyên 650 px/s gây 2 HP | 2,0 s (laser) | Hitbox 24x32 |
| Colossal Fortress (Boss) | Boss | 200 HP, thân 96x72, xuất hiện tại `(320, 100)`; **Pha 1 (200→100 HP):** tuần tra ngang `x ∈ [180, 460], y = 90` tốc độ 60 px/s, phóng luân phiên 2 quạt 3 viên (40°, 240 px/s) mỗi 2,5 s, sinh 2 robot hộ tống mỗi 12,0 s; **Pha 2 (≤ 100 HP):** tốc độ 90 px/s, bắn vòng xoắn ốc 8 viên 360° mỗi 1,2 s, cứ 15,0 s dừng bắn 5,0 s xả nhiệt (Venting: gọi 2 Detonator hoặc 2 Guncarrier, lõi lộ sáng chịu +50% sát thương) | 1,5 đến 3,0 s | Ban đầu chỉ có duy nhất 1 Boss trên sân *(Bảng 14 ghi tốc độ nền 30 px/s; mục 7.3.4 chi tiết 60 / 90 px/s theo pha)* |

## Chiến dịch (Bản GDD 6 màn — ~12–15 phút)
Thời gian chuẩn `P` là thời gian hoàn thành trung bình; mốc 3 sao là $t \le 0{,}75P$, mốc 2 sao là $t \le 1{,}25P$ (giây, làm tròn).

| Màn | Tên | P | Mốc 3★ / 2★ | Địch & Bố cục |
|---|---|---|---|---|
| 01 | Training Chamber | 2,0 phút | không tính giờ (3★) | Hướng dẫn 3 giai đoạn: di chuyển & Dash; bắn nảy; đặt Bomb |
| 02 | Dropzone Trial | 1,5 phút | ≤ 68 / ≤ 113 s | 8 địch (`4D; 2D+2G`). Đấu trường trống |
| 03 | Crossfire Trenches | 2,0 phút | ≤ 90 / ≤ 150 s | 10 địch (`3D+2G; 2D+3G`). 4 trụ tường đặc dọc đối xứng (3 làn bắn) |
| 04 | Breach & Laser | 2,0 phút | ≤ 90 / ≤ 150 s | 12 địch (`4D; 2D+2G; 1R+2G+1D`). Rào chữ thập trung tâm phá được + 4 trụ đặc neo góc |
| 05 | Fortress Perimeter | 2,5 phút | ≤ 113 / ≤ 188 s | 15 địch (`3D+2G; 2D+2G+1R; 1D+2G+2R`). Mê cung hỗn hợp tường đặc & tường phá quanh boongke trung tâm |
| 06 | Colossal Fortress (Boss) | 3,0 phút | ≤ 135 / ≤ 225 s | 1 Boss (200 HP) + lính tự sinh; 2 trụ chắn đặc `30x80` tại `(160, 220)` và `(480, 220)` |

Tọa độ xuất hiện và bố cục chi tiết từng màn nằm ở GDD mục 7.3 (`docs/gdd/GDD_vi.pdf`). Cấu hình địch cố định, không ngẫu nhiên. Wave đầu luôn ở phía đối diện chỗ xuất hiện của người chơi. Giữa các wave nghỉ 2,0 s (banner).

## Sao và Cây nâng cấp (F-20: 6 nâng cấp dùng Sao — tổng 15★)
- Thời gian `t` đo từ lúc wave 1 xuất hiện đến khi kẻ địch cuối cùng bị phá. Chơi lại không giới hạn, lưu kết quả tốt nhất.
- Màn 01–05 cho tối đa `15★`. Mở khóa màn Boss khi tổng sao Màn 01–05 đạt **≥ 11 / 15★**.
- Dùng trực tiếp **Sao (★)** làm tài nguyên mua nâng cấp giữa các màn (bỏ hệ thống Vàng và bỏ điều kiện tiên quyết giữa các món); Màn Boss không cấp thêm Sao nâng cấp:

| Nhánh | Nâng cấp | Giá | Tác dụng |
|---|---|---|---|
| Firepower (8★) | Extended Drum | 2★ | Băng đạn 4 → 5 viên |
| | Fast-Feed Autoloader | 3★ | Tự nạp đạn 1,0 s → 0,75 s |
| | Bigger Shells | 3★ | Sát thương đạn chính 1 → 2 HP |
| Survivability (7★) | Capacitor Surge Coil | 3★ | Hồi Dash 6,0 s → 4,5 s |
| | Composite Hull Plate | 2★ | Độ bền thân xe 6 → 7 HP |
| | Demolition Stockpile | 2★ | Sức chứa Bomb mỗi trận 2 → 3 quả |

## Mạng (Co-op)
Host có thẩm quyền (Player 1 làm host qua `ENetMultiplayerPeer` UDP cổng 7777, tối đa 2 người). Host quyết định sát thương, AI, sinh wave, thắng thua. Client gửi input ở 60 Hz và tự dự đoán di chuyển của chính mình; host phát transform (`position`, `turret_rotation`, `velocity`) ở 20 Hz qua RPC `unreliable_ordered`; client nội suy và hiệu chỉnh nếu lệch quá 4 px. Đạn, bomb, cập nhật HP, loại người chơi đồng bộ bằng RPC (`sync_fire_projectile`, `sync_deploy_bomb`, `sync_health_update`, `sync_tank_destroyed`). Client rớt: P1 chuyển sang Solo; host rớt: thoát và báo lỗi.

## Nghệ thuật, giao diện, âm thanh
- Phong cách: low-poly sáng, sắc nét, dựng bằng three.js và render sprite 2D từ trên xuống. Không dùng nền tối. Mọi sprite có viền navy đậm `#26354A` (tương phản ~10,8:1 với sàn).
- Hệ tọa độ logic `640x360`, stretch `canvas_items` lên `1280x720` hoặc `1920x1080`, lọc Linear Mipmap. Sprite lấy mẫu dư 4x (`Sprite2D` scale `0.25`).
- Màu: sàn `#F4EFE3`; tường đặc `#9FB3C8`; tường phá được `#F2B36B`; P1 xanh lá `#4CB944`; P2 xanh dương `#3D8BFF`; Detonator/Stalker cam `#FF8A3D`; Guncarrier san hô `#E8546A`; Sniper tím `#9B6BFF`; Boss đỏ đậm `#D93A4A` với chi tiết vàng `#FFC83D`.
- Đạn: địch đỏ tươi `#E5173F` (~4,0:1), người chơi xanh dương đậm `#1D5FE0` (~4,9:1), cùng viền navy. Vùng báo trước AoE: decal đỏ cam bán trong suốt đếm ngược.
- Kích thước sprite (px render → đơn vị logic): xe và robot `96..128 px` (`24..32`), 8 hướng; boss `512x384` (`128x96`); tile `80x80` (`20x20`); đạn và vụ nổ nhỏ `64x64` (`16x16`), vụ nổ bomb lớn `640x640` (`160x160`).
- HUD: vòng cung Chassis Reticle quanh xe; thanh HP trên-trái; băng đạn/stamina/bomb dưới-trái; Mini-Tactical Radar trên-phải; Comms Transceiver Handler Vane dưới-phải.
- Âm thanh: SFX cơ khí (bánh xích, động cơ, pháo sub-bass, ricochet, nổ bomb, phá tường, còi báo động) + OST synth-orchestral đổi nhịp theo trạng thái trận đấu.
