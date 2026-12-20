class_name BearView
extends Control

# Animowany miś Falstaff do rozmowy wideo i lekcji słuchania.
# Mruga, oddycha, rusza pyskiem gdy mówi, macha łapą, może mieć słuchawki i mikrofon.

var talking: bool = false
var waving: bool = false
var headphones: bool = false
var microphone: bool = false
var happy: bool = true

var _t: float = 0.0
var _acc: float = 0.0
var _blink: float = 0.0
var _next_blink: float = 2.4

const BROWN := Color(0.62, 0.40, 0.24)
const BROWN_DARK := Color(0.48, 0.29, 0.16)
const BROWN_LIGHT := Color(0.74, 0.52, 0.34)
const CREAM := Color(0.96, 0.85, 0.68)
const INK := Color(0.16, 0.11, 0.08)
const PINK := Color(1.0, 0.62, 0.62, 0.7)

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_t += delta
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink = 0.15
		_next_blink = randf_range(2.0, 4.0)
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
	var s: float = minf(size.x, size.y) / 320.0
	if s <= 0.0:
		return
	var cx: float = size.x * 0.5
	var bob: float = sin(_t * 1.9) * 4.0 * s
	var cy: float = size.y * 0.54 + bob

	# Ciało i sweter.
	_ellipse(Vector2(cx, cy + 104.0 * s), Vector2(104.0 * s, 78.0 * s), Color(0.20, 0.55, 0.85))
	_ellipse(Vector2(cx, cy + 96.0 * s), Vector2(98.0 * s, 72.0 * s), Color(0.28, 0.66, 0.96))
	draw_rect(Rect2(cx - 98.0 * s, cy + 118.0 * s, 196.0 * s, 14.0 * s), Color(1.0, 0.78, 0.05))
	# Łapy.
	var wave_rot: float = sin(_t * 8.0) * 0.4 if waving else 0.0
	if waving:
		_ellipse(Vector2(cx - 112.0 * s, cy + 18.0 * s), Vector2(26.0 * s, 56.0 * s), BROWN, 0.7 + wave_rot)
		draw_circle(Vector2(cx - 138.0 * s, cy - 26.0 * s), 24.0 * s, BROWN)
		draw_circle(Vector2(cx - 138.0 * s, cy - 26.0 * s), 12.0 * s, CREAM)
	else:
		_ellipse(Vector2(cx - 104.0 * s, cy + 92.0 * s), Vector2(26.0 * s, 54.0 * s), BROWN, 0.4)
	_ellipse(Vector2(cx + 104.0 * s, cy + 92.0 * s), Vector2(26.0 * s, 54.0 * s), BROWN, -0.4)

	# Uszy.
	for side in [-1.0, 1.0]:
		var ex: float = cx + side * 82.0 * s
		var ey: float = cy - 96.0 * s
		draw_circle(Vector2(ex, ey), 40.0 * s, BROWN_DARK)
		draw_circle(Vector2(ex, ey), 36.0 * s, BROWN)
		draw_circle(Vector2(ex, ey), 19.0 * s, CREAM)
		draw_circle(Vector2(ex, ey), 11.0 * s, PINK)

	# Głowa.
	_ellipse(Vector2(cx, cy), Vector2(112.0 * s, 104.0 * s), BROWN_DARK)
	_ellipse(Vector2(cx, cy - 5.0 * s), Vector2(108.0 * s, 100.0 * s), BROWN)
	_ellipse(Vector2(cx - 40.0 * s, cy - 58.0 * s), Vector2(48.0 * s, 34.0 * s), BROWN_LIGHT, -0.45)
	# Czuprynka.
	for k in 3:
		var hx: float = cx + (k - 1) * 20.0 * s
		draw_arc(Vector2(hx, cy - 100.0 * s), 13.0 * s, PI, TAU, 12, BROWN_DARK, 6.0 * s, true)

	# Policzki.
	_ellipse(Vector2(cx - 78.0 * s, cy + 26.0 * s), Vector2(16.0 * s, 10.0 * s), PINK)
	_ellipse(Vector2(cx + 78.0 * s, cy + 26.0 * s), Vector2(16.0 * s, 10.0 * s), PINK)

	# Oczy.
	for side in [-1.0, 1.0]:
		var ex2: float = cx + side * 42.0 * s
		var ey2: float = cy - 26.0 * s
		_ellipse(Vector2(ex2, ey2), Vector2(21.0 * s, 25.0 * s), Color.WHITE)
		if _blink > 0.0:
			draw_arc(Vector2(ex2, ey2 - 3.0 * s), 12.0 * s, 0.3, PI - 0.3, 14, INK, 4.5 * s, true)
		else:
			draw_circle(Vector2(ex2, ey2 + 2.0 * s), 10.5 * s, INK)
			draw_circle(Vector2(ex2 - 3.5 * s, ey2 - 2.0 * s), 3.8 * s, Color.WHITE)
		# Brwi.
		var brow_y: float = ey2 - 34.0 * s
		if happy:
			draw_arc(Vector2(ex2, brow_y), 16.0 * s, PI + 0.5, TAU - 0.5, 12, BROWN_DARK, 5.0 * s, true)
		else:
			draw_line(Vector2(ex2 - side * 14.0 * s, brow_y - 5.0 * s),
				Vector2(ex2 + side * 13.0 * s, brow_y + 6.0 * s), BROWN_DARK, 5.0 * s, true)

	# Pyszczek, nos i usta (ruszają się przy mówieniu).
	_ellipse(Vector2(cx, cy + 42.0 * s), Vector2(52.0 * s, 40.0 * s), CREAM)
	_ellipse(Vector2(cx, cy + 24.0 * s), Vector2(19.0 * s, 13.0 * s), INK)
	_ellipse(Vector2(cx - 6.0 * s, cy + 20.0 * s), Vector2(6.0 * s, 4.0 * s), Color(1, 1, 1, 0.55))
	draw_line(Vector2(cx, cy + 36.0 * s), Vector2(cx, cy + 48.0 * s), BROWN_DARK, 4.0 * s, true)
	if talking:
		var open_h: float = (7.0 + 6.0 * (0.5 + 0.5 * sin(_t * 13.0))) * s
		_ellipse(Vector2(cx, cy + 58.0 * s), Vector2(17.0 * s, open_h), Color(0.45, 0.16, 0.16))
		_ellipse(Vector2(cx, cy + 58.0 * s + open_h * 0.35), Vector2(10.0 * s, open_h * 0.45), Color(0.92, 0.45, 0.48))
	elif happy:
		draw_arc(Vector2(cx - 14.0 * s, cy + 46.0 * s), 14.0 * s, 0.35, PI - 0.6, 14, BROWN_DARK, 4.5 * s, true)
		draw_arc(Vector2(cx + 14.0 * s, cy + 46.0 * s), 14.0 * s, 0.6, PI - 0.35, 14, BROWN_DARK, 4.5 * s, true)

	# Słuchawki.
	if headphones:
		draw_arc(Vector2(cx, cy - 18.0 * s), 116.0 * s, PI + 0.25, TAU - 0.25, 40, Color(0.20, 0.20, 0.24), 15.0 * s, true)
		for side in [-1.0, 1.0]:
			var hx2: float = cx + side * 112.0 * s
			_ellipse(Vector2(hx2, cy - 6.0 * s), Vector2(24.0 * s, 38.0 * s), Color(0.20, 0.20, 0.24))
			_ellipse(Vector2(hx2, cy - 6.0 * s), Vector2(15.0 * s, 28.0 * s), Color(1.0, 0.78, 0.05))
			_ellipse(Vector2(hx2, cy - 6.0 * s), Vector2(7.0 * s, 16.0 * s), Color(0.20, 0.20, 0.24))
		# Pałąk mikrofonu słuchawek.
		draw_arc(Vector2(cx + 84.0 * s, cy + 34.0 * s), 52.0 * s, -0.4, 1.15, 20, Color(0.20, 0.20, 0.24), 7.0 * s, true)
		draw_circle(Vector2(cx + 48.0 * s, cy + 72.0 * s), 10.0 * s, Color(0.20, 0.20, 0.24))

	# Mikrofon na statywie przed misiem.
	if microphone:
		var mx: float = cx + 128.0 * s
		var my: float = cy + 66.0 * s
		draw_line(Vector2(mx, my + 26.0 * s), Vector2(mx, size.y - 12.0 * s), Color(0.25, 0.25, 0.30), 8.0 * s, true)
		_ellipse(Vector2(mx, size.y - 10.0 * s), Vector2(38.0 * s, 9.0 * s), Color(0.25, 0.25, 0.30))
		_ellipse(Vector2(mx, my), Vector2(27.0 * s, 38.0 * s), Color(0.28, 0.28, 0.34), 0.35)
		for k in 4:
			var yy: float = my - 24.0 * s + k * 13.0 * s
			draw_line(Vector2(mx - 19.0 * s, yy), Vector2(mx + 19.0 * s, yy - 7.0 * s),
				Color(0.75, 0.78, 0.85), 3.5 * s, true)
		draw_arc(Vector2(mx, my + 30.0 * s), 34.0 * s, 0.15, PI - 0.15, 20, Color(0.25, 0.25, 0.30), 6.0 * s, true)
		if talking:
			for k in 3:
				var rr: float = (44.0 + k * 17.0 + 6.0 * sin(_t * 6.0 - k)) * s
				draw_arc(Vector2(mx, my), rr, -0.9, 0.7, 18, Color(0.11, 0.69, 0.96, 0.65 - k * 0.18), 4.5 * s, true)
