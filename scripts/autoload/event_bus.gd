extends Node
## EventBus: Hệ thống Signal Bus toàn cục dùng để tách rời (decouple) các hệ thống,
## đặc biệt là giao diện (UI/HUD) khỏi thực thể trong game (PlayerTank, v.v.).

# Đạn và nạp đạn (F-03, F-05)
signal player_ammo_changed(current: int, max_capacity: int)
signal player_reload_started(duration: float)
signal player_reload_progress(progress: float)
signal player_reload_completed

# Dash và Stamina (F-04)
signal player_stamina_changed(ratio: float)
signal player_dash_started
signal player_dash_completed

# Bomb (F-07)
signal player_bombs_changed(remaining: int, capacity: int)
signal player_bomb_deployed(bomb: Bomb)

# Máu người chơi
signal player_health_changed(current: float, max_health: float)
signal player_died
signal player_eliminated(player_index: int)

# Co-op ENet
signal coop_session_changed

# Wave và Màn chơi (F-09)
signal wave_started(wave_index: int, total_waves: int)
signal wave_cleared(wave_index: int)
signal stage_cleared
