extends AnimatedSprite2D

@export var area_path: NodePath = NodePath("Area2D")
@export var close_delay: float = 0.35

var is_open: bool = false
var stay_open: bool = false
var _players_inside: int = 0
var _desired_open: bool = false
var _is_animating: bool = false
var _close_token: int = 0
var _area: Area2D


func _ready() -> void:
	$StaticBody2D/CollisionShape2D.disabled = false
	play("closed")
	_area = get_node_or_null(area_path) as Area2D
	if _area == null:
		push_error("Kein Area2D gefunden unter: " + str(area_path))
		return
	if not _area.body_entered.is_connected(_on_area_2d_body_entered):
		_area.body_entered.connect(_on_area_2d_body_entered)
	if not _area.body_exited.is_connected(_on_area_2d_body_exited):
		_area.body_exited.connect(_on_area_2d_body_exited)


func open() -> void:
	_close_token += 1
	_desired_open = true
	_update_gate_state()


func close() -> void:
	if stay_open:
		return
	_close_token += 1
	var current_token := _close_token
	await get_tree().create_timer(close_delay).timeout
	if current_token != _close_token or _players_inside > 0 or stay_open:
		return
	_desired_open = false
	_update_gate_state()


func _update_gate_state() -> void:
	if _is_animating:
		return

	if _desired_open and not is_open:
		_is_animating = true
		$StaticBody2D/CollisionShape2D.set_deferred("disabled", true)
		play("opening")
		await animation_finished
		is_open = true
		_is_animating = false
		if _desired_open:
			play("open")
		else:
			_update_gate_state()
	elif not _desired_open and is_open and not stay_open:
		_is_animating = true
		play("closing")
		await animation_finished
		is_open = false
		_is_animating = false
		if _desired_open:
			_update_gate_state()
		else:
			play("closed")
			$StaticBody2D/CollisionShape2D.set_deferred("disabled", false)


func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_players_inside += 1
		open()


func _on_area_2d_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_players_inside = max(0, _players_inside - 1)
		if _players_inside == 0:
			close()
