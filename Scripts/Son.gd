extends Control

# Eve varış. Alain odaya girer, pencerenin önüne yürür, bir sigara yakar;
# sonra sonuçlar ve krediler gelir.

const Arayuz := preload("res://Scripts/Arayuz.gd")
const KARE_YOLU := "res://Assets/Video/sigara_kareler/%02d.png"
const YURUME := preload("res://Assets/Spritesheet/Karakter/alain_yurume_buyuk.png")
const ZEMIN_Y := 664.0        # odanın içinde ayakların bastığı yükseklik
const GIRIS_X := 190.0
const PENCERE_X := 1330.0
const BOY := 330.0            # mutfak kapısından rahat geçecek kadar
# sigaranın ucu, çizimlerdeki piksel yeri
const UC := {8: Vector2(264, 193), 9: Vector2(251, 177), 10: Vector2(218, 226), 11: Vector2(262, 200)}
const AGIZ := Vector2(306, 172)
const SATIRLAR := ["Sonunda.", "Bütün şehri geçtim, bir kere bile aşağı inmedim.", "Yarın da çatılardan giderim herhalde."]

@onready var oda : Sprite2D = $Dunya/Oda
@onready var alain : Sprite2D = $Dunya/Alain
@onready var kamera : Camera2D = $Dunya/Kamera
@onready var yazi : Label = $Ekran/Yazi

var yuruyor := false
var kare_zamani := 0.0
var bitti := false
var karanlik : CanvasModulate
var lambalar : Array[Node2D] = [] # düğmeye basınca yananlar
var pencere : PointLight2D
var golge : Sprite2D
var duman : CPUParticles2D   # sigaranın ucundan tüten
var nefes : CPUParticles2D   # ağzından çıkan
var koz : Sprite2D
var koz_parlak := 0.5
var zaman := 0.0

func _ready():
	GameManager.sure_isliyor = false
	AudioManager.muzik("son")
	AudioManager.ortam("yagmur", -26.0)
	yazi.text = ""
	alain.position = Vector2(GIRIS_X, ZEMIN_Y)
	alain.region_enabled = true
	alain.texture = YURUME
	alain.scale = Vector2.ONE * BOY / 450.0
	alain.modulate = Color(0.86, 0.84, 0.9)
	_yurume_karesi(0)
	kamera.position = Vector2(576, 360)
	_isiklari_kur()
	_duman_kur()
	_oynat()

func _exit_tree():
	AudioManager.ortamlari_kapat()

func _yurume_karesi(k : int):
	alain.region_rect = Rect2(k * 320, 0, 320, 480)
	alain.centered = false
	alain.offset = Vector2(-160, -470)

func _process(delta):
	golge.position = Vector2(alain.position.x, ZEMIN_Y - 4.0)
	zaman += delta
	# duman düz çıkmasın, hafifçe kıvrılsın
	duman.gravity.x = sin(zaman * 1.7) * 9.0 + sin(zaman * 0.6) * 5.0
	koz.modulate.a = lerpf(koz.modulate.a, koz_parlak + 0.12 * sin(zaman * 7.0), delta * 5.0)
	if not yuruyor:
		return
	var eski := int(kare_zamani)
	kare_zamani += delta * 10.5
	if int(kare_zamani) != eski:
		_yurume_karesi(int(kare_zamani) % 8)
		if int(kare_zamani) % 4 == 2:
			AudioManager.ses("adim%d" % randi_range(1, 3), -8.0, 0.1)

# --- Odanın ışığı ---
func _isiklari_kur():
	karanlik = CanvasModulate.new()
	karanlik.color = Color(0.3, 0.32, 0.48)
	$Dunya.add_child(karanlik)
	# pencereden gelen soğuk gece ışığı hep açık
	pencere = Efekt.lamba(Color(0.5, 0.65, 1.0), 900, 0.55)
	pencere.position = Vector2(1324, 400)
	$Dunya.add_child(pencere)
	for l in [[Vector2(942, 160), 1250, 0.7, 150], [Vector2(1888, 160), 1150, 0.6, 150], [Vector2(679, 385), 640, 0.75, 210]]:
		var isik := Efekt.lamba(Color(1.0, 0.76, 0.48), l[1], l[2])
		isik.position = l[0]
		$Dunya.add_child(isik)
		lambalar.append(isik)
		var hale := Efekt.isik(Color(1.0, 0.8, 0.5, 0.5), l[3])
		hale.position = l[0] - Vector2(0, 8)
		$Dunya.add_child(hale)
		lambalar.append(hale)
	for l in lambalar:
		l.hide()
	golge = Sprite2D.new()
	golge.texture = Efekt.isik_dokusu
	golge.modulate = Color(0, 0, 0, 0.55)
	golge.scale = Vector2(1.5, 0.2)
	$Dunya.add_child(golge)
	$Dunya.move_child(golge, alain.get_index())
	_simsek()

# Düğmeye basar, lambalar bir kere titreyip yanar
func _isiklari_ac():
	AudioManager.ses("ui_sec", -2.0)
	for acik in [true, false, true]:
		for l in lambalar:
			l.visible = acik
		await get_tree().create_timer(0.07).timeout
	create_tween().tween_property(karanlik, "color", Color(0.56, 0.54, 0.64), 0.5)
	await get_tree().create_timer(0.5).timeout

# Dışarıda fırtına sürüyor, ara sıra pencere aydınlanır
func _simsek():
	while true:
		await get_tree().create_timer(randf_range(4.0, 8.0)).timeout
		var tw := create_tween()
		tw.tween_property(pencere, "energy", 1.5 if Efekt.parlama_acik else 0.8, 0.05)
		tw.tween_property(pencere, "energy", 0.55, 0.7)
		AudioManager.ses("gok_gurultusu", -20.0, 0.15)

func _oynat():
	await get_tree().create_timer(1.1).timeout
	await _isiklari_ac()
	yuruyor = true
	var tw := create_tween()
	tw.tween_property(alain, "position:x", PENCERE_X, 6.0)
	tw.parallel().tween_property(kamera, "position:x", PENCERE_X + 120.0, 6.6).set_trans(Tween.TRANS_SINE)
	await tw.finished
	yuruyor = false
	await _sigara()
	for s in SATIRLAR:
		await _soyle(s)
	_sonuclar()

func _sigara_karesi(no : int):
	var t : Texture2D = load(KARE_YOLU % no)
	alain.region_enabled = false
	alain.texture = t
	alain.flip_h = true
	alain.modulate = Color(0.8, 0.75, 0.76) # yürüme çizimleriyle aynı tona gelsin
	alain.scale = Vector2.ONE * BOY / 1000.0
	alain.offset = Vector2(-t.get_width() / 2.0, -t.get_height() + 24.0)
	_dumani_yerlestir(no)

func _duman_yap(adet : int, omur : float, renk : Color) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = Efekt.isik_dokusu
	p.amount = adet
	p.lifetime = omur
	p.emitting = false
	p.local_coords = false
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	p.material = m
	# çıkınca belirir, yükseldikçe dağılıp kaybolur
	var solma := Gradient.new()
	solma.offsets = PackedFloat32Array([0.0, 0.12, 0.5, 1.0])
	solma.colors = PackedColorArray([Color(renk, 0.0), renk, Color(renk, renk.a * 0.5), Color(renk, 0.0)])
	p.color_ramp = solma
	var buyume := Curve.new()
	buyume.add_point(Vector2(0.0, 0.18))
	buyume.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = buyume
	$Dunya.add_child(p)
	return p

func _duman_kur():
	duman = _duman_yap(70, 3.0, Color(0.8, 0.84, 0.95, 0.3))
	duman.direction = Vector2.UP
	duman.spread = 5.0
	duman.gravity = Vector2(0, -6)
	duman.initial_velocity_min = 26.0
	duman.initial_velocity_max = 34.0
	duman.scale_amount_min = 0.1
	duman.scale_amount_max = 0.22
	nefes = _duman_yap(26, 2.4, Color(0.82, 0.86, 0.95, 0.24))
	nefes.one_shot = true
	nefes.explosiveness = 0.55
	nefes.direction = Vector2(1, -0.12)
	nefes.spread = 13.0
	nefes.gravity = Vector2(4, -16)
	nefes.damping_min = 26.0
	nefes.damping_max = 34.0
	nefes.initial_velocity_min = 55.0
	nefes.initial_velocity_max = 95.0
	nefes.scale_amount_min = 0.25
	nefes.scale_amount_max = 0.5
	koz = Efekt.isik(Color(1.0, 0.45, 0.15, 0.0), 16)
	koz.hide()
	$Dunya.add_child(koz)

# Çizimdeki pikseli odadaki yerine çevirir (çizim aynalı duruyor)
func _odada(piksel : Vector2) -> Vector2:
	var t := alain.texture
	return alain.position + (alain.offset + Vector2(t.get_width() - piksel.x, piksel.y)) * alain.scale

func _dumani_yerlestir(no : int):
	if not UC.has(no):
		return
	duman.position = _odada(UC[no])
	koz.position = duman.position
	koz.show()
	koz_parlak = 0.95 if no in [8, 11] else 0.5 # çekerken köz parlar
	if no == 8:
		AudioManager.ses("ui_gez", -8.0)
	else:
		duman.emitting = true
	if no == 10:
		nefes.position = _odada(AGIZ)
		nefes.restart()

func _sigara():
	for no in 9:
		_sigara_karesi(no + 1)
		await get_tree().create_timer(0.27).timeout
	await get_tree().create_timer(0.8).timeout
	_sigara_karesi(10)

func _soyle(s : String):
	yazi.text = s
	yazi.visible_ratio = 0.0
	var tw := create_tween()
	tw.tween_property(yazi, "visible_ratio", 1.0, s.length() * 0.035)
	tw.tween_interval(1.8)
	await tw.finished
	yazi.text = ""
	_sigara_karesi(11 if alain.texture.resource_path.ends_with("10.png") else 10)

func _unvan() -> String:
	if GameManager.olum_sayisi == 0:
		return "Çatıların hayaleti"
	if GameManager.olum_sayisi <= 5:
		return "Kedi gibi"
	if GameManager.olum_sayisi <= 15:
		return "Çatı gezgini"
	return "İnatçı"

func _sonuclar():
	var perde := ColorRect.new()
	perde.color = Color(0.05, 0.02, 0.08, 0.0)
	perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	$Ekran.add_child(perde)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.modulate.a = 0.0
	$Ekran.add_child(v)
	v.add_child(Arayuz.yazi("EVE VARDIN", 64, Arayuz.TURUNCU))
	v.add_child(Arayuz.yazi(_unvan(), 30))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 60)
	for s in [["Süre", GameManager.sure_yazi()], ["Skor", str(GameManager.score)], ["Yenilen bekçi", str(GameManager.yenilen_bekci)], ["Kaybedilen can", str(GameManager.olum_sayisi)]]:
		g.add_child(Arayuz.yazi(s[0], 28))
		g.add_child(Arayuz.yazi(s[1], 28, Arayuz.TURUNCU))
	v.add_child(g)
	var b := Arayuz.dugme("Ana menüye dön", GameManager.menuye_don)
	v.add_child(b)
	var tw := create_tween()
	tw.tween_property(perde, "color:a", 0.82, 1.2)
	tw.tween_property(v, "modulate:a", 1.0, 0.8)
	b.grab_focus()