extends RefCounted

# Menülerin ortak yazı ve düğme görünümü

const FONT := preload("res://Assets/Fonts/Oswald_Bold.tres")
const KREM := Color(0.98, 0.93, 0.84)
const TURUNCU := Color(1.0, 0.62, 0.3)
const KOYU := Color(0.09, 0.05, 0.1)

static func yazi(metin : String, boy : int, renk := KREM) -> Label:
	var l := Label.new()
	l.text = metin
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", boy)
	l.add_theme_color_override("font_color", renk)
	l.add_theme_color_override("font_outline_color", KOYU)
	l.add_theme_constant_override("outline_size", maxi(4, boy / 6))
	return l

static func dugme(metin : String, is_yap : Callable, boy : int = 30) -> Button:
	var b := Button.new()
	b.text = metin
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", boy)
	b.add_theme_color_override("font_color", KREM)
	b.add_theme_color_override("font_outline_color", KOYU)
	b.add_theme_constant_override("outline_size", 6)
	for d in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(d, TURUNCU)
	b.add_theme_color_override("font_disabled_color", Color(KREM, 0.3))
	var bos := StyleBoxFlat.new()
	bos.bg_color = Color(KOYU, 0.0)
	bos.content_margin_left = 16
	bos.content_margin_right = 24
	bos.content_margin_top = 1
	bos.content_margin_bottom = 1
	var dolu := bos.duplicate()
	dolu.bg_color = Color(KOYU, 0.55)
	dolu.border_color = TURUNCU
	dolu.border_width_left = 4
	for d in ["normal", "disabled"]:
		b.add_theme_stylebox_override(d, bos)
	for d in ["hover", "focus", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(d, dolu)
	# fareyle üstüne gelince de klavyeyle seçilmiş gibi olsun
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	b.focus_entered.connect(func(): AudioManager.ses("ui_gez"))
	b.pressed.connect(func():
		AudioManager.ses("ui_sec")
		is_yap.call())
	return b

static func ses_satiri(ad : String, bus : String) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := yazi(ad, 24)
	l.custom_minimum_size.x = 110
	h.add_child(l)
	var s := HSlider.new()
	s.max_value = 1.0
	s.step = 0.05
	s.value = AudioManager.ses_oku(bus)
	s.custom_minimum_size = Vector2(220, 30)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(d):
		AudioManager.ses_ayarla(bus, d)
		AudioManager.ses("ui_gez"))
	h.add_child(s)
	return h

# Kan ve parlama düğmeleri
static func gorsel_ayarlar(h := HBoxContainer.new()) -> HBoxContainer:
	h.add_child(_ac_kapa("Kan", "kan_acik"))
	h.add_child(_ac_kapa("Parlama", "parlama_acik"))
	return h

static func _ac_kapa(ad : String, ayar : String) -> Button:
	var b := dugme("", func(): pass, 22)
	b.text = ad + (": açık" if Efekt.get(ayar) else ": kapalı")
	b.pressed.connect(func():
		Efekt.set(ayar, not Efekt.get(ayar))
		b.text = ad + (": açık" if Efekt.get(ayar) else ": kapalı"))
	return b

const HAREKETLER := [
	["A / D ya da oklar", "yürü"],
	["SPACE", "zıpla, basılı tutunca yükseğe"],
	["S ya da aşağı ok", "eğil"],
	["SHIFT", "atıl (2. bölümde açılır)"],
	["SPACE basılı, havada", "şemsiyeyle süzül (3. bölümde)"],
	["ESC", "duraklat"],
	["F11", "tam ekran"],
]
const DOVUS := [
	["F", "vur, üst üste basınca kombo"],
	["S + F", "yükselen tekme"],
	["SHIFT sonra F", "uçan diz"],
	["Havada F", "şemsiye dalışı"],
	["E", "şemsiyeyle korun"],
	["H, şef dövüşünde", "bütün hamleler"],
]
const KONTROLLER := HAREKETLER + DOVUS
# Şef dövüşündeki hamleler
const HAMLELER := [
	["F  F  F", "üçlü kombo, sonuncusu şemsiyeyle"],
	["S + F", "yükselen tekme, şefi havaya kaldırır"],
	["SPACE sonra F", "şemsiye dalışı"],
	["SHIFT sonra F", "uçan diz"],
	["E", "şemsiyeyle korun. Tam vururken açarsan şef sersemler"],
	["S", "eğil, fener ışığı üstünden geçer"],
	["SHIFT", "atıl, saldırının içinden geç"],
	["F'ye hızlı bas", "şef yakanı tutarsa kurtul"],
	["Doğru anda F", "kolunu bükerse dirsek at"],
]

# Klavye tuşu gibi duran küçük kutu
static func tus(metin : String, boy : int = 18) -> Label:
	var l := yazi(metin, boy, KOYU)
	l.add_theme_constant_override("outline_size", 0)
	var k := StyleBoxFlat.new()
	k.bg_color = KREM
	k.border_color = Color(0.55, 0.42, 0.36)
	k.border_width_bottom = 3
	k.set_corner_radius_all(4)
	k.content_margin_left = 8
	k.content_margin_right = 8
	l.add_theme_stylebox_override("normal", k)
	return l

static func kontrol_tablosu(boy : int = 22, liste : Array = KONTROLLER) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 28)
	for k in liste:
		g.add_child(yazi(k[0], boy, TURUNCU))
		g.add_child(yazi(k[1], boy))
	return g