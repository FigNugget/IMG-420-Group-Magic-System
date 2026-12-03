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
<<<<<<< Updated upstream
@onready var projectile_container: Node = $ProjectileContainer
=======
@onready var water_spawn_right: Marker2D = get_node_or_null("WaterBallSpawnR") as Marker2D
@onready var water_spawn_left: Marker2D = get_node_or_null("WaterBallSpawnL") as Marker2D
@onready var spellbook: Node2D = get_parent().get_node("CanvasLayer").get_node("Book")
>>>>>>> Stashed changes

# Maximum number of footprints allowed.
@export var max_footprints := 10
# Spacing between consecutive footprints.
@export var footprint_spacing := 0.25
# Lifetime of each footprint before fading out.
@export var footprint_lifetime := 2.0  # Time until disappearance
# Scene for footprint instantiation.
var footprint_scene = preload("res://Scenes/Items/footprint.tscn")
var fireball_scene = preload("res://Scenes/Characters/fireball.tscn")
<<<<<<< Updated upstream
=======
var water_scene = preload("res://Scenes/Characters/water.tscn")
var tornado_scene = preload("res://Scenes/Characters/tornado.tscn")
var rock_scene = preload("res://Scenes/Characters/rock.tscn")

var fireball_set_icon: Texture2D = preload(
    "res://Assets/Art/handIcon.png"
)
var rock_tornado_set_icon: Texture2D = preload(
    "res://Assets/Art/staffIcon.png"
)
>>>>>>> Stashed changes

@export var coyote_time := 0.62
var coyote_left := 0.0

# Container node for footprints.
var footprint_container: Node
# Time accumulator for spacing footprints.
var time := 0.0

enum SpellSet { FIREBALL, ROCK_TORNADO }

var book_button: Button

var active_spell_set: SpellSet = SpellSet.FIREBALL
var spell_set_button: Button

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
		spell_set_button = drawer.get_node("SpellSetButton") as Button
		spell_set_button.toggled.connect(_on_spell_set_button_toggled)
		_update_spell_set_button()
		book_button = drawer.get_node("BookButton") as Button
		book_button.toggled.connect(_on_book_button_toggled)
		
func _on_book_button_toggled(toggled_on: bool):
	print("Book button toggled: ", toggled_on)
	spellbook.visible = toggled_on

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
<<<<<<< Updated upstream
	if Input.is_action_just_pressed("shoot"):
		var projectile = fireball_scene.instantiate() as Fireball
		if $AnimatedSprite2D.flip_h:
			projectile.global_position = fireball_spawn_left.global_position
			projectile.direction_modifier = -1
=======
	if Input.is_action_just_pressed("spell_set_fireball"):
		_set_spell_set(SpellSet.FIREBALL)
	if Input.is_action_just_pressed("spell_set_rock_tornado"):
		_set_spell_set(SpellSet.ROCK_TORNADO)

	if active_spell_set == SpellSet.FIREBALL:
		if Input.is_action_just_pressed("cast_fireball"):
			cast_fireball()
			
		if Input.is_action_just_pressed("cast_water"):
			cast_water()
	else:
		if Input.is_action_just_pressed("cast_tornado"):
			castTornado()

		if Input.is_action_just_pressed("cast_rock"):
			castRocks()
>>>>>>> Stashed changes

		else:
			projectile.global_position = fireball_spawn_right.global_position
		get_tree().current_scene.add_child(projectile)
		#projectile_container.add_child(projectile)
	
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
<<<<<<< Updated upstream
=======
		
func _on_spell_cast(spell: VisualMouseMovement.Spell) -> void:
	if active_spell_set != SpellSet.FIREBALL:
		if spell == VisualMouseMovement.Spell.EARTH:
			castRocks()
			return
		elif spell == VisualMouseMovement.Spell.AIR:
			castTornado()
			return
	else:
		if spell == VisualMouseMovement.Spell.FIRE:
			cast_fireball()
			return
			
	
		
			
func cast_fireball() -> void:
	var projectile := fireball_scene.instantiate() as Fireball
	if $AnimatedSprite2D.flip_h:
		projectile.global_position = fireball_spawn_left.global_position
		projectile.direction_modifier = -1
	else:
		projectile.global_position = fireball_spawn_right.global_position
	get_tree().current_scene.add_child(projectile)
	
func cast_water() -> void:
	var projectile := water_scene.instantiate() as WaterBall
	if projectile == null:
		push_error("Failed to instantiate water scene")
		return

	if $AnimatedSprite2D.flip_h:
		projectile.global_position = (
			water_spawn_left.global_position
			if water_spawn_left != null
			else fireball_spawn_left.global_position
		)
		projectile.direction_modifier = -1
	else:
		projectile.global_position = (
			water_spawn_right.global_position
			if water_spawn_right != null
			else fireball_spawn_right.global_position
		)

	get_tree().current_scene.add_child(projectile)
	
func castTornado() -> void:
	var tornado = tornado_scene.instantiate() as Tornado
	if $AnimatedSprite2D.flip_h:
		tornado.global_position = fireball_spawn_left.global_position
		tornado.direction_modifier = -1
	else:
		tornado.global_position = fireball_spawn_right.global_position
	get_tree().current_scene.add_child(tornado)
	
func castRocks() -> void:
	var rock_right = rock_scene.instantiate() as Rock
	rock_right.global_position = global_position
	rock_right.direction_modifier = 1
	get_tree().current_scene.add_child(rock_right)

	var rock_left = rock_scene.instantiate() as Rock
	rock_left.global_position = global_position
	rock_left.direction_modifier = -1
	get_tree().current_scene.add_child(rock_left)
	
func _on_spell_set_button_toggled(button_pressed: bool) -> void:
	active_spell_set = SpellSet.ROCK_TORNADO if button_pressed else SpellSet.FIREBALL
	_update_spell_set_button()


func _update_spell_set_button() -> void:
	if spell_set_button == null:
		return

	var rock_tornado_active := active_spell_set == SpellSet.ROCK_TORNADO
	spell_set_button.set_pressed_no_signal(rock_tornado_active)
	spell_set_button.text = ""
	spell_set_button.icon = rock_tornado_set_icon if rock_tornado_active else fireball_set_icon


func _set_spell_set(spell_set: SpellSet) -> void:
	active_spell_set = spell_set
	_update_spell_set_button()
>>>>>>> Stashed changes
