# Khai báo sử dụng công cụ AI (Assignment 02)

Công cụ: Claude Code (Anthropic). Mọi phần code, asset script hoặc văn bản do AI viết hoặc hỗ trợ phải ghi vào bảng dưới đây (ngày, phạm vi, người xem xét và chỉnh sửa). Hai sinh viên phải đọc, hiểu và kiểm chứng phần này trước khi nộp.

| Ngày | Phạm vi (file hoặc tính năng) | AI làm gì | Người xem xét |
|---|---|---|---|
| 2026-11-09 | Khung repo, tài liệu (`CLAUDE.md`, `docs/`) | Tạo cấu trúc thư mục, tóm tắt GDD thành tài liệu làm việc | |
| 2026-11-09 | `scripts/` (constants, math_utils, components, entities, autoload), `scenes/`, `tests/`: F-01, F-02, F-03, TestArena | Viết code GDScript, scene, input map và bộ kiểm thử | |
| 2026-11-09 | `tools/asset-gen/` (three.js + Puppeteer), `assets/sprites/tanks/`: bản thử xe M-4 Scrapper | Viết script dựng model, render spritesheet, thiết kế ban đầu của xe | |
| 2026-11-09 | Chuyển phong cách sang low-poly sáng: `tools/asset-gen/`, `assets/sprites/tanks/`, màu trong `Constants`, `TestArena` | Viết lại model, bảng màu, cấu hình render 4x và import texture | |
| 2026-11-09 | `tools/asset-gen/src/models/` (common, enemies, boss, tiles, fx), `palette.js`, `page.html`, `render.mjs`, `assets/sprites/{enemies,environment,projectiles,fx}/`, thêm 2 phép kiểm tra sprite vào `tests/test_runner.gd` | Viết model three.js cho 3 loại địch, boss, tile tường, đạn, bom, vụ nổ; tách hàm dùng chung; mở rộng trình render (khung chữ nhật, dựng lại mô hình mỗi khung, `--install`); render và kiểm tra bằng mắt | |
