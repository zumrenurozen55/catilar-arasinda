extends Control

# 5. bölümden sonra, şef dövüşünden hemen önce oynayan hikâye sahnesi.
# SPACE: yazıyı tamamla / sonrakine geç, ESC: doğrudan dövüşe geç.

const SONRAKI := "res://Scenes/Levels/BossDovusu.tscn"
const KAPI := preload("res://Assets/Hikaye/sef_1_kapi.webp")
const SEF := preload("res://Assets/Hikaye/sef_2_sef.webp")
const ALAIN := preload("res://Assets/Hikaye/sef_3_alain.webp")
const IKISI := preload("res://Assets/Hikaye/sef_4_yuz_yuze.webp")
const HAMLE := preload("res://Assets/Hikaye/sef_5_hamle.webp")

const RENKLER := {"ŞEF": Color(0.66, 0.78, 0.5), "ALAIN": Color(1.0, 0.62, 0.3)}

# resim, kameranın baktığı yer (0-1), yakınlık, konuşan, söz, şimşek çaksın mı
const SATIRLAR := [
	[KAPI, Vector2(0.4, 0.5), 1.06, "", "Son çatı. Kapının arkasında merdiven, merdivenin sonunda ev.", false],
	[KAPI, Vector2(0.86, 0.5), 1.75, "ŞEF", "Geç kaldın.", true],
	[SEF, Vector2(0.62, 0.4), 1.1, "ŞEF", "Bu gece kaç adamımı yere serdin, saydın mı?", false],
	[ALAIN, Vector2(0.35, 0.4), 1.1, "ALAIN", "Saymadım. Yolumun üstünde duruyorlardı.", false],
	[SEF, Vector2(0.78, 0.3), 1.45, "ŞEF", "Yıllardır bu çatıları bekliyorum. Elimden kaçan olmadı.", false],
	[ALAIN, Vector2(0.28, 0.3), 1.4, "ALAIN", "Ben kaçmıyorum. Eve gidiyorum.", false],
	[IKISI, Vector2(0.5, 0.4), 1.12, "ŞEF", "Aşağıda koca sokak var. Herkes gibi oradan yürü.", true],
	[IKISI, Vector2(0.3, 0.32), 1.6, "ALAIN", "Kalabalığı sevmem.", false],
	[IKISI, Vector2(0.7, 0.32), 1.6, "ŞEF", "O zaman beni de sevmeyeceksin.", false],
	[ALAIN, Vector2(0.3, 0.24), 1.9, "ALAIN", "Çekil.", false],
	[SEF, Vector2(0.78, 0.22), 2.0, "ŞEF", "Gözümün içine bak, öyle söyle.", false],
]
# şefe tamamen yenilip baştan gelince
const TEKRAR := [
	[KAPI, Vector2(0.4, 0.5), 1.06, "", "Son çatı. Aynı kapı, aynı yağmur.", false],
	[KAPI, Vector2(0.86, 0.5), 1.75, "ŞEF", "Bu geceyi daha önce görmüş gibiyim.", true],
	[ALAIN, Vector2(0.35, 0.4), 1.1, "ALAIN", "Nasıl bitiyordu?", false],
	[SEF, Vector2(0.78, 0.3), 1.45, "ŞEF", "Kalkmıyordun.", false],
	[ALAIN, Vector2(0.3, 0.24), 1.9, "ALAIN", "Kâbus görmüşsün. Çekil.", false],
]
const HARF_SURESI := 0.034

@onready var resim : TextureRect = $Resim
@onready var kutu : Control = $Kutu
@onready var ad : Label = $Kutu/Ad
@onready var yazi : Label = $Kutu/Yazi
@onready var devam : Label = $Kutu/Devam
@onready var beyaz : ColorRect = $Beyaz

var satirlar : Array = TEKRAR if GameManager.dovus_hafiza.get("bastan", false) else SATIRLAR
var satir := -1
var harf := 0.0
var son_harf := 0
var kilitli := true
var bitti := false
var odak := Vector2(0.5, 0.5)
var yakin := 1.0
var sarsinti := 0.0
var kamera_tw : Tween

func _ready():
	GameManager.sure_isliyor = false
	AudioManager.muzik("gerilim")
	AudioManager.ortam("yagmur", -9.0)
	AudioManager.ortam("ruzgar", -16.0)
	beyaz.modulate.a = 0.0
	kutu.modulate.a = 0.0
	resim.texture = satirlar[0][0]
	odak = satirlar[0][1]
	yakin = satirlar[0][2]
	_yagmur_kur()
	await get_tree().create_timer(1.2).timeout
	if bitti:
		return
	create_tween().tween_property(kutu, "modulate:a", 1.0, 0.4)
	kilitli = false
	_sonraki()

func _exit_tree():
	AudioManager.ortamlari_kapat()

# resimdeki yağmur donuk kalmasın, önünden gerçekten yağsın
func _yagmur_kur():
	var p := CPUParticles2D.new()
	p.texture = preload("res://Assets/Textures/yagmur_damla.png")
	p.amount = 90
	p.lifetime = 0.7
	p.preprocess = 1.0
	p.position = Vector2(size.x * 0.5 - 80.0, -40)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(size.x * 0.65, 10)
	p.direction = Vector2(0.18, 1)
	p.spread = 1.0
	p.particle_flag_align_y = true
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 1000.0
	p.initial_velocity_max = 1500.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	p.color = Color(0.8, 0.88, 1, 0.3)
	add_child(p)
	move_child(p, resim.get_index() + 1)

func _process(delta):
	# bakılan yer ortada kalsın ama resmin kenarı hiç açılmasın
	var olcu := size * yakin
	resim.scale = Vector2.ONE * yakin
	resim.position = (size * 0.5 - odak * olcu).clamp(size - olcu, Vector2.ZERO)
	if sarsinti > 0.0:
		sarsinti = maxf(sarsinti - delta * 22.0, 0.0)
		resim.position = (resim.position + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * sarsinti).clamp(size - olcu, Vector2.ZERO)
	if satir < 0 or bitti:
		devam.modulate.a = 0.0
		return
	if yazi.visible_ratio >= 1.0:
		devam.modulate.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.005)
		return
	devam.modulate.a = 0.0
	harf += delta / HARF_SURESI
	yazi.visible_characters = int(harf)
	if yazi.visible_characters >= yazi.text.length():
		yazi.visible_ratio = 1.0
	if int(harf) / 2 != son_harf:
		son_harf = int(harf) / 2
		AudioManager.ses("daktilo", -9.0, 0.12)

func _unhandled_input(event):
	if event.is_action_pressed("Duraklat"):
		_dovuse_gec()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("Jump") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		if kilitli:
			return
		if yazi.visible_ratio < 1.0:
			yazi.visible_ratio = 1.0
		else:
			_sonraki()

func _sonraki():
	satir += 1
	if satir >= satirlar.size():
		_ilk_hamle()
		return
	var s : Array = satirlar[satir]
	if resim.texture != s[0]:
		_resim_degis(s[0])
		_kamera(s[1], s[2], 0.0)
	elif satir > 0:
		_kamera(s[1], s[2], 0.8)
	else:
		_kamera(s[1], s[2], 0.0)
	ad.text = s[3]
	ad.add_theme_color_override("font_color", RENKLER.get(s[3], Color.WHITE))
	yazi.text = s[4]
	yazi.visible_characters = 0
	harf = 0.0
	if s[5]:
		_simsek()

# eski resim üstte kalıp eriyerek kaybolur
func _resim_degis(yeni : Texture2D):
	var eski : TextureRect = resim.duplicate()
	add_child(eski)
	move_child(eski, resim.get_index() + 1)
	resim.texture = yeni
	var tw := eski.create_tween()
	tw.tween_property(eski, "modulate:a", 0.0, 0.35)
	tw.tween_callback(eski.queue_free)

func _kamera(yer : Vector2, z : float, sure : float):
	if kamera_tw:
		kamera_tw.kill()
	kamera_tw = create_tween()
	if sure > 0.0:
		kamera_tw.set_parallel()
		kamera_tw.tween_property(self, "odak", yer, sure).set_trans(Tween.TRANS_SINE)
		kamera_tw.tween_property(self, "yakin", z, sure).set_trans(Tween.TRANS_SINE)
		kamera_tw.chain()
	else:
		odak = yer
		yakin = z
	# konuşurken de yavaşça yaklaşmaya devam etsin
	kamera_tw.tween_property(self, "yakin", z * 1.07, 9.0)

func _simsek():
	var guc := 0.55 if Efekt.parlama_acik else 0.12
	var tw := create_tween()
	tw.tween_property(beyaz, "modulate:a", guc, 0.05)
	tw.tween_property(beyaz, "modulate:a", guc * 0.2, 0.08)
	tw.tween_property(beyaz, "modulate:a", guc * 0.7, 0.05)
	tw.tween_property(beyaz, "modulate:a", 0.0, 0.5)
	AudioManager.ses("gok_gurultusu", -5.0, 0.1)

func _ilk_hamle():
	kilitli = true
	bitti = true
	kutu.hide()
	resim.texture = HAMLE
	_kamera(Vector2(0.487, 0.385), 1.36, 0.0) # yüzler ve kıvılcım
	beyaz.modulate.a = 0.9 if Efekt.parlama_acik else 0.2
	create_tween().tween_property(beyaz, "modulate:a", 0.0, 0.35)
	sarsinti = 16.0
	AudioManager.ses("vurus")
	AudioManager.ses("gok_gurultusu", -4.0)
	await get_tree().create_timer(1.5).timeout
	SceneTransition.load_scene(load(SONRAKI))

func _dovuse_gec():
	if bitti:
		return
	bitti = true
	kilitli = true
	SceneTransition.load_scene(load(SONRAKI))