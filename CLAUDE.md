# CLAUDE.md: hướng dẫn cho Claude khi làm việc trong repo này

Đây là game **Exiled Force** (bài tập lớn Lập trình game CO3043, nhóm 09). Sinh viên: Phan Huy Long, Lê Nguyễn Nhật Minh. Người dùng giao tiếp bằng tiếng Việt: trả lời bằng tiếng Việt.

## Bắt đầu mỗi phiên làm việc
1. Đọc `docs/FEATURES.md` để biết tính năng nào đã xong, đang làm, chưa làm, và cột mốc hiện tại.
2. Chỉ làm tính năng người dùng yêu cầu hoặc tính năng tiếp theo theo thứ tự trong `docs/FEATURES.md`. Hỏi nếu không rõ.
3. Thông số cụ thể (tốc độ, HP, thời gian...) lấy từ `docs/GAME_SPEC.md`. Không tự bịa số. Nếu thấy số liệu mâu thuẫn giữa GDD và file này, hỏi người dùng thay vì tự chọn.
4. Nguồn gốc thiết kế là GDD tiếng Việt: `docs/gdd/GDD_vi.pdf` (bản chụp). Bản LaTeX gốc nằm ở repo báo cáo (`assignment/Report v2/GDD_vi.tex`).

## Khi hoàn thành hoặc thay đổi một tính năng
- Cập nhật cột Trạng thái của tính năng trong `docs/FEATURES.md` (Todo, Doing, Done) và ghi cách kiểm tra đã làm.
- Nếu cài đặt khác với GDD (số liệu, cơ chế, bỏ hoặc thêm tính năng), ghi vào `docs/CHANGELOG_GDD.md` kèm lý do. Đây là yêu cầu bắt buộc của Assignment 02.
- Mọi phần code, asset hoặc văn bản do Claude viết hoặc hỗ trợ phải ghi vào `docs/AI_USAGE.md` (ngày, phạm vi). Asset từ nguồn ngoài phải ghi vào `docs/CREDITS.md` kèm giấy phép.
- Không commit hay push trừ khi người dùng yêu cầu.

## Chạy và kiểm thử
- Godot 4.3 nằm ở `~/tools/godot/Godot_v4.3-stable_linux.x86_64` (nếu không có thì tải bản 4.3-stable Linux từ GitHub releases của Godot).
- Sau khi thêm hoặc đổi tên file có `class_name` hoặc tài nguyên: `godot --headless --path . --import`.
- Kiểm thử: `godot --headless --path . res://tests/TestRunner.tscn` (mã thoát 0 là đạt). Mỗi tính năng mới phải thêm phép kiểm tra vào `tests/test_runner.gd` và cập nhật `EXPECTED_CHECKS`. Script SceneTree (`--script`) không dùng được với autoload, nên kiểm thử chạy như một scene.
- Không thể bấm chơi tay trong môi trường của Claude: ghi rõ "chưa thử bằng tay" khi báo hoàn thành.

## Quy ước kỹ thuật
- Godot 4.3 LTS, GDScript có kiểu tĩnh (`var x: float = 0.0`), tên file và biến `snake_case`, class `PascalCase`.
- Cấu trúc thư mục theo GDD: `assets/ scenes/ scripts/ resources/ tools/asset-gen/`. Scene và script cùng tên (ví dụ `PlayerTank.tscn` và `player_tank.gd` ở thư mục tương ứng).
- 2D, hệ tọa độ logic 640x360, lưới 20x20. Phong cách low-poly SÁNG (không dùng nền hoặc tông tối), sprite có viền navy `#26354A`; game render ở độ phân giải cửa sổ (scale mode fractional, filter Linear Mipmap), sprite lấy mẫu dư 4x. Bảng màu nằm ở `Constants` và `docs/GAME_SPEC.md`.
- Kiến trúc: autoload (`GameManager`, `NetworkManager`, `EventBus`, `ObjectPoolManager`), thành phần dùng chung (`MovementComponent`, `HealthComponent`, `WeaponController`, hitbox/hurtbox), FSM cho AI. Đạn dùng object pooling, không `queue_free()` mỗi viên.
- Mạng: host có thẩm quyền (ENet, cổng 7777), client dự đoán di chuyển của chính mình. Đạn đồng bộ bằng RPC, không truyền từng vị trí.
- Sprite tạo bằng script three.js trong `tools/asset-gen/` (render từ trên xuống, 8 hướng, khung 128 px hiển thị 32 đơn vị, PNG nền trong suốt). SFX và nhạc: tìm nguồn có giấy phép phù hợp và ghi vào `docs/CREDITS.md`.
- Không dùng nội dung của game khác (asset, tên, số liệu). Tham khảo chỉ về ý tưởng.

## Phạm vi (không làm)
Điều khiển cảm ứng và di động, render hoặc gameplay 3D lúc chạy game, cơ sở dữ liệu server hoặc tài khoản online. Tính năng Could-Have (Steam lobby, chế độ sinh tồn vô tận) chỉ làm khi người dùng yêu cầu.
