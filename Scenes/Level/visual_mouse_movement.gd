class_name VisualMouseMovement
extends Panel

## Thickness of the drawn line, in pixels.
@export var dot_size := 3.0

@export_group("Colors")
@export var background_color := Color(0, 0, 0, 0)
@export var fireColor := Color.RED
@export var waterColor := Color.SKY_BLUE
@export var airColor := Color.ANTIQUE_WHITE
@export var earthColor := Color.SADDLE_BROWN
@export var unknownColor := Color.DIM_GRAY

@export_group("Recognition tolerances")
## Circularity at or above this = circle. Lower = easier circle, harder square.
@export var circleMinCircularity := 0.80
## Circularity below this = triangle. Higher = easier triangle, harder square.
@export var triangleMaxCircularity := 0.60
## Lower = easier spiral (number of full turns needed).
@export var spiralMinTurns := 1.1
## Lower = easier spiral (how much the radius must grow or shrink).
@export var spiralMinRadiusChange := 1.35
## Higher = easier to count a stroke as closed.
@export var closedThreshold := 0.4
## Set to false to silence the debug print after each stroke.
@export var debugPrint := true

enum State {DRAWING, NOT_DRAWING}
@export var mouseState = State.NOT_DRAWING

enum Spell {FIRE, WATER, EARTH, AIR, UNKNOWN}
enum Shape {TRIANGLE, CIRCLE, SQUARE, SPIRAL, UNKNOWN}
var spell: Spell
var simplifiedPoints: Array[Vector2] = []

var drawingPoints: Array[Vector2] = []

var drawingTimer := Timer.new()

var color := unknownColor
var shape := Shape.UNKNOWN
var center: Vector2

signal spell_cast(spell: Spell)


func castSpell(s: Spell) -> void:
	print("castSpell: ", s, " connections: ", spell_cast.get_connections().size())
	if s != Spell.UNKNOWN:
		spell_cast.emit(s)

func _ready() -> void:
	add_to_group("spell_input")
	drawingTimer.wait_time = 0.3
	drawingTimer.one_shot = true
	add_child(drawingTimer)
	drawingTimer.timeout.connect(resetDrawing)


func _gui_input(event) -> void:
	# Check for left mouse button press
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				# Start drawing
				color = unknownColor
				mouseState = State.DRAWING
				drawingTimer.stop()
				drawingPoints.clear()
				drawingPoints.append(event.position)
			else:
				if mouseState == State.DRAWING:
					mouseState = State.NOT_DRAWING
					# recognize shape
					shape = recognizeShape(drawingPoints)
					# execute spell
					spell = getSpell(shape)
					color = getColor(shape)
					drawingTimer.start()
					castSpell(spell)
					queue_redraw()
	# Check if mouse is moving
	if event is InputEventMouseMotion:
		if mouseState == State.DRAWING:
			drawingPoints.append(event.position)
			queue_redraw()


func getColor(s) -> Color:
	match s:
		Shape.TRIANGLE:
			return fireColor
		Shape.CIRCLE:
			return waterColor
		Shape.SPIRAL:
			return airColor
		Shape.SQUARE:
			return earthColor
		_:
			return unknownColor


func getSpell(s) -> Spell:
	match s:
		Shape.TRIANGLE:
			return Spell.FIRE
		Shape.CIRCLE:
			return Spell.WATER
		Shape.SPIRAL:
			return Spell.AIR
		Shape.SQUARE:
			return Spell.EARTH
		_:
			return Spell.UNKNOWN


func resetDrawing() -> void:
	drawingPoints.clear()
	queue_redraw()


func _draw() -> void:
	if drawingPoints.size() < 2:
		return
	for i in range(drawingPoints.size() - 1):
		draw_line(
			drawingPoints[i],
			drawingPoints[i + 1],
			color,
			dot_size
		)


## Evenly spaces the stroke into n points so mouse speed and jitter don't matter.
func resample(points: Array[Vector2], n: int) -> Array[Vector2]:
	var total := 0.0
	for i in range(points.size() - 1):
		total += points[i].distance_to(points[i + 1])
	if total <= 0.0:
		return points
	var interval := total / (n - 1)
	var out: Array[Vector2] = [points[0]]
	var acc := 0.0
	var prev := points[0]
	var i := 1
	while i < points.size():
		var cur := points[i]
		var d := prev.distance_to(cur)
		if d > 0.0 and acc + d >= interval:
			var q := prev.lerp(cur, (interval - acc) / d)
			out.append(q)
			prev = q
			acc = 0.0
		else:
			acc += d
			prev = cur
			i += 1
	while out.size() < n:
		out.append(points[points.size() - 1])
	return out


func recognizeShape(points: Array[Vector2]) -> Shape:
	if points.size() < 5:
		return Shape.UNKNOWN

	var bounds := Rect2(points[0], Vector2.ZERO)
	for p in points:
		bounds = bounds.expand(p)
	var extent := maxf(bounds.size.x, bounds.size.y)
	if extent < 20.0:
		return Shape.UNKNOWN

	var pts := resample(points, 64)
	var closed := pts[0].distance_to(pts[pts.size() - 1]) < extent * closedThreshold
	simplifiedPoints = pts

	# centroid
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	center = c

	# radius spread (10th vs 90th percentile, ignores outliers)
	var radii: Array[float] = []
	for p in pts:
		radii.append(p.distance_to(c))
	var sortedRadii := radii.duplicate()
	sortedRadii.sort()
	var lowR: float = sortedRadii[int(sortedRadii.size() * 0.1)]
	var highR: float = sortedRadii[int(sortedRadii.size() * 0.9)]
	var ratio: float = highR / maxf(lowR, 1.0)

	# total rotation around centroid
	var totalRotation := 0.0
	for i in range(pts.size() - 1):
		totalRotation += wrapf((pts[i + 1] - c).angle() - (pts[i] - c).angle(), -PI, PI)
	var turns: float = abs(totalRotation) / TAU

	# circularity: circle ~0.9+, square ~0.8, triangle ~0.6
	var area := 0.0
	var perimeter := 0.0
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		area += a.cross(b)
		perimeter += a.distance_to(b)
	area = abs(area) * 0.5
	var circularity: float = 4.0 * PI * area / maxf(perimeter * perimeter, 1.0)

	var startR := maxf(radii[0], 1.0)
	var radiusChange: float = radii[radii.size() - 1] / startR
	radiusChange = maxf(radiusChange, 1.0 / maxf(radiusChange, 0.0001))

	if debugPrint:
		print("closed=", closed, " turns=", snappedf(turns, 0.01), " ratio=", snappedf(ratio, 0.01),
			" circ=", snappedf(circularity, 0.01), " radiusChange=", snappedf(radiusChange, 0.01))

	# spiral: multiple turns AND the radius clearly grows or shrinks
	if turns >= spiralMinTurns and radiusChange >= spiralMinRadiusChange:
		return Shape.SPIRAL

	if not closed:
		return Shape.UNKNOWN

	# Circularity alone separates the shapes (ideal values):
	# circle ~1.0, square ~0.785, triangle ~0.60. Slightly squashed ovals
	# still score high, so wobbly circles stay circles.
	if circularity >= circleMinCircularity:
		return Shape.CIRCLE
	if circularity < triangleMaxCircularity:
		return Shape.TRIANGLE
	return Shape.SQUARE
