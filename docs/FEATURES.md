# Danh sách tính năng (Key Features, MVP)

Nguồn: GDD mục 3.3. Cập nhật cột **Trạng thái** (Todo, Doing, Done) khi làm xong và ghi cách kiểm tra.
Cột mốc: M1 Di chuyển và đạn đạo, M2 Chiến đấu và phá tường, M3 AI và màn 1--5, M4 Co-op và boss, M5 Hoàn thiện và build (mỗi mốc khoảng 1 sprint).

| Mã | Tính năng | Tiêu chí nghiệm thu | Mốc | Trạng thái | Ghi chú kiểm tra |
|---|---|---|---|---|---|
| F-01 | Di chuyển 8 hướng chuẩn hóa | Đi chéo (ví dụ W+D) có độ lớn vận tốc bằng đi thẳng, sai số ±1% | M1 | Done | Kiểm thử tự động (`tests/TestRunner.tscn`): 8 hướng đều 200 px/s; giữ W+D đi đúng 45°. Chưa thử bằng tay trong cửa sổ game. |
| F-02 | Ngắm tháp pháo 360° độc lập | Tháp pháo xoay mượt về phía chuột ở mọi góc, không bị khóa theo bước 8 hướng | M1 | Done | Kiểm thử tự động: 720°/s (12° mỗi khung), không khóa bước 45°, đi đường ngắn nhất qua ±180°. Chưa thử bằng chuột thật. |
| F-03 | Bắn pháo động năng | Chuột trái bắn đạn dọc trục nòng với vận tốc cố định (450 px/s) | M1 | Done | Kiểm thử tự động: đạn 450 px/s dọc trục nòng, giãn cách 0,25 s, trả về pool khi chạm tường. Hiện đạn biến mất khi chạm tường (nảy ở F-06). |
| F-06 | Ricochet khỏi tường đặc | Đạn nảy đúng 1 lần với góc phản xạ bằng góc tới, nổ ở va chạm thứ hai (VER-03: không lặp vô hạn, không NaN) | M1 | Todo | |
| F-08 | Biên đấu trường cố định | Camera khóa một đấu trường 640x360, thấy đủ biên và mọi xe | M1 | Doing | Đã có `TestArena.tscn` (viền 20 px, 2 trụ thử) và viewport cố định 640x360; chưa có màn thật. |
| F-04 | Dash Quick-Boost và stamina | Space: 380 px/s trong 0,35 s, bất tử toàn phần; stamina hồi tuyến tính trong 6 s | M2 | Todo | |
| F-05 | Băng đạn và tự nạp | Băng 4 viên, hết đạn thì khóa bắn và tự nạp đầy sau khoảng 1,0 s | M2 | Todo | |
| F-07 | Tường phá được và Bomb | 2 bomb mỗi người mỗi trận; bắn trúng bomb thì nổ ngay, không thì nổ sau 2,0 s; bán kính 80 px, sát thương tối đa 3 HP cho cả đồng minh và địch; phá các ô tường 20x20 có tâm trong 80 px (tường dài chỉ bị phá một đoạn) | M2 | Todo | |
| F-09 | Sinh địch theo wave | Hạ hết wave N thì sau 2,0 s (banner) sang wave N+1; hết wave thì thắng màn | M3 | Todo | |
| F-10 | Stalker (robot lao tông) | Dò đường A* tới xe gần nhất, báo hiệu 1,5 s, nổ khi chạm gây 2 HP | M3 | Todo | |
| F-11 | Guncarrier | Giữ tầm trung (khoảng 250 px), báo hiệu 1,5 s, bắn quạt 3 viên luân phiên | M3 | Todo | |
| F-12 | Sniper Strider | Đứng yên, tia laser đỏ 2,0 s rồi bắn đạn xuyên 650 px/s gây 2 HP | M3 | Todo | |
| F-18 | Đạn tương phản cao | Đạn địch đỏ tươi #E5173F, đạn người chơi xanh dương đậm #1D5FE0, cùng viền navy, đọc rõ trên nền sáng | M3 | Doing | Màu đạn và viền đã có trong `projectile.gd`; còn đạn địch và kiểm chứng VER-04. |
| F-17 | Chọn màn và sao theo thời gian | 3 sao nếu t ≤ 0,75P, 2 sao nếu t ≤ 1,25P, còn lại 1 sao; chơi lại không giới hạn; cấu hình địch cố định | M3 | Todo | |
| F-13 | Boss Colossal Fortress | 200 HP, 2 pha; pha 1 bắn tỏa và đẻ robot hộ tống; pha 2 (≤50% HP) bắn dày và định kỳ ngừng để gọi wave, lõi nhận thêm 50% sát thương khi xả nhiệt | M4 | Todo | |
| F-14 | Co-op 2 người local/LAN | P1 xe olive, P2 xe cobalt; host có thẩm quyền qua ENet | M4 | Todo | |
| F-15 | Người chơi bị loại, không hồi sinh | HP về 0 thì xe nổ, không hồi sinh; co-op: chuyển sang quan sát đồng đội đến hết màn | M4 | Todo | |
| F-16 | Điều kiện thất bại | Solo: xe bị phá thì thua; co-op: cả hai bị loại thì thua; có chọn chơi lại hoặc về Choose Stage | M4 | Todo | |
| F-19 | Phản hồi âm thanh | Âm riêng cho bánh xích, bắn, nảy tường, nổ bomb, phá tường, còi báo động | M5 | Todo | |
| F-20 | Thưởng vàng và Upgrade Path | Nhận vàng sau mỗi màn; 10 nâng cấp (Tier 1: 100 vàng, Tier 2: 250 vàng) | M5 | Todo | |

## Phép kiểm chứng (từ GDD, mục phụ lục)
| Mã | Nội dung | Sprint |
|---|---|---|
| VER-01 | Giả lập trễ 100 ms, mất gói 5%: không có dịch chuyển tức thời hay trúng "ma" | 4 |
| VER-02 | 500 đạn pool vào buồng 4 tường: khung hình ≤16,6 ms | 1 |
| VER-03 | 100 đạn vào góc nhọn 30° và 45°: không lặp vô hạn, không NaN, không xuyên tường | 1 |
| VER-04 | Độ rõ ở Full HD: đạn #1D5FE0 và #E5173F đạt ≥3:1 so với sàn #F4EFE3, viền #26354A ≥3:1 | 3 |
| VER-05 | Luồng người chơi bị loại trong co-op đồng bộ đúng trên hai máy | 4 |
| VER-06 | Boss solo: thắng lần đầu 20 đến 35%, thắng trong 5 lần ≥80% | 5 |
| VER-07 | Sprite 32x32 từ pipeline three.js đủ rõ hướng, góc nòng, loại địch | 1 |
| VER-08 | Hiệu chỉnh mốc thời gian sao và tổng vàng (khoảng 1.300 đến 1.620) | 5 |

## Hạ tầng đã làm (2026-11-09)
- [x] Scene chính `scenes/stages/TestArena.tscn`, Input Map (`move_up/down/left/right`, `fire`, `dash`, `bomb`), tên lớp va chạm, autoload `ObjectPoolManager` (pool đạn).
- [x] Bản thử xe M-4 Scrapper bằng three.js (`tools/asset-gen/`): thân xe 8 hướng và tháp pháo riêng, khung 128 px hiển thị 32 đơn vị, low-poly sáng có viền; đã dùng trong game (P1 xanh lá, P2 xanh dương đã có sprite). VER-07 chưa đủ: cần người chưa xem game thử phân biệt hướng, góc nòng và các loại địch (mới có xe người chơi).

## Cách chạy kiểm thử và tạo sprite
- Kiểm thử tự động: `godot --headless --path . res://tests/TestRunner.tscn` (thoát mã 0 nếu đạt). Godot 4.3 cài ở `~/tools/godot/Godot_v4.3-stable_linux.x86_64`.
- Tạo lại sprite xe: `cd tools/asset-gen && npm install && npm run render:tank`, rồi chép `out/*.png` vào `assets/sprites/tanks/`. Cần Chrome (`CHROME_PATH`, mặc định `/usr/bin/google-chrome`).
