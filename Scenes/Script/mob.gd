extends CharacterBody2D

enum State { IDLE, PATROL, CHASE }

@onready var texture_progress_bar: TextureProgressBar = $TextureProgressBar
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

@export var health: int = 5
@export var chase_speed: float = 55.0
@export var patrol_speed: float = 30.0
@export var gravity: float = 15.0

@export_group("Patrol")
## How far from its spawn point the mob is allowed to wander.
@export var patrol_radius: float = 150.0
@export var min_patrol_distance: float = 30.0
@export var max_patrol_distance: float = 120.0
## Max time a single patrol walk can last before the mob gives up and idles.
@export var min_patrol_time: float = 1.5
@export var max_patrol_time: float = 4.0
@export var min_idle_time: float = 1.0
@export var max_idle_time: float = 3.0
## Chance (0-1) the mob idles after a patrol. Otherwise it patrols again right away.
@export_range(0.0, 1.0) var idle_chance: float = 0.7

var state: State = State.IDLE
var state_timer: float = 0.0
var home_x: float = 0.0
var patrol_target_x: float = 0.0
var player_node: Node2D = null


func _ready() -> void:
	add_to_group("enemies")
	home_x = global_position.x
	texture_progress_bar.value_changed.connect(healthbar_changed)
	texture_progress_bar.value = health
	$Area2D.area_entered.connect(decrease_life_pts)
	_start_idle()
	GameController.add_mob(self)


func _physics_process(delta: float) -> void:
	# Drop the target if the player was freed (scene reload, death, etc.)
	if player_node and not is_instance_valid(player_node):
		player_node = null

	# Switch between chase and patrol/idle depending on whether a target exists
	if player_node:
		state = State.CHASE
	elif state == State.CHASE:
		_start_idle()

	match state:
		State.IDLE:
			_process_idle(delta)
		State.PATROL:
			_process_patrol(delta)
		State.CHASE:
			_process_chase()

	# Gravity
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y += gravity

	move_and_slide()
	_update_animation()


# ---------- States ----------

func _start_idle() -> void:
	state = State.IDLE
	state_timer = randf_range(min_idle_time, max_idle_time)
	velocity.x = 0.0


func _start_patrol() -> void:
	state = State.PATROL
	var dir := 1 if randf() < 0.5 else -1
	var distance := randf_range(min_patrol_distance, max_patrol_distance)
	var target := global_position.x + dir * distance

	# If that would leave the patrol area, walk the other way instead
	if target < home_x - patrol_radius or target > home_x + patrol_radius:
		dir = -dir
		target = global_position.x + dir * distance

	patrol_target_x = clampf(target, home_x - patrol_radius, home_x + patrol_radius)
	state_timer = randf_range(min_patrol_time, max_patrol_time)


func _process_idle(delta: float) -> void:
	velocity.x = 0.0
	state_timer -= delta
	if state_timer <= 0.0:
		_start_patrol()


func _process_patrol(delta: float) -> void:
	state_timer -= delta
	var diff := patrol_target_x - global_position.x

	# Done if we arrived, ran out of time, or hit a wall
	if absf(diff) < 4.0 or state_timer <= 0.0 or is_on_wall():
		if randf() < idle_chance:
			_start_idle()
		else:
			_start_patrol()
		return

	velocity.x = signf(diff) * patrol_speed


func _process_chase() -> void:
	var diff := player_node.global_position.x - global_position.x
	# Small dead zone so the mob doesn't jitter when it's right on top of the player
	velocity.x = 0.0 if absf(diff) < 2.0 else signf(diff) * chase_speed


func _update_animation() -> void:
	if absf(velocity.x) > 0.0:
		sprite.play("move")
		sprite.flip_h = velocity.x < 0
	else:
		sprite.play("idle")


# ---------- Signals ----------

func _on_area_2d_chase_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		player_node = body


func _on_area_2d_chase_body_exited(body: Node) -> void:
	if body == player_node:
		player_node = null


func _on_area_2d_body_entered(body: Node) -> void:
	# Hurts the player on contact, whether the mob is chasing or just patrolling
	if body.is_in_group("player"):
		GameController.health_deplete(health)



func decrease_life_pts(area: Area2D) -> void:
	if area is Fireball:
		texture_progress_bar.value -= 1
		area.queue_free()


func healthbar_changed(value: float) -> void:
	if value == 0:
		GameController.remove_mob(self)
		queue_free()


func take_damage(amount: int = 1) -> void:
	texture_progress_bar.value = max(texture_progress_bar.value - amount, 0)
