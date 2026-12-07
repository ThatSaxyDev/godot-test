extends Node

const SLOW_MULTIPLIERS = [1.0, 0.6, 0.4, 0.2]
const SLOW_TINT = Color(0.65, 0.85, 1.0, 1.0)

@export var mob_scene: PackedScene
@export var orb_scene: PackedScene

var score
var slow_stacks := 0
var slow_multiplier := 1.0
var active_orb: Node = null

func _ready() -> void:
	pass

func game_over():
	$ScoreTimer.stop()
	$MobTimer.stop()
	$StartTimer.stop()
	$OrbTimer.stop()
	_reset_slow()

	$HUD.show_game_over()

	if is_instance_valid(active_orb):
		active_orb.queue_free()
		active_orb = null

	get_tree().call_group("mobs", "queue_free")
	$Music.stop()
	$DeathSound.play()

func new_game():
	score = 0
	_reset_slow()
	$OrbTimer.stop()
	if is_instance_valid(active_orb):
		active_orb.queue_free()
		active_orb = null

	$Player.start($StartPosition.position)
	$StartTimer.start()

	$HUD.update_score(score)
	$HUD.show_message("Get Ready")
	$Music.play()

func _on_score_timer_timeout() -> void:
	score += 1
	$HUD.update_score(score)

func _on_mob_timer_timeout():
	var mob = mob_scene.instantiate()
	mob.linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	mob.linear_damp = 0.0

	var mob_spawn_location = $MobPath/MobSpawnLocation
	mob_spawn_location.progress_ratio = randf()

	mob.position = mob_spawn_location.position

	var direction = mob_spawn_location.rotation + PI / 2
	direction += randf_range(-PI / 4, PI / 4)
	mob.rotation = direction

	var velocity = Vector2(randf_range(150.0, 250.0), 0.0)
	mob.linear_velocity = velocity.rotated(direction)
	mob.linear_velocity *= slow_multiplier
	if slow_multiplier < 1.0:
		mob.modulate = SLOW_TINT

	add_child(mob)

func _on_start_timer_timeout() -> void:
	$MobTimer.start()
	$ScoreTimer.start()
	$OrbTimer.start()

func _on_hud_start_game() -> void:
	new_game()

func _on_orb_timer_timeout() -> void:
	if is_instance_valid(active_orb):
		return

	var orb = orb_scene.instantiate()
	orb.position = Vector2(randf_range(120.0, 1800.0), randf_range(120.0, 960.0))
	orb.collected.connect(_on_orb_collected)
	add_child(orb)
	active_orb = orb

func _on_orb_collected() -> void:
	active_orb = null
	slow_stacks = min(slow_stacks + 1, 3)
	_set_slow_multiplier(SLOW_MULTIPLIERS[slow_stacks])
	$PickUpSound.play()
	$SlowTimer.start()
	$HUD.show_slow(slow_stacks)

func _set_slow_multiplier(new_multiplier: float) -> void:
	var ratio := new_multiplier / slow_multiplier
	slow_multiplier = new_multiplier

	var tint := Color.WHITE
	if slow_multiplier < 1.0:
		tint = SLOW_TINT

	for mob in get_tree().get_nodes_in_group("mobs"):
		mob.linear_velocity *= ratio
		mob.modulate = tint

func _on_slow_timer_timeout() -> void:
	_reset_slow()

func _reset_slow() -> void:
	slow_stacks = 0
	$SlowTimer.stop()
	_set_slow_multiplier(1.0)
	$HUD.hide_slow()
