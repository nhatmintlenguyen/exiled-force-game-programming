class_name Constants
extends RefCounted
## Hằng số game, lấy từ docs/GAME_SPEC.md (GDD mục 4 đến 6).

const VIEWPORT_SIZE := Vector2(640, 360)
const TILE_SIZE := 20

# Xe người chơi M-4 Scrapper
const TANK_SPEED := 200.0          # px/s, chuẩn hóa 8 hướng
const DASH_SPEED := 380.0          # px/s
const DASH_DURATION := 0.35        # giây bất tử toàn phần
const DASH_RECHARGE := 6.0         # giây hồi stamina tuyến tính từ 0 lên 1
const TURRET_SLEW_DEG := 720.0     # độ/s
const SHELL_SPEED := 450.0         # px/s
const FIRE_INTERVAL := 0.25        # giây giữa hai phát bắn
const MAGAZINE_SIZE := 4
const RELOAD_DURATION := 1.0       # giây tự nạp đầy khi băng về 0
const BARREL_LENGTH := 14.0        # px, từ tâm tháp pháo tới đầu nòng
const PLAYER_MAX_HEALTH := 6.0     # HP
const PLAYER_HIT_INVULN_DURATION := 0.5  # giây bất tử sau khi trúng đòn
const PLAYER_HIT_FLASH_DURATION := 0.1   # giây nháy trắng-đỏ khi trúng đòn
const BOMB_COUNT := 2
const BOMB_FUSE_TIME := 2.0        # giây
const BOMB_BLAST_RADIUS := 80.0    # px
const BOMB_MAX_DAMAGE := 3.0       # HP tại tâm vụ nổ
const BOMB_HITBOX_SIZE := 16.0     # px

# Kẻ địch Iron Swarm (GDD mục 5.4 & 5.7)
const ENEMY_SPAWN_WARMUP_TIME := 1.0 # giây trễ khởi động khi mới xuất hiện (GDD mục 5.4)
const STALKER_HEALTH := 2.0
const STALKER_SPEED := 240.0
const STALKER_TRIGGER_RANGE := 40.0
const STALKER_TELEGRAPH_TIME := 1.5
const STALKER_BLAST_RADIUS := 80.0
const STALKER_BLAST_DAMAGE := 2.0

const GUNCARRIER_HEALTH := 4.0
const GUNCARRIER_SPEED := 120.0
const GUNCARRIER_PREFERRED_RANGE := 250.0
const GUNCARRIER_TELEGRAPH_TIME := 1.5
const GUNCARRIER_RECOVER_TIME := 1.0
const GUNCARRIER_BULLET_SPEED := 200.0
const GUNCARRIER_SPREAD_DEG := 30.0

const SNIPER_HEALTH := 3.0
const SNIPER_SPEED := 60.0
const SNIPER_TELEGRAPH_TIME := 2.0
const SNIPER_LOCK_LEAD_TIME := 0.45
const SNIPER_RECOVER_TIME := 1.2
const SNIPER_BULLET_SPEED := 650.0
const SNIPER_BULLET_DAMAGE := 2.0

# Boss cuối Colossal Fortress (F-13, GDD mục 7.3.4)
const BOSS_HEALTH := 200.0
const BOSS_PHASE1_SPEED := 60.0
const BOSS_PHASE2_SPEED := 90.0
const BOSS_PHASE1_FIRE_INTERVAL := 2.5
const BOSS_PHASE1_SPAWN_INTERVAL := 12.0
const BOSS_PHASE1_BULLET_SPEED := 240.0
const BOSS_PHASE1_SPREAD_DEG := 40.0
const BOSS_PHASE2_FIRE_INTERVAL := 1.2
const BOSS_PHASE2_BULLET_SPEED := 220.0
const BOSS_PHASE2_VENT_INTERVAL := 15.0
const BOSS_PHASE2_VENT_DURATION := 5.0
const BOSS_VENT_DAMAGE_MULT := 1.5

# Lớp va chạm vật lý 2D (giá trị bit; trùng tên lớp trong project.godot)
const LAYER_PLAYER_TANK := 1 << 0
const LAYER_ENEMY_TANK := 1 << 1
const LAYER_PLAYER_BULLET := 1 << 2
const LAYER_ENEMY_BULLET := 1 << 3
const LAYER_SOLID_WALL := 1 << 4
const LAYER_BREAK_WALL := 1 << 5
const LAYER_BOMB := 1 << 6

# Bảng màu sáng (GDD mục 7)
const COLOR_FLOOR := Color("f4efe3")
const COLOR_SOLID_WALL := Color("9fb3c8")
const COLOR_BREAK_WALL := Color("f2b36b")
const COLOR_OUTLINE := Color("26354a")
const COLOR_PLAYER_BULLET := Color("1d5fe0")
const COLOR_ENEMY_BULLET := Color("e5173f")

# Mạng Co-op ENet (GDD mục 4 & 8)
const NET_PORT := 7777
const NET_SYNC_INTERVAL := 1.0 / 30.0 # 30 Hz transform sync
const NET_CORRECTION_THRESHOLD := 4.0 # px ngưỡng hiệu chỉnh client prediction
