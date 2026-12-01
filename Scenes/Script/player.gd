class_name PlayerChar extends CharacterBody2D

# Direction of the player's movement.
var player_direction: Vector2

@export var run_speed := 280.0
@export var acceleration := 2200.0
@export var deceleration := 2200.0
@export var jump_speed := 430.0
@export var gravity := 1350.0

@export var projectile_prefab: PackedScene
@onready var fireball_spawn_right: Marker2D = $FireballSpawnR
@onready var fireball_spawn_left: Marker2D = $FireballSpawnL
@onready var projectile_container: Node = $ProjectileContainer

# Maximum number of footprints allowed.
@export var max_footprints := 10
# Spacing between consecutive footprints.
@export var footprint_spacing := 0.25
# Lifetime of each footprint before fading out.
@export var footprint_lifetime := 2.0  # Time until disappearance
# Scene for footprint instantiation.
var footprint_scene = preload("res://Scenes/Items/footprint.tscn")
var fireball_scene = preload("res://Scenes/Characters/fireball.tscn")
var tornado_scene = preload("res://Scenes/Characters/tornado.tscn")
var rock_scene = preload("res://Scenes/Characters/rock.tscn")

@export var coyote_time := 0.62
var coyote_left := 0.0

# Container node for footprints.
var footprint_container: Node
# Time accumulator for spacing footprints.
var time := 0.0


func _ready():
# Create a container to organize footprints.
	footprint_container = Node2D.new()
	footprint_container.name = "FootprintContainer"
	get_tree().current_scene.add_child.call_deferred(footprint_container)
	await get_tree().process_frame
	var drawer := get_tree().get_first_node_in_group("spell_input") as VisualMouseMovement
	print("drawer found: ", drawer)
	if drawer:
		drawer.spell_cast.connect(_on_spell_cast)

func update_coyote_time(delta: float) -> void:
	if is_on_floor():
		coyote_left = coyote_time
	else:
		coyote_left = maxf(coyote_left - delta, 0.0)

func _physics_process(delta: float) -> void:
	
	var direction := Input.get_axis("move_left", "move_right")
	var target_speed := direction * run_speed
	var rate := acceleration if direction != 0.0 else deceleration
	
	velocity.x = move_toward(velocity.x, target_speed, rate * delta)
	
	if not is_on_floor():
		velocity.y += gravity * delta
		
	if Input.is_action_just_pressed("move_jump") and is_on_floor():
		velocity.y = -jump_speed
		
	move_and_slide()
	
	
		
	if not is_on_floor():
		$AnimatedSprite2D.play("up")
	else: 
		if velocity.x != 0:
			$AnimatedSprite2D.play("walk")
			$AnimatedSprite2D.flip_h = velocity.x < 0
		else:
			$AnimatedSprite2D.play("idle")
			
			
#https://docs.godotengine.org/en/stable/getting_started/first_2d_game/04.creating_the_enemy.html
# Direction of the player's movement.

func _process(delta):
	if Input.is_action_just_pressed("shoot"):
		var projectile = fireball_scene.instantiate() as Fireball
		if $AnimatedSprite2D.flip_h:
			projectile.global_position = fireball_spawn_left.global_position
			projectile.direction_modifier = -1

		else:
			projectile.global_position = fireball_spawn_right.global_position
		get_tree().current_scene.add_child(projectile)
		#projectile_container.add_child(projectile)
		
	# add input check for casting tornado
	if Input.is_action_just_pressed("cast_tornado"):
		var tornado = tornado_scene.instantiate() as Tornado
		if $AnimatedSprite2D.flip_h:
			tornado.global_position = fireball_spawn_left.global_position
			tornado.direction_modifier = -1
			
		else:
			tornado.global_position = fireball_spawn_right.global_position
		get_tree().current_scene.add_child(tornado)
		
	# add input for casting rock spell in both right and left directions
	# at the same time
	if Input.is_action_just_pressed("cast_rock"):
		# Shoot right
		var rock_right = rock_scene.instantiate() as Rock
		rock_right.global_position = global_position
		rock_right.direction_modifier = 1
		get_tree().current_scene.add_child(rock_right)

		# Shoot left
		var rock_left = rock_scene.instantiate() as Rock
		rock_left.global_position = global_position
		rock_left.direction_modifier = -1
		get_tree().current_scene.add_child(rock_left)

	
# Only create footprints when moving.
	if velocity.length() == 0:
		return
		
	if velocity.y != 0:
		return

	time += delta

	# Create new footprint if enough time has passed.
	if time >= footprint_spacing:
		time = 0.0
		create_footprint()
		clean_old_footprints()
		


func create_footprint():
# Instantiate a footprint scene.
	var footprint = footprint_scene.instantiate()
	footprint_container.add_child(footprint)

	# Calculate movement direction.
	var move_direction = velocity.normalized()

	# Add slight offset to avoid overlapping with player.
	var _move_direction = move_direction   # Adjust this based on your sprite
	var offset = Vector2(randf_range(-1, 1), randf_range(-1, 1))

	# Position footprint slightly offset from player.
	footprint.global_position = global_position + offset
	footprint.global_position.y = footprint.global_position.y + 35  # Specific adjustments for my sprite (you can omit or change this)

	# Rotate footprint based on movement direction.
	if velocity.length() > 0:
		footprint.global_rotation = velocity.angle() + deg_to_rad(90)
	else:
		footprint.global_rotation = global_rotation  # Use current rotation if stationary

	# Configure fading effect.
	var tween = create_tween()
	tween.tween_property(footprint, "modulate:a", 0.0, footprint_lifetime)
	tween.tween_callback(footprint.queue_free)

func clean_old_footprints():
# Limit the number of footprints.
	if footprint_container.get_child_count() > max_footprints:
		var oldest = footprint_container.get_children()[0]
		oldest.queue_free()
		
func _on_spell_cast(spell: VisualMouseMovement.Spell) -> void:
	print("player got spell: ", spell)
	match spell:
		VisualMouseMovement.Spell.FIRE:
			shoot_fireball()
			
func shoot_fireball() -> void:
	var projectile := fireball_scene.instantiate() as Fireball
	if $AnimatedSprite2D.flip_h:
		projectile.global_position = fireball_spawn_left.global_position
		projectile.direction_modifier = -1
	else:
		projectile.global_position = fireball_spawn_right.global_position
	get_tree().current_scene.add_child(projectile)
