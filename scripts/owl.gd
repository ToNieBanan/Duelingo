class_name OwlView
extends Control

# Animowana żółta sowa Duelingo, rysowana wektorowo (bez grafik z zewnątrz).
# Mruga, oddycha/buja się, macha skrzydłem, źrenice podążają za myszką,
# a mina zmienia się zależnie od nastroju: happy / sad / think / wow.

var mood: String = "happy"
var waving: bool = false
var jumping: bool = false
var follow_mouse: bool = true

var _t: float = 0.0
var _acc: float = 0.0
var _blink: float = 0.0
var _next_blink: float = 2.0

const YELLOW := Color(1.0, 0.78, 0.05)
const YELLOW_DARK := Color(0.93, 0.62, 0.02)
const YELLOW_LIGHT := Color(1.0, 0.88, 0.35)
const CREAM := Color(1.0, 0.97, 0.86)
const ORANGE := Color(1.0, 0.55, 0.05)
const INK := Color(0.16, 0.13, 0.10)
const PINK := Color(1.0, 0.62, 0.62, 0.75)
const GREEN := Color(0.35, 0.80, 0.25)

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_t += delta
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink = 0.16
		_next_blink = randf_range(1.8, 3.6)
	if _blink > 0.0:
		_blink -= delta
	_acc += delta
	if _acc >= 1.0 / 24.0:
		_acc = 0.0
		queue_redraw()

func _ellipse(center: Vector2, radii: Vector2, color: Color, rot: float = 0.0) -> void:
	draw_set_transform(center, rot, Vector2(radii.x / 50.0, radii.y / 50.0))
	draw_circle(Vector2.ZERO, 50.0, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw() -> void:
	var s: float = minf(size.x, size.y) / 300.0
	if s <= 0.0:
		return
	var cx: float = size.x * 0.5
	var bob: float = sin(_t * 2.2) * 5.0 * s
	var jump: float = 0.0
	if jumping:
		jump = -absf(sin(_t * 5.0)) * 34.0 * s
	var ground: float = size.y * 0.94
	var cy: float = size.y * 0.52 + bob + jump

	# Cień na ziemi (mniejszy, gdy sowa skacze).
	var shadow_w: float = (86.0 + jump * 0.55) * s
	_ellipse(Vector2(cx, ground), Vector2(maxf(shadow_w, 30.0 * s), 13.0 * s), Color(0, 0, 0, 0.13))

	# Stópki.
	for side in [-1.0, 1.0]:
		var fx: float = cx + side * 42.0 * s
		var fy: float = cy + 118.0 * s
		for toe in [-1.0, 0.0, 1.0]:
			_ellipse(Vector2(fx + toe * 13.0 * s, fy), Vector2(10.0 * s, 7.0 * s), ORANGE)

	# Skrzydła (lewe macha, gdy waving).
	var flap: float = sin(_t * (9.0 if waving else 2.2)) * (0.55 if waving else 0.08)
	# Prawe skrzydło przy ciele.
	_ellipse(Vector2(cx + 98.0 * s, cy + 34.0 * s), Vector2(30.0 * s, 62.0 * s), YELLOW_DARK, -0.35)
	_ellipse(Vector2(cx + 94.0 * s, cy + 30.0 * s), Vector2(20.0 * s, 48.0 * s), YELLOW, -0.35)
	# Lewe skrzydło: uniesione przy machaniu.
	if waving:
		var wx: float = cx - 104.0 * s
		var wy: float = cy - 66.0 * s
		_ellipse(Vector2(wx, wy), Vector2(26.0 * s, 58.0 * s), YELLOW_DARK, 0.65 + flap * 0.45)
		_ellipse(Vector2(wx + 4.0 * s, wy - 4.0 * s), Vector2(17.0 * s, 44.0 * s), YELLOW, 0.65 + flap * 0.45)
	else:
		_ellipse(Vector2(cx - 98.0 * s, cy + 34.0 * s), Vector2(30.0 * s, 62.0 * s), YELLOW_DARK, 0.35 + flap)
		_ellipse(Vector2(cx - 94.0 * s, cy + 30.0 * s), Vector2(20.0 * s, 48.0 * s), YELLOW, 0.35 + flap)

	# Ciało: duża zaokrąglona bryła + jaśniejszy wierzch.
	_ellipse(Vector2(cx, cy), Vector2(102.0 * s, 118.0 * s), YELLOW_DARK)
	_ellipse(Vector2(cx, cy - 6.0 * s), Vector2(98.0 * s, 114.0 * s), YELLOW)
	_ellipse(Vector2(cx - 34.0 * s, cy - 62.0 * s), Vector2(46.0 * s, 34.0 * s), YELLOW_LIGHT, -0.5)

	# Kępki na głowie (uszy sowy).
	for side in [-1.0, 1.0]:
		var ear := PackedVector2Array([
			Vector2(cx + side * 58.0 * s, cy - 96.0 * s),
			Vector2(cx + side * 92.0 * s, cy - 138.0 * s),
			Vector2(cx + side * 96.0 * s, cy - 78.0 * s),
		])
		draw_colored_polygon(ear, YELLOW_DARK)
	# Listek na czubku głowy.
	_ellipse(Vector2(cx + 12.0 * s, cy - 124.0 * s), Vector2(20.0 * s, 9.0 * s), GREEN, -0.55)
	draw_line(Vector2(cx, cy - 112.0 * s), Vector2(cx + 8.0 * s, cy - 122.0 * s), GREEN.darkened(0.25), 3.5 * s, true)

	# Brzuszek.
	_ellipse(Vector2(cx, cy + 58.0 * s), Vector2(58.0 * s, 56.0 * s), CREAM)
	for row in 3:
		for col in 3:
			var px: float = cx + (col - 1) * 30.0 * s + (15.0 * s if row % 2 == 1 else 0.0)
			var py: float = cy + (34.0 + row * 26.0) * s
			draw_arc(Vector2(px, py), 10.0 * s, 0.25, PI - 0.25, 14, Color(0.93, 0.82, 0.55), 3.0 * s, true)

	# Jasna maska twarzy (dwa koła wokół oczu).
	_ellipse(Vector2(cx - 38.0 * s, cy - 40.0 * s), Vector2(44.0 * s, 46.0 * s), CREAM)
	_ellipse(Vector2(cx + 38.0 * s, cy - 40.0 * s), Vector2(44.0 * s, 46.0 * s), CREAM)
	_ellipse(Vector2(cx, cy - 16.0 * s), Vector2(34.0 * s, 30.0 * s), CREAM)

	# Różowe policzki.
	_ellipse(Vector2(cx - 72.0 * s, cy - 6.0 * s), Vector2(15.0 * s, 9.0 * s), PINK)
	_ellipse(Vector2(cx + 72.0 * s, cy - 6.0 * s), Vector2(15.0 * s, 9.0 * s), PINK)

	# Oczy: źrenice za myszką, mruganie, mina.
	var look := Vector2.ZERO
	if follow_mouse and is_inside_tree():
		var mp: Vector2 = get_global_mouse_position()
		var center_global: Vector2 = global_position + Vector2(cx, cy - 40.0 * s)
		look = (mp - center_global).limit_length(260.0) / 260.0 * 7.0 * s
	var blinking: bool = _blink > 0.0 or mood == "sad"
	for side in [-1.0, 1.0]:
		var ex: float = cx + side * 38.0 * s
		var ey: float = cy - 42.0 * s
		_ellipse(Vector2(ex, ey), Vector2(30.0 * s, 34.0 * s), Color.WHITE)
		if blinking:
			draw_arc(Vector2(ex, ey - 4.0 * s), 17.0 * s, 0.3, PI - 0.3, 18, INK, 5.0 * s, true)
		else:
			var pupil_r: float = 15.0 * s if mood != "wow" else 18.0 * s
			draw_circle(Vector2(ex, ey) + look, pupil_r, INK)
			draw_circle(Vector2(ex - 5.0 * s, ey - 6.0 * s) + look, 5.5 * s, Color.WHITE)
			draw_circle(Vector2(ex + 6.0 * s, ey + 5.0 * s) + look, 2.8 * s, Color(1, 1, 1, 0.85))
		# Brwi zależnie od miny.
		var brow_y: float = ey - 42.0 * s
		if mood == "sad":
			draw_line(Vector2(ex - side * 18.0 * s, brow_y - 6.0 * s),
				Vector2(ex + side * 16.0 * s, brow_y + 8.0 * s), INK, 5.0 * s, true)
		elif mood == "think":
			var lift: float = -7.0 * s if side < 0.0 else 2.0 * s
			draw_arc(Vector2(ex, brow_y + lift), 18.0 * s, PI + 0.45, TAU - 0.45, 14, INK, 5.0 * s, true)
		elif mood == "wow":
			draw_arc(Vector2(ex, brow_y - 5.0 * s), 18.0 * s, PI + 0.4, TAU - 0.4, 14, INK, 5.0 * s, true)

	# Dziób.
	var beak_y: float = cy - 8.0 * s
	if mood == "wow":
		_ellipse(Vector2(cx, beak_y + 8.0 * s), Vector2(13.0 * s, 16.0 * s), ORANGE.darkened(0.15))
		_ellipse(Vector2(cx, beak_y + 14.0 * s), Vector2(8.0 * s, 8.0 * s), Color(0.85, 0.35, 0.35))
	else:
		var beak := PackedVector2Array([
			Vector2(cx - 17.0 * s, beak_y - 6.0 * s),
			Vector2(cx + 17.0 * s, beak_y - 6.0 * s),
			Vector2(cx, beak_y + 16.0 * s),
		])
		draw_colored_polygon(beak, ORANGE)
		draw_line(Vector2(cx - 17.0 * s, beak_y - 6.0 * s), Vector2(cx + 17.0 * s, beak_y - 6.0 * s),
			ORANGE.darkened(0.2), 3.0 * s, true)
	if mood == "sad":
		draw_arc(Vector2(cx, beak_y + 30.0 * s), 12.0 * s, PI + 0.5, TAU - 0.5, 14, INK, 4.0 * s, true)
