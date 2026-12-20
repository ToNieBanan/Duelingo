class_name Lessons
extends RefCounted

# Dane lekcji Duelingo. Trzy typy lekcji:
#  "normal"    — normalna lekcja (wybierz tłumaczenie + układanie zdania)
#  "video"     — rozmowa wideo z misiem Falstaffem (naciśnij i mów)
#  "listening" — słuchanie (słuchawki, miś przy mikrofonie, pary słów,
#                wybierz 3 słowa, tak/nie)
const TYPE_NAMES := {
	"normal": "Lekcja normalna",
	"video": "Rozmowa wideo z misiem",
	"listening": "Słuchanie",
}

const LESSONS := [
	{
		"title": "Powitania", "topic": "Pierwsze słowa po angielsku", "type": "normal",
		"vocab": [["cześć", "hello"], ["dziękuję", "thank you"], ["proszę", "please"],
			["do widzenia", "goodbye"], ["tak", "yes"], ["nie", "no"],
			["przepraszam", "sorry"], ["rano", "morning"]],
		"sentences": [["Jestem szczęśliwy", "I am happy"], ["Cześć, jestem Duo", "Hello, I am Duo"]],
	},
	{
		"title": "Rozmowa z Falstaffem", "topic": "Przywitaj się z misiem na wideo", "type": "video",
		"vocab": [], "sentences": [],
		"chat": [
			["Hello! I am Falstaff the bear.", "Cześć! Jestem miś Falstaff.", "Hello, Falstaff!", "Cześć, Falstaff!"],
			["What is your name?", "Jak masz na imię?", "My name is Duo.", "Mam na imię Duo."],
			["How are you today?", "Jak się dziś masz?", "I am happy, thank you!", "Jestem szczęśliwy, dziękuję!"],
			["Do you like bananas?", "Czy lubisz banany?", "Yes, I like bananas!", "Tak, lubię banany!"],
			["Great! See you soon!", "Świetnie! Do zobaczenia wkrótce!", "Goodbye, Falstaff!", "Do widzenia, Falstaff!"],
		],
	},
	{
		"title": "Zwierzęta", "topic": "Słuchawki na uszy — słuchamy zwierząt", "type": "listening",
		"vocab": [["kot", "cat"], ["pies", "dog"], ["ptak", "bird"], ["ryba", "fish"],
			["koń", "horse"], ["krowa", "cow"], ["mysz", "mouse"], ["żaba", "frog"]],
		"sentences": [],
	},
	{
		"title": "Jedzenie", "topic": "Smaczne słówka", "type": "normal",
		"vocab": [["jabłko", "apple"], ["chleb", "bread"], ["mleko", "milk"], ["ser", "cheese"],
			["jajko", "egg"], ["woda", "water"], ["ciasto", "cake"], ["banan", "banana"]],
		"sentences": [["Lubię jabłka", "I like apples"], ["Banan jest żółty", "The banana is yellow"]],
	},
	{
		"title": "Falstaff w kawiarni", "topic": "Zamów coś pysznego na wideo", "type": "video",
		"vocab": [], "sentences": [],
		"chat": [
			["Welcome to my cafe!", "Witaj w mojej kawiarni!", "Hello! I am hungry.", "Cześć! Jestem głodny."],
			["Do you want cake or bread?", "Chcesz ciasto czy chleb?", "I want cake, please.", "Poproszę ciasto."],
			["And to drink? Milk or water?", "A do picia? Mleko czy woda?", "Milk, please.", "Poproszę mleko."],
			["Here you are. Enjoy!", "Proszę bardzo. Smacznego!", "Thank you very much!", "Dziękuję bardzo!"],
			["You are welcome. Bye!", "Nie ma za co. Pa!", "Goodbye!", "Do widzenia!"],
		],
	},
	{
		"title": "Kolory", "topic": "Słuchawki na uszy — słuchamy kolorów", "type": "listening",
		"vocab": [["czerwony", "red"], ["niebieski", "blue"], ["zielony", "green"], ["żółty", "yellow"],
			["czarny", "black"], ["biały", "white"], ["różowy", "pink"], ["pomarańczowy", "orange"]],
		"sentences": [],
	},
	{
		"title": "Rodzina", "topic": "Bliskie osoby", "type": "normal",
		"vocab": [["mama", "mother"], ["tata", "father"], ["siostra", "sister"], ["brat", "brother"],
			["babcia", "grandmother"], ["dziadek", "grandfather"], ["dziecko", "child"], ["rodzina", "family"]],
		"sentences": [["Moja siostra czyta książkę", "My sister reads a book"], ["Lubimy naszą rodzinę", "We like our family"]],
	},
	{
		"title": "Falstaff w szkole", "topic": "Porozmawiaj z misiem o szkole", "type": "video",
		"vocab": [], "sentences": [],
		"chat": [
			["Hi! Do you go to school?", "Cześć! Czy chodzisz do szkoły?", "Yes, I go to school.", "Tak, chodzę do szkoły."],
			["What is in your backpack?", "Co masz w plecaku?", "I have a book and a pencil.", "Mam książkę i ołówek."],
			["Do you like your teacher?", "Czy lubisz swojego nauczyciela?", "Yes, my teacher is nice.", "Tak, mój nauczyciel jest miły."],
			["What do you draw?", "Co rysujesz?", "I draw a cat and a banana.", "Rysuję kota i banana."],
			["Super! Good luck at school!", "Super! Powodzenia w szkole!", "Thank you! See you!", "Dziękuję! Do zobaczenia!"],
		],
	},
	{
		"title": "Szkoła", "topic": "Słuchawki na uszy — słuchamy szkoły", "type": "listening",
		"vocab": [["książka", "book"], ["szkoła", "school"], ["nauczyciel", "teacher"], ["ołówek", "pencil"],
			["plecak", "backpack"], ["zeszyt", "notebook"], ["ławka", "desk"], ["tablica", "board"]],
		"sentences": [],
	},
]

static func lesson_count() -> int:
	return LESSONS.size()

static func get_lesson(index: int) -> Dictionary:
	return LESSONS[clampi(index, 0, LESSONS.size() - 1)]

static func _shuffled(rng: RandomNumberGenerator, arr: Array) -> Array:
	var out := arr.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = out[i]
		out[i] = out[j]
		out[j] = tmp
	return out

static func _choice_exercise(rng: RandomNumberGenerator, vocab: Array, pair: Array, kind: String, flip: bool) -> Dictionary:
	var others: Array = []
	for other in vocab:
		if other != pair:
			others.append(other)
	others = _shuffled(rng, others)
	if kind == "listening" or flip:
		# Słyszysz / widzisz angielskie, wybierasz polskie.
		var options: Array = [pair[0], others[0][0], others[1][0], others[2][0]]
		return {"kind": kind, "prompt": pair[1], "answer": pair[0],
			"options": _shuffled(rng, options), "speak": pair[1],
			"question": "Co to znaczy po polsku?"}
	var options2: Array = [pair[1], others[0][1], others[1][1], others[2][1]]
	return {"kind": kind, "prompt": pair[0], "answer": pair[1],
		"options": _shuffled(rng, options2), "speak": pair[1],
		"question": "Jak to jest po angielsku?"}

static func _sentence_exercise(rng: RandomNumberGenerator, s: Array) -> Dictionary:
	var words: Array = String(s[1]).split(" ")
	var tiles: Array = words.duplicate()
	for extra in ["banana", "quickly", "purple", "yesterday", "under"]:
		if tiles.size() >= words.size() + 2:
			break
		if not words.has(extra):
			tiles.append(extra)
	return {"kind": "sentence", "prompt": s[0], "answer": s[1],
		"words": words, "tiles": _shuffled(rng, tiles), "speak": s[1]}

# Buduje listę ćwiczeń lekcji zależnie od jej typu.
static func build_exercises(index: int, seed_value: int = 12345) -> Array:
	var lesson: Dictionary = get_lesson(index)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + index * 977
	var exercises: Array = []
	match lesson["type"]:
		"video":
			for line in lesson["chat"]:
				exercises.append({
					"kind": "video",
					"bear_en": line[0], "bear_pl": line[1],
					"reply_en": line[2], "reply_pl": line[3],
					"answer": line[2], "speak": line[0],
				})
		"listening":
			var vocab: Array = lesson["vocab"]
			var order: Array = _shuffled(rng, range(vocab.size()))
			# 1) Zwykłe słuchanie: posłuchaj i wybierz tłumaczenie (2x).
			for n in 2:
				exercises.append(_choice_exercise(rng, vocab, vocab[order[n]], "listening", true))
			# 2) Pary słów: połącz angielskie z polskimi (3 pary).
			var pairs: Array = []
			for n in range(2, 5):
				pairs.append(vocab[order[n]])
			exercises.append({"kind": "pairs", "pairs": pairs, "answer": "pairs", "speak": pairs[0][1]})
			# 3) Wybierz 3 słowa: usłyszysz 3 słowa, zaznacz je spośród 6.
			var heard: Array = []
			for n in range(5, 8):
				heard.append(vocab[order[n]])
			var chips: Array = []
			for p in heard:
				chips.append(p[0])
			var rest: Array = []
			for n in range(0, 5):
				rest.append(vocab[order[n]][0])
			rest = _shuffled(rng, rest)
			for n in 3:
				chips.append(rest[n])
			exercises.append({
				"kind": "choose3", "heard": heard, "chips": _shuffled(rng, chips),
				"answer": "choose3", "speak": heard[0][1],
			})
			# 4) Tak / Nie: czy tłumaczenie jest poprawne? (2x, jedno tak, jedno nie)
			var yes_pair: Array = vocab[order[0]]
			exercises.append({
				"kind": "yesno", "prompt": yes_pair[1], "shown": yes_pair[0],
				"answer": "yes", "speak": yes_pair[1],
			})
			var no_pair: Array = vocab[order[1]]
			var wrong: Array = vocab[order[3]]
			exercises.append({
				"kind": "yesno", "prompt": no_pair[1], "shown": wrong[0],
				"answer": "no", "speak": no_pair[1],
			})
			exercises = _shuffled(rng, exercises)
			# Pary i wybierz-3 nie na sam początek — najpierw rozgrzewka.
			if exercises[0]["kind"] in ["pairs", "choose3"]:
				for i in exercises.size():
					if exercises[i]["kind"] == "listening":
						var tmp = exercises[0]
						exercises[0] = exercises[i]
						exercises[i] = tmp
						break
		_:  # normal
			var vocab2: Array = lesson["vocab"]
			var order2: Array = _shuffled(rng, range(vocab2.size()))
			for n in 4:
				exercises.append(_choice_exercise(rng, vocab2, vocab2[order2[n]], "normal", n % 2 == 1))
			for s in lesson["sentences"]:
				exercises.append(_sentence_exercise(rng, s))
			# Jedno zdanie w środku, drugie na końcu.
			if exercises.size() == 6:
				var tmp2 = exercises[2]
				exercises[2] = exercises[4]
				exercises[4] = tmp2
	return exercises

static func self_test() -> Array:
	var errors: Array = []
	if LESSONS.size() < 6:
		errors.append("za malo lekcji")
	var types_seen := {}
	for i in LESSONS.size():
		var lesson: Dictionary = LESSONS[i]
		types_seen[lesson["type"]] = true
		if not TYPE_NAMES.has(lesson["type"]):
			errors.append("nieznany typ lekcji %d" % i)
		var exercises := build_exercises(i)
		if exercises.size() < 5:
			errors.append("lekcja %d ma za malo cwiczen" % i)
		var kinds := {}
		for ex in exercises:
			kinds[ex["kind"]] = true
			match ex["kind"]:
				"sentence":
					for w in ex["words"]:
						if not ex["tiles"].has(w):
							errors.append("brak klocka %s w lekcji %d" % [w, i])
				"normal", "listening":
					if ex["options"].size() != 4 or not ex["options"].has(ex["answer"]):
						errors.append("zle opcje w lekcji %d" % i)
				"video":
					if String(ex["bear_en"]).is_empty() or String(ex["reply_en"]).is_empty():
						errors.append("pusta rozmowa w lekcji %d" % i)
				"pairs":
					if ex["pairs"].size() != 3:
						errors.append("pary slow musza byc 3 w lekcji %d" % i)
				"choose3":
					if ex["heard"].size() != 3 or ex["chips"].size() != 6:
						errors.append("wybierz 3 slowa: zle dane w lekcji %d" % i)
					for p in ex["heard"]:
						if not ex["chips"].has(p[0]):
							errors.append("uslyszane slowo poza klockami w lekcji %d" % i)
				"yesno":
					if ex["answer"] not in ["yes", "no"]:
						errors.append("tak/nie bez odpowiedzi w lekcji %d" % i)
		if lesson["type"] == "listening":
			for k in ["listening", "pairs", "choose3", "yesno"]:
				if not kinds.has(k):
					errors.append("lekcja sluchania %d bez cwiczenia %s" % [i, k])
		if lesson["type"] == "video" and not kinds.has("video"):
			errors.append("lekcja wideo %d bez rozmowy" % i)
		if lesson["type"] == "normal" and not kinds.has("sentence"):
			errors.append("lekcja normalna %d bez ukladania zdania" % i)
	for t in ["normal", "video", "listening"]:
		if not types_seen.has(t):
			errors.append("brak typu lekcji: " + t)
	return errors
