extends Node

# Her bölümde bir tane olur: müzik, ortam sesi, renk tonu, havadaki parçacıklar,
# bölüm adı ve ekrana çıkan duyurular.

@export var bolum_yazisi : String = "BÖLÜM 1"
@export var bolum_adi : String = ""
@export var muzik : String = "bolum1"
@export var ruzgar_db : float = -22.0
@export var ton := Color.WHITE          # zemin, düşman ve oyuncu arka planın ışığına uysun
@export var karartma := Color(0.86, 0.84, 0.93) # lambalar belli olsun diye ortam bu kadar kısılır
@export var parcacik_rengi := Color(1, 0.85, 0.6, 0.5)
@export var parcacik_sayisi : int = 24

const FONT := preload("res://Assets/Fonts/Oswald_Bold.tres")

var ekran : CanvasLayer
var kenar : TextureRect
var parcaciklar : CPUParticles2D
var kutu : VBoxContainer
var duyuru_tw : Tween
var karanlik : CanvasModulate
var oyuncu_isigi : PointLight2D
var sef

func _ready():
	add_to_group("Atmosfer")
	AudioManager.muzik(muzik)
	AudioManager.ortamlari_kapat()
	AudioManager.ortam("ruzgar", ruzgar_db)
	var kok := get_parent()
	for ad in ["Level", "Dusmanlar", "HareketliTuzaklar", "LevelFinishDoor", "Nesneler", "Susler"]:
		if kok.has_node(ad):
			kok.get_node(ad).modulate = ton
	if kok.has_node("Player"):
		kok.get_node("Player/AnimatedSprite2D").modulate = ton.lerp(Color.WHITE, 0.35)
	if GameManager.bolum_no() == GameManager.KOVALAMACA and GameManager.son_lamba != Vector2.INF:
		kok.get_node("Player").global_position = GameManager.son_lamba
		kok.get_node("Player").spawn_point.global_position = GameManager.son_lamba
	var tuzaklar := preload("res://Scripts/TuzakGorunumu.gd").new()
	tuzaklar.kur(kok)
	kok.add_child.call_deferred(tuzaklar)
	_ekran_olustur()
	_parcacik_olustur()
	_isik_olustur(kok)
	sef = get_tree().get_first_node_in_group("BekciSefi")
	duyuru(bolum_yazisi, bolum_adi)

func _exit_tree():
	AudioManager.ortamlari_kapat()

func _ekran_olustur():
	ekran = CanvasLayer.new()
	add_child(ekran)
	# köşeleri karartan çerçeve
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, 0.6)])
	g.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	var doku := GradientTexture2D.new()
	doku.gradient = g
	doku.fill = GradientTexture2D.FILL_RADIAL
	doku.fill_from = Vector2(0.5, 0.5)
	doku.fill_to = Vector2(1.08, 0.5)
	kenar = TextureRect.new()
	kenar.texture = doku
	kenar.modulate = Color(0.05, 0.02, 0.1)
	kenar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	kenar.set_anchors_preset(Control.PRESET_FULL_RECT)
	kenar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ekran.add_child(kenar)
	kutu = VBoxContainer.new()
	kutu.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	kutu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	kutu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	kutu.offset_bottom = -14
	kutu.alignment = BoxContainer.ALIGNMENT_CENTER
	kutu.modulate.a = 0.0
	ekran.add_child(kutu)
	for boy in [46, 24]:
		var l := Label.new()
		l.add_theme_font_override("font", FONT)
		l.add_theme_font_size_override("font_size", boy)
		l.add_theme_color_override("font_color", Color(0.98, 0.93, 0.84))
		l.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.14))
		l.add_theme_constant_override("outline_size", 10)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		kutu.add_child(l)

func _isik_olustur(kok : Node):
	# parlak yerler (güneş, neonlar, lambalar) etrafına hafifçe taşsın
	var ortam := Environment.new()
	ortam.background_mode = Environment.BG_CANVAS
	ortam.glow_enabled = true
	ortam.glow_intensity = 0.55
	ortam.glow_bloom = 0.04
	ortam.glow_hdr_threshold = 0.82
	ortam.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	ortam.adjustment_enabled = true
	ortam.adjustment_contrast = 1.05
	ortam.adjustment_saturation = 1.06
	var dunya := WorldEnvironment.new()
	dunya.environment = ortam
	add_child(dunya)
	# şef dövüşünün kendi karanlığı ve ışıkları var
	if get_tree().get_first_node_in_group("Arena"):
		return
	karanlik = CanvasModulate.new()
	karanlik.color = karartma
	kok.add_child.call_deferred(karanlik)
	oyuncu_isigi = Efekt.lamba(Color(1, 0.93, 0.82), 340.0, 0.28)
	add_child(oyuncu_isigi)
	if kok.has_node("LevelFinishDoor"):
		var k := Efekt.lamba(Color(1, 0.72, 0.4), 420.0, 0.8)
		k.position = kok.get_node("LevelFinishDoor").position + Vector2(0, -20)
		add_child(k)
	var susler := preload("res://Scripts/CatiIsiklari.gd").new()
	susler.kur(kok)
	kok.add_child.call_deferred(susler)
	kok.move_child.call_deferred(susler, (kok.get_node("Susler") if kok.has_node("Susler") else kok.get_node("Background")).get_index() + 1)

# Yagmur.gd şimşek çakınca çağırır: bütün çatı bir an aydınlanır
func simsek_cak():
	if karanlik == null or not Efekt.parlama_acik:
		return
	var tw := create_tween()
	tw.tween_property(karanlik, "color", Color(1.35, 1.38, 1.5), 0.05)
	tw.tween_property(karanlik, "color", karartma, 0.55)

func duyuru(baslik : String, yazi : String):
	if duyuru_tw:
		duyuru_tw.kill()
	kutu.get_child(0).text = baslik
	kutu.get_child(1).text = yazi
	duyuru_tw = create_tween()
	duyuru_tw.tween_property(kutu, "modulate:a", 1.0, 0.4)
	duyuru_tw.tween_interval(2.8)
	duyuru_tw.tween_property(kutu, "modulate:a", 0.0, 0.7)

func _parcacik_olustur():
	parcaciklar = CPUParticles2D.new()
	parcaciklar.amount = parcacik_sayisi
	parcaciklar.lifetime = 7.0
	parcaciklar.preprocess = 7.0
	parcaciklar.texture = Efekt.isik_dokusu
	parcaciklar.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	parcaciklar.emission_rect_extents = Vector2(520, 260)
	parcaciklar.direction = Vector2(-1, -0.2)
	parcaciklar.spread = 40.0
	parcaciklar.gravity = Vector2.ZERO
	parcaciklar.initial_velocity_min = 8.0
	parcaciklar.initial_velocity_max = 34.0
	parcaciklar.scale_amount_min = 0.02
	parcaciklar.scale_amount_max = 0.07
	var solma := Gradient.new()
	solma.colors = PackedColorArray([Color(parcacik_rengi, 0), parcacik_rengi, Color(parcacik_rengi, 0)])
	solma.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	parcaciklar.color_ramp = solma
	parcaciklar.z_index = 4
	add_child(parcaciklar)

func _process(delta):
	var kamera := get_viewport().get_camera_2d()
	if kamera:
		parcaciklar.global_position = kamera.get_screen_center_position()
	if oyuncu_isigi:
		oyuncu_isigi.global_position = get_parent().get_node("Player").global_position + Vector2(0, -62)
	# şef yaklaştıkça kenarlar kızarır
	if sef:
		var hedef := Color(0.05, 0.02, 0.1).lerp(Color(0.75, 0.05, 0.08), sef.tehlike)
		kenar.modulate = kenar.modulate.lerp(hedef, delta * 5.0)