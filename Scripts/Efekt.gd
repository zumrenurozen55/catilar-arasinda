extends Node

# Vuruş hissi: ekran sarsıntısı, kısa donma, toz ve kıvılcımlar (autoload).

const BULUT := preload("res://Assets/Textures/CloudTexture.png")
const YILDIZ := preload("res://Assets/Textures/star_07.png")

var sarsinti := 0.0
var sarsinti_sonme := 1.0
var donuyor := false
var kan_acik := true # ayarlardan kapatılabilir
var parlama_acik := true # şefin feneri ve şimşek ekranı bembeyaz yapsın mı
var isik_dokusu : GradientTexture2D

func _ready():
	var ayar := ConfigFile.new()
	ayar.load(AudioManager.AYAR_DOSYASI)
	kan_acik = ayar.get_value("oyun", "kan", true)
	parlama_acik = ayar.get_value("oyun", "parlama", true)
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	isik_dokusu = GradientTexture2D.new()
	isik_dokusu.gradient = g
	isik_dokusu.fill = GradientTexture2D.FILL_RADIAL
	isik_dokusu.fill_from = Vector2(0.5, 0.5)
	isik_dokusu.fill_to = Vector2(1.0, 0.5)
	isik_dokusu.width = 128
	isik_dokusu.height = 128

func _process(delta):
	if sarsinti <= 0.0:
		return
	sarsinti = maxf(sarsinti - sarsinti_sonme * delta, 0.0)
	var kamera := get_viewport().get_camera_2d()
	if kamera:
		kamera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * sarsinti

func sars(guc : float, sn : float = 0.25):
	if guc < sarsinti:
		return
	sarsinti = guc
	sarsinti_sonme = guc / sn

# Vuruş anında oyunu çok kısa durdurur
func donma(sn : float = 0.06):
	if donuyor:
		return
	donuyor = true
	Engine.time_scale = 0.05
	await get_tree().create_timer(sn, true, false, true).timeout
	Engine.time_scale = 1.0
	donuyor = false

func toz(yer : Vector2, adet : int = 8, renk := Color(1, 1, 1, 0.6)):
	_patlat(yer, BULUT, adet, renk, 70.0, 0.35, Vector2(0, -20), 0.15, 0.5)

func kivilcim(yer : Vector2, renk := Color(1, 0.85, 0.4), adet : int = 14):
	_patlat(yer, YILDIZ, adet, renk, 260.0, 0.4, Vector2(0, 300), 0.03, 0.1)

func _patlat(yer : Vector2, doku : Texture2D, adet : int, renk : Color, hiz : float, omur : float, yercekimi : Vector2, kucuk : float, buyuk : float):
	var sahne := get_tree().current_scene
	if sahne == null:
		return
	var p := CPUParticles2D.new()
	p.texture = doku
	p.amount = adet
	p.lifetime = omur
	p.one_shot = true
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = hiz * 0.3
	p.initial_velocity_max = hiz
	p.gravity = yercekimi
	p.scale_amount_min = kucuk
	p.scale_amount_max = buyuk
	var solma := Gradient.new()
	solma.colors = PackedColorArray([renk, Color(renk, 0.0)])
	p.color_ramp = solma
	p.z_index = 5
	sahne.add_child(p)
	p.global_position = yer
	p.emitting = true
	p.finished.connect(p.queue_free)

# yon: damlaların gideceği taraf (-1 sol, 1 sağ)
func kan(yer : Vector2, yon : float, adet : int = 40):
	var sahne := get_tree().current_scene
	if not kan_acik or sahne == null:
		return
	var k := preload("res://Scripts/Kan.gd").new()
	sahne.add_child(k)
	k.sac(yer, yon, ceili(adet * 0.6))
	# vuruş anında görünüp kaybolan ince sis
	_patlat(yer, BULUT, 3, Color(0.3, 0.02, 0.03, 0.28), 45.0, 0.22, Vector2(yon * 200.0, 60), 0.12, 0.3)

# Yumuşak, parlayan ışık lekesi
func isik(renk : Color, cap : float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = isik_dokusu
	s.modulate = renk
	s.scale = Vector2.ONE * cap / 128.0
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED # karanlıkta da parlasın
	s.material = m
	return s

# Çevresini gerçekten aydınlatan ışık
func lamba(renk : Color, cap : float, guc : float) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = isik_dokusu
	l.texture_scale = cap / 128.0
	l.color = renk
	l.energy = guc
	return l