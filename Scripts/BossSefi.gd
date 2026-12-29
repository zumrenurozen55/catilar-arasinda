extends CharacterBody2D

# Bekçi şefi, son dövüş. Can azaldıkça üç aşamadan geçer:
# 1) fener ve vuruş  2) ışıklar söner, zıplayıp yere vurur  3) kör edip hemen üstüne koşar

signal can_degisti(can, en_fazla)
signal asama_degisti(no)
signal yenildi
signal olay(ad) # laf atışması için

enum {GIRIS, DUR, YURU, NISAN, PARLA, GERIL, SALLA, TOPARLA, KOS_HAZIR, KOS, SIC_HAZIR, SIC, SERSEM, OFKE, YENIK, TUT_HAZIR, TUT, TUTTU, FIRLAT, SAHNE, GARIP, SABIR, TEKME_AT, INDIR, KARSILA, KOLBUK, DURAKLA}

const EN_FAZLA_CAN := 90
const OLCEK := 0.5
const YERCEKIMI := 1900.0
const FENER_UCU := Vector2(122, -177) * OLCEK
const FENER_MENZIL := 780.0
const PES_PESE := [1, 2, 2]   # aşamaya göre arka arkaya kaç kere vurur
const GARIP_SURE := 7.0       # Alain bu kadar saldırmazsa şef garipser
const SABIR_SURE := 14.0      # bu kadar saldırmazsa sabrı taşar
const GARIP_KARE := 35
const KOR_SURE := 1.7         # fener vurunca Alain bu kadar süre göremez
const DIRSEK_AN := [0.95, 1.4] # kolu bükülüyken F'nin işe yaradığı aralık
const DENGE_SINIRI := 18       # bu kadar hasarda sersemler
const UST_USTE := 5            # arka arkaya bu kadar yiyince beklemeden karşılık verir

@onready var sprite : Sprite2D = $Sprite2D

var tam_can := maxi(EN_FAZLA_CAN - 13 * GameManager.sef_yenilgisi, 38)
var can := tam_can
# her yenilgiden sonra biraz daha yavaş ve daha hafif vurur
var yorgun := minf(1.0 + 0.1 * GameManager.sef_yenilgisi, 1.5)
var asama := 1
var durum := GIRIS
var t := 0.0
var yon := -1.0
var oyuncu
var arena
var bekleme := 0.8
var kalan_vurus := 0
var bekletildi := 0.0       # Alain ne zamandır saldırmıyor
var gecikme := 0.0          # vuruşu bekletip şemsiyeyi erken açtırır
var son_hamle := ""         # Alain'in az önce başladığı hamle
var kol_sansi := 0.45
var cirp_eski := 0
var kurtulma := -1.0        # elinden kurtulma karesi ne zaman başladı
var duraksadi := false
var aci := 0.0
var aci_kare := 45
var sersem_kare := 45
var ust_uste := 0
var ust_uste_bekle := 0.0
var kararsiz := false       # garipsedi, ağırdan alıyor
var ofkeli := 0.0           # sabrı taştı, bu kadar saniye daha hızlı
var degdi := false
var denge := 0            # sersemleyene kadar yediği hasar
var fener_bekle := 0.0
var sersem_sure := 1.5
var tut_bekle := 6.0       # sıradaki yakalama denemesine kalan süre
var havalanma_bekle := 0.0 # tekmeyle üst üste havaya kaldırılmasın
var son_saldiri := -1
var isinlar : Array[Polygon2D] = [] # iç içe huzmeler, kenarı yumuşak dursun
var parilti : Sprite2D
var kol : Sprite2D # kol bükerken Alain'in önünde duran kolu, eli onun kolunu kavrasın
var golge_say := 0
var yaylanma := Vector2.ONE

func _ready():
	add_to_group("Boss")
	z_index = 1 # zeminin önünde dursun
	oyuncu = get_tree().get_first_node_in_group("Player")
	add_collision_exception_with(oyuncu) # Alain'in içinden geçer, ona takılıp durmaz
	arena = get_tree().get_first_node_in_group("Arena")
	for en in [1.0, 0.9, 0.8, 0.7, 0.6, 0.5, 0.4, 0.3, 0.2, 0.1]:
		isinlar.append(_isin_yap(en))
	parilti = Efekt.isik(Color(1, 0.95, 0.75), 120)
	parilti.hide()
	add_child(parilti)
	var golge := preload("res://Scripts/Golge.gd").new()
	golge.genislik = 78.0
	sprite.position.y = 4.0 # arka ayak da zemine bassın
	add_child(golge)
	kol = Sprite2D.new()
	kol.texture = sprite.texture
	kol.hframes = sprite.hframes
	kol.vframes = sprite.vframes
	kol.frame = 34
	kol.offset = sprite.offset
	kol.position = sprite.position
	kol.z_index = 1
	kol.hide()
	add_child(kol)
	kare(0)

func _isin_yap(en : float) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2(0, -7 * en), Vector2(FENER_MENZIL, -95 * en), Vector2(FENER_MENZIL, 60 * en), Vector2(0, 7 * en)])
	p.vertex_colors = PackedColorArray([Color(1, 0.97, 0.82, 0.95), Color(1, 0.95, 0.75, 0.0), Color(1, 0.95, 0.75, 0.0), Color(1, 0.97, 0.82, 0.95)])
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	p.material = m
	p.z_index = 3
	p.hide()
	add_child(p)
	return p

func kare(no : int):
	sprite.frame = no

func gec(yeni : int):
	# elindeyken başka bir şeye geçerse Alain havada asılı kalmasın
	if oyuncu.tutuldu and yeni not in [TUTTU, FIRLAT, KOLBUK]:
		oyuncu.kurtul(yon)
	durum = yeni
	t = 0.0
	degdi = false

func basla():
	gec(NISAN) # dövüş hep fenerle açılır

func _fark() -> float:
	return oyuncu.global_position.x - global_position.x

func _oyuncuya_don():
	if absf(_fark()) > 6.0:
		yon = signf(_fark())

# aşama ilerledikçe hazırlık süreleri kısalır
func _hiz(sn : float) -> float:
	var huy := 0.7 if ofkeli > 0.0 else (1.35 if kararsiz else 1.0)
	return sn * [1.15, 1.0, 0.86][asama - 1] * yorgun * huy

func _physics_process(delta):
	t += delta
	fener_bekle -= delta
	tut_bekle -= delta
	havalanma_bekle -= delta
	aci -= delta
	_sabir_say(delta)
	_hamleyi_tani()
	ust_uste_bekle -= delta
	if ust_uste_bekle <= 0.0:
		ust_uste = 0
	velocity.y += YERCEKIMI * delta
	if durum != SIC:
		velocity.x = move_toward(velocity.x, 0.0, 2600.0 * delta)
	if oyuncu.bitti and durum in [DUR, YURU]:
		_nefes()
		move_and_slide()
		_goster(delta)
		return
	match durum:
		GIRIS: _nefes()
		DUR: _dur()
		YURU: _yuru()
		NISAN: _nisan()
		PARLA: _parla()
		GERIL: _geril()
		SALLA: _salla()
		TOPARLA:
			if t > (0.85 if sprite.frame in [5, 15, 43] else 0.4):
				_dinlen(0.75)
		KOS_HAZIR: _kos_hazir()
		KOS: _kos()
		SIC_HAZIR: _sic_hazir()
		SIC: _sic()
		SERSEM: _sersem()
		OFKE: _ofke()
		TUT_HAZIR: _tut_hazir()
		TUT: _tut()
		TUTTU: _tuttu()
		FIRLAT: _firlat()
		SAHNE: _sahne()
		GARIP: _garip()
		SABIR: _sabir()
		TEKME_AT: _tekme_at()
		INDIR: _indir()
		KARSILA: _karsila()
		KOLBUK: _kolbuk()
		DURAKLA: _durakla()
	move_and_slide()
	_goster(delta)

func _goster(delta):
	sprite.flip_h = yon < 0.0
	if aci > 0.0 and durum in [DUR, YURU]:
		kare(aci_kare)
	yaylanma = yaylanma.lerp(Vector2.ONE, minf(delta * 11.0, 1.0))
	sprite.scale = yaylanma * OLCEK
	kol.visible = durum == KOLBUK and kurtulma < 0.0
	kol.flip_h = sprite.flip_h
	kol.scale = sprite.scale
	var acik := durum == NISAN and t > _hiz(0.3) or durum == PARLA
	parilti.visible = acik
	parilti.position = Vector2(FENER_UCU.x * yon, FENER_UCU.y)
	for i in isinlar:
		i.visible = acik
		i.position = parilti.position
		i.scale.x = yon

func _isin_guc(guc : float):
	for i in isinlar:
		i.modulate.a = guc * 0.4

func _nefes():
	if durum != GIRIS and (ofkeli > 0.0 or asama == 3): # sinirliyken gardı da değişir
		kare(38 if fmod(t, 0.7) < 0.35 else 39)
	else:
		kare(0 if fmod(t, 1.0) < 0.5 else 1)

func _dinlen(sn : float):
	bekleme = _hiz(sn)
	gec(DUR)

func _dur():
	_nefes()
	_oyuncuya_don()
	if t > bekleme:
		if not _huy_degisti():
			_saldiri_sec()

# --- Alain saldırmayınca: önce garipser ve ağırdan alır, sonra sabrı taşar ---
func _sabir_say(delta):
	ofkeli -= delta
	if durum in [GIRIS, OFKE, YENIK, SAHNE, GARIP, SABIR, DURAKLA, SERSEM, TUTTU, KOLBUK, FIRLAT] or not oyuncu.movement_enabled or oyuncu.ucuyor or oyuncu.savrulma > 0.0:
		return
	if oyuncu.saldiri_zaman > 0.0 or oyuncu.hamle != "":
		bekletildi = 0.0
		kararsiz = false
	else:
		bekletildi += delta

# --- Alain'in alışkanlıkları. Dövüşler boyunca sayılır, yenilince de unutulmaz ---
func _biliyor(ad : String, esik : int) -> bool:
	var n : int = arena.atisma.hafiza.get("toplam", {}).get(ad, 0)
	return n >= esik and randf() < clampf(0.3 + 0.06 * (n - esik), 0.0, 0.65)

# Aynı özel hamle çok gelirse geri çekilip karşılar
func _hamleyi_tani():
	if oyuncu.hamle == son_hamle:
		return
	son_hamle = oyuncu.hamle
	if son_hamle == "" or durum not in [DUR, YURU, TOPARLA] or absf(_fark()) > 330.0:
		return
	if _biliyor(son_hamle, 4):
		olay.emit("tanidi_" + son_hamle)
		_oyuncuya_don()
		gec(KARSILA)

func _karsila():
	if t < 0.15:
		kare(38)
		velocity.x = -yon * 460.0
		return
	if sprite.frame != 44:
		_oyuncuya_don()
		velocity.x = yon * 420.0
		yaylanma = Vector2(1.14, 0.9)
		AudioManager.ses("savur", 3.0, 0.1)
	kare(44)
	var fark : Vector2 = oyuncu.global_position - global_position
	if t < 0.42 and not degdi and fark.x * yon > -30.0 and absf(fark.x) < 128.0 and absf(fark.y) < 170.0:
		degdi = oyuncu.darbe_al(global_position.x, 480.0) != "iska"
	if t > 0.55:
		_dinlen(0.4)

# Alain ayakta zor dururken bir kere vuramaz, durup bakar
func _durakla():
	kare(35)
	_oyuncuya_don()
	if t > 1.7:
		_dinlen(0.3)

func _vurusa_gec():
	son_saldiri = GERIL
	kalan_vurus = PES_PESE[asama - 1]
	gecikme = 0.0
	if _biliyor("Korunma", 5):
		gecikme = 0.34
		olay.emit("tanidi_Korunma")
	elif asama >= 2 and randf() < 0.25:
		gecikme = 0.3
	gec(GERIL)

func _huy_degisti() -> bool:
	if oyuncu.can <= 25 and not duraksadi:
		duraksadi = true
		gec(DURAKLA)
		olay.emit("tereddut")
		return true
	if bekletildi > SABIR_SURE and kararsiz:
		kararsiz = false
		bekletildi = 0.0
		ofkeli = 12.0
		gec(SABIR)
		olay.emit("sabir")
		return true
	if bekletildi > GARIP_SURE and not kararsiz and ofkeli <= 0.0:
		kararsiz = true
		gec(GARIP)
		olay.emit("garip")
		return true
	return false

func _garip():
	kare(GARIP_KARE)
	_oyuncuya_don()
	# lafı bitmeden saldırıya uğrarsa hemen toparlanır
	if oyuncu.saldiri_zaman > 0.0 or oyuncu.hamle != "":
		bekletildi = 0.0
		kararsiz = false
		_dinlen(0.2)
	elif t > 2.0:
		_dinlen(0.6)

func _sabir():
	kare(35 if t < 0.3 else (36 if t < 0.65 else 37))
	_oyuncuya_don()
	sprite.position.x = sin(t * 85.0) * 2.5 if t > 0.65 else 0.0
	if t > 1.15:
		sprite.position.x = 0.0
		son_saldiri = -1
		gec(KOS_HAZIR)

func _saldiri_sec():
	var uzak := absf(_fark())
	var secenek : Array[int] = []
	if oyuncu.global_position.y < global_position.y - 90.0 and oyuncu.is_on_floor():
		# iskeleye çıkıp saklanırsa peşinden sıçrar
		son_saldiri = SIC_HAZIR
		gec(SIC_HAZIR if uzak < 480.0 else YURU)
		return
	if uzak < 165.0:
		secenek = [GERIL, GERIL, TEKME_AT]
		if asama >= 2:
			secenek.append_array([SIC_HAZIR, INDIR])
	else:
		secenek = [YURU, KOS_HAZIR]
		if uzak < 300.0:
			secenek.append(INDIR)
		if fener_bekle <= 0.0 and uzak < FENER_MENZIL - 60.0:
			secenek.append_array([NISAN, NISAN])
		if asama >= 2:
			secenek.append_array([SIC_HAZIR, KOS_HAZIR])
	if tut_bekle <= 0.0 and uzak < 260.0:
		secenek.append_array([TUT_HAZIR, TUT_HAZIR])
	# aynı uzun saldırı üst üste gelmesin
	if son_saldiri != GERIL and secenek.size() > 1:
		secenek = secenek.filter(func(s): return s != son_saldiri)
	var secim : int = secenek.pick_random()
	son_saldiri = secim
	if secim == GERIL:
		_vurusa_gec()
	else:
		gec(secim)

func _yuru():
	_oyuncuya_don()
	velocity.x = yon * _yuru_hizi()
	kare(25 + int(t * _yuru_hizi() * 0.08) % 8)
	if absf(_fark()) < 125.0 and absf(oyuncu.global_position.y - global_position.y) < 90.0:
		_vurusa_gec()
	elif t > 1.6 or absf(_fark()) < 20.0:
		_dinlen(0.1)

func _yuru_hizi() -> float:
	return [150.0, 180.0, 210.0][asama - 1] * (1.4 if ofkeli > 0.0 else (0.55 if kararsiz else 1.0))

# --- Fener: önce titrer, sonra patlar ---
func _nisan():
	var hazir := _hiz(0.3)
	var sure := hazir + _hiz(0.75)
	if t < hazir:
		_oyuncuya_don()
		kare(6)
		return
	if sprite.frame == 6:
		AudioManager.ses("ui_sec", 2.0)
	kare(7 if t < sure - 0.2 else 8)
	var guc := 0.1 + 0.16 * absf(sin(t * 38.0))
	_isin_guc(guc)
	parilti.modulate.a = 0.5 + guc
	parilti.scale = Vector2.ONE * 0.7
	if t > sure:
		gec(PARLA)
		fener_bekle = 5.0
		AudioManager.ses("gok_gurultusu", -8.0, 0.1)
		Efekt.sars(7.0, 0.3)

func _parla():
	kare(8)
	var guc := clampf(1.0 - t / 0.45, 0.0, 1.0)
	_isin_guc(guc * 0.6)
	parilti.modulate.a = guc
	parilti.scale = Vector2.ONE * (2.0 + guc * 3.0)
	if not degdi and t < 0.16:
		var sonuc := _isik_degdi()
		if sonuc == "kor":
			degdi = true
			oyuncu.kor_ol(KOR_SURE)
			arena.kor_et()
			olay.emit("kor")
		elif sonuc == "geri":
			degdi = true
			Efekt.donma(0.12)
			AudioManager.ses("yetenek")
			sersemlet(2.0, 48) # fener elinden kayar
			return
	if t > 0.45:
		if degdi: # göz açtırmadan üstüne gider
			if asama == 1:
				gec(YURU)
			else:
				gec(INDIR if absf(_fark()) < 260.0 else KOS_HAZIR)
		else:
			_dinlen(0.3)

# Eğilen, atılan ya da şemsiyesini açan Alain'in gözüne ışık gelmez.
# Şemsiyeyi tam patlama anında açarsa ışık şefin gözüne döner.
func _isik_degdi() -> String:
	var fark := _fark()
	if fark * yon < 0.0 or absf(fark) > FENER_MENZIL or oyuncu.is_crouching or oyuncu.atilma_zaman > 0.0 or oyuncu.koruma > 0.0:
		return ""
	if oyuncu.global_position.y < global_position.y - 120.0:
		return ""
	if oyuncu.korunuyor and oyuncu.yon() == -yon:
		return "geri" if oyuncu.korunma_zaman < 0.3 else ""
	return "kor"

# --- Fenerle vuruş ---
func _geril():
	if t < _hiz(0.3):
		_oyuncuya_don()
	kare(2)
	sprite.position.x = sin(t * 70.0) * 1.5
	var ilk : bool = kalan_vurus == PES_PESE[asama - 1]
	if t > (_hiz(0.52) + gecikme if ilk else 0.26):
		gecikme = 0.0
		sprite.position.x = 0.0
		gec(SALLA)
		kalan_vurus -= 1
		velocity.x = yon * clampf(absf(_fark()) * 4.0, 200.0, 520.0)
		yaylanma = Vector2(1.14, 0.9)
		AudioManager.ses("savur", 3.0, 0.1)

func _salla():
	if kalan_vurus == 0 and PES_PESE[asama - 1] > 1:
		kare(44) # ikinci vuruş elinin tersiyle
	else:
		kare(3 if t < 0.05 else 4)
	if absf(_fark()) < 58.0:
		velocity.x = 0.0
	if t > 0.04 and t < 0.2 and not degdi and _onunde(122.0):
		var s : String = oyuncu.darbe_al(global_position.x, 460.0)
		if s == "karsilik":
			sersemlet(1.7)
			return
		degdi = s != "iska"
	if t < 0.24:
		return
	if kalan_vurus > 0:
		_oyuncuya_don()
		gec(GERIL)
		return
	var bosa := not degdi
	if asama >= 2 and bosa: # ıskalarsa fener yere iner, dalga çıkar
		_yere_vur(false)
	gec(TOPARLA)
	kare(5 if bosa else 4)

func _onunde(menzil : float) -> bool:
	var fark : Vector2 = oyuncu.global_position - global_position
	return fark.x * yon > -34.0 and absf(fark.x) < menzil and absf(fark.y) < 105.0

func _yere_vur(iki_yan : bool):
	for b in get_tree().get_nodes_in_group("Baca"):
		if absf(b.global_position.x - global_position.x - yon * 40.0) < 110.0:
			b.catla()
	Efekt.sars(11.0, 0.35)
	Efekt.toz(global_position + Vector2(yon * 60.0, -4), 14)
	AudioManager.ses("cokme", 0.0, 0.08)
	for y in ([1.0, -1.0] if iki_yan else [yon]):
		var d := preload("res://Scripts/Dalga.gd").new()
		d.yon = y
		get_parent().add_child(d)
		d.global_position = global_position + Vector2(y * 60.0, 0)

# --- Önden tekme: hasarı az, itmesi çok ---
func _tekme_at():
	var hazir := _hiz(0.36)
	if t < hazir:
		if t < hazir * 0.6:
			_oyuncuya_don()
		kare(40)
		sprite.position.x = sin(t * 60.0)
		return
	if sprite.frame != 41:
		sprite.position.x = 0.0
		kare(41)
		velocity.x = yon * 380.0
		yaylanma = Vector2(1.12, 0.92)
		AudioManager.ses("savur", 2.0, 0.1)
	if t < hazir + 0.16 and not degdi and _onunde(140.0):
		var s : String = oyuncu.darbe_al(global_position.x, 720.0, 1.4, 13)
		if s == "karsilik":
			sersemlet(1.6, 47)
			return
		degdi = s != "iska"
	if t > hazir + 0.34:
		_dinlen(0.5)

# --- İki elle tepeden indirme: şemsiyeyi kırar, kaçmak ya da tam anında açmak gerekir ---
func _indir():
	var hazir := _hiz(0.64)
	if t < hazir:
		if t < hazir * 0.75:
			_oyuncuya_don()
		kare(42)
		sprite.position.x = sin(t * 75.0) * (1.0 + 2.0 * t / hazir)
		velocity.x = yon * (120.0 if absf(_fark()) > 100.0 else 0.0)
		return
	sprite.position.x = 0.0
	if sprite.frame == 42:
		kare(43)
		yaylanma = Vector2(1.2, 0.82)
		velocity.x = yon * clampf(absf(_fark()) * 3.0, 0.0, 460.0)
	if t < hazir + 0.12:
		if not degdi and _onunde(120.0):
			var s : String = oyuncu.darbe_al(global_position.x, 520.0, 3.0, 19)
			if s == "karsilik":
				sersemlet(2.0, 48)
				return
			degdi = s != "iska"
		return
	_yere_vur(false)
	gec(TOPARLA)
	kare(43)

# --- Hücum: duvara çarparsa sersemler ---
func _kos_hazir():
	kare(10)
	if t < _hiz(0.3):
		_oyuncuya_don()
	sprite.position.x = sin(t * 80.0) * 2.5
	if int(t * 60.0) % 8 == 0:
		Efekt.toz(global_position + Vector2(-yon * 26.0, -4), 2)
	if t > _hiz(0.62):
		sprite.position.x = 0.0
		gec(KOS)
		AudioManager.ses("duduk", -4.0, 0.05)

func _kos():
	velocity.x = yon * [470.0, 520.0, 560.0][asama - 1] / minf(yorgun, 1.25)
	kare(11 if fmod(t, 0.24) < 0.15 else 10)
	golge_say += 1
	if golge_say % 3 == 0:
		_golge()
	if not degdi and absf(_fark()) < 58.0 and oyuncu.global_position.y > global_position.y - 104.0:
		var s : String = oyuncu.darbe_al(global_position.x, 620.0, 2.0, 18)
		if s == "karsilik":
			sersemlet(1.9)
			return
		degdi = s != "iska"
	var baca = _onundeki_baca()
	if baca:
		baca.kir(yon)
		olay.emit("baca")
		sersemlet(1.8, 47)
		velocity = Vector2(-yon * 240.0, -240.0)
	elif is_on_wall() and t > 0.05:
		Efekt.sars(14.0, 0.45)
		Efekt.toz(global_position + Vector2(yon * 30.0, -60), 16)
		AudioManager.ses("cokme", 2.0)
		sersemlet(1.4, 47)
		velocity = Vector2(-yon * 260.0, -260.0)
	elif degdi and t > 0.35:
		_dinlen(0.5)
	elif t > 2.4 or _fark() * yon < -230.0: # alan geniş, kaçırınca kayarak durur
		Efekt.toz(global_position + Vector2(yon * 30.0, -4), 10)
		gec(TOPARLA)
		kare(5)

func _onundeki_baca():
	for b in get_tree().get_nodes_in_group("Baca"):
		var fark : float = b.global_position.x - global_position.x
		if not b.kirik and fark * yon > 0.0 and absf(fark) < b.YARICAP and global_position.y > 400.0:
			return b
	return null
func _golge():
	var g := Sprite2D.new()
	g.texture = sprite.texture
	g.hframes = sprite.hframes
	g.vframes = sprite.vframes
	g.frame = sprite.frame
	g.offset = sprite.offset
	g.flip_h = sprite.flip_h
	g.scale = sprite.scale
	g.modulate = Color(1.0, 0.45, 0.35, 0.4)
	g.z_index = -1
	get_parent().add_child(g)
	g.global_position = sprite.global_position
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.28)
	tw.tween_callback(g.queue_free)

# --- Sıçrayıp yere vurma ---
func _sic_hazir():
	_oyuncuya_don()
	kare(10)
	yaylanma = Vector2(1.08, 0.88)
	if t > _hiz(0.45):
		gec(SIC)
		# iskeledeyse daha yükseğe sıçrar
		var yukarida : bool = oyuncu.global_position.y < global_position.y - 90.0
		velocity = Vector2(clampf(_fark() / 0.72, -700.0, 700.0), -860.0 if yukarida else -690.0)
		yaylanma = Vector2(0.88, 1.16)
		AudioManager.ses("atilma", 0.0, 0.1)
		Efekt.toz(global_position, 10)

func _sic():
	kare(2 if velocity.y < 120.0 else 4)
	golge_say += 1
	if golge_say % 4 == 0:
		_golge()
	if t > 0.1 and is_on_floor():
		velocity.x = 0.0
		yaylanma = Vector2(1.22, 0.78)
		if absf(_fark()) < 92.0 and absf(oyuncu.global_position.y - global_position.y) < 90.0:
			if oyuncu.darbe_al(global_position.x, 480.0, 1.5, 16) == "karsilik":
				sersemlet(1.7)
				return
		_yere_vur(true)
		gec(TOPARLA)
		kare(4)

# --- Yakasından tutup fırlatma. Şemsiye bunu durdurmaz, atılıp kaçmak gerekir ---
func _tut_hazir():
	kare(18)
	if t < _hiz(0.35):
		_oyuncuya_don()
	sprite.position.x = sin(t * 60.0) * 1.5
	if t > _hiz(0.55):
		sprite.position.x = 0.0
		tut_bekle = 9.0
		gec(TUT)
		AudioManager.ses("savur", 0.0, 0.05)

func _tut():
	kare(15)
	velocity.x = yon * 430.0
	var fark : Vector2 = oyuncu.global_position - global_position
	if fark.x * yon > -20.0 and absf(fark.x) < 92.0 and absf(fark.y) < 50.0 and oyuncu.tutulabilir():
		velocity.x = 0.0
		oyuncu.tutul()
		cirp_eski = 0
		kurtulma = -1.0
		var kol := randf() < (kol_sansi + 0.3 if kol_sansi > 0.0 and arena.atisma.hafiza.get("kurtuldu", 0) >= 2 else kol_sansi)
		gec(KOLBUK if kol else TUTTU)
		_elinde_tut(70.0, 0.0)
		AudioManager.ses("vurus", -5.0, 0.1)
		Efekt.sars(6.0, 0.2)
		olay.emit("kol" if kol else "tuttu")
	elif t > 0.32:
		gec(TOPARLA)

func _elinde_tut(uzak : float, yukari : float):
	oyuncu.global_position = Vector2(global_position.x + yon * uzak, global_position.y - yukari)

func _tuttu():
	velocity.x = 0.0
	if t < 0.24:
		kare(16)
		_elinde_tut(70.0, 0.0)
	else:
		kare(17)
		# her çırpınışta başka türlü asılır
		if oyuncu.cirpinma != cirp_eski or oyuncu.player_sprite.animation in ["Tutuldu", "Yakada"]:
			cirp_eski = oyuncu.cirpinma
			if kurtulma < 0.0:
				oyuncu.player_sprite.play(["Asili", "Asilma", "Sallan"][cirp_eski % 3])
		var cek := clampf((t - 0.24) / 0.12, 0.0, 1.0)
		_elinde_tut(lerpf(70.0, 38.0, cek) + sin(t * 55.0) * 1.2, 5.0 * cek)
	if oyuncu.cirpinma >= oyuncu.KURTULMA_VURUSU and kurtulma < 0.0:
		kurtulma = t
		oyuncu.player_sprite.play("DizAt")
	if kurtulma >= 0.0:
		if t < kurtulma + 0.16:
			return
		arena.atisma.hafiza.kurtuldu = arena.atisma.hafiza.get("kurtuldu", 0) + 1
		oyuncu.kurtul(yon)
		sersemlet(1.5, 46)
		Efekt.kivilcim(global_position + Vector2(yon * 30.0, -95), Color(1, 0.95, 0.8), 16)
		AudioManager.ses("vurus", 0.0, 0.1)
		olay.emit("kurtuldu")
	elif t > 1.6:
		# önünde yer yoksa dönüp öbür tarafa fırlatır
		var onu : float = arena.GENISLIK - global_position.x if yon > 0.0 else global_position.x
		if onu < 420.0:
			yon = -yon
			oyuncu.player_sprite.flip_h = yon > 0.0
		gec(FIRLAT)

# --- Kolunu arkaya büküp itme. F'ye hızlı basmak değil, doğru anda bir kere basmak kurtarır ---
func dirsek_ani() -> bool:
	return t >= DIRSEK_AN[0] and t <= DIRSEK_AN[1]

func _kolbuk():
	velocity.x = 0.0
	kare(33)
	oyuncu.player_sprite.flip_h = yon < 0.0
	if kurtulma >= 0.0:
		kare(46)
		oyuncu.player_sprite.play("Dirsek")
		if t > kurtulma + 0.14:
			var yer := global_position + Vector2(yon * 20.0, -70)
			oyuncu.kurtul(yon)
			vurul(3, oyuncu.global_position.x, yer)
			if durum not in [OFKE, YENIK, SAHNE]:
				sersemlet(1.7, 46)
			olay.emit("dirsek")
		return
	if t < 0.28:
		oyuncu.player_sprite.play("KolTut")
		_elinde_tut(68.0, 0.0)
	else:
		oyuncu.player_sprite.play("KolBuk")
		_elinde_tut(lerpf(68.0, 50.0, clampf((t - 0.28) / 0.1, 0.0, 1.0)) + sin(t * 40.0) * 0.7, 0.0)
	if oyuncu.cirpinma != cirp_eski:
		# erken basarsa şef daha sıkı tutar, o deneme yanar
		var ilk : bool = cirp_eski == 0
		cirp_eski = oyuncu.cirpinma
		if ilk and dirsek_ani():
			kurtulma = t
			AudioManager.ses("vurus", 0.0, 0.1)
			return
	if t > 1.75:
		oyuncu.firlatil(yon, Vector2(640.0, -250.0), "KolItis")
		gec(FIRLAT)
		t = 0.2
		AudioManager.ses("savur", 4.0, 0.06)
		Efekt.sars(8.0, 0.25)

func _firlat():
	if t < 0.2:
		kare(18)
		_elinde_tut(lerpf(38.0, 14.0, t / 0.2), 7.0)
		return
	kare(19)
	if oyuncu.tutuldu:
		_elinde_tut(46.0, 26.0)
		oyuncu.firlatil(yon)
		yaylanma = Vector2(1.14, 0.9)
		velocity.x = yon * 160.0
		AudioManager.ses("savur", 4.0, 0.06)
		Efekt.sars(9.0, 0.25)
		olay.emit("firlatti")
	if t > 0.75:
		_dinlen(0.6)

# Alain'in özel hamleleri normal vuruştan farklı etki bırakır
func hamle_yedi(ad : String, hasar : int, vuran_x : float, yer : Vector2):
	vurul(hasar, vuran_x, yer)
	if durum in [GIRIS, OFKE, YENIK, SAHNE, SIC, KOS]:
		return
	var taraf := 1.0 if global_position.x > vuran_x else -1.0
	if ad == "Tekme" and havalanma_bekle <= 0.0:
		havalanma_bekle = 4.0
		sersemlet(0.95)
		velocity = Vector2(taraf * 90.0, -430.0)
	elif ad == "UcanDiz":
		velocity.x = taraf * 460.0

# --- Alain düşünce: yanına gelir, bakar, sonra gider. Adımları DovusSahnesi sıralar ---
var sahne_hedef := INF
var sahne_hizi := 85.0
var durus := 21 # 21 başı önde bekler, 22 omzunun üstünden bakar

func _sahne():
	sprite.rotation = 0.0
	sprite.position.x = 0.0
	if sahne_hedef == INF or absf(sahne_hedef - global_position.x) < 4.0:
		sahne_hedef = INF
		velocity.x = 0.0
		kare(durus)
		return
	yon = signf(sahne_hedef - global_position.x)
	velocity.x = yon * sahne_hizi
	kare(25 + int(t * sahne_hizi * 0.082) % 8) # kendi yürüyüşü

# Yıldırım şefe de çarpar, altına çekilebilir
func yildirim_carpti(x : float):
	if durum in [GIRIS, OFKE, YENIK, SAHNE, TUTTU, KOLBUK, FIRLAT]:
		return
	vurul(4, x, global_position + Vector2(0, -90))
	if durum in [OFKE, YENIK, SAHNE]:
		return
	sersemlet(1.7)
	olay.emit("yildirim")

func sersemlet(sn : float, kare_no := 45):
	sersem_kare = kare_no
	sersem_sure = sn
	denge = 0
	velocity.x = -yon * 220.0
	sprite.position.x = 0.0
	gec(SERSEM)

func _sersem():
	if t < 0.42:
		kare(sersem_kare)
		return
	if t > sersem_sure - 0.3 and sersem_sure > 1.2:
		sprite.rotation = 0.0
		kare(49) # ağzını silip toparlanır
	else:
		kare(12)
		sprite.rotation = sin(t * 7.0) * 0.05
	if t > sersem_sure:
		sprite.rotation = 0.0
		_dinlen(0.25)

# Aşama değişirken bağırır, oyuncuyu geri iter
func _ofke():
	kare(49 if t < 0.35 else (36 if t < 0.65 else 37))
	sprite.position.x = sin(t * 90.0) * 3.0 if t > 0.65 else 0.0
	if t > 1.35:
		sprite.position.x = 0.0
		son_saldiri = -1
		gec(SIC_HAZIR if asama == 2 else NISAN)

func vurul(hasar : int, vuran_x : float, yer : Vector2):
	if durum in [GIRIS, OFKE, YENIK, SAHNE]:
		return
	var acik := durum == SERSEM
	if acik:
		hasar *= 2
	can = maxi(can - hasar, 0)
	can_degisti.emit(can, tam_can)
	var taraf := 1.0 if global_position.x > vuran_x else -1.0
	var agir := hasar >= 3
	Efekt.kan(yer, taraf, 10 + hasar * 7)
	Efekt.kivilcim(yer, Color(1, 0.95, 0.85), 2 + hasar)
	Efekt.sars(4.0 + hasar * 1.6, 0.22)
	Efekt.donma(0.09 if agir else 0.045)
	arena.vurus_halkasi(yer, agir)
	AudioManager.ses("vurus", 1.0 if agir else -3.0, 0.12)
	yaylanma = Vector2(0.9, 1.08) if agir else Vector2(0.95, 1.04)
	sprite.modulate = Color(3.5, 3.2, 3.0)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.18)
	aci = 0.16
	aci_kare = 46 if hasar == 3 or ust_uste % 2 else 45
	if can <= 0:
		_yenil(taraf)
		return
	var yeni := 3 if can <= tam_can / 4 else (2 if can <= tam_can / 2 else 1)
	if yeni > asama:
		_asama_gec(asama + 1) # sert bir vuruş aşama atlatmasın
		return
	if acik:
		velocity.x = taraf * (150.0 if agir else 50.0)
		return
	denge += hasar
	if denge >= DENGE_SINIRI and durum in [DUR, YURU, TOPARLA]:
		sersemlet(1.2)
		return
	# hep aynı yerde yumruk yemez. Her yenilgiden sonra bunu daha geç yapar
	ust_uste += hasar
	ust_uste_bekle = 1.2
	if ust_uste >= UST_USTE + GameManager.sef_yenilgisi * 2 and durum in [DUR, TOPARLA, YURU]:
		ust_uste = 0
		_oyuncuya_don()
		# yumruklarını ezberlediyse tekmeyle uzaklaştırır
		if _biliyor("Yumruk", 14):
			olay.emit("tanidi_Yumruk")
			gec(TEKME_AT)
		else:
			_vurusa_gec()
		t = _hiz(0.12)

func _asama_gec(no : int):
	asama = no
	denge = 0
	sprite.rotation = 0.0
	gec(OFKE)
	asama_degisti.emit(no)
	AudioManager.ses("gok_gurultusu", 2.0)
	Efekt.sars(16.0, 0.8)
	if absf(_fark()) < 260.0:
		oyuncu._savrul(signf(_fark()) if _fark() != 0.0 else 1.0, 420.0, 0.35)

func _yenil(taraf : float):
	gec(YENIK)
	sprite.rotation = 0.0
	sprite.position.x = 0.0
	kare(5)
	velocity = Vector2(taraf * 200.0, -300.0)
	yenildi.emit()
	await get_tree().create_timer(0.45).timeout
	kare(12)
	await get_tree().create_timer(0.7).timeout
	kare(13)
	yaylanma = Vector2(1.1, 0.85)
	Efekt.toz(global_position, 12)
	AudioManager.ses("inis")