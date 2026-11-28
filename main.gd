extends Control

const BG := Color("1e1b4b")
const BG2 := Color("0f172a")
const PANEL := Color("312e81")
const GOLD := Color("fbbf24")
const GREEN := Color("4ade80")
const RED := Color("f87171")
const BTN_OK := Color("16a34a")
const BTN_BAD := Color("dc2626")
const GRAY := Color("475569")
const ROUND_SIZE := 10
const CATS := ["الكل", "جغرافيا", "علوم", "تاريخ", "رياضة", "تكنولوجيا", "فن وأدب", "رياضيات", "عامة"]
const CAT_COL := {"الكل": "4f46e5", "جغرافيا": "0d9488", "علوم": "2563eb", "تاريخ": "b45309", "رياضة": "16a34a", "تكنولوجيا": "7c3aed", "فن وأدب": "db2777", "رياضيات": "ca8a04", "عامة": "475569"}
const MODE_NAMES := {"culture": "ثقافة", "speed": "سرعة", "tf": "صح/غلط", "word": "كلمات"}
const ITEMS := {"fifty": ["50/50", 15], "time": ["وقت إضافي +5 ثواني", 10], "skip": ["تخطي سؤال", 20], "life": ["روح زيادة (تبدأ بـ4 أرواح)", 25], "x2": ["مضاعف نقاط x2 لجولة", 30]}
const SHORT := {"fifty": "50/50", "time": "+5 ث", "skip": "تخطي"}
const THEMES := {"default": ["الأساسي", "1e1b4b", "0f172a", 0, ""], "sea": ["بحر", "0c4a6e", "082f49", 60, "res://bg/sea.png"], "sunset": ["غروب", "7c2d12", "431407", 60, "res://bg/sunset.png"], "forest": ["غابة", "14532d", "052e16", 60, "res://bg/forest.png"], "night": ["ليلي", "27272a", "000000", 80, "res://bg/night.png"]}
const CHEERS := ["برافو", "أحسنت", "جيد", "ممتاز", "عاش"]
const BTNS := {"default": ["الأساسي", "4338ca", 0], "sky": ["سماوي", "0369a1", 30], "violet": ["بنفسجي", "7c3aed", 30], "gold": ["ذهبي", "a16207", 30], "slate": ["رمادي", "334155", 30]}
const TITLES := [["مبتدئ", 0], ["ذكي", 50], ["عبقري", 120], ["أسطورة", 300]]
const PNAMES := ["لاعب 1", "لاعب 2", "لاعب 3", "لاعب 4"]
const PCOLS := [Color("60a5fa"), Color("f472b6"), Color("4ade80"), Color("fbbf24")]
const OWN := {"theme": "themes", "btn": "btns", "title": "titles"}

var content: VBoxContainer
var host: Control
var grad: Gradient
var grad_tex: GradientTexture2D
var bg_rect: TextureRect
var dim: ColorRect
var tts_voice := ""
var max_lives := 3
var letter_btns: Array = []
var player: AudioStreamPlayer
var questions: Array = []
var tf: Array = []
var words: Array = []
var sv: Dictionary = {}
var mode := ""
var cat := ""
var score := 0
var lives := 3
var streak := 0
var mult := 1
var correct_count := 0
var round_idx := 0
var round_items: Array = []
var answered := false
var in_quiz := false
var time_left := 0.0
var timer_label: Label
var correct_btn: Button
var opt_btns: Array = []
var cur_word := ""
var picked := ""
var ans_label: Label
var shop_sc: ScrollContainer
var shop_scroll := 0
var shop_msg := ""
var mp := false
var mp_n := 2
var mp_cur := 0
var mp_scores: Array = []
var mp_ready := false
var mp_turn_open := false
var score_before := 0


func _ready() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	randomize()
	var f := FileAccess.open("res://data.json", FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	questions = d["questions"]
	tf = d["tf"]
	words = d["words"]
	load_save()
	player = AudioStreamPlayer.new()
	add_child(player)
	var vs := DisplayServer.tts_get_voices_for_language("ar")
	if vs.size() > 0:
		tts_voice = vs[0]
	grad = Gradient.new()
	grad_tex = GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.fill_from = Vector2(0.5, 0.0)
	grad_tex.fill_to = Vector2(0.5, 1.0)
	bg_rect = TextureRect.new()
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg_rect)
	dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.38)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	apply_theme()
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 40)
	add_child(m)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 24)
	m.add_child(content)
	host = content
	show_menu()


# ---------- الحفظ ----------
func default_save() -> Dictionary:
	return {"best": {}, "coins": 0, "inv": {}, "themes": ["default"], "theme": "default", "btns": ["default"], "btn": "default", "titles": ["مبتدئ"], "title": "مبتدئ", "xp": 0, "level": 1}


func load_save() -> void:
	sv = default_save()
	if FileAccess.file_exists("user://save.json"):
		var f := FileAccess.open("user://save.json", FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			for k in d:
				sv[k] = d[k]
	for k in ITEMS:
		if not sv["inv"].has(k):
			sv["inv"][k] = 0


func save_sv() -> void:
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(sv))


func coins() -> int:
	return int(sv["coins"])


func inv(k: String) -> int:
	return int(sv["inv"].get(k, 0))


func apply_theme() -> void:
	var t: Array = THEMES[sv["theme"]]
	var img: String = t[4]
	if img != "" and ResourceLoader.exists(img):
		bg_rect.texture = load(img)
		dim.visible = true
	else:
		grad.colors = PackedColorArray([Color(t[1]), Color(t[2])])
		bg_rect.texture = grad_tex
		dim.visible = false


func btn_color() -> Color:
	return Color(BTNS[sv["btn"]][1])


# ---------- الصوت والتأثيرات ----------
func make_tone(freq: float, dur: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var env := 1.0 - float(i) / n
		var v := int(sin(TAU * freq * i / rate) * 12000.0 * env)
		data.encode_s16(i * 2, v)
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	return s


func sfx(freq: float, dur: float) -> void:
	player.stream = make_tone(freq, dur)
	player.play()


func make_seq(freqs: Array, dur: float) -> AudioStreamWAV:
	var rate := 22050
	var per := int(rate * dur)
	var data := PackedByteArray()
	data.resize(per * freqs.size() * 2)
	for k in freqs.size():
		for i in per:
			var env := 1.0 - float(i) / per
			var v := int(sin(TAU * float(freqs[k]) * i / rate) * 11000.0 * env)
			data.encode_s16((k * per + i) * 2, v)
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	return s


func make_buzz() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.4)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var env := 1.0 - float(i) / n
		var sq := 1.0 if sin(TAU * 80.0 * t) > 0.0 else -1.0
		var am := 0.6 + 0.4 * sin(TAU * 28.0 * t)
		var v := int((sq * 0.6 + randf_range(-0.4, 0.4)) * 11000.0 * env * am)
		data.encode_s16(i * 2, v)
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	return s


func sfx_ok() -> void:
	player.stream = make_seq([784.0, 988.0, 1175.0], 0.1)
	player.play()


func sfx_bad() -> void:
	player.stream = make_buzz()
	player.play()
	Input.vibrate_handheld(250)


func cheer() -> void:
	if tts_voice == "":
		return
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(CHEERS.pick_random(), tts_voice)


func ic(n: String) -> Texture2D:
	var p := "res://icons/%s.png" % n
	return load(p) if ResourceLoader.exists(p) else null


func icon_label(icon: String, t: String, fs: int = 40, col: Color = Color.WHITE) -> void:
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 10)
	host.add_child(hb)
	var tr := TextureRect.new()
	tr.texture = ic(icon)
	tr.custom_minimum_size = Vector2(fs + 8, fs + 8)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(tr)
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	hb.add_child(l)


func icons_row(on: String, off: String, count: int, total: int, sz: int) -> void:
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 8)
	host.add_child(hb)
	for i in total:
		var tr := TextureRect.new()
		tr.texture = ic(on if i < count else off)
		tr.custom_minimum_size = Vector2(sz, sz)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(tr)


func lvl_need(l: int) -> int:
	return 100 + 40 * (l - 1)


func add_xp(n: int) -> Array:
	sv["xp"] = int(sv["xp"]) + n
	var ups := []
	while int(sv["xp"]) >= lvl_need(int(sv["level"])):
		sv["xp"] = int(sv["xp"]) - lvl_need(int(sv["level"]))
		sv["level"] = int(sv["level"]) + 1
		var reward := 20 + 5 * int(sv["level"])
		sv["coins"] = coins() + reward
		ups.append([int(sv["level"]), reward])
	return ups


func level_bar() -> void:
	var l := int(sv["level"])
	var need := lvl_need(l)
	lbl("المستوى %d   (%d / %d XP)" % [l, int(sv["xp"]), need], 30, Color("c4b5fd"))
	var pb := ProgressBar.new()
	pb.max_value = need
	pb.value = int(sv["xp"])
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 26)
	pb.add_theme_stylebox_override("background", sbox(BG2, 13, false))
	pb.add_theme_stylebox_override("fill", sbox(Color("a78bfa"), 13, false))
	host.add_child(pb)


func pick_balanced(arr: Array, n: int) -> Array:
	var groups := {}
	for q in arr:
		var c: String = q.get("cat", "")
		if not groups.has(c):
			groups[c] = []
		groups[c].append(q)
	for k in groups:
		groups[k].shuffle()
	var keys := groups.keys()
	var out := []
	var guard := 0
	while out.size() < n and guard < 600:
		guard += 1
		var k = keys.pick_random()
		if groups[k].size() > 0:
			out.append(groups[k].pop_back())
	return out


func pop(b: Button, good: bool) -> void:
	if b == null:
		return
	b.pivot_offset = b.size / 2
	var t := create_tween()
	if good:
		t.tween_property(b, "scale", Vector2(1.06, 1.06), 0.1)
		t.tween_property(b, "scale", Vector2.ONE, 0.1)
	else:
		t.tween_property(b, "rotation", 0.04, 0.05)
		t.tween_property(b, "rotation", -0.04, 0.1)
		t.tween_property(b, "rotation", 0.0, 0.05)


# ---------- أدوات الواجهة ----------
func clear() -> void:
	for c in content.get_children():
		c.queue_free()
	content.add_theme_constant_override("separation", 24)
	host = content
	content.modulate.a = 0.0
	create_tween().tween_property(content, "modulate:a", 1.0, 0.25)


func sbox(col: Color, radius: int = 24, shadow: bool = true) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	if shadow:
		s.shadow_color = Color(0, 0, 0, 0.35)
		s.shadow_size = 6
		s.shadow_offset = Vector2(0, 4)
	return s


func skin(b: Button, col: Color) -> void:
	b.add_theme_stylebox_override("normal", sbox(col))
	b.add_theme_stylebox_override("hover", sbox(col.lightened(0.12)))
	b.add_theme_stylebox_override("pressed", sbox(col.darkened(0.15)))
	b.add_theme_stylebox_override("disabled", sbox(col.darkened(0.5)))
	b.add_theme_stylebox_override("focus", sbox(col, 24, false))
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(n, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.4))


func spacer(h: int) -> void:
	var s := Control.new()
	s.custom_minimum_size = Vector2(0, h)
	host.add_child(s)


func lbl(t: String, fs: int = 40, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.add_child(l)
	return l


func card(t: String, fs: int = 46) -> Label:
	var p := PanelContainer.new()
	var st := sbox(PANEL, 32)
	st.content_margin_top = 36
	st.content_margin_bottom = 36
	p.add_theme_stylebox_override("panel", st)
	host.add_child(p)
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", fs)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	return l


func btn(t: String, cb: Callable = Callable(), col: Color = Color(0, 0, 0, 0), h: int = 110) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_font_size_override("font_size", 38 if h >= 100 else 30)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skin(b, col if col.a > 0.0 else btn_color())
	if cb.is_valid():
		b.pressed.connect(cb)
	host.add_child(b)
	return b


func pick(arr: Array, n: int) -> Array:
	var a := arr.duplicate()
	a.shuffle()
	return a.slice(0, min(n, a.size()))


func header(kind: String) -> void:
	if mp:
		mp_header(kind)
		return
	var extra := ""
	if mult > 1:
		extra += "   |   x%d" % mult
	if streak >= 2:
		extra += "   |   سلسلة x%d" % streak
	lbl("%s %d من %d   |   النقاط: %d%s" % [kind, round_idx + 1, round_items.size(), score, extra], 28, GOLD)
	if mode != "word":
		icons_row("heart", "heart_off", lives, max_lives, 44)
	var pb := ProgressBar.new()
	pb.max_value = round_items.size()
	pb.value = round_idx
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 16)
	pb.add_theme_stylebox_override("background", sbox(BG2, 8, false))
	pb.add_theme_stylebox_override("fill", sbox(GOLD, 8, false))
	host.add_child(pb)


# ---------- القائمة ----------
func show_menu() -> void:
	in_quiz = false
	mp = false
	clear()
	spacer(30)
	var t := lbl("تحدي الأذكياء", 84, GOLD)
	t.add_theme_color_override("font_outline_color", Color("78350f"))
	t.add_theme_constant_override("outline_size", 10)
	lbl("اللقب: %s" % sv["title"], 32, GREEN)
	icon_label("coin", "%d" % coins(), 40, GOLD)
	level_bar()
	var parts := []
	for k in MODE_NAMES:
		parts.append("%s %d" % [MODE_NAMES[k], int(sv["best"].get(k, 0))])
	lbl("أعلى نتيجة:  " + "  |  ".join(PackedStringArray(parts)), 24)
	spacer(10)
	content.add_theme_constant_override("separation", 14)
	btn("ثقافة عامة", show_cats.bind("culture"), Color("4f46e5"), 100)
	btn("تحدي السرعة", show_cats.bind("speed"), Color("db2777"), 100)
	btn("صح أو غلط", start.bind("tf"), Color("0d9488"), 100)
	btn("كلمة الليلة", start.bind("word"), Color("d97706"), 100)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	host.add_child(row)
	for it in [["العب مع صحابك", show_mp_setup, "be185d"], ["المتجر", show_shop, "a16207"]]:
		var b := Button.new()
		b.text = it[0]
		b.custom_minimum_size = Vector2(0, 100)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 34)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		skin(b, Color(it[2]))
		b.pressed.connect(it[1])
		row.add_child(b)


func show_cats(m: String) -> void:
	clear()
	spacer(60)
	lbl("اختار القسم", 70, GOLD)
	spacer(20)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 20)
	g.add_theme_constant_override("v_separation", 20)
	host.add_child(g)
	for c in CATS:
		var b := Button.new()
		b.text = c
		b.custom_minimum_size = Vector2(0, 100)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 36)
		skin(b, Color(CAT_COL[c]))
		b.pressed.connect(start.bind(m, c))
		g.add_child(b)
	spacer(20)
	btn("رجوع", show_menu, GRAY)


func start(m: String, c: String = "") -> void:
	mode = m
	cat = c
	score = 0
	round_idx = 0
	lives = 3
	streak = 0
	mult = 1
	correct_count = 0
	mp_scores = []
	for i in mp_n:
		mp_scores.append(0)
	mp_ready = false
	mp_turn_open = false
	if mp:
		lives = 99
	if not mp and m != "word" and inv("life") > 0:
		lives = 4
		sv["inv"]["life"] = inv("life") - 1
	if not mp and inv("x2") > 0:
		mult = 2
		sv["inv"]["x2"] = inv("x2") - 1
	max_lives = lives
	save_sv()
	if m == "word":
		round_items = pick(words, mp_n * 3 if mp else 5)
		show_word()
	elif m == "tf":
		round_items = mp_trim(pick_balanced(tf, mp_n * 10 if mp else ROUND_SIZE))
		show_tf()
	else:
		var pool: Array = questions
		if c != "" and c != "الكل":
			pool = questions.filter(func(q): return q.get("cat", "") == c)
		round_items = mp_trim(pick_balanced(pool, mp_n * 10 if mp else ROUND_SIZE))
		show_question()


# ---------- المساعدات أثناء اللعب ----------
func power_row(kinds: Array) -> void:
	if mp:
		return
	spacer(10)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	host.add_child(hb)
	for k in kinds:
		var b := Button.new()
		b.text = "%s ×%d" % [SHORT[k], inv(k)]
		b.custom_minimum_size = Vector2(0, 80)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 28)
		skin(b, Color("0f766e"))
		b.icon = ic(k)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 44)
		b.disabled = inv(k) <= 0
		b.pressed.connect(use_item.bind(k, b))
		hb.add_child(b)


func use_item(k: String, b: Button) -> void:
	if answered or inv(k) <= 0:
		return
	sv["inv"][k] = inv(k) - 1
	save_sv()
	b.disabled = true
	sfx(660.0, 0.1)
	if k == "fifty":
		var wr: Array = opt_btns.filter(func(x): return x != correct_btn)
		wr.shuffle()
		for i in 2:
			wr[i].disabled = true
			wr[i].modulate.a = 0.25
	elif k == "time":
		time_left += 5.0
	elif k == "skip":
		answered = true
		round_idx += 1
		advance()


# ---------- ثقافة + سرعة ----------
func show_question() -> void:
	mp_commit()
	if round_idx >= round_items.size():
		show_result()
		return
	if mp and not mp_ready:
		mp_banner(show_question)
		return
	mp_ready = false
	clear()
	answered = false
	in_quiz = true
	timer_label = null
	opt_btns = []
	var q: Dictionary = round_items[round_idx]
	header("السؤال")
	if mode == "speed":
		time_left = 10.0
		timer_label = lbl("10", 64, GOLD)
	spacer(10)
	card(q["q"], 46)
	spacer(10)
	var correct_text: String = q["options"][q["answer"]]
	var opts: Array = q["options"].duplicate()
	opts.shuffle()
	for o in opts:
		var b := btn(o)
		b.pressed.connect(answer.bind(b, o == correct_text))
		opt_btns.append(b)
		if o == correct_text:
			correct_btn = b
	if mode == "speed":
		power_row(["fifty", "time", "skip"])
	else:
		power_row(["fifty", "skip"])


# ---------- صح أو غلط (5 ثواني) ----------
func show_tf() -> void:
	mp_commit()
	if round_idx >= round_items.size():
		show_result()
		return
	if mp and not mp_ready:
		mp_banner(show_tf)
		return
	mp_ready = false
	clear()
	answered = false
	in_quiz = true
	opt_btns = []
	time_left = 5.0
	var s: Dictionary = round_items[round_idx]
	header("السؤال")
	timer_label = lbl("5", 64, GOLD)
	lbl("صح أو غلط؟", 40, GOLD)
	card(s["s"], 50)
	spacer(20)
	var bt := btn("صح", Callable(), Color("0d9488"))
	var bf := btn("غلط", Callable(), Color("db2777"))
	var truth: bool = s["a"]
	correct_btn = bt if truth else bf
	bt.pressed.connect(answer.bind(bt, truth))
	bf.pressed.connect(answer.bind(bf, not truth))
	power_row(["time", "skip"])


func answer(b: Button, correct: bool) -> void:
	if answered:
		return
	answered = true
	skin(correct_btn, BTN_OK)
	if correct:
		streak += 1
		correct_count += 1
		score += (10 + mini(streak - 1, 5) * 2) * mult
		sfx_ok()
		cheer()
		pop(correct_btn, true)
	else:
		lives -= 1
		streak = 0
		sfx_bad()
		if b:
			skin(b, BTN_BAD)
			pop(b, false)
	await get_tree().create_timer(1.0).timeout
	round_idx += 1
	advance()


func advance() -> void:
	if lives <= 0:
		show_result()
	elif mode == "tf":
		show_tf()
	else:
		show_question()


func _process(delta: float) -> void:
	if in_quiz and (mode == "speed" or mode == "tf" or mode == "word") and not answered and timer_label:
		time_left -= delta
		timer_label.text = str(ceili(max(time_left, 0.0)))
		timer_label.add_theme_color_override("font_color", RED if time_left < (2.5 if mode == "tf" else 4.0) else GOLD)
		if time_left <= 0.0:
			if mode == "word":
				word_timeout()
			else:
				answer(null, false)


# ---------- كلمة الليلة ----------
func show_word() -> void:
	mp_commit()
	if round_idx >= round_items.size():
		show_result()
		return
	if mp and not mp_ready:
		mp_banner(show_word)
		return
	mp_ready = false
	clear()
	answered = false
	in_quiz = true
	time_left = 20.0
	letter_btns = []
	picked = ""
	var w: Dictionary = round_items[round_idx]
	cur_word = w["w"]
	header("الكلمة")
	timer_label = lbl("20", 56, GOLD)
	card("تلميح: %s\nعدد الحروف: %d" % [w["hint"], cur_word.length()], 38)
	ans_label = lbl("_", 80, GOLD)
	spacer(20)
	var sh: Array = Array(cur_word.split(""))
	for i in 10:
		sh.shuffle()
		if "".join(PackedStringArray(sh)) != cur_word:
			break
	var fc := HFlowContainer.new()
	fc.alignment = FlowContainer.ALIGNMENT_CENTER
	fc.add_theme_constant_override("h_separation", 16)
	fc.add_theme_constant_override("v_separation", 16)
	host.add_child(fc)
	for ch in sh:
		var b := Button.new()
		b.text = ch
		b.custom_minimum_size = Vector2(110, 110)
		b.add_theme_font_size_override("font_size", 48)
		skin(b, Color("7c3aed"))
		b.pressed.connect(pick_letter.bind(b, ch))
		fc.add_child(b)
		letter_btns.append(b)
	spacer(20)
	btn("مسح", reset_word, GRAY)


func pick_letter(b: Button, ch: String) -> void:
	if answered:
		return
	b.disabled = true
	picked += ch
	ans_label.text = picked
	sfx(600.0, 0.05)
	if picked.length() == cur_word.length():
		answered = true
		if picked == cur_word:
			score += 20 * mult
			correct_count += 1
			ans_label.add_theme_color_override("font_color", GREEN)
			sfx_ok()
			cheer()
		else:
			ans_label.text = cur_word
			ans_label.add_theme_color_override("font_color", RED)
			sfx_bad()
		await get_tree().create_timer(1.3).timeout
		round_idx += 1
		show_word()


func reset_word() -> void:
	if answered:
		return
	for b in letter_btns:
		b.disabled = false
	picked = ""
	ans_label.text = "_"


func word_timeout() -> void:
	if answered:
		return
	answered = true
	ans_label.text = cur_word
	ans_label.add_theme_color_override("font_color", RED)
	sfx_bad()
	await get_tree().create_timer(1.3).timeout
	round_idx += 1
	show_word()


# ---------- النتيجة ----------
func show_result() -> void:
	in_quiz = false
	mp_commit()
	if mp:
		mp_result()
		return
	clear()
	var old: int = int(sv["best"].get(mode, 0))
	var is_new := score > old
	var earned := correct_count
	var note := "إجابات صح: %d" % correct_count
	var perfect := correct_count == round_items.size() and round_items.size() > 0
	if perfect:
		earned += 10
		note += "   |   جولة كاملة +10"
	if is_new and score > 0:
		earned += 5
		note += "   |   رقم قياسي +5"
		sv["best"][mode] = score
		sfx(1046.0, 0.4)
	var xp_gain := correct_count * 5 + 10 + (25 if perfect else 0)
	var ups := add_xp(xp_gain)
	sv["coins"] = coins() + earned
	save_sv()
	spacer(30)
	if mode != "word" and lives <= 0:
		lbl("خلصت الأرواح!", 70, GOLD)
	else:
		lbl("انتهت الجولة!", 70, GOLD)
	var maxs: int = round_items.size() * (20 if mode == "word" else 10)
	var stars := 3 if score >= maxs * 0.8 else (2 if score >= maxs * 0.5 else (1 if score > 0 else 0))
	icons_row("star", "star_off", stars, 3, 90)
	lbl("نقاطك: %d" % score, 60)
	icon_label("coin", "+%d" % earned, 54, GOLD)
	lbl(note, 26)
	lbl("+%d XP" % xp_gain, 34, Color("c4b5fd"))
	for u in ups:
		lbl("ترقيت للمستوى %d!  +%d كوين" % [u[0], u[1]], 38, GOLD)
	level_bar()
	spacer(30)
	btn("العب تاني", start.bind(mode, cat))
	btn("المتجر", show_shop, Color("a16207"))
	btn("القائمة الرئيسية", show_menu, GRAY)


# ---------- المتجر ----------
func shop_row(t: String, cb: Callable, col: Color = Color("334155"), icon: Texture2D = null) -> Button:
	var b := btn(t, cb, col, 100)
	if icon != null:
		b.icon = icon
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 76)
	return b


func show_shop() -> void:
	in_quiz = false
	clear()
	lbl("المتجر", 64, GOLD)
	icon_label("coin", "%d" % coins(), 48, GOLD)
	if shop_msg != "":
		lbl(shop_msg, 32, RED)
		shop_msg = ""
	btn("رجوع", show_menu, GRAY, 80)
	shop_sc = ScrollContainer.new()
	shop_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shop_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(shop_sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 16)
	shop_sc.add_child(v)
	host = v
	lbl("مساعدات", 36, GOLD)
	for k in ITEMS:
		shop_row("%s — %d كوين (عندك %d)" % [ITEMS[k][0], ITEMS[k][1], inv(k)], buy_item.bind(k), Color("0f766e"), ic(k))
	lbl("ثيمات الخلفية", 36, GOLD)
	for k in THEMES:
		shop_row(cosm_text("theme", k, THEMES[k][0], THEMES[k][3]), buy_cosmetic.bind("theme", k, THEMES[k][3]), Color(THEMES[k][1]).lightened(0.15), load(THEMES[k][4]) if THEMES[k][4] != "" and ResourceLoader.exists(THEMES[k][4]) else null)
	lbl("ألوان الأزرار", 36, GOLD)
	for k in BTNS:
		shop_row(cosm_text("btn", k, BTNS[k][0], BTNS[k][2]), buy_cosmetic.bind("btn", k, BTNS[k][2]), Color(BTNS[k][1]))
	lbl("الألقاب", 36, GOLD)
	for tt in TITLES:
		shop_row(cosm_text("title", tt[0], tt[0], tt[1]), buy_cosmetic.bind("title", tt[0], tt[1]), Color("334155"), ic("crown"))
	host = content
	await get_tree().process_frame
	shop_sc.scroll_vertical = shop_scroll


func cosm_text(kind: String, id: String, label: String, price: int) -> String:
	if sv[kind] == id:
		return "%s — (مفعّل)" % label
	if id in sv[OWN[kind]]:
		return "%s — فعّل" % label
	return "%s — %d كوين" % [label, price]


func buy_item(k: String) -> void:
	shop_scroll = shop_sc.scroll_vertical
	var price: int = ITEMS[k][1]
	if coins() < price:
		shop_msg = "الكوينز مش كفاية"
		sfx(200.0, 0.3)
	else:
		sv["coins"] = coins() - price
		sv["inv"][k] = inv(k) + 1
		save_sv()
		sfx(880.0, 0.15)
	show_shop()


func buy_cosmetic(kind: String, id: String, price: int) -> void:
	shop_scroll = shop_sc.scroll_vertical
	var okey: String = OWN[kind]
	if not (id in sv[okey]):
		if coins() < price:
			shop_msg = "الكوينز مش كفاية"
			sfx(200.0, 0.3)
			show_shop()
			return
		sv["coins"] = coins() - price
		sv[okey].append(id)
	sv[kind] = id
	save_sv()
	sfx(880.0, 0.15)
	if kind == "theme":
		apply_theme()
	show_shop()


# ---------- اللعب الجماعي (على نفس الموبايل) ----------
func mp_commit() -> void:
	if mp and mp_turn_open and not mp_ready:
		mp_scores[mp_cur] += score - score_before
		mp_turn_open = false


func mp_banner(cb: Callable) -> void:
	clear()
	in_quiz = false
	mp_cur = round_idx % mp_n
	spacer(240)
	lbl("سلّم الموبايل لـ", 40)
	lbl(PNAMES[mp_cur], 96, PCOLS[mp_cur])
	lbl("السؤال %d من %d" % [round_idx + 1, round_items.size()], 30, GOLD)
	spacer(30)
	btn("جاهز", mp_go.bind(cb), PCOLS[mp_cur].darkened(0.4))


func mp_go(cb: Callable) -> void:
	mp_ready = true
	mp_turn_open = true
	score_before = score
	streak = 0
	cb.call()


func mp_header(kind: String) -> void:
	lbl("%s %d من %d" % [kind, round_idx + 1, round_items.size()], 28, GOLD)
	var parts := []
	for i in mp_n:
		var pts: int = mp_scores[i] + (score - score_before if i == mp_cur else 0)
		parts.append("%s: %d" % [PNAMES[i], pts])
	lbl("   |   ".join(PackedStringArray(parts)), 26)
	lbl("دور: " + PNAMES[mp_cur], 40, PCOLS[mp_cur])
	var pb := ProgressBar.new()
	pb.max_value = round_items.size()
	pb.value = round_idx
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 16)
	pb.add_theme_stylebox_override("background", sbox(BG2, 8, false))
	pb.add_theme_stylebox_override("fill", sbox(PCOLS[mp_cur], 8, false))
	host.add_child(pb)


func show_mp_setup() -> void:
	in_quiz = false
	clear()
	spacer(120)
	lbl("اللعب مع صحابك", 70, GOLD)
	lbl("كام لاعب؟", 44)
	spacer(20)
	btn("2 لاعبين", mp_pick_mode.bind(2), Color("4f46e5"))
	btn("3 لاعبين", mp_pick_mode.bind(3), Color("db2777"))
	btn("4 لاعبين", mp_pick_mode.bind(4), Color("0d9488"))
	spacer(20)
	btn("رجوع", show_menu, GRAY)


func mp_pick_mode(n: int) -> void:
	mp = true
	mp_n = n
	clear()
	spacer(100)
	lbl("%d لاعبين" % n, 60, GOLD)
	lbl("اختاروا نوع التحدي", 40)
	spacer(20)
	btn("ثقافة عامة", show_cats.bind("culture"), Color("4f46e5"))
	btn("تحدي السرعة", show_cats.bind("speed"), Color("db2777"))
	btn("صح أو غلط", start.bind("tf"), Color("0d9488"))
	btn("كلمة الليلة", start.bind("word"), Color("d97706"))
	spacer(20)
	btn("رجوع", show_mp_setup, GRAY)


func mp_result() -> void:
	clear()
	var order: Array = range(mp_n)
	order.sort_custom(func(a, b): return mp_scores[a] > mp_scores[b])
	spacer(50)
	lbl("النتيجة النهائية", 64, GOLD)
	var top: int = mp_scores[order[0]]
	var winners := []
	for i in order:
		if mp_scores[i] == top:
			winners.append(PNAMES[i])
	if top <= 0:
		lbl("محدش جاب نقاط!", 48)
	elif winners.size() > 1:
		lbl("تعادل بين: " + "، ".join(PackedStringArray(winners)), 44, GREEN)
	else:
		lbl("الفائز: " + winners[0], 60, PCOLS[order[0]])
	sfx_ok()
	spacer(10)
	for rank in order.size():
		var i: int = order[rank]
		card("%d) %s — %d نقطة" % [rank + 1, PNAMES[i], mp_scores[i]], 42)
	spacer(20)
	btn("العب تاني", start.bind(mode, cat))
	btn("القائمة الرئيسية", show_menu, GRAY)


func mp_trim(a: Array) -> Array:
	if mp:
		return a.slice(0, a.size() - a.size() % mp_n)
	return a
