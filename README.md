# Exiled Force

Game bắn xe tăng 2D nhìn từ trên xuống (Godot 4.3, GDScript), solo hoặc co-op 2 người qua LAN.
Bài tập lớn môn Lập trình game (CO3043), nhóm 09, lớp CC02, Trường Đại học Bách khoa, ĐHQG-HCM.

Thành viên: Phan Huy Long (2352697), Lê Nguyễn Nhật Minh (2352743).

## Chạy thử
1. Cài Godot 4.3 LTS (Standard).
2. Mở `project.godot` bằng Godot và nhấn Play: xem 5 trang story tiếng Anh, sau đó vào `TrainingChamber` để học WASD, Dash, bắn, ricochet, reload và Bomb.
3. Kiểm thử tự động: `godot --headless --path . res://tests/TestRunner.tscn`.

## Tài liệu
- `docs/FEATURES.md`: danh sách tính năng F-01..F-20, tiêu chí nghiệm thu và trạng thái.
- `docs/GAME_SPEC.md`: thông số game (hằng số, địch, màn chơi, nâng cấp) rút từ GDD.
- `docs/gdd/GDD_vi.pdf`: bản chụp GDD tiếng Việt (nguồn gốc nằm ở repo báo cáo).
- `docs/CHANGELOG_GDD.md`: mọi thay đổi so với GDD (bắt buộc cho Assignment 02).
- `docs/AI_USAGE.md`, `docs/CREDITS.md`: khai báo AI và ghi công asset.

## Quy trình
Nhánh `main` (ổn định), `develop` (tích hợp), `feature/<tên>`. Không commit thẳng vào `main`/`develop`; mọi PR cần người còn lại duyệt. Commit theo Conventional Commits (`feat`, `fix`, `refactor`, `docs`).
