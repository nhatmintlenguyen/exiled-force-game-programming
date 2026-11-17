class_name EnemyFSM
extends Node
## Máy trạng thái hữu hạn (FSM) điều khiển các robot tự hành Iron Swarm (GDD mục 5.4).

enum State {
	SPAWN,
	CHASE,
	TELEGRAPH,
	ATTACK,
	RECOVER,
	DESTROYED,
}

signal state_changed(old_state: State, new_state: State)

var state: State = State.SPAWN
var state_time: float = 0.0


func transition_to(new_state: State) -> void:
	if state == State.DESTROYED or state == new_state:
		return
	var previous := state
	state = new_state
	state_time = 0.0
	state_changed.emit(previous, new_state)


func advance(delta: float) -> void:
	state_time += delta
