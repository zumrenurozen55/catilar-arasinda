extends Node

# Dövüşün içindeki hikâye sahneleri: açılış, aşama araları ve son.
# Her biri bir oyunda bir kere oynar. SPACE sıradaki söze geçirir.

const Arayuz := preload("res://Scripts/Arayuz.gd")

# kim, ne diyor, şefin duruşu (-1: değişmesin)
# 21 başı önde, 22 omzunun üstünden bakıyor, 35 şaşkın, 36 kravatını çekiyor, 49 ağzını siliyor
const SOZLER := {
	2: [
		["A", "Ben sadece eve gidiyorum. Derdin ne senin?", 49],
		["S", "Abine de yol vermiştim.", 21],
		["S", "O da eve gidiyordu.", 21],
		["A", "Sonra?", -1],
		["S", "Varamadı.", 22],
		["S", "O geceden beri bu çatıdan kimse geçmiyor.", 35],
	],
	3: [
		["A", "Ben o değilim.", 49],
		["S", "Islak kiremit kim olduğuna bakmıyor.", 35],
		["A", "Ben düşmem.", -1],
		["S", "O da aynen böyle demişti.", 21],
		["A", "O zaman arkamdan bak. Ama çekil.", -1],
		["S", "Olmaz dedim!", 36],
	],
}

var arena
var oyuncu
var sef
var suruyor := false
var vedalas := true # kapalıysa dövüş konuşmadan biter
var gordu : Dictionary = GameManager.dovus_hafiza.get_or_add("sahneler", {})
var gec_yazisi : Label

func kur(a):
	arena = a
	oyuncu = a.oyuncu
	sef = a.sef
	gec_yazisi = Arayuz.yazi("SPACE: geç", 16, Color(Arayuz.KREM, 0.6))
	gec_yazisi.position = Vector2(1030, 612)
	gec_yazisi.hide()
	a.atisma.katman.add_child(gec_yazisi)

func izlenmedi(ad) -> bool:
	return not gordu.has(ad)

# Verilen süre kadar bekler, SPACE'e basılırsa erken döner
func _dur(sn : float):
	var gecen := 0.0
	await get_tree().process_frame
	while gecen < sn:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		gecen += get_process_delta_time()
		if Input.is_action_just_pressed("Jump"):
			return

func _basla():
	suruyor = true
	gec_yazisi.show()
	oyuncu.movement_enabled = false
	arena.atisma.kes()
	arena.gostergeler(false)
	AudioManager.muzik_kis(-13.0, 0.5)

func _bitir():
	suruyor = false
	gec_yazisi.hide()
	arena.odak_t = 0.0
	arena.kamera_hizi = 5.0
	AudioManager.muzik_kis(0.0, 0.4)

func _bak(kim, yakin : float, hiz := 3.5):
	arena.sinema(kim, 60.0)
	arena.odak_yakin = yakin
	arena.odak_pay = 1.0
	arena.kamera_hizi = hiz

func _soz(kim : String, metin : String):
	arena.atisma.kes()
	arena.atisma._soyle(kim, metin)
	await _dur(1.3 + metin.length() * 0.05)
	arena.atisma.kes()

func _gok(guc : float):
	AudioManager.ses("gok_gurultusu", -3.0, 0.1)
	var c := Color(0.9, 0.92, 1.0, guc if Efekt.parlama_acik else 0.12)
	arena.perde.color = c
	create_tween().tween_property(arena.perde, "color:a", 0.0, 0.6)

# Kamera önce Alain'i, sonra karşıda bekleyen şefi gösterir
func acilis():
	gordu.acilis = true
	_basla()
	sef.gec(sef.SAHNE)
	sef.durus = 21
	_bak(oyuncu, 0.5)
	await _dur(1.5)
	_bak(sef, 0.55, 1.8)
	await _dur(1.7)
	_gok(0.6)
	sef.durus = 22
	await _dur(1.1)
	sef.durus = 36
	await _dur(1.0)
	sef.gec(sef.GIRIS)
	_bitir()

# Dövüş durur, konuşurlar. Şef bağırınca döner, ortamı DovusSahnesi değiştirir
func ara(no : int):
	gordu["asama%d" % no] = true
	_basla()
	oyuncu.koruma = 0.0 # yanıp sönmesin, şef zaten vurmuyor
	sef.gec(sef.SAHNE)
	sef.sahne_hedef = INF
	sef.durus = 49
	_bak(sef, 0.4)
	await get_tree().create_timer(0.9, false).timeout
	while not sef.is_on_floor() or not oyuncu.is_on_floor() or oyuncu.savrulma > 0.0 or oyuncu.ucuyor or oyuncu.hamle != "":
		await get_tree().physics_frame
	oyuncu.kor = 0.0
	var fark : float = oyuncu.global_position.x - sef.global_position.x
	sef.yon = 1.0 if fark >= 0.0 else -1.0
	oyuncu._sefe_don()
	for s in SOZLER[no]:
		if s[2] >= 0:
			sef.durus = s[2]
		_bak(sef if s[0] == "S" else oyuncu, 0.78)
		await _soz(s[0], s[1])
		if s[1] == "Varamadı.":
			AudioManager.ses("gok_gurultusu", -8.0, 0.1)
			await _dur(0.8)
	_bak(sef, 0.95, 6.0)
	sef.gec(sef.OFKE)
	await get_tree().create_timer(0.65, false).timeout

func ara_bitti():
	await get_tree().create_timer(0.45, false).timeout
	_bitir()
	arena.gostergeler(true)
	oyuncu.koruma = 0.8
	oyuncu.movement_enabled = true

# Şef yerde, Alain ayakta. Konuşur, sonra yoluna gider
func final():
	_basla()
	AudioManager.muzik("son")
	var uzaga := -1.0 if sef.global_position.x > oyuncu.global_position.x else 1.0
	_bak(sef, 0.75)
	await _soz("S", "Geç hadi. Seni durduramıyorum.")
	_bak(oyuncu, 0.75)
	await _soz("A", "O gece senin suçun değildi.")
	_bak(sef, 0.85)
	await _dur(1.2)
	await _soz("S", "Sen yine de ıslak kiremide basma.")
	var kalan : float = oyuncu.global_position.x if uzaga < 0.0 else arena.GENISLIK - oyuncu.global_position.x
	if kalan < 420.0:
		uzaga = -uzaga
	_bak(oyuncu, 0.35, 2.5)
	oyuncu.sahne_yuru = uzaga
	await _dur(1.7)
	oyuncu.sahne_yuru = 0.0
	await _dur(0.5)
	await _soz("A", "Yarın gece yine bu yoldan geçeceğim.")
	_bak(sef, 0.55)
	await _soz("S", "Biliyorum. Buradayım.")
	_bak(oyuncu, 0.1, 1.5)
	oyuncu.sahne_yuru = uzaga
	gec_yazisi.hide()

# Son vuruş anı: gökyüzü kızarır, ikisi de kapkara görünür
func siluet():
	var zemin := ColorRect.new()
	zemin.color = Color(0.86, 0.2, 0.14) if Efekt.parlama_acik else Color(0.3, 0.12, 0.2)
	zemin.position = Vector2(-600, -900)
	zemin.size = Vector2(arena.GENISLIK + 1200.0, 2400)
	zemin.z_index = 29
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	zemin.material = m
	arena.get_parent().add_child(zemin)
	var eski := [oyuncu.z_index, sef.z_index]
	for k in [oyuncu, sef]:
		k.z_index = 30
		k.modulate = Color.BLACK
	for k in [arena.cubuk_kutu, arena.alain_kutu, arena.serit]:
		k.hide()
	arena.yakinlik = 0.6
	arena._kamera_yerlestir(1.0)
	AudioManager.ses("gok_gurultusu", 1.0)
	await get_tree().create_timer(0.55, true, false, true).timeout
	zemin.queue_free()
	oyuncu.z_index = eski[0]
	sef.z_index = eski[1]
	for k in [oyuncu, sef]:
		k.modulate = Color.WHITE
