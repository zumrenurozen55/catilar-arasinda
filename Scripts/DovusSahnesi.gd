extends Node

# Şef dövüşünün sahnesi: kamera, can çubuğu, kör eden ışık, sönen lambalar, giriş ve bitiş.

@export var sonraki_sahne : String = "" # boşsa dövüş bitince tekrar oynanabilir

const Arayuz := preload("res://Scripts/Arayuz.gd")
const GENISLIK := 2880.0
const ZEMIN_Y := 448.0

const ZEMIN_RENGI := Color(0.08, 0.05, 0.1, 0.85)
# Şef ne yapacaksa Alain'in ayağının altında hangi tuşun kurtaracağı yazar
const SERIT := [["F", "vur"], ["S+F", "tekme"], ["SPACE, F", "dalış"], ["SHIFT, F", "uçan diz"], ["E", "şemsiye"], ["H", "hamleler"]]

static var giris_izlendi := false
static var kart_gosterildi := false
static var kalkis := {} # yenilince kim neredeydi, dövüş oradan devam etsin

var oyuncu
var sef
var kamera : Camera2D
var yakinlik := 0.0
var perde : ColorRect
var can_cubugu : ProgressBar
var gecikmeli : ProgressBar
var cubuk_kutu : Control
var karanlik : CanvasModulate
var isiklar : Array[PointLight2D] = []
var simsek := 0.0
var bantlar : Array[ColorRect] = []
var odak            # kameranın kısa süre yaklaştığı kişi
var odak_t := 0.0
var odak_guc := 0.0
var odak_yakin := 0.3
var odak_pay := 0.6
var kamera_hizi := 5.0
var sahneler
var kil_bekle := 0.0
var yildirim_bekle := 4.0
var bitti := false
var tekrar_acik := false
var cinlama : AudioStreamPlayer
var alain_cubugu : ProgressBar
var alain_gecikmeli : ProgressBar
var alain_kutu : Control
var serit : HBoxContainer
var ipucu : HBoxContainer
var ipucu_yazi := ""
var atisma
var sef_yedi := 0
var hasar_aldi := false
var atmosfer_yazisi
var sifa_bekle := 4.0
var dustu := false
var gecilebilir := false
var kapandi := false
var adim := 0

func _enter_tree():
	add_to_group("Arena")

func _ready():
	GameManager.atilma_acik = true
	GameManager.semsiye_acik = true
	oyuncu = get_tree().get_first_node_in_group("Player")
	sef = get_tree().get_first_node_in_group("Boss")
	sef.can_degisti.connect(_can_goster)
	sef.asama_degisti.connect(_asama)
	sef.yenildi.connect(_yenildi)
	oyuncu.can_degisti.connect(_alain_can)
	sef.olay.connect(_sef_olayi)
	_kamera_kur()
	_ekran_kur()
	_isik_kur()
	_cinlama_kur()
	_giris()

func gostergeler(acik : bool):
	for k in [cubuk_kutu, alain_kutu, serit]:
		create_tween().tween_property(k, "modulate:a", 1.0 if acik else 0.0, 0.4)

func _sef_olayi(ad : String):
	if ad in ["baca", "yildirim"] or ad.begins_with("tanidi"):
		atisma.fark_et(ad)
	else:
		var onemli := ad in ["tuttu", "garip", "sabir", "kol", "tereddut"]
		atisma.konus(ad, 1.0 if onemli else 0.6, onemli)
	match ad:
		"garip": sinema(sef, 1.9)
		"sabir": sinema(sef, 1.1)
		"tereddut": sinema(sef, 1.7)
		"kol": sinema(oyuncu, 1.4)

# Film gibi: üstten alttan siyah bant iner, kamera birine yaklaşır. Kontrol oyuncuda kalır
func sinema(kim, sn : float):
	odak = kim
	odak_t = sn
	odak_yakin = 0.3
	odak_pay = 0.6

func _sinema_ilerle(delta):
	odak_t -= delta
	odak_guc = move_toward(odak_guc, 1.0 if odak_t > 0.0 else 0.0, delta * 3.2)
	bantlar[0].position.y = -46.0 + 46.0 * odak_guc
	bantlar[1].position.y = 648.0 - 46.0 * odak_guc

# Saldırının içinden son anda atılınca zaman yavaşlar, şef de boşa savrulur
func kil_payi():
	if kil_bekle > 0.0 or bitti or dustu:
		return
	kil_bekle = 2.5
	oyuncu.koruma = maxf(oyuncu.koruma, 0.4)
	yakinlik = 0.25
	AudioManager.ses("yetenek", -3.0, 0.05)
	atisma.fark_et("kil_payi")
	Engine.time_scale = 0.3
	await get_tree().create_timer(0.3, true, false, true).timeout
	if not bitti:
		Engine.time_scale = 1.0
func _exit_tree():
	Engine.time_scale = 1.0

func _giris():
	oyuncu.movement_enabled = false
	oyuncu.player_sprite.flip_h = false
	var ilk := not giris_izlendi
	giris_izlendi = true
	var yerden : bool = kalkis.get("no", 0) > 0 and kalkis.no == GameManager.sef_yenilgisi
	if yerden:
		await _yerden_kalk()
	elif sahneler.izlenmedi("acilis"):
		ilk = false
		await sahneler.acilis()
	if not yerden and not kart_gosterildi:
		kart_gosterildi = true
		await _bekle(0.5)
		await _kart_ac().kapandi
	if not yerden:
		await get_tree().create_timer(2.2 if ilk else 0.7).timeout
	AudioManager.ses("duduk")
	oyuncu.movement_enabled = true
	gostergeler(true)
	sef.basla()
	if not yerden:
		var bastan : bool = GameManager.dovus_hafiza.get("bastan", false)
		GameManager.dovus_hafiza.bastan = false
		atisma.konus("ruya" if bastan else ("tekrar" if GameManager.sef_yenilgisi > 0 else "basla"), 1.0, true)

# Alain düştüğü yerden kalkar, uzaklaşan şef omzunun üstünden bakıp döner
func _yerden_kalk():
	var x : float = kalkis.x
	var taraf : float = kalkis.taraf
	var sef_x : float = kalkis.sef_x
	kalkis = {}
	if absf(sef_x - x) < 280.0:
		sef_x = x + taraf * 280.0
	if sef_x < 90.0 or sef_x > GENISLIK - 90.0:
		sef_x = x - taraf * 280.0
	var sefe := signf(sef_x - x)
	oyuncu.global_position.x = x
	oyuncu.player_sprite.flip_h = taraf < 0.0
	oyuncu.yat()
	sef.global_position.x = sef_x
	sef.yon = sefe
	sef.gec(sef.SAHNE)
	_kamera_yerlestir(1.0)
	await _bekle(0.7)
	oyuncu.kalk()
	await _bekle(0.5)
	sef.durus = 22
	sef.yon = -sefe
	atisma.replik(atisma.kalkis_sozleri())
	while oyuncu.kalkiyor:
		await get_tree().physics_frame
	oyuncu.player_sprite.flip_h = sefe < 0.0
	await _bekle(0.4)
	sef.gec(sef.GIRIS)
func _kart_ac():
	var k := preload("res://Scripts/HamleKarti.gd").new()
	add_child(k)
	return k

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_H and not bitti and oyuncu.movement_enabled:
		_kart_ac()

func _kamera_kur():
	kamera = Camera2D.new()
	kamera.limit_left = 0
	kamera.limit_right = int(GENISLIK)
	add_child(kamera)
	kamera.make_current()
	_kamera_yerlestir(1.0)

# ikisini de ekranda tutar, uzaklaşınca açılır
func _kamera_yerlestir(oran : float):
	var uzak := absf(sef.global_position.x - oyuncu.global_position.x)
	var z := lerpf(1.5, 1.05, clampf((uzak - 220.0) / 620.0, 0.0, 1.0)) + yakinlik + odak_guc * odak_yakin
	kamera.zoom = kamera.zoom.lerp(Vector2.ONE * z, oran)
	# çok uzaklaşırlarsa kamera Alain'i bırakmaz
	var orta : float = oyuncu.global_position.x + clampf((sef.global_position.x - oyuncu.global_position.x) / 2.0, -430.0, 430.0)
	if odak:
		orta = lerpf(orta, odak.global_position.x, odak_guc * odak_pay)
	var yuk := 648.0 / kamera.zoom.y
	kamera.position = Vector2(lerpf(kamera.position.x, orta, oran), ZEMIN_Y + 76.0 - yuk / 2.0)

func _process(delta):
	yakinlik = move_toward(yakinlik, 0.0, delta * 0.5)
	kil_bekle -= delta
	_sinema_ilerle(delta)
	_kamera_yerlestir(minf(delta * kamera_hizi, 1.0))
	gecikmeli.value = move_toward(gecikmeli.value, can_cubugu.value, delta * 9.0)
	alain_gecikmeli.value = move_toward(alain_gecikmeli.value, alain_cubugu.value, delta * 24.0)
	_ipucu_guncelle()
	_sifa_kontrol(delta)
	if dustu:
		yakinlik = move_toward(yakinlik, 0.55, delta * 0.8)
		if gecilebilir and Input.is_action_just_pressed("Jump"):
			_dusus_bitti()
	# bölüm yazısı çıkınca alttaki şerit çekilsin
	if atmosfer_yazisi == null:
		atmosfer_yazisi = get_tree().get_first_node_in_group("Atmosfer").kutu
	serit.visible = atmosfer_yazisi.modulate.a < 0.05
	if not isiklar.is_empty():
		isiklar[0].global_position = oyuncu.global_position + Vector2(0, -60)
		isiklar[1].global_position = sef.global_position + Vector2(sef.yon * 50.0, -80)
	# karanlıkta ara sıra şimşek çakar
	if sef.asama >= 2 and not bitti and not sahneler.suruyor:
		simsek -= delta
		if simsek <= 0.0:
			simsek = randf_range(3.5, 7.0)
			_simsek_cak()
		_yildirim_kontrol(delta)
	if tekrar_acik and Input.is_physical_key_pressed(KEY_F):
		tekrar_acik = false
		GameManager.bolumu_yeniden_baslat()

func _isik_kur():
	karanlik = CanvasModulate.new()
	get_parent().add_child.call_deferred(karanlik)
	for renk in [Color(0.75, 0.8, 1.0), Color(1.0, 0.86, 0.6)]:
		var l := PointLight2D.new()
		l.texture = Efekt.isik_dokusu
		l.texture_scale = 3.4
		l.color = renk
		l.energy = 0.0
		add_child(l)
		isiklar.append(l)

func _simsek_cak():
	var koyu := Color(0.5, 0.5, 0.64)
	var parlak := Color(1.0, 1.0, 1.15) if Efekt.parlama_acik else Color(0.6, 0.6, 0.75)
	var tw := create_tween()
	tw.tween_property(karanlik, "color", parlak, 0.04)
	tw.tween_property(karanlik, "color", koyu, 0.5)
	if randf() < 0.6:
		AudioManager.ses("gok_gurultusu", -12.0, 0.15)

# Işıklar sönünce çatıya yıldırım düşmeye başlar. İlk düşen hep Alain'in olduğu yeri seçer
func _yildirim_kontrol(delta):
	if dustu or not oyuncu.movement_enabled or oyuncu.tutuldu or oyuncu.ucuyor or sef.durum == sef.OFKE:
		return
	yildirim_bekle -= delta
	if yildirim_bekle > 0.0:
		return
	yildirim_bekle = randf_range(6.0, 9.0) if sef.asama == 2 else randf_range(4.5, 6.5)
	_yildirim_at(oyuncu.global_position.x)
	if sef.asama == 3: # son aşamada ikincisi kaçtığı tarafa düşer
		await _bekle(0.45)
		if not (dustu or bitti):
			_yildirim_at(oyuncu.global_position.x + oyuncu.yon() * 150.0)

func _yildirim_at(x : float):
	# yakında paratoner varsa yıldırım ona gider
	for p in get_tree().get_nodes_in_group("Paratoner"):
		if absf(p.global_position.x - x) < 150.0:
			x = p.global_position.x
	var y := preload("res://Scripts/Yildirim.gd").new()
	y.position = Vector2(clampf(x, 100.0, GENISLIK - 100.0), ZEMIN_Y)
	get_parent().add_child(y)

# Aşama değişince uzaktaki sağlam bir bacaya yıldırım düşer
func _bacaya_yildirim():
	for b in get_tree().get_nodes_in_group("Baca"):
		if not b.kirik and absf(b.global_position.x - oyuncu.global_position.x) > 160.0:
			b.catlak = true
			var y := preload("res://Scripts/Yildirim.gd").new()
			y.position = Vector2(b.global_position.x, ZEMIN_Y)
			y.uyari = 0.5
			get_parent().add_child(y)
			return

func _dalgalari_sil():
	for d in get_parent().get_children():
		if d.get_script() == preload("res://Scripts/Dalga.gd"):
			d.queue_free()

func _alani_bosalt():
	get_tree().call_group("Iskele", "birak")
	get_tree().call_group("Yildirim", "queue_free")

func _asama(no : int):
	if dustu:
		return
	sinema(sef, 1.3)
	Engine.time_scale = 0.45
	get_tree().create_timer(0.45, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
	# her aşamada Alain biraz toparlanır
	oyuncu.iyiles(30)
	if sahneler.izlenmedi("asama%d" % no):
		_alani_bosalt()
		_dalgalari_sil()
		await sahneler.ara(no)
		sahneler.ara_bitti()
	else:
		atisma.konus("asama%d" % no, 1.0, true)
	_ortam_degis(no)

func _ortam_degis(no : int):
	var atmosfer = get_tree().get_first_node_in_group("Atmosfer")
	_bacaya_yildirim()
	if no == 2:
		get_tree().call_group("DuvarLambasi", "sondur")
		for l in isiklar:
			create_tween().tween_property(l, "energy", 0.75, 0.8)
		simsek = 3.0
		_simsek_cak()
		atmosfer.duyuru("IŞIKLAR SÖNDÜ", "Yerdeki parıltıdan kaç, şefi altına çek")
	else:
		isiklar[1].color = Color(1.0, 0.4, 0.3)
		isiklar[1].energy = 1.1
		atmosfer.duyuru("ŞEF ÇILDIRDI", "Kör eder etmez üstüne koşuyor")

func _ekran_kur():
	var ust := CanvasLayer.new()
	ust.layer = 2
	add_child(ust)
	perde = ColorRect.new()
	perde.color = Color(1, 1, 1, 0)
	perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ust.add_child(perde)
	for i in 2:
		var bant := ColorRect.new()
		bant.color = Color(0.02, 0.01, 0.03)
		bant.size = Vector2(1400, 46)
		bant.position = Vector2(-120, -46 if i == 0 else 648)
		bant.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ust.add_child(bant)
		bantlar.append(bant)
	cubuk_kutu = Control.new()
	cubuk_kutu.set_anchors_preset(Control.PRESET_CENTER_TOP)
	cubuk_kutu.modulate.a = 0.0
	ust.add_child(cubuk_kutu)
	var ad := Arayuz.yazi("BEKÇİ ŞEFİ", 26)
	ad.position = Vector2(-280, 14)
	cubuk_kutu.add_child(ad)
	var sef_yeri := Rect2(-280, 54, 560, 18)
	gecikmeli = _cubuk(cubuk_kutu, sef_yeri, sef.tam_can, Color(1.0, 0.85, 0.6), ZEMIN_RENGI)
	can_cubugu = _cubuk(cubuk_kutu, sef_yeri, sef.tam_can, Color(0.72, 0.1, 0.13), Color(0, 0, 0, 0))
	# aşamaların başladığı yerler
	for o in [0.25, 0.5]:
		var c := ColorRect.new()
		c.color = Color(0.08, 0.05, 0.1)
		c.position = Vector2(-280 + 560 * o - 1, 55)
		c.size = Vector2(3, 16)
		cubuk_kutu.add_child(c)

	_alain_ekrani(ust)
	atisma = preload("res://Scripts/Atisma.gd").new()
	atisma.oyuncu = oyuncu
	atisma.sef = sef
	atisma.katman = ust
	add_child(atisma)
	sahneler = preload("res://Scripts/SefSahneleri.gd").new()
	add_child(sahneler)
	sahneler.kur(self)

# Dövüşte kalp yerine can çubuğu var, tek darbe bir kalbi götürmesin
func _alain_ekrani(ust : CanvasLayer):
	var kalpler = get_parent().get_node_or_null("UserInterface/GameUI/Lives")
	if kalpler:
		kalpler.hide()
	alain_kutu = Control.new()
	alain_kutu.position = Vector2(40, 0)
	alain_kutu.modulate.a = 0.0
	ust.add_child(alain_kutu)
	var ad := Arayuz.yazi("ALAIN", 22)
	ad.position = Vector2(0, 92)
	alain_kutu.add_child(ad)
	var yer := Rect2(0, 126, 220, 16)
	alain_gecikmeli = _cubuk(alain_kutu, yer, oyuncu.TAM_CAN, Color(1.0, 0.85, 0.6), ZEMIN_RENGI)
	alain_cubugu = _cubuk(alain_kutu, yer, oyuncu.TAM_CAN, Color(0.42, 0.66, 0.42), Color(0, 0, 0, 0))
	serit = HBoxContainer.new()
	serit.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	serit.grow_horizontal = Control.GROW_DIRECTION_BOTH
	serit.grow_vertical = Control.GROW_DIRECTION_BEGIN
	serit.offset_bottom = -8
	serit.offset_top = -8
	serit.add_theme_constant_override("separation", 8)
	serit.modulate.a = 0.0
	ust.add_child(serit)
	for s in SERIT:
		serit.add_child(Arayuz.tus(s[0], 16))
		serit.add_child(Arayuz.yazi(s[1] + "   ", 17))
	ipucu = HBoxContainer.new()
	ipucu.add_theme_constant_override("separation", 8)
	ipucu.add_child(Arayuz.tus("", 24))
	ipucu.add_child(Arayuz.yazi("", 24, Arayuz.TURUNCU))
	ipucu.hide()
	ust.add_child(ipucu)

func _alain_can(can : int):
	if can < alain_cubugu.value:
		hasar_aldi = true
		if can > 0 and can <= 30:
			atisma.fark_et("can_az")
		atisma.konus("alain_yedi", 0.45)
		var tw := create_tween()
		alain_kutu.position.x = 50.0
		tw.tween_property(alain_kutu, "position:x", 40.0, 0.18)
	alain_cubugu.value = can
	alain_cubugu.get_theme_stylebox("fill").bg_color = Color(0.85, 0.2, 0.16) if can <= 30 else Color(0.42, 0.66, 0.42)

func _hak_yazisi() -> String:
	match GameManager.kalkma_hakki:
		0: return "kalkmayı dene"
		1: return "kalk, son hakkın"
	return "kalk, %d hakkın var" % GameManager.kalkma_hakki

func _ipucu_sec() -> Array:
	if dustu:
		return ["SPACE", _hak_yazisi()] if gecilebilir else []
	if bitti or oyuncu.bitti or not oyuncu.movement_enabled or oyuncu.ucuyor:
		return []
	if sef.durum == sef.KOLBUK:
		return ["F", "ŞİMDİ!" if sef.dirsek_ani() else "bekle..."] if sef.cirp_eski == 0 else []
	if oyuncu.tutuldu:
		return ["F  F  F", "KURTUL!"]
	if oyuncu.kor > 0.0:
		return ["E", "korun"] if oyuncu.kor_gecen > oyuncu.KOR_DONMA else []
	for y in get_tree().get_nodes_in_group("Yildirim"):
		if not y.dustu and absf(y.global_position.x - oyuncu.global_position.x) < 80.0:
			return ["A / D", "yıldırım, kaç"]
	for d in get_parent().get_children():
		if d.get_script() == preload("res://Scripts/Dalga.gd"):
			var fark : float = oyuncu.global_position.x - d.global_position.x
			if fark * d.yon > 0.0 and absf(fark) < 230.0:
				return ["SPACE", "zıpla"]
	match sef.durum:
		sef.NISAN: return ["S", "eğil"]
		sef.GERIL: return ["E", "korun"] if absf(sef._fark()) < 260.0 else []
		sef.TEKME_AT: return ["E", "korun"] if absf(sef._fark()) < 200.0 else []
		sef.INDIR: return ["SHIFT", "kaç"] if absf(sef._fark()) < 300.0 else []
		sef.KOS_HAZIR, sef.KOS: return ["E", "korun"]
		sef.SIC_HAZIR, sef.SIC, sef.TUT_HAZIR, sef.TUT: return ["SHIFT", "kaç"]
		sef.SERSEM: return ["F", "vur!"]
	if oyuncu.can <= 70 and get_tree().get_first_node_in_group("Sifa"):
		return ["A / D", "kalbi al"]
	return []

func _ipucu_guncelle():
	var secim := _ipucu_sec()
	ipucu.visible = not secim.is_empty()
	if secim.is_empty():
		ipucu_yazi = ""
		return
	if secim[0] + secim[1] != ipucu_yazi:
		ipucu_yazi = secim[0] + secim[1]
		ipucu.get_child(0).text = secim[0]
		ipucu.get_child(1).text = secim[1]
		ipucu.reset_size()
	# zıplasa da yazı zeminde kalsın
	var yer : Vector2 = oyuncu.get_canvas_transform() * Vector2(oyuncu.global_position.x, ZEMIN_Y)
	ipucu.position = Vector2(clampf(yer.x - ipucu.size.x / 2.0, 12.0, 1140.0 - ipucu.size.x), minf(yer.y + 10.0, 560.0))
	# acil olanlar yanıp sönsün
	ipucu.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.02)

func _cubuk(kutu : Control, yer : Rect2, tam : float, renk : Color, zemin : Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.step = 0.01
	b.max_value = tam
	b.value = tam
	b.position = yer.position
	b.size = yer.size
	for s in [["background", zemin], ["fill", renk]]:
		var k := StyleBoxFlat.new()
		k.bg_color = s[1]
		k.set_corner_radius_all(3)
		b.add_theme_stylebox_override(s[0], k)
	kutu.add_child(b)
	return b

func _can_goster(can : int, _en_fazla : int):
	can_cubugu.value = can
	sef_yedi += 1
	if not hasar_aldi and can * 10 <= sef.tam_can * 6:
		atisma.fark_et("hasarsiz")
	if sef_yedi % 4 == 0:
		atisma.konus("sef_yedi", 0.6)
	yakinlik = maxf(yakinlik, 0.07)
	# çubuk da sarsılsın
	var tw := create_tween()
	cubuk_kutu.position.y = 5.0
	tw.tween_property(cubuk_kutu, "position:y", 0.0, 0.15)

func kor_et():
	var renk := Color.WHITE if Efekt.parlama_acik else Color(0.5, 0.48, 0.55)
	cinlama.play()
	perde.color = Color(renk, 0.0)
	var tw := create_tween()
	tw.tween_property(perde, "color:a", 1.0 if Efekt.parlama_acik else 0.9, 0.04 if Efekt.parlama_acik else 0.2)
	tw.tween_interval(0.35)
	# beyazlık açılsa da gözünün önünde bir süre soluk iz kalır
	tw.tween_property(perde, "color:a", 0.3, 0.55).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(perde, "color:a", 0.0, 0.8)

# Kulak çınlaması dosya değil, burada üretilen ince bir ses
func _cinlama_kur():
	var hiz := 22050
	var veri := PackedByteArray()
	veri.resize(hiz * 2 * 2)
	for i in hiz * 2:
		var s := float(i) / hiz
		var d := sin(TAU * 3100.0 * s) * 0.16 * minf(s * 60.0, 1.0) * pow(1.0 - s / 2.0, 2.0)
		veri.encode_s16(i * 2, int(d * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = hiz
	w.data = veri
	cinlama = AudioStreamPlayer.new()
	cinlama.stream = w
	cinlama.bus = "Efekt"
	cinlama.volume_db = -8.0
	add_child(cinlama)

# Vuruşun değdiği yerde açılan halka
func vurus_halkasi(yer : Vector2, agir : bool):
	var h := Line2D.new()
	for i in 25:
		h.add_point(Vector2.from_angle(TAU * i / 24.0) * 10.0)
	h.width = 5.0 if agir else 3.0
	h.default_color = Color(1, 0.96, 0.85, 0.95)
	h.z_index = 6
	get_parent().add_child(h)
	h.global_position = yer
	var tw := h.create_tween().set_parallel()
	tw.tween_property(h, "scale", Vector2.ONE * (7.0 if agir else 3.6), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(h, "width", 0.3, 0.22)
	tw.tween_property(h, "modulate:a", 0.0, 0.22)
	tw.chain().tween_callback(h.queue_free)

# Alain yaralıysa ara sıra, şeften uzak tarafa bir kalp iner
func _sifa_kontrol(delta):
	if bitti or dustu or oyuncu.can > 70 or not oyuncu.movement_enabled or get_tree().get_first_node_in_group("Sifa"):
		return
	sifa_bekle -= delta
	if sifa_bekle > 0.0:
		return
	sifa_bekle = 11.0
	var kacis := -signf(sef.global_position.x - oyuncu.global_position.x)
	var x : float = oyuncu.global_position.x + kacis * 170.0
	if x < 110.0 or x > GENISLIK - 110.0: # köşeye sıkıştıysa öbür tarafa insin
		x = sef.global_position.x - kacis * 260.0
	var k := preload("res://Scripts/Sifa.gd").new()
	k.position = Vector2(clampf(x, 110.0, GENISLIK - 110.0), ZEMIN_Y - 300.0)
	k.zemin = ZEMIN_Y
	get_parent().add_child(k)

const BASUCU := 104.0 # Alain'in başının dibi

# Alain'in canı bitince: şef başında dikilir, bakar, bir şey der ve gider
func alain_dustu():
	if dustu:
		return
	dustu = true
	_alani_bosalt()
	get_tree().call_group("Sifa", "queue_free")
	atisma.bitir()
	AudioManager.muzik("")
	_dalgalari_sil()
	gostergeler(false)
	await _bekle(0.5)
	while not sef.is_on_floor():
		await get_tree().physics_frame
	sef.gec(sef.SAHNE)
	# şefin durabileceği tarafa doğru düşsün
	var taraf := 1.0 if sef.global_position.x >= oyuncu.global_position.x else -1.0
	var yer : float = oyuncu.global_position.x + taraf * BASUCU
	if yer > GENISLIK - 90.0 or yer < 90.0:
		taraf = -taraf
	oyuncu.player_sprite.flip_h = taraf < 0.0
	await _bekle(0.7)
	gecilebilir = true
	AudioManager.ses("inis", -6.0)
	await _bekle(1.0)
	if kapandi:
		return
	# yanına gelir, başında dikilir
	await _yurut(oyuncu.global_position.x + taraf * BASUCU, 9.0)
	if kapandi:
		return
	sef.yon = -taraf
	await _bekle(1.8)
	if kapandi:
		return
	await atisma.sahne_sozu("S", atisma.pisman_sozu(), 2.6)
	if kapandi:
		return
	await _bekle(1.3)
	if kapandi:
		return
	# dokunmadan gider, yarı yolda durup omzunun üstünden bir kere daha bakar
	var git := taraf
	if sef.global_position.x + git * 170.0 > GENISLIK - 80.0 or sef.global_position.x + git * 170.0 < 80.0:
		git = -git
	await _yurut(sef.global_position.x + git * 170.0, 4.0)
	if kapandi:
		return
	sef.yon = signf(oyuncu.global_position.x - sef.global_position.x)
	sef.durus = 22
	await _bekle(1.5)
	if kapandi:
		return
	sef.durus = 21
	sef.sahne_hedef = sef.global_position.x + git * 400.0
	await _bekle(1.4)
	if kapandi:
		return
	_dusus_bitti()

func _bekle(sn : float):
	await get_tree().create_timer(sn, false).timeout

func _yurut(x : float, en_cok : float):
	adim += 1
	var benim := adim
	sef.sahne_hedef = x
	var gecen := 0.0
	while benim == adim and sef.sahne_hedef != INF and gecen < en_cok:
		await get_tree().physics_frame
		gecen += get_physics_process_delta_time()
	if benim == adim:
		sef.sahne_hedef = INF

func _dusus_bitti():
	if kapandi:
		return
	kapandi = true
	gecilebilir = false
	if GameManager.kalkma_hakki <= 0:
		_son_deneme()
		return
	GameManager.kalkma_hakki -= 1
	GameManager.lives = 1 # can bitti, dövüş baştan
	GameManager.lose_life()
	kalkis = {"no": GameManager.sef_yenilgisi, "x": oyuncu.global_position.x, "taraf": -1.0 if oyuncu.player_sprite.flip_h else 1.0, "sef_x": sef.global_position.x}

# Hakkı bittiyse doğrulmaya çalışır ama kolları taşımaz. Giden şef sesi duyup geri gelir
func _son_deneme():
	adim += 1
	sef.sahne_hedef = INF
	atisma.kes()
	oyuncu.dogrulamadi()
	var taraf := 1.0 if sef.global_position.x >= oyuncu.global_position.x else -1.0
	await _bekle(0.6)
	sef.yon = -taraf
	sef.durus = 22 if absf(sef.global_position.x - oyuncu.global_position.x) > BASUCU + 30.0 else 21
	await _bekle(0.95)
	AudioManager.ses("inis", -3.0)
	Efekt.toz(oyuncu.global_position + Vector2(0, -4), 6)
	await _bekle(0.8)
	sef.durus = 21
	if absf(sef.global_position.x - oyuncu.global_position.x) > BASUCU + 10.0:
		sef.sahne_hizi = 170.0
		await _yurut(oyuncu.global_position.x + taraf * BASUCU, 7.0)
		sef.yon = -taraf
	await _bekle(1.2)
	for s in atisma.son_sozler():
		await atisma.sahne_sozu("S", s, 1.2 + s.length() * 0.04)
		await _bekle(1.0)
	await _karart()
	GameManager.sef_yenilgisi += 1
	GameManager.olum_sayisi += 1
	GameManager.kalkma_hakki = GameManager.KALKMA_HAKKI
	GameManager.score = GameManager.level_start_score
	GameManager.dovus_hafiza.bastan = true
	kalkis = {}
	SceneTransition.load_scene(load("res://Scenes/Arayuz/SefKarsilasma.tscn"))

func _karart():
	var ust := CanvasLayer.new()
	ust.layer = 3
	add_child(ust)
	var siyah := ColorRect.new()
	siyah.color = Color(0.02, 0.01, 0.03)
	siyah.modulate.a = 0.0
	siyah.set_anchors_preset(Control.PRESET_FULL_RECT)
	ust.add_child(siyah)
	var kutu := VBoxContainer.new()
	kutu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	kutu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	kutu.grow_vertical = Control.GROW_DIRECTION_BOTH
	kutu.add_theme_constant_override("separation", 10)
	kutu.modulate.a = 0.0
	ust.add_child(kutu)
	for s in [["ALAIN EVE VARAMADI", 52, Arayuz.KREM], ["Saat yine aynı yerde durdu.", 24, Arayuz.TURUNCU], ["SPACE: baştan dene", 20, Color(Arayuz.KREM, 0.6)]]:
		var l := Arayuz.yazi(s[0], s[1], s[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		kutu.add_child(l)
	var tw := create_tween()
	tw.tween_property(siyah, "modulate:a", 1.0, 2.2)
	tw.tween_property(kutu, "modulate:a", 1.0, 0.8)
	await tw.finished
	var gecen := 0.0
	while gecen < 8.0 and not Input.is_action_just_pressed("Jump"):
		await get_tree().process_frame
		gecen += get_process_delta_time()

func _yenildi():
	bitti = true
	_alani_bosalt()
	atisma.bitir()
	sahneler.siluet()
	gostergeler(false)
	GameManager.sure_isliyor = false
	_dalgalari_sil()
	oyuncu.kazan()
	AudioManager.muzik("")
	yakinlik = 0.45
	await get_tree().create_timer(0.15, true, false, true).timeout
	Engine.time_scale = 0.25
	await get_tree().create_timer(1.1, true, false, true).timeout
	Engine.time_scale = 1.0
	for l in isiklar:
		create_tween().tween_property(l, "energy", 0.0, 1.5)
	create_tween().tween_property(karanlik, "color", Color.WHITE, 1.5)
	await get_tree().create_timer(1.8).timeout
	if sahneler.vedalas:
		await sahneler.final()
	var atmosfer = get_tree().get_first_node_in_group("Atmosfer")
	if sonraki_sahne != "":
		atmosfer.duyuru("ŞEF PES ETTİ", "Artık eve gidebilirsin")
		await get_tree().create_timer(3.0).timeout
		SceneTransition.load_scene(load(sonraki_sahne))
		return
	atmosfer.duyuru("ŞEF PES ETTİ", "F: tekrar dövüş   ESC: menü")
	tekrar_acik = true