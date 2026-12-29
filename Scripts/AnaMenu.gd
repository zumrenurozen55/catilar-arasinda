extends Control

# Açılış ekranı: başlık, menü, bölüm seçme, kontroller ve krediler

const Arayuz := preload("res://Scripts/Arayuz.gd")
const GIRIS := "res://Scenes/Arayuz/Giris.tscn"
const SIGARA_UCU := Vector2(735, 599) # görseldeki yeri (1672x941)
const BOLUM_ADLARI := ["Gün Batımı", "Nehir Kıyısı", "Fırtına", "Buhar Bacaları", "Kovalamaca", "Bekçi Şefi"]
const KREDILER := """Oyun tasarımı ve karakter çizimleri: Zümrenur Özen
Karakterler geliştirmekte olduğum başka bir projeden, izinle kullanıldı
Arka planlar, eşyalar, hikâye resimleri ve bazı hareket kareleri: yapay zekâ
Müzik ve yeni ses efektleri: yapay zekâ yardımıyla kodla üretildi
Müzikte ilham: Massive Attack
Zemin görselleri: Kenney.nl (CC0)
Temel proje: Platformer 2D Starter Kit, Games2Play Studios (MIT)
Yazı tipi: Oswald (SIL Open Font License)
Oyun motoru: Godot 4.7. Kodlamada yapay zekâdan yardım alındı.

İstanbul Medipol Üniversitesi, Oyun Programlama dersi, 2026"""

@onready var resim : TextureRect = $Resim
var sol : VBoxContainer
var sayfa : Control
var kor : Sprite2D
var zaman := 0.0

func _ready():
	AudioManager.muzik("menu")
	AudioManager.ortam("ruzgar", -26.0)
	GameManager.sure_isliyor = false
	kor = Efekt.isik(Color(1, 0.45, 0.12, 0.8), 40)
	add_child(kor)
	_duman_olustur()
	_ana_sayfa()

func _exit_tree():
	AudioManager.ortamlari_kapat()

# görsel ekranı "cover" gibi doldurur; üstündeki bir noktanın ekrandaki yeri
func _resim_noktasi(n : Vector2) -> Vector2:
	var boyut := resim.texture.get_size()
	var olcek := maxf(resim.size.x / boyut.x, resim.size.y / boyut.y)
	var yer := (resim.size - boyut * olcek) / 2.0 + n * olcek
	return resim.position + resim.pivot_offset + (yer - resim.pivot_offset) * resim.scale

func _process(delta):
	zaman += delta
	resim.pivot_offset = resim.size / 2.0
	resim.scale = Vector2.ONE * (1.05 + 0.02 * sin(zaman * 0.12))
	resim.position = Vector2(sin(zaman * 0.17) * 10.0, cos(zaman * 0.13) * 5.0)
	kor.position = _resim_noktasi(SIGARA_UCU)
	kor.modulate.a = 0.45 + 0.4 * maxf(sin(zaman * 1.3), 0.0)
	$Duman.position = kor.position

func _duman_olustur():
	var d := CPUParticles2D.new()
	d.name = "Duman"
	d.texture = Efekt.isik_dokusu
	d.amount = 26
	d.lifetime = 4.0
	d.preprocess = 4.0
	d.direction = Vector2.UP
	d.spread = 8.0
	d.gravity = Vector2(6, -4)
	d.initial_velocity_min = 22.0
	d.initial_velocity_max = 40.0
	d.scale_amount_min = 0.12
	d.scale_amount_max = 0.35
	var r := Gradient.new()
	r.colors = PackedColorArray([Color(1, 0.95, 0.9, 0.12), Color(1, 0.95, 0.9, 0)])
	d.color_ramp = r
	add_child(d)

func _sayfa_ac() -> VBoxContainer:
	if sayfa:
		sayfa.queue_free()
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 0)
	v.offset_left = 64
	v.offset_top = 40
	v.add_theme_constant_override("separation", 4)
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(v)
	sayfa = v
	return v

func _dugme_ekle(v : VBoxContainer, metin : String, is_yap : Callable, boy : int = 30) -> Button:
	var b := Arayuz.dugme(metin, is_yap, boy)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size.x = 260
	v.add_child(b)
	return b

func _bosluk(v : VBoxContainer, boy : int):
	var c := Control.new()
	c.custom_minimum_size.y = boy
	v.add_child(c)

func _ana_sayfa():
	var v := _sayfa_ac()
	resim.modulate = Color.WHITE
	v.add_child(Arayuz.yazi("ÇATILAR", 84))
	var alt := Arayuz.yazi("ARASINDA", 84, Arayuz.TURUNCU)
	v.add_child(alt)
	v.add_theme_constant_override("separation", -8)
	_bosluk(v, 120)
	var kayit := GameManager.kayit_oku()
	var ilk : Button
	if not kayit.is_empty() and kayit.get("bolum", 0) > 0:
		ilk = _dugme_ekle(v, "Devam et", GameManager.devam_et)
	var yeni := _dugme_ekle(v, "Yeni oyun", func():
		GameManager.yeni_oyun()
		SceneTransition.load_scene(load(GIRIS)))
	if ilk == null:
		ilk = yeni
	_dugme_ekle(v, "Bölüm seç", _bolum_sayfasi).disabled = kayit.get("en_ileri", 0) < 1
	_dugme_ekle(v, "Kontroller ve ses", _kontrol_sayfasi)
	_dugme_ekle(v, "Krediler", _kredi_sayfasi)
	if not OS.has_feature("web"):
		_dugme_ekle(v, "Çıkış", func(): get_tree().quit())
	ilk.grab_focus()

func _alt_sayfa(baslik : String) -> VBoxContainer:
	var v := _sayfa_ac()
	resim.modulate = Color(0.42, 0.38, 0.45) # yazılar okunsun
	v.add_child(Arayuz.yazi(baslik, 56, Arayuz.TURUNCU))
	_bosluk(v, 12)
	return v

func _geri(v : VBoxContainer) -> Button:
	_bosluk(v, 14)
	return _dugme_ekle(v, "Geri", _ana_sayfa)

func _bolum_sayfasi():
	var v := _alt_sayfa("BÖLÜM SEÇ")
	var en_ileri : int = GameManager.kayit_oku().get("en_ileri", 0)
	for i in BOLUM_ADLARI.size():
		var b := _dugme_ekle(v, "%d. %s" % [i + 1, BOLUM_ADLARI[i]], func():
			GameManager.yeni_oyun()
			GameManager.bolum_ac(i))
		b.disabled = i > en_ileri
	_geri(v).grab_focus()

func _kontrol_sayfasi():
	var v := _alt_sayfa("KONTROLLER")
	var sutunlar := HBoxContainer.new()
	sutunlar.add_theme_constant_override("separation", 56)
	v.add_child(sutunlar)
	for s in [["Hareket", Arayuz.HAREKETLER], ["Dövüş", Arayuz.DOVUS]]:
		var sutun := VBoxContainer.new()
		sutun.add_child(Arayuz.yazi(s[0], 28))
		sutun.add_child(Arayuz.kontrol_tablosu(21, s[1]))
		sutunlar.add_child(sutun)
	_bosluk(v, 14)
	var ayarlar := HBoxContainer.new()
	ayarlar.add_theme_constant_override("separation", 24)
	ayarlar.add_child(Arayuz.ses_satiri("Müzik", "Muzik"))
	ayarlar.add_child(Arayuz.ses_satiri("Efekt", "Efekt"))
	v.add_child(Arayuz.gorsel_ayarlar(ayarlar))
	var g := _geri(v)
	g.pressed.connect(AudioManager.ayarlari_kaydet)
	g.grab_focus()

func _kredi_sayfasi():
	var v := _alt_sayfa("KREDİLER")
	v.add_child(Arayuz.yazi(KREDILER, 22))
	_geri(v).grab_focus()