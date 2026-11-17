class_name ArenaNavigation
extends Node
## Hệ thống tìm đường lưới A* 32x18 (mỗi ô 20x20 px) cho kẻ địch Iron Swarm.

const GRID_WIDTH := 32
const GRID_HEIGHT := 18

var astar: AStarGrid2D = AStarGrid2D.new()


func _ready() -> void:
	add_to_group("arena_navigation")
	setup_grid()
	_sync_stage_obstacles()


func setup_grid() -> void:
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, GRID_WIDTH, GRID_HEIGHT)
	astar.cell_size = Vector2(Constants.TILE_SIZE, Constants.TILE_SIZE)
	astar.offset = Vector2(Constants.TILE_SIZE * 0.5, Constants.TILE_SIZE * 0.5)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()

	for x in GRID_WIDTH:
		set_cell_solid(Vector2i(x, 0), true)
		set_cell_solid(Vector2i(x, GRID_HEIGHT - 1), true)
	for y in GRID_HEIGHT:
		set_cell_solid(Vector2i(0, y), true)
		set_cell_solid(Vector2i(GRID_WIDTH - 1, y), true)


func world_to_cell(world_pos: Vector2) -> Vector2i:
	var cx := clampi(int(floor(world_pos.x / float(Constants.TILE_SIZE))), 0, GRID_WIDTH - 1)
	var cy := clampi(int(floor(world_pos.y / float(Constants.TILE_SIZE))), 0, GRID_HEIGHT - 1)
	return Vector2i(cx, cy)


func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2(
		(float(cell.x) + 0.5) * float(Constants.TILE_SIZE),
		(float(cell.y) + 0.5) * float(Constants.TILE_SIZE)
	)


func set_cell_solid(cell: Vector2i, solid: bool = true) -> void:
	if astar.is_in_boundsv(cell):
		astar.set_point_solid(cell, solid)


func is_cell_solid(cell: Vector2i) -> bool:
	if not astar.is_in_boundsv(cell):
		return true
	return astar.is_point_solid(cell)


func find_path_world(from_world: Vector2, to_world: Vector2) -> PackedVector2Array:
	var start_cell := world_to_cell(from_world)
	var end_cell := world_to_cell(to_world)
	return astar.get_point_path(start_cell, end_cell, true)


func _sync_stage_obstacles() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var break_walls := parent.get_node_or_null("BreakWalls")
	if break_walls != null:
		for child in break_walls.get_children():
			if child is BreakWall:
				var bw := child as BreakWall
				var cell := world_to_cell(bw.global_position)
				set_cell_solid(cell, true)
				bw.destroyed.connect(func(): set_cell_solid(cell, false))
