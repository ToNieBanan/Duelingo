class_name BgView
extends Control

# Tło Duelingo: miękki gradient, dryfujące chmurki i gwiazdki, wzgórza na dole.
var top_color := Color(0.82, 0.96, 1.0)
var bottom_color := Color(0.96, 1.0, 0.90)
var hills: bool = true
var _t: float = 0.0
var _acc: float = 0.0
var _stars: Array = []

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for i in 42:
		_stars.append([rng.randf(), rng.randf() * 0.75, rng.randf_range(2.0, 5.0), rng.randf() * TAU])

func _process(delta: float) -> void:
	# Throttle: pelne queue_redraw co klatke dusilo telefon (animacje UI
	# wygladaly na zawieszone). Tlo wystarczy odswiezac 12x/s.
	_t += delta
	_acc += delta
	if _acc >= 1.0 / 12.0:
		_acc = 0.0
		queue_redraw()

func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	draw_set_transform(center, 0.0, Vector2(radii.x / 50.0, radii.y / 50.0))
	draw_circle(Vector2.ZERO, 50.0, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw() -> void:
	var steps := 36
	for i in steps:
		var f0: float = float(i) / steps
		var col: Color = top_color.lerp(bottom_color, f0)
		draw_rect(Rect2(0, size.y * f0, size.x, size.y / steps + 1.0), col)
	# Migoczące gwiazdki / kropeczki.
	for st in _stars:
		var a: float = 0.25 + 0.35 * (0.5 + 0.5 * sin(_t * 1.7 + st[3]))
		draw_circle(Vector2(st[0] * size.x, st[1] * size.y), st[2], Color(1, 1, 1, a))
	# Chmurki dryfujące w bok.
	for i in 5:
		var speed: float = 7.0 + i * 3.0
		var cx: float = fposmod(i * 340.0 + _t * speed, size.x + 320.0) - 160.0
		var cy: float = 46.0 + i * 52.0 + sin(_t * 0.6 + i) * 6.0
		var sc: float = 0.75 + 0.14 * i
		var cloud := Color(1, 1, 1, 0.75)
		_ellipse(Vector2(cx, cy), Vector2(64, 24) * sc, cloud)
		_ellipse(Vector2(cx - 38 * sc, cy + 7 * sc), Vector2(40, 17) * sc, cloud)
		_ellipse(Vector2(cx + 40 * sc, cy + 7 * sc), Vector2(44, 18) * sc, cloud)
	if hills:
		# Zielone wzgórza na dole ekranu.
		_ellipse(Vector2(size.x * 0.12, size.y + 70), Vector2(size.x * 0.42, 150), Color(0.55, 0.88, 0.42))
		_ellipse(Vector2(size.x * 0.88, size.y + 86), Vector2(size.x * 0.46, 165), Color(0.42, 0.82, 0.34))
		_ellipse(Vector2(size.x * 0.52, size.y + 118), Vector2(size.x * 0.5, 150), Color(0.62, 0.92, 0.46))
		# Kwiatki na wzgórzach.
		var rng := RandomNumberGenerator.new()
		rng.seed = 42
		for i in 26:
			var fx: float = rng.randf() * size.x
			var fy: float = size.y - rng.randf_range(6.0, 54.0)
			var petal: Color = [Color(1, 0.55, 0.65), Color(1, 0.85, 0.3), Color.WHITE][i % 3]
			for k in 5:
				var ang: float = TAU * k / 5.0
				draw_circle(Vector2(fx, fy) + Vector2(cos(ang), sin(ang)) * 4.0, 3.4, petal)
			draw_circle(Vector2(fx, fy), 2.6, Color(1, 0.75, 0.1))
