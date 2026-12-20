extends Control

# Duelingo — własna aplikacja do nauki angielskiego z żółtą sową Duo.
# Onboarding jak w Duolingo, ścieżka lekcji po kolei i 3 typy lekcji:
# normalna, słuchanie (TTS) i układanie zdania z klocków.

const GREEN := Color(0.35, 0.80, 0.02)
const GREEN_DARK := Color(0.30, 0.64, 0.01)
const BLUE := Color(0.11, 0.69, 0.96)
const BLUE_DARK := Color(0.08, 0.55, 0.80)
const YELLOW := Color(1.0, 0.78, 0.05)
const INK := Color(0.23, 0.23, 0.23)
const GRAY := Color(0.55, 0.55, 0.55)
const LIGHT := Color(0.90, 0.94, 0.96)
const RED := Color(1.0, 0.29, 0.29)
const PURPLE := Color(0.78, 0.45, 0.96)
const ORANGE := Color(1.0, 0.60, 0.0)

var screen: Control
var portrait: bool = false
var VW: float = 1280.0
var VH: float = 720.0
var completed: int = 0          # ile lekcji ukończonych (ścieżka po kolei)
var xp: int = 0
var onboarded: bool = false
var profile: Dictionary = {}

var ob_step: int = 0
var ob_answers: Dictionary = {}

var lesson_index: int = 0
var exercises: Array = []
var ex_index: int = 0
var hearts: int = 5
var correct_count: int = 0
var selected: String = ""
var sentence_picked: Array = []  # indeksy klocków w kolejności wyboru
var checked: bool = false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	load_progress()
	var args := OS.get_cmdline_user_args()
	portrait = OS.has_feature("android") or args.has("--portrait")
	if portrait:
		VW = 720.0
		VH = 1280.0
		# Wymus pion takze w runtime (manifest: orientation=1 w project.godot
		# i screen/orientation=1 w presecie Android).
		if OS.has_feature("android") or OS.has_feature("ios"):
			DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
		var win := get_window()
		win.content_scale_size = Vector2i(720, 1280)
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		# KEEP, nie EXPAND: przy EXPAND w poziomie logiczna szerokosc rosla
		# do ~2800 px, UI ladowalo w lewej czesci ekranu i bylo nieczytelne.
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		if args.has("--portrait"):
			win.size = Vector2i(720, 1280)
	if args.has("--self-test"):
		run_self_test()
		return
	if args.has("--ui-test"):
		run_ui_test()
		return
	var shot := ""
	for a in args:
		if a.begins_with("--shot="):
			shot = a.trim_prefix("--shot=")
	if shot == "path":
		onboarded = true
		completed = 2
		xp = 120
		show_path()
	elif shot == "lesson":
		onboarded = true
		start_lesson(0)
	elif shot == "video":
		onboarded = true
		start_lesson(1)
	elif shot == "listening":
		onboarded = true
		start_lesson(2)
	elif shot == "pairs":
		onboarded = true
		start_lesson(2)
		ex_index = 2
		show_exercise()
	elif shot == "sentence":
		onboarded = true
		start_lesson(0)
		ex_index = 2
		show_exercise()
	elif shot == "popup":
		# Ścieżka + okienko po kliknięciu kółka (przycisk ROZPOCZNIJ).
		onboarded = true
		completed = 0
		xp = 0
		show_path()
		show_lesson_popup(screen, 0)
	elif shot == "onboard":
		show_onboarding(2)
	else:
		show_splash()
	if shot != "":
		await get_tree().create_timer(0.9).timeout
		var img := get_viewport().get_texture().get_image()
		img.save_png("/tmp/duelingo-" + shot + ".png")
		get_tree().quit()

# ---------- zapis postępu ----------
func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "completed", completed)
	cfg.set_value("progress", "xp", xp)
	cfg.set_value("progress", "onboarded", onboarded)
	cfg.set_value("progress", "profile", profile)
	cfg.save("user://duelingo.cfg")

func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://duelingo.cfg") == OK:
		completed = int(cfg.get_value("progress", "completed", 0))
		xp = int(cfg.get_value("progress", "xp", 0))
		onboarded = bool(cfg.get_value("progress", "onboarded", false))
		profile = cfg.get_value("progress", "profile", {})

# ---------- pomocnicze UI ----------
func new_screen(bg_top: Color = Color(0.82, 0.96, 1.0), bg_bottom: Color = Color(0.96, 1.0, 0.90)) -> Control:
	var old := screen
	screen = Control.new()
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := BgView.new()
	bg.top_color = bg_top
	bg.bottom_color = bg_bottom
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(bg)
	add_child(screen)
	# Bez animacji wejscia ekranu: na telefonie tweeny potrafily zostawiac
	# UI w stanie polprzezroczystym / przesunietym i wygladalo to na zawieszke.
	# Stary ekran usuwamy od razu, zeby nic nie przechwytywalo dotyku.
	if old:
		old.queue_free()
	return screen

func label(text: String, size_px: int, color: Color = INK, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.text = text
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	return l

func style(bg: Color, radius: int = 16, border: Color = Color(0, 0, 0, 0), border_w: int = 0, bottom_w: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = bottom_w if bottom_w > 0 else border_w
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0, 0, 0, 0.10)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	return sb

func big_button(text: String, bg: Color = GREEN, fg: Color = Color.WHITE, font_px: int = 22) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", font_px)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_disabled_color", Color(0.75, 0.75, 0.75))
	b.add_theme_stylebox_override("normal", style(bg, 16, Color(0, 0, 0, 0), 0, 5))
	b.add_theme_stylebox_override("hover", style(bg.lightened(0.07), 16, Color(0, 0, 0, 0), 0, 5))
	b.add_theme_stylebox_override("pressed", style(bg.darkened(0.08), 16, Color(0, 0, 0, 0), 0, 1))
	b.add_theme_stylebox_override("disabled", style(Color(0.90, 0.90, 0.90), 16, Color(0, 0, 0, 0), 0, 4))
	b.add_theme_stylebox_override("focus", style(Color(0, 0, 0, 0), 16, BLUE, 3))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_NONE
	b.resized.connect(func() -> void: b.pivot_offset = b.size * 0.5)
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			create_tween().tween_property(b, "scale", Vector2(1.03, 1.03), 0.12))
	b.mouse_exited.connect(func() -> void:
		create_tween().tween_property(b, "scale", Vector2.ONE, 0.12))
	return b

func card_button(text: String, font_px: int = 21) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", font_px)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_stylebox_override("normal", style(Color.WHITE, 16, Color(0.88, 0.88, 0.88), 2, 4))
	b.add_theme_stylebox_override("hover", style(Color(0.97, 0.99, 1.0), 16, BLUE, 2, 4))
	b.add_theme_stylebox_override("pressed", style(Color(0.86, 0.96, 1.0), 16, BLUE, 2, 2))
	b.add_theme_stylebox_override("focus", style(Color(0, 0, 0, 0), 16, BLUE, 3))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_NONE
	b.resized.connect(func() -> void: b.pivot_offset = b.size * 0.5)
	return b

func set_card_selected(b: Button, on: bool) -> void:
	if on:
		b.add_theme_stylebox_override("normal", style(Color(0.86, 0.96, 1.0), 16, BLUE, 3, 4))
		b.add_theme_color_override("font_color", BLUE_DARK)
	else:
		b.add_theme_stylebox_override("normal", style(Color.WHITE, 16, Color(0.88, 0.88, 0.88), 2, 4))
		b.add_theme_color_override("font_color", INK)

func place(node: Control, x: float, y: float, w: float, h: float) -> Control:
	node.position = Vector2(x, y)
	node.size = Vector2(w, h)
	return node

func speech_bubble(text: String, font_px: int = 27, width: float = 640.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(Color.WHITE, 20, Color(0.90, 0.90, 0.90), 2))
	var l := label(text, font_px, INK, HORIZONTAL_ALIGNMENT_LEFT)
	l.custom_minimum_size = Vector2(minf(width, VW - 120.0) - 40.0, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.set_meta("label", l)
	return p

func typewrite(p: PanelContainer) -> void:
	# Pelny tekst od razu. Efekt pisania zostawial uciete slowa ("do wi", "n"),
	# gdy animacja nie zdazyla sie skonczyc na telefonie.
	var l: Label = p.get_meta("label")
	l.visible_ratio = 1.0

func pop_in(node: Control, delay: float = 0.0) -> void:
	# Tylko delikatny ruch, bez zanikania: element jest od razu w pelni
	# widoczny i klikalny, nawet jesli tween sie nie wykona.
	node.modulate.a = 1.0
	var target_y: float = node.position.y
	node.position.y = target_y + 14.0
	create_tween().tween_property(node, "position:y", target_y, 0.28).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

# ---------- ekran startowy ----------
func show_splash() -> void:
	var s := new_screen()
	var owl := OwlView.new()
	owl.waving = true
	s.add_child(place(owl, 160 if portrait else 170, 40 if portrait else 120, 400 if portrait else 420, 440 if portrait else 470))
	pop_in(owl)
	var title := label("duelingo", 92, GREEN, HORIZONTAL_ALIGNMENT_CENTER if portrait else HORIZONTAL_ALIGNMENT_LEFT)
	s.add_child(place(title, 60 if portrait else 620, 500 if portrait else 150, 600 if portrait else 560, 120))
	pop_in(title, 0.08)
	var sub := label("Ucz się angielskiego z żółtą sową Duo!\nKrótkie lekcje, gwiazdki i dużo zabawy.", 25, GRAY, HORIZONTAL_ALIGNMENT_CENTER if portrait else HORIZONTAL_ALIGNMENT_LEFT)
	s.add_child(place(sub, 60 if portrait else 626, 630 if portrait else 282, 600 if portrait else 520, 90))
	pop_in(sub, 0.16)
	var start := big_button("ROZPOCZNIJ" if not onboarded else "KONTYNUUJ NAUKĘ", GREEN, Color.WHITE, 24)
	s.add_child(place(start, 90 if portrait else 626, 760 if portrait else 400, 540 if portrait else 460, 72 if portrait else 64))
	pop_in(start, 0.24)
	start.pressed.connect(func() -> void:
		if onboarded:
			show_path()
		else:
			ob_step = 0
			ob_answers = {}
			show_onboarding(0))
	if onboarded:
		var again := big_button("Zacznij od nowa", Color.WHITE, BLUE, 19)
		s.add_child(place(again, 90 if portrait else 626, 856 if portrait else 482, 540 if portrait else 460, 64 if portrait else 54))
		again.pressed.connect(func() -> void:
			completed = 0
			xp = 0
			onboarded = false
			profile = {}
			save_progress()
			ob_step = 0
			ob_answers = {}
			show_onboarding(0))
	var foot := label("© ToNieBanan • Duelingo v1.0", 16, GRAY)
	s.add_child(place(foot, 0, VH - 52, VW, 30))

# ---------- onboarding ----------
const OB_STEPS := 6

func ob_header(s: Control, step: int) -> void:
	if step > 0:
		var back := big_button("‹", Color.WHITE, GRAY, 30)
		s.add_child(place(back, 36, 28, 56, 56))
		back.pressed.connect(func() -> void: show_onboarding(step - 1))
	# Pasek postępu onboardingu.
	var track := Panel.new()
	track.add_theme_stylebox_override("panel", style(Color(0.90, 0.92, 0.94), 9))
	s.add_child(place(track, 130, 44, VW - 260, 18))
	var fill := Panel.new()
	fill.add_theme_stylebox_override("panel", style(GREEN, 9))
	var target_w: float = (VW - 260.0) * float(step + 1) / float(OB_STEPS)
	s.add_child(place(fill, 130, 44, 8, 18))
	create_tween().tween_property(fill, "size:x", target_w, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func ob_option(s: Control, text: String, y: float, key: String, value: String, next_step: int, disabled: bool = false) -> void:
	var b := card_button(text, 23)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = disabled
	s.add_child(place(b, 60 if portrait else 470, (530.0 + (y - 238.0) * 1.15) if portrait else y, 600 if portrait else 560, 76 if portrait else 66))
	pop_in(b, 0.05 * (y / 80.0))
	if disabled:
		b.add_theme_color_override("font_disabled_color", Color(0.72, 0.72, 0.72))
		return
	b.pressed.connect(func() -> void:
		ob_answers[key] = value
		set_card_selected(b, true)
		await get_tree().create_timer(0.28).timeout
		show_onboarding(next_step))

func show_onboarding(step: int) -> void:
	ob_step = step
	var s := new_screen()
	ob_header(s, step)
	var owl := OwlView.new()
	owl.waving = step == 0
	owl.mood = "wow" if step == 5 else "happy"
	owl.jumping = step == 5
	s.add_child(place(owl, 230 if portrait else 60, 86 if portrait else 210, 260 if portrait else 340, 300 if portrait else 400))
	pop_in(owl)
	match step:
		0:
			var bub := speech_bubble("Cześć! Jestem Duo!\nPomogę Ci nauczyć się angielskiego.", 29)
			s.add_child(place(bub, 60 if portrait else 420, 410 if portrait else 190, 600 if portrait else 640, 130))
			pop_in(bub, 0.1)
			typewrite(bub)
			var next := big_button("DALEJ", GREEN, Color.WHITE, 24)
			s.add_child(place(next, 60 if portrait else 420, 600 if portrait else 520, 600 if portrait else 640, 72 if portrait else 64))
			pop_in(next, 0.2)
			next.pressed.connect(func() -> void: show_onboarding(1))
		1:
			var bub := speech_bubble("Czego chcesz się uczyć?", 30)
			s.add_child(place(bub, 60 if portrait else 420, 400 if portrait else 120, 600 if portrait else 640, 84))
			pop_in(bub, 0.05)
			typewrite(bub)
			ob_option(s, "🇬🇧   Angielski", 238, "language", "angielski", 2)
			ob_option(s, "🇪🇸   Hiszpański  •  wkrótce", 318, "language", "hiszpanski", 2, true)
			ob_option(s, "🇩🇪   Niemiecki  •  wkrótce", 398, "language", "niemiecki", 2, true)
			ob_option(s, "🇫🇷   Francuski  •  wkrótce", 478, "language", "francuski", 2, true)
		2:
			var bub := speech_bubble("Dlaczego uczysz się angielskiego?", 30)
			s.add_child(place(bub, 60 if portrait else 420, 400 if portrait else 120, 600 if portrait else 640, 84))
			pop_in(bub, 0.05)
			typewrite(bub)
			ob_option(s, "🎒   Dla szkoły", 238, "reason", "szkola", 3)
			ob_option(s, "🎮   Żeby grać w gry", 318, "reason", "gry", 3)
			ob_option(s, "✈   Żeby podróżować", 398, "reason", "podroze", 3)
			ob_option(s, "😄   Dla zabawy", 478, "reason", "zabawa", 3)
		3:
			var bub := speech_bubble("Ile już znasz angielski?", 30)
			s.add_child(place(bub, 60 if portrait else 420, 400 if portrait else 120, 600 if portrait else 640, 84))
			pop_in(bub, 0.05)
			typewrite(bub)
			ob_option(s, "🌱   Dopiero zaczynam", 238, "level", "start", 4)
			ob_option(s, "🌿   Znam trochę słówek", 318, "level", "troche", 4)
			ob_option(s, "🌳   Znam już dużo", 398, "level", "duzo", 4)
		4:
			var bub := speech_bubble("Ile minut dziennie chcesz się uczyć?", 30)
			s.add_child(place(bub, 60 if portrait else 420, 400 if portrait else 120, 600 if portrait else 640, 84))
			pop_in(bub, 0.05)
			typewrite(bub)
			ob_option(s, "🐢   5 minut  •  spokojnie", 238, "goal", "5", 5)
			ob_option(s, "🦉   10 minut  •  regularnie", 318, "goal", "10", 5)
			ob_option(s, "🚀   15 minut  •  szybko", 398, "goal", "15", 5)
			ob_option(s, "🔥   20 minut  •  jak mistrz", 478, "goal", "20", 5)
		5:
			var bub := speech_bubble("Świetnie! Wszystko gotowe.\nZaczynamy pierwszą lekcję!", 29)
			s.add_child(place(bub, 60 if portrait else 420, 410 if portrait else 170, 600 if portrait else 640, 130))
			pop_in(bub, 0.05)
			typewrite(bub)
			var info := label("Cel: %s minut dziennie • Angielski od podstaw" % ob_answers.get("goal", "10"), 22, GRAY)
			s.add_child(place(info, 60 if portrait else 420, 570 if portrait else 330, 600 if portrait else 640, 40))
			pop_in(info, 0.15)
			var go := big_button("ZACZNIJ PIERWSZĄ LEKCJĘ", GREEN, Color.WHITE, 24)
			s.add_child(place(go, 60 if portrait else 420, 660 if portrait else 460, 600 if portrait else 640, 76 if portrait else 68))
			pop_in(go, 0.22)
			go.pressed.connect(func() -> void:
				profile = ob_answers.duplicate()
				onboarded = true
				save_progress()
				show_path(true))

# ---------- ścieżka lekcji ----------
func stats_bar(s: Control) -> void:
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", style(Color(1, 1, 1, 0.92), 0))
	s.add_child(place(bar, 0, 0, VW, 64))
	var logo := label("duelingo", 34, GREEN, HORIZONTAL_ALIGNMENT_LEFT)
	s.add_child(place(logo, 36, 8, 300, 48))
	var flame := label("🔥 1", 24, ORANGE)
	s.add_child(place(flame, VW - 400, 12, 110, 40))
	var xp_l := label("◆ %d XP" % xp, 24, BLUE)
	s.add_child(place(xp_l, VW - 290, 12, 140, 40))
	var hearts_l := label("♥ 5", 24, RED)
	s.add_child(place(hearts_l, VW - 150, 12, 110, 40))

func node_color(lesson_type: String) -> Color:
	match lesson_type:
		"listening":
			return BLUE
		"video":
			return Color(0.96, 0.42, 0.65)
		_:
			return GREEN

func show_path(first_time: bool = false) -> void:
	var s := new_screen()
	stats_bar(s)
	# Baner rozdziału.
	var banner := Panel.new()
	banner.add_theme_stylebox_override("panel", style(GREEN, 18, Color(0, 0, 0, 0), 0, 5))
	s.add_child(place(banner, 30 if portrait else 290, 84, 660 if portrait else 700, 96 if portrait else 86))
	var bt := label("Rozdział 1  •  Angielski", 30, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	s.add_child(place(bt, 56 if portrait else 326, 92, 600 if portrait else 560, 42))
	var bs := label("Lekcje po kolei: normalna, rozmowa wideo z misiem i słuchanie", 19, Color(0.88, 1.0, 0.82), HORIZONTAL_ALIGNMENT_LEFT)
	s.add_child(place(bs, 56 if portrait else 326, 136 if portrait else 132, 600 if portrait else 620, 40 if portrait else 32))
	pop_in(banner)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.add_child(place(scroll, 0, 196 if portrait else 186, VW, VH - (196 if portrait else 186)))
	var content := Control.new()
	content.custom_minimum_size = Vector2(VW, 1180)
	scroll.add_child(content)

	# Winding ścieżka: pozycje węzłów.
	var positions: Array = []
	for i in Lessons.lesson_count():
		var x: float = VW * 0.5 + sin(float(i) * 1.15) * (150.0 if portrait else 215.0)
		var y: float = 86.0 + i * 122.0
		positions.append(Vector2(x, y))
	# Linia ścieżki (kropkowana) rysowana przez PathLine.
	var line := PathLine.new()
	line.points = positions
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(line)

	for i in Lessons.lesson_count():
		var lesson: Dictionary = Lessons.get_lesson(i)
		var pos: Vector2 = positions[i]
		var done: bool = i < completed
		var current: bool = i == completed
		var locked: bool = i > completed
		var col: Color = node_color(lesson["type"])
		if done:
			col = Color(1.0, 0.72, 0.0)
		elif locked:
			col = Color(0.86, 0.88, 0.90)
		var node := Button.new()
		node.text = "✓" if done else ("🔒" if locked else str(i + 1))
		node.add_theme_font_size_override("font_size", 34)
		node.add_theme_color_override("font_color", Color.WHITE if not locked else GRAY)
		node.add_theme_color_override("font_hover_color", Color.WHITE if not locked else GRAY)
		node.add_theme_stylebox_override("normal", style(col, 42, Color(0, 0, 0, 0), 0, 7))
		node.add_theme_stylebox_override("hover", style(col.lightened(0.08), 42, Color(0, 0, 0, 0), 0, 7))
		node.add_theme_stylebox_override("pressed", style(col.darkened(0.08), 42, Color(0, 0, 0, 0), 0, 2))
		node.add_theme_stylebox_override("focus", style(Color(0, 0, 0, 0), 42, BLUE, 3))
		node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		content.add_child(place(node, pos.x - 42, pos.y - 42, 84, 84))
		node.pivot_offset = Vector2(42, 42)
		if current:
			# Pulsujący pierścień wokół bieżącej lekcji.
			var ring := Panel.new()
			ring.mouse_filter = MOUSE_FILTER_IGNORE
			ring.add_theme_stylebox_override("panel", style(Color(0, 0, 0, 0), 52, col, 5))
			content.add_child(place(ring, pos.x - 54, pos.y - 54, 108, 108))
			ring.pivot_offset = Vector2(54, 54)
			var tw := ring.create_tween().set_loops()
			tw.tween_property(ring, "scale", Vector2(1.14, 1.14), 0.65).set_trans(Tween.TRANS_SINE)
			tw.tween_property(ring, "scale", Vector2.ONE, 0.65).set_trans(Tween.TRANS_SINE)
			# Bez stałego napisu START: „Rozpocznij” pokazuje się dopiero
			# w okienku po kliknięciu kółka lekcji (show_lesson_popup).
			# Sowa stoi przy bieżącej lekcji.
			var owl := OwlView.new()
			owl.waving = first_time
			content.add_child(place(owl, clampf(pos.x + 86, 8, VW - 178) if not portrait else (8.0 if pos.x > VW * 0.5 else VW - 178.0), pos.y - 92, 170, 200))
		# Podpis lekcji obok węzła.
		var side: float = 1.0 if pos.x < VW * 0.5 else -1.0
		var cap_x: float = clampf(pos.x + side * 66.0 - (0.0 if side > 0 else 250.0), 8.0, VW - 258.0)
		var cap := label("%s\n%s" % [lesson["title"], Lessons.TYPE_NAMES[lesson["type"]]],
			20, INK if not locked else GRAY,
			HORIZONTAL_ALIGNMENT_LEFT if side > 0 else HORIZONTAL_ALIGNMENT_RIGHT)
		content.add_child(place(cap, cap_x, pos.y - 34, 250, 68))
		var idx: int = i
		node.pressed.connect(func() -> void: show_lesson_popup(s, idx))

	# Przewiń do bieżącej lekcji.
	await get_tree().process_frame
	if completed > 0 and completed < Lessons.lesson_count():
		scroll.scroll_vertical = int(maxf(0.0, positions[completed].y - 300.0))

func show_lesson_popup(s: Control, idx: int) -> void:
	var lesson: Dictionary = Lessons.get_lesson(idx)
	var locked: bool = idx > completed
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.add_child(dim)
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", style(Color.WHITE, 24, Color(0, 0, 0, 0), 0, 6))
	s.add_child(place(card, 60 if portrait else 390, 340 if portrait else 190, 600 if portrait else 500, 360 if portrait else 330))
	card.pivot_offset = Vector2(300 if portrait else 250, 180 if portrait else 165)
	card.scale = Vector2(0.85, 0.85)
	card.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(card, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.22)
	var col: Color = node_color(lesson["type"])
	var head := Panel.new()
	head.add_theme_stylebox_override("panel", style(col, 24))
	card.add_child(place(head, 0, 0, 600 if portrait else 500, 104))
	var t := label("Lekcja %d: %s" % [idx + 1, lesson["title"]], 29, Color.WHITE)
	card.add_child(place(t, 20, 14, 560 if portrait else 460, 42))
	var st := label(Lessons.TYPE_NAMES[lesson["type"]], 21, Color(1, 1, 1, 0.9))
	card.add_child(place(st, 20, 56, 560 if portrait else 460, 34))
	var desc_text: String = lesson["topic"]
	if locked:
		desc_text += "\n\nNajpierw ukończ poprzednią lekcję."
	elif idx < completed:
		desc_text += "\n\nJuż ukończona — możesz powtórzyć!"
	var desc := label(desc_text, 22, GRAY)
	card.add_child(place(desc, 30, 124, 540 if portrait else 440, 110 if portrait else 96))
	var go := big_button("ZAMKNIJ" if locked else "ROZPOCZNIJ  •  +60 XP", GRAY if locked else col, Color.WHITE, 23)
	card.add_child(place(go, 50, 262 if portrait else 238, 500 if portrait else 400, 68 if portrait else 62))
	go.pressed.connect(func() -> void:
		if locked:
			dim.queue_free()
			card.queue_free()
		else:
			start_lesson(idx))
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			dim.queue_free()
			card.queue_free())

class PathLine:
	extends Control
	var points: Array = []
	var _t: float = 0.0
	var _acc: float = 0.0
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _process(delta: float) -> void:
		_t += delta
		_acc += delta
		if _acc >= 1.0 / 15.0:
			_acc = 0.0
			queue_redraw()
	func _draw() -> void:
		if points.size() < 2:
			return
		# Gładka krzywa przez węzły, rysowana kropkami.
		for seg in points.size() - 1:
			var a: Vector2 = points[seg]
			var b: Vector2 = points[seg + 1]
			var steps := 26
			for k in steps:
				var f: float = float(k) / steps
				var p: Vector2 = a.lerp(b, f)
				p.x += sin(f * PI) * 26.0 * (1.0 if seg % 2 == 0 else -1.0)
				var pulse: float = 0.5 + 0.5 * sin(_t * 3.0 - (seg * steps + k) * 0.35)
				draw_circle(p, 5.0 + pulse * 1.6, Color(0.78, 0.86, 0.80, 0.55 + pulse * 0.4))

# ---------- lekcja ----------
func speak(text: String) -> void:
	# Głos systemowy (Windows ma angielskie głosy). Jak nie ma głosu, nic się nie stanie —
	# w lekcji słuchania jest przycisk „Pokaż tekst”.
	if OS.get_name() not in ["Windows", "macOS", "Android", "iOS"]:
		return
	var voices := DisplayServer.tts_get_voices_for_language("en")
	if voices.size() > 0:
		DisplayServer.tts_stop()
		DisplayServer.tts_speak(text, voices[0], 100, 1.0, 0.92)

func start_lesson(idx: int) -> void:
	lesson_index = idx
	exercises = Lessons.build_exercises(idx, int(Time.get_unix_time_from_system()) % 100000)
	ex_index = 0
	hearts = 5
	correct_count = 0
	show_exercise()

func lesson_header(s: Control) -> void:
	var close := big_button("✕", Color.WHITE, GRAY, 24)
	s.add_child(place(close, 36, 26, 54, 54))
	close.pressed.connect(func() -> void: show_path())
	var track := Panel.new()
	track.add_theme_stylebox_override("panel", style(Color(0.90, 0.92, 0.94), 10))
	s.add_child(place(track, 120, 42, VW - 270, 22))
	var fill := Panel.new()
	fill.add_theme_stylebox_override("panel", style(GREEN, 10))
	var from_w: float = (VW - 270.0) * float(ex_index) / float(maxi(exercises.size(), 1))
	var to_w: float = (VW - 270.0) * float(ex_index + 1) / float(maxi(exercises.size(), 1))
	s.add_child(place(fill, 120, 42, maxf(from_w, 14.0), 22))
	create_tween().tween_property(fill, "size:x", to_w, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var shine := Panel.new()
	shine.add_theme_stylebox_override("panel", style(Color(1, 1, 1, 0.35), 6))
	fill.add_child(place(shine, 8, 4, 120, 7))
	var hearts_l := label("♥ %d" % hearts, 27, RED)
	s.add_child(place(hearts_l, VW - 140, 28, 130, 44))

func show_exercise() -> void:
	selected = ""
	sentence_picked = []
	checked = false
	var ex: Dictionary = exercises[ex_index]
	if ex["kind"] == "video":
		show_video_exercise(ex)
		return
	var s := new_screen()
	lesson_header(s)
	var owl: Control
	if Lessons.get_lesson(lesson_index)["type"] == "listening":
		# Słuchanie: miś w słuchawkach przy mikrofonie.
		var bear := BearView.new()
		bear.headphones = true
		bear.microphone = true
		bear.talking = true
		owl = bear
		s.add_child(place(owl, 220 if portrait else 30, 78 if portrait else 270, 280, 262 if portrait else 330))
	else:
		var o := OwlView.new()
		o.mood = "think"
		owl = o
		s.add_child(place(owl, 245 if portrait else 66, 84 if portrait else 300, 230, 252 if portrait else 280))
	pop_in(owl)
	var check := big_button("SPRAWDŹ", GREEN, Color.WHITE, 23)
	check.disabled = true
	s.add_child(place(check, 200 if portrait else 880, VH - 104 if portrait else 622, 320, 68 if portrait else 62))
	check.pressed.connect(func() -> void: check_answer(s, owl, check))

	if ex["kind"] == "normal":
		var q := label(ex["question"], 34, INK, HORIZONTAL_ALIGNMENT_LEFT)
		s.add_child(place(q, 40 if portrait else 330, 368 if portrait else 108, 640 if portrait else 760, 52))
		pop_in(q)
		var bub := speech_bubble(ex["prompt"], 34, 430.0)
		s.add_child(place(bub, 40 if portrait else 330, 442 if portrait else 182, 640 if portrait else 430, 92))
		pop_in(bub, 0.08)
		typewrite(bub)
		var say := big_button("🔊", BLUE, Color.WHITE, 26)
		s.add_child(place(say, 560 if portrait else 786, 450 if portrait else 190, 76, 76))
		say.pressed.connect(func() -> void: speak(ex["speak"]))
		make_options(s, ex, check)
	elif ex["kind"] == "listening":
		var q := label("Posłuchaj i wybierz, co to znaczy", 34, INK, HORIZONTAL_ALIGNMENT_LEFT)
		s.add_child(place(q, 40 if portrait else 330, 368 if portrait else 108, 640 if portrait else 820, 52))
		pop_in(q)
		var say := big_button("🔊  ODSŁUCHAJ", BLUE, Color.WHITE, 27)
		s.add_child(place(say, 40 if portrait else 330, 450 if portrait else 190, 640 if portrait else 360, 92))
		pop_in(say, 0.08)
		say.pressed.connect(func() -> void:
			speak(ex["speak"])
			say.pivot_offset = say.size * 0.5
			var tw := create_tween()
			tw.tween_property(say, "scale", Vector2(1.07, 1.07), 0.13)
			tw.tween_property(say, "scale", Vector2.ONE, 0.18))
		var show_text := big_button("Nie mogę słuchać — pokaż tekst", Color.WHITE, BLUE, 19)
		s.add_child(place(show_text, 716, 206, 380, 60))
		show_text.pressed.connect(func() -> void:
			show_text.text = "Tekst: " + ex["prompt"]
			show_text.disabled = true)
		make_options(s, ex, check)
		# Odtwórz słowo samo po wejściu na ćwiczenie.
		await get_tree().create_timer(0.55).timeout
		if is_instance_valid(s) and screen == s:
			speak(ex["speak"])
	elif ex["kind"] == "pairs":
		var q := label("Pary słów: połącz angielskie z polskimi", 32, INK, HORIZONTAL_ALIGNMENT_LEFT)
		s.add_child(place(q, 40 if portrait else 330, 368 if portrait else 108, 640 if portrait else 860, 52))
		pop_in(q)
		make_pairs(s, ex, check)
	elif ex["kind"] == "choose3":
		var q := label("Wybierz 3 słowa, które usłyszysz", 34, INK, HORIZONTAL_ALIGNMENT_LEFT)
		s.add_child(place(q, 40 if portrait else 330, 368 if portrait else 108, 640 if portrait else 820, 52))
		pop_in(q)
		make_choose3(s, ex, check)
	elif ex["kind"] == "yesno":
		var q := label("Czy to dobre tłumaczenie?", 34, INK, HORIZONTAL_ALIGNMENT_LEFT)
		s.add_child(place(q, 40 if portrait else 330, 368 if portrait else 108, 640 if portrait else 820, 52))
		pop_in(q)
		make_yesno(s, ex, check)
	else:
		var q := label("Ułóż zdanie po angielsku", 34, INK, HORIZONTAL_ALIGNMENT_LEFT)
		s.add_child(place(q, 40 if portrait else 330, 368 if portrait else 108, 640 if portrait else 760, 52))
		pop_in(q)
		var bub := speech_bubble(ex["prompt"], 30, 560.0)
		s.add_child(place(bub, 40 if portrait else 330, 436 if portrait else 176, 640 if portrait else 560, 84))
		pop_in(bub, 0.08)
		typewrite(bub)
		make_sentence(s, ex, check)

func make_options(s: Control, ex: Dictionary, check: Button) -> void:
	var buttons: Array = []
	for i in ex["options"].size():
		var opt: String = ex["options"][i]
		var b := card_button(opt, 25)
		var x: float = 40.0 if portrait else 330.0 + (i % 2) * 392.0
		var y: float = (610.0 + i * 104.0) if portrait else 330.0 + (i / 2) * 104.0
		s.add_child(place(b, x, y, 640.0 if portrait else 368.0, 88.0 if portrait else 84.0))
		pop_in(b, 0.06 * i)
		buttons.append(b)
		b.pressed.connect(func() -> void:
			if checked:
				return
			selected = opt
			for other in buttons:
				set_card_selected(other, other == b)
			check.disabled = false
			b.pivot_offset = b.size * 0.5
			var tw := create_tween()
			tw.tween_property(b, "scale", Vector2(1.04, 1.04), 0.1)
			tw.tween_property(b, "scale", Vector2.ONE, 0.14))

func make_sentence(s: Control, ex: Dictionary, check: Button) -> void:
	# Obszar odpowiedzi: linia z miejscem na klocki.
	var answer_area := HBoxContainer.new()
	answer_area.add_theme_constant_override("separation", 10)
	answer_area.alignment = BoxContainer.ALIGNMENT_CENTER
	s.add_child(place(answer_area, 40 if portrait else 330, 560 if portrait else 300, 640 if portrait else 820, 70))
	var line := Panel.new()
	line.add_theme_stylebox_override("panel", style(Color(0.85, 0.88, 0.90), 3))
	s.add_child(place(line, 40 if portrait else 330, 634 if portrait else 374, 640 if portrait else 820, 5))
	var bank := HFlowContainer.new()
	bank.add_theme_constant_override("h_separation", 12)
	bank.add_theme_constant_override("v_separation", 12)
	bank.alignment = FlowContainer.ALIGNMENT_CENTER
	s.add_child(place(bank, 40 if portrait else 330, 672 if portrait else 412, 640 if portrait else 820, 170))
	var tile_buttons: Array = []
	for i in ex["tiles"].size():
		var word: String = ex["tiles"][i]
		var b := card_button(word, 24)
		b.custom_minimum_size = Vector2(maxf(92.0, word.length() * 17.0 + 36.0), 58)
		bank.add_child(b)
		tile_buttons.append(b)
		var idx: int = i
		b.pressed.connect(func() -> void:
			if checked or sentence_picked.has(idx):
				return
			sentence_picked.append(idx)
			b.modulate.a = 0.25
			b.disabled = true
			refresh_sentence(answer_area, ex, tile_buttons, check))
	refresh_sentence(answer_area, ex, tile_buttons, check)

func refresh_sentence(answer_area: HBoxContainer, ex: Dictionary, tile_buttons: Array, check: Button) -> void:
	for child in answer_area.get_children():
		child.queue_free()
	if sentence_picked.is_empty():
		var hint := label("Klikaj klocki w dobrej kolejności…", 21, GRAY)
		hint.autowrap_mode = TextServer.AUTOWRAP_OFF
		hint.custom_minimum_size = Vector2(560, 40)
		answer_area.add_child(hint)
	for pos in sentence_picked.size():
		var tile_idx: int = sentence_picked[pos]
		var word: String = ex["tiles"][tile_idx]
		var b := card_button(word, 24)
		b.custom_minimum_size = Vector2(maxf(92.0, word.length() * 17.0 + 36.0), 58)
		set_card_selected(b, true)
		answer_area.add_child(b)
		b.pressed.connect(func() -> void:
			if checked:
				return
			sentence_picked.erase(tile_idx)
			var bank_btn: Button = tile_buttons[tile_idx]
			bank_btn.modulate.a = 1.0
			bank_btn.disabled = false
			refresh_sentence(answer_area, ex, tile_buttons, check))
	check.disabled = sentence_picked.is_empty()

func check_answer(s: Control, owl: Control, check: Button) -> void:
	if checked:
		return
	checked = true
	check.disabled = true
	var ex: Dictionary = exercises[ex_index]
	var ok := false
	if ex["kind"] == "pairs":
		ok = selected == "pairs-ok"
	elif ex["kind"] == "choose3":
		var want: Array = []
		for pair in ex["heard"]:
			want.append(pair[0])
		var got: Array = []
		for chip_idx in sentence_picked:
			got.append(ex["chips"][chip_idx])
		want.sort()
		got.sort()
		ok = want == got
	elif ex["kind"] == "sentence":
		var picked_words: Array = []
		for tile_idx in sentence_picked:
			picked_words.append(ex["tiles"][tile_idx])
		ok = " ".join(PackedStringArray(picked_words)) == String(ex["answer"])
	else:
		ok = selected == String(ex["answer"])
	if ok:
		correct_count += 1
		if owl is OwlView:
			owl.mood = "wow"
			owl.jumping = true
		if ex["kind"] == "choose3":
			speak(", ".join(PackedStringArray([ex["heard"][0][1], ex["heard"][1][1], ex["heard"][2][1]])))
		elif ex["kind"] != "pairs":
			speak(ex["speak"])
	else:
		hearts -= 1
		if owl is OwlView:
			owl.mood = "sad"
		elif owl is BearView:
			owl.happy = false
			owl.talking = false
		# Potrząśnięcie ekranem przy błędzie.
		var tw := create_tween()
		for k in 4:
			tw.tween_property(s, "position:x", 10.0 if k % 2 == 0 else -10.0, 0.05)
		tw.tween_property(s, "position:x", 0.0, 0.05)
	show_feedback(s, ex, ok)

func show_feedback(s: Control, ex: Dictionary, ok: bool) -> void:
	var banner := Panel.new()
	banner.add_theme_stylebox_override("panel", style(Color(0.85, 0.98, 0.78) if ok else Color(1.0, 0.88, 0.88), 0))
	s.add_child(place(banner, 0, VH, VW, 168 if portrait else 128))
	create_tween().tween_property(banner, "position:y", VH - (168.0 if portrait else 128.0), 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var praise: Array = ["Świetnie!", "Brawo!", "Dokładnie tak!", "Super robota!", "Jesteś mistrzem!"]
	var title_text: String = praise[randi() % praise.size()] if ok else "Prawie! Poprawna odpowiedź:"
	var t := label(title_text, 30, GREEN_DARK if ok else RED, HORIZONTAL_ALIGNMENT_LEFT)
	banner.add_child(place(t, 40 if portrait else 90, 12, 640 if portrait else 700, 44))
	if not ok:
		var ans_text: String = String(ex["answer"])
		if ex["kind"] == "pairs":
			ans_text = "  •  ".join(PackedStringArray(ex["pairs"].map(func(pr): return pr[1] + " = " + pr[0])))
		elif ex["kind"] == "choose3":
			ans_text = ", ".join(PackedStringArray(ex["heard"].map(func(pr): return pr[1] + " (" + pr[0] + ")")))
		elif ex["kind"] == "yesno":
			ans_text = ex["prompt"] + (" = " + ex["shown"] if ex["answer"] == "yes" else " ≠ " + ex["shown"])
		var ans := label(ans_text, 25, INK, HORIZONTAL_ALIGNMENT_LEFT)
		banner.add_child(place(ans, 40 if portrait else 90, 56, 640 if portrait else 700, 40))
	var next := big_button("DALEJ", GREEN if ok else RED, Color.WHITE, 23)
	banner.add_child(place(next, 200 if portrait else 880, 104 if portrait else 30, 320, 56 if portrait else 62))
	next.pressed.connect(func() -> void:
		ex_index += 1
		if hearts <= 0:
			show_lesson_failed()
		elif ex_index >= exercises.size():
			show_lesson_done()
		else:
			show_exercise())

func confetti(s: Control) -> void:
	var colors: Array = [GREEN, BLUE, YELLOW, PURPLE, RED, ORANGE]
	for i in 90:
		var piece := ColorRect.new()
		piece.color = colors[i % colors.size()]
		piece.size = Vector2(randf_range(7, 13), randf_range(10, 18))
		piece.position = Vector2(randf_range(0, VW), randf_range(-260, -20))
		piece.rotation = randf() * TAU
		piece.mouse_filter = MOUSE_FILTER_IGNORE
		s.add_child(piece)
		var dur: float = randf_range(1.8, 3.2)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(piece, "position:y", VH + 40.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(piece, "position:x", piece.position.x + randf_range(-90, 90), dur)
		tw.tween_property(piece, "rotation", piece.rotation + randf_range(-6, 6), dur)
		tw.chain().tween_callback(piece.queue_free)

func show_lesson_done() -> void:
	var gained: int = correct_count * 10
	xp += gained
	if lesson_index == completed:
		completed = mini(completed + 1, Lessons.lesson_count())
	save_progress()
	var s := new_screen(Color(0.86, 0.98, 0.82), Color(0.98, 1.0, 0.90))
	var owl := OwlView.new()
	owl.mood = "wow"
	owl.jumping = true
	owl.waving = true
	s.add_child(place(owl, 160 if portrait else 440, 90 if portrait else 66, 400, 420))
	pop_in(owl)
	var t := label("Lekcja ukończona!", 48, GREEN_DARK)
	s.add_child(place(t, 40 if portrait else 240, 560 if portrait else 486, 640 if portrait else 800, 64))
	pop_in(t, 0.1)
	var accuracy: int = int(round(100.0 * correct_count / maxi(exercises.size(), 1)))
	var stats := label("+%d XP      •      Trafność: %d%%      •      Serca: ♥ %d" % [gained, accuracy, hearts], 26, INK)
	s.add_child(place(stats, 40 if portrait else 240, 640 if portrait else 552, 640 if portrait else 800, 44))
	pop_in(stats, 0.18)
	var go := big_button("WRÓĆ NA ŚCIEŻKĘ", GREEN, Color.WHITE, 23)
	s.add_child(place(go, 110 if portrait else 440, 730 if portrait else 622, 500 if portrait else 400, 68 if portrait else 62))
	pop_in(go, 0.26)
	go.pressed.connect(func() -> void: show_path())
	confetti(s)

func show_lesson_failed() -> void:
	var s := new_screen(Color(1.0, 0.92, 0.90), Color(1.0, 0.98, 0.94))
	var owl := OwlView.new()
	owl.mood = "sad"
	s.add_child(place(owl, 180 if portrait else 460, 100 if portrait else 80, 360, 400))
	pop_in(owl)
	var t := label("Skończyły się serca!", 44, RED)
	s.add_child(place(t, 40 if portrait else 240, 560 if portrait else 486, 640 if portrait else 800, 60))
	var sub := label("Nie poddawaj się — spróbuj jeszcze raz, na pewno się uda.", 23, GRAY)
	s.add_child(place(sub, 40 if portrait else 240, 640 if portrait else 550, 640 if portrait else 800, 60 if portrait else 40))
	var retry := big_button("SPRÓBUJ PONOWNIE", GREEN, Color.WHITE, 23)
	s.add_child(place(retry, 110 if portrait else 330, 730 if portrait else 622, 500 if portrait else 300, 68 if portrait else 62))
	retry.pressed.connect(func() -> void: start_lesson(lesson_index))
	var back := big_button("ŚCIEŻKA", Color.WHITE, BLUE, 23)
	s.add_child(place(back, 110 if portrait else 660, 820 if portrait else 622, 500 if portrait else 300, 68 if portrait else 62))
	back.pressed.connect(func() -> void: show_path())

# ---------- self-test ----------
func run_self_test() -> void:
	var errors: Array = Lessons.self_test()
	if OB_STEPS != 6:
		errors.append("onboarding powinien miec 6 krokow")
	# Orientacja MUSI byc int 1 (Portrait). String "portrait" jest ignorowany
	# i APK startuje w poziomie (Landscape=0).
	var orient = ProjectSettings.get_setting("display/window/handheld/orientation")
	if typeof(orient) != TYPE_INT or int(orient) != 1:
		errors.append("orientation musi byc int 1 (portrait), jest: %s" % str(orient))
	# Zapis i odczyt postępu (osobny plik testowy).
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "completed", 3)
	cfg.set_value("progress", "xp", 180)
	if cfg.save("user://duelingo-test.cfg") != OK:
		errors.append("nie udalo sie zapisac postepu")
	var cfg2 := ConfigFile.new()
	if cfg2.load("user://duelingo-test.cfg") != OK or int(cfg2.get_value("progress", "completed", 0)) != 3:
		errors.append("nie udalo sie odczytac postepu")
	# Każda lekcja buduje ćwiczenia także z innym ziarnem.
	for i in Lessons.lesson_count():
		if Lessons.build_exercises(i, 999).size() < 5:
			errors.append("lekcja %d pusta dla innego ziarna" % i)
	if errors.is_empty():
		print("DUELINGO SELF-TEST OK: %d lekcji, 3 typy, onboarding %d krokow" % [Lessons.lesson_count(), OB_STEPS])
		get_tree().quit(0)
	else:
		for e in errors:
			push_error("SELF-TEST: " + String(e))
		print("DUELINGO SELF-TEST FAILED: " + ", ".join(PackedStringArray(errors)))
		get_tree().quit(1)

# ---------- słuchanie: pary słów ----------
func make_pairs(s: Control, ex: Dictionary, check: Button) -> void:
	var hint := label("Kliknij słowo po angielsku, potem jego tłumaczenie. Miś przeczyta je na głos.", 20, GRAY, HORIZONTAL_ALIGNMENT_LEFT)
	s.add_child(place(hint, 40 if portrait else 330, 428 if portrait else 168, 640 if portrait else 840, 56 if portrait else 36))
	var en_order: Array = [0, 1, 2]
	en_order.shuffle()
	var pl_order: Array = [0, 1, 2]
	pl_order.shuffle()
	var state := {"picked_en": -1, "matched": 0, "mistakes": 0}
	var en_buttons: Array = []
	var pl_buttons: Array = []
	for row in 3:
		var en_idx: int = en_order[row]
		var en_btn := card_button(ex["pairs"][en_idx][1], 26)
		s.add_child(place(en_btn, 40 if portrait else 380, (520 + row * 112) if portrait else 240 + row * 112, 300 if portrait else 330, 88))
		pop_in(en_btn, 0.06 * row)
		en_buttons.append(en_btn)
		var pl_idx: int = pl_order[row]
		var pl_btn := card_button(ex["pairs"][pl_idx][0], 26)
		s.add_child(place(pl_btn, 380 if portrait else 760, (520 + row * 112) if portrait else 240 + row * 112, 300 if portrait else 330, 88))
		pop_in(pl_btn, 0.06 * row + 0.03)
		pl_buttons.append(pl_btn)
		en_btn.pressed.connect(func() -> void:
			if checked or en_btn.disabled:
				return
			state["picked_en"] = en_idx
			for b in en_buttons:
				set_card_selected(b, b == en_btn)
			speak(ex["pairs"][en_idx][1]))
		pl_btn.pressed.connect(func() -> void:
			if checked or pl_btn.disabled or state["picked_en"] == -1:
				return
			if state["picked_en"] == pl_idx:
				state["matched"] += 1
				for b in en_buttons:
					if b.text == ex["pairs"][pl_idx][1]:
						b.disabled = true
						b.add_theme_stylebox_override("disabled", style(Color(0.85, 0.98, 0.78), 16, GREEN, 3, 4))
						b.add_theme_color_override("font_disabled_color", GREEN_DARK)
				pl_btn.disabled = true
				pl_btn.add_theme_stylebox_override("disabled", style(Color(0.85, 0.98, 0.78), 16, GREEN, 3, 4))
				pl_btn.add_theme_color_override("font_disabled_color", GREEN_DARK)
				state["picked_en"] = -1
				if state["matched"] >= 3:
					selected = "pairs-ok" if state["mistakes"] == 0 else "pairs-bad"
					check.disabled = false
			else:
				state["mistakes"] += 1
				pl_btn.pivot_offset = pl_btn.size * 0.5
				var tw := create_tween()
				for k in 4:
					tw.tween_property(pl_btn, "position:x", pl_btn.position.x + (9.0 if k % 2 == 0 else -9.0), 0.05)
				tw.tween_property(pl_btn, "position:x", 380.0 if portrait else 760.0, 0.05))

# ---------- słuchanie: wybierz 3 słowa ----------
func make_choose3(s: Control, ex: Dictionary, check: Button) -> void:
	var say := big_button("🔊  ODSŁUCHAJ 3 SŁOWA", BLUE, Color.WHITE, 26)
	s.add_child(place(say, 40 if portrait else 330, 442 if portrait else 182, 640 if portrait else 420, 84))
	pop_in(say, 0.05)
	var play_all := func() -> void:
		var words: Array = []
		for pair in ex["heard"]:
			words.append(pair[1])
		speak(". ".join(PackedStringArray(words)) + ".")
	say.pressed.connect(play_all)
	var counter := label("Zaznaczono: 0 / 3", 22, GRAY, HORIZONTAL_ALIGNMENT_LEFT)
	s.add_child(place(counter, 40 if portrait else 790, 540 if portrait else 206, 320, 40))
	var buttons: Array = []
	for i in ex["chips"].size():
		var chip: String = ex["chips"][i]
		var b := card_button(chip, 25)
		var x: float = (40.0 + (i % 2) * 330.0) if portrait else 330.0 + (i % 3) * 282.0
		var y: float = (600.0 + (i / 2) * 112.0) if portrait else 320.0 + (i / 3) * 112.0
		s.add_child(place(b, x, y, 310.0 if portrait else 258.0, 88.0))
		pop_in(b, 0.05 * i)
		buttons.append(b)
		var idx: int = i
		b.pressed.connect(func() -> void:
			if checked:
				return
			if sentence_picked.has(idx):
				sentence_picked.erase(idx)
				set_card_selected(b, false)
			elif sentence_picked.size() < 3:
				sentence_picked.append(idx)
				set_card_selected(b, true)
			counter.text = "Zaznaczono: %d / 3" % sentence_picked.size()
			check.disabled = sentence_picked.size() != 3)
	await get_tree().create_timer(0.55).timeout
	if is_instance_valid(s) and screen == s:
		play_all.call()

# ---------- słuchanie: tak / nie ----------
func make_yesno(s: Control, ex: Dictionary, check: Button) -> void:
	var say := big_button("🔊  ODSŁUCHAJ", BLUE, Color.WHITE, 26)
	s.add_child(place(say, 40 if portrait else 330, 442 if portrait else 182, 640 if portrait else 340, 84))
	pop_in(say, 0.05)
	say.pressed.connect(func() -> void: speak(ex["speak"]))
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", style(Color.WHITE, 20, Color(0.90, 0.90, 0.90), 2, 5))
	s.add_child(place(card, 160 if portrait else 720, 560 if portrait else 182, 400, 84))
	var shown := label("Czy to znaczy:  " + ex["shown"] + " ?", 27, INK)
	card.add_child(place(shown, 10, 20, 380, 46))
	var yes := big_button("✓  TAK", GREEN, Color.WHITE, 27)
	s.add_child(place(yes, 110 if portrait else 330, 700 if portrait else 340, 500 if portrait else 380, 96))
	pop_in(yes, 0.1)
	var no := big_button("✕  NIE", RED, Color.WHITE, 27)
	s.add_child(place(no, 110 if portrait else 740, 820 if portrait else 340, 500 if portrait else 380, 96))
	pop_in(no, 0.16)
	yes.pressed.connect(func() -> void:
		if checked:
			return
		selected = "yes"
		yes.modulate.a = 1.0
		no.modulate.a = 0.45
		check.disabled = false)
	no.pressed.connect(func() -> void:
		if checked:
			return
		selected = "no"
		no.modulate.a = 1.0
		yes.modulate.a = 0.45
		check.disabled = false)
	await get_tree().create_timer(0.55).timeout
	if is_instance_valid(s) and screen == s:
		speak(ex["speak"])

# ---------- rozmowa wideo z misiem ----------
func show_video_exercise(ex: Dictionary) -> void:
	checked = false
	var s := new_screen(Color(0.13, 0.16, 0.24), Color(0.20, 0.24, 0.36))
	lesson_header(s)
	# Ramka wideo z misiem.
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", style(Color(0.55, 0.82, 0.96), 28, Color(1, 1, 1, 0.25), 3))
	s.add_child(place(frame, 40 if portrait else 190, 96, 640 if portrait else 700, 560 if portrait else 452))
	frame.clip_contents = true
	var room := BgView.new()
	room.top_color = Color(0.62, 0.86, 0.98)
	room.bottom_color = Color(0.88, 0.97, 0.86)
	frame.add_child(place(room, 0, 0, 640 if portrait else 700, 560 if portrait else 452))
	var bear := BearView.new()
	bear.waving = ex_index == 0
	bear.talking = true
	frame.add_child(place(bear, 140 if portrait else 170, 70 if portrait else 36, 360, 440 if portrait else 420))
	# Nazwa rozmówcy + kropka LIVE.
	var name_tag := PanelContainer.new()
	name_tag.add_theme_stylebox_override("panel", style(Color(0, 0, 0, 0.45), 12))
	var name_l := label("●  Miś Falstaff", 20, Color.WHITE)
	name_l.custom_minimum_size = Vector2(190, 0)
	name_tag.add_child(name_l)
	frame.add_child(place(name_tag, 22, 18, 220, 42))
	# Mały podgląd siebie (sowa) w rogu, jak na rozmowie wideo.
	var self_frame := Panel.new()
	self_frame.add_theme_stylebox_override("panel", style(Color(1.0, 0.96, 0.82), 18, Color.WHITE, 3))
	self_frame.clip_contents = true
	s.add_child(place(self_frame, 460 if portrait else 920, 420 if portrait else 96, 210, 250))
	var owl := OwlView.new()
	self_frame.add_child(place(owl, 25, 18, 160, 200))
	var you_tag := PanelContainer.new()
	you_tag.add_theme_stylebox_override("panel", style(Color(0, 0, 0, 0.45), 10))
	var you_l := label("Ty (Duo)", 17, Color.WHITE)
	you_l.custom_minimum_size = Vector2(96, 0)
	you_tag.add_child(you_l)
	self_frame.add_child(place(you_tag, 14, 204, 120, 34))
	pop_in(frame)
	pop_in(self_frame, 0.1)

	# Napisy pod wideo: angielski + polskie tłumaczenie.
	var subs := Panel.new()
	subs.add_theme_stylebox_override("panel", style(Color(0, 0, 0, 0.55), 16))
	s.add_child(place(subs, 40 if portrait else 190, 680 if portrait else 560, 640 if portrait else 700, 96 if portrait else 86))
	var sub_en := label(ex["bear_en"], 27, Color.WHITE)
	subs.add_child(place(sub_en, 20, 8, 600 if portrait else 660, 40))
	var sub_pl := label(ex["bear_pl"], 21, Color(1.0, 0.90, 0.55))
	subs.add_child(place(sub_pl, 20, 52 if portrait else 48, 600 if portrait else 660, 36 if portrait else 32))
	pop_in(subs, 0.15)

	# Twoja odpowiedź do powiedzenia.
	var reply_card := Panel.new()
	reply_card.add_theme_stylebox_override("panel", style(Color.WHITE, 18, Color(0.90, 0.90, 0.90), 2, 5))
	s.add_child(place(reply_card, 40 if portrait else 920, 800 if portrait else 368, 640 if portrait else 320, 128))
	var reply_title := label("Powiedz po angielsku:", 19, GRAY)
	reply_card.add_child(place(reply_title, 14, 8, 612 if portrait else 292, 30))
	var reply_en := label(ex["reply_en"], 25, INK)
	reply_card.add_child(place(reply_en, 14, 40, 612 if portrait else 292, 44))
	var reply_pl := label(ex["reply_pl"], 18, GRAY)
	reply_card.add_child(place(reply_pl, 14, 86, 612 if portrait else 292, 32))
	pop_in(reply_card, 0.2)

	# Przycisk „naciśnij i mów”: trzymaj, mów na głos, puść.
	var talk := big_button("🎤  NACIŚNIJ I MÓW", Color(0.96, 0.42, 0.65), Color.WHITE, 22)
	s.add_child(place(talk, 90 if portrait else 920, 960 if portrait else 522, 540 if portrait else 320, 84 if portrait else 76))
	pop_in(talk, 0.25)
	var hint := label("Trzymaj przycisk i powiedz zdanie na głos", 17, Color(0.85, 0.88, 0.95))
	s.add_child(place(hint, 40 if portrait else 900, 1060 if portrait else 604, 640 if portrait else 360, 30))
	var hold := {"start": 0.0, "done": false}
	talk.button_down.connect(func() -> void:
		if hold["done"]:
			return
		hold["start"] = Time.get_ticks_msec() / 1000.0
		talk.text = "🎤  SŁUCHAM… MÓW!"
		owl.mood = "wow"
		var tw := create_tween().set_loops()
		tw.tween_property(talk, "scale", Vector2(1.05, 1.05), 0.22)
		tw.tween_property(talk, "scale", Vector2.ONE, 0.22)
		talk.set_meta("pulse", tw))
	talk.button_up.connect(func() -> void:
		if hold["done"] or hold["start"] == 0.0:
			return
		if talk.has_meta("pulse"):
			(talk.get_meta("pulse") as Tween).kill()
		talk.scale = Vector2.ONE
		var held: float = Time.get_ticks_msec() / 1000.0 - hold["start"]
		hold["start"] = 0.0
		if held < 0.9:
			talk.text = "🎤  NACIŚNIJ I MÓW"
			hint.text = "Za krótko! Trzymaj dłużej i mów całe zdanie."
			owl.mood = "think"
			return
		hold["done"] = true
		checked = true
		correct_count += 1
		talk.text = "✓  ŚWIETNIE POWIEDZIANE!"
		talk.disabled = true
		owl.mood = "wow"
		owl.jumping = true
		bear.waving = true
		bear.talking = false
		# Punkty za wypowiedź + przejście dalej.
		var pts := label("+10 XP", 34, YELLOW)
		s.add_child(place(pts, 280 if portrait else 1010, 880 if portrait else 470, 160, 48))
		var tw2 := create_tween().set_parallel(true)
		tw2.tween_property(pts, "position:y", 810.0 if portrait else 400.0, 0.9)
		tw2.tween_property(pts, "modulate:a", 0.0, 0.9)
		await get_tree().create_timer(1.15).timeout
		if not is_instance_valid(s) or screen != s:
			return
		ex_index += 1
		if ex_index >= exercises.size():
			show_lesson_done()
		else:
			show_exercise())
	# Miś mówi swoją kwestię (napisy już widać), potem przestaje ruszać pyskiem.
	await get_tree().create_timer(0.6).timeout
	if is_instance_valid(s) and screen == s:
		speak(ex["bear_en"])
	await get_tree().create_timer(2.6).timeout
	if is_instance_valid(bear):
		bear.talking = false
		bear.waving = false


# ---------- ui-test: prawdziwe dotkniecia (portrait) ----------
func _find_buttons(node: Node, out: Array) -> void:
	for child in node.get_children():
		if child is Button and child.is_visible_in_tree():
			out.append(child)
		_find_buttons(child, out)

func _button_with_text(text_part: String) -> Button:
	var buttons: Array = []
	_find_buttons(self, buttons)
	for b in buttons:
		if String(b.text).contains(text_part):
			return b
	return null

func _tap(b: Button) -> void:
	var center: Vector2 = b.get_global_rect().get_center()
	for pressed in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.position = center
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await get_tree().process_frame
		await get_tree().process_frame

func run_ui_test() -> void:
	var errors: Array = []
	onboarded = true
	completed = 0
	show_path()
	await get_tree().process_frame
	await get_tree().process_frame
	var node_btn := _button_with_text("1")
	if node_btn == null:
		errors.append("brak kolka lekcji 1 na sciezce")
	else:
		await _tap(node_btn)
		await get_tree().create_timer(0.5).timeout
		var go := _button_with_text("ROZPOCZNIJ")
		if go == null:
			errors.append("po kliknieciu kolka nie ma ROZPOCZNIJ")
		else:
			await _tap(go)
			await get_tree().create_timer(0.5).timeout
			if exercises.is_empty():
				errors.append("lekcja sie nie zaczela")
			else:
				var ex: Dictionary = exercises[ex_index]
				var opt_btn: Button = null
				var buttons: Array = []
				_find_buttons(self, buttons)
				for b in buttons:
					if ex.has("options") and ex["options"].has(b.text):
						opt_btn = b
						break
				if opt_btn == null:
					errors.append("brak przyciskow odpowiedzi")
				else:
					await _tap(opt_btn)
					await get_tree().create_timer(0.3).timeout
					if selected == "":
						errors.append("dotkniecie odpowiedzi nie zaznaczylo jej")
					var check := _button_with_text("SPRAWDŹ")
					if check == null or check.disabled:
						errors.append("SPRAWDZ nadal zablokowany po wyborze")
					else:
						await _tap(check)
						await get_tree().create_timer(0.6).timeout
						if not checked:
							errors.append("SPRAWDZ nie sprawdzil odpowiedzi")
						var next := _button_with_text("DALEJ")
						if next == null:
							errors.append("brak DALEJ po sprawdzeniu")
						else:
							await _tap(next)
							await get_tree().create_timer(0.5).timeout
							if ex_index != 1:
								errors.append("DALEJ nie przeszedl do nastepnego cwiczenia")
	if errors.is_empty():
		print("DUELINGO UI-TEST OK: portrait=%s sciezka->popup->lekcja->odpowiedz->sprawdz->dalej" % str(portrait))
		get_tree().quit(0)
	else:
		print("DUELINGO UI-TEST FAILED: " + ", ".join(PackedStringArray(errors)))
		get_tree().quit(1)
