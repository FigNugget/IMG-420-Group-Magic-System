extends Node

var health: int = 3
var total_coins: int = 0

var mobs: Array[Node] = []

func add_mob(mob: Node):
	mobs.append(mob)

func remove_mob(mob: Node):
	mobs.erase(mob)

	if mobs.is_empty():
		get_tree().call_deferred("change_scene_to_file","res://Scenes/Level/win.tscn")

func coin_collected(value: int):
	total_coins += value
	EventController.emit_signal("coin_collected", total_coins)

func health_deplete(value: int):
	health -= 1
	EventController.emit_signal("health_deplete", health)

	if health == 0:
		get_tree().call_deferred("change_scene_to_file", "res://Scenes/Level/lose.tscn")
	else:
		get_tree().call_deferred("reload_current_scene")
	
