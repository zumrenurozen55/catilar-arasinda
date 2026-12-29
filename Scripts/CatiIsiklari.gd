extends Node2D

# Çatılardaki süs ışıkları. Düz ve boş çatı parçalarını bulup oraya ya ampul dizisi
# ya da yanıp sönen kırmızı anten koyar. Oynanışı etkilemez.

const KARO := 64.0
const DIREK := Color(0.1, 0.085, 0.13)
const DIREK_RESMI := preload("res://Assets/Cati/direk.png")
const ANTEN_RESMI := preload("res://Assets/Cati/direk_anten.png")
const AMPUL_RESMI := preload("res://Assets/Cati/ampul.png")
const AMPUL := Color(1.0, 0.76, 0.42)
const KIRMIZI := Color(1.0, 0.22, 0.2)

var diziler : Array[Dictionary] = []   # sol, sag, ampuller, isik
var antenler : Array[Dictionary] = []  # yer, boy, isik, kayma
var titrek := false # fırtınada ampuller titrer
var zaman := 0.0

# Üstünde eşya, tuzak ya da kapı olan yerler
static func dolu_yerler(kok : Node) -> Array[float]:
	var dolu : Array[float] = [kok.get_node("Player").position.x]
	for ad in ["Nesneler", "HareketliTuzaklar"]:
		if kok.has_node(ad):
			for c in kok.get_node(ad).get_children():
				dolu.append(c.position.x)
	if kok.has_node("LevelFinishDoor"):
		dolu.append(kok.get_node("LevelFinishDoor").position.x)
	return dolu

func kur(kok : Node):
	var zemin : TileMapLayer = kok.get_node("Level/Ground")
	var tuzak : TileMapLayer = kok.get_node("Level/Traps")
	var dolu := dolu_yerler(kok)
	var firtina := kok.has_node("Yagmur")
	titrek = firtina
	var son := zemin.get_used_rect().end.x
	var x := 5
	var sira := 0
	while x < son - 6:
		var genis := 2 if firtina and sira % 2 == 0 else 4
		var y := _yuzey(zemin, x)
		if y > -90 and _bos(zemin, tuzak, dolu, x, y, genis):
			if genis == 4:
				_dizi_ekle(Vector2((x + 0.5) * KARO, y * KARO), Vector2((x + 4.5) * KARO, y * KARO))
			else:
				_anten_ekle(Vector2((x + 1.0) * KARO, y * KARO), 118.0 + (sira * 37) % 40)
			sira += 1
			x += genis + (8 if firtina else 9)
		else:
			x += 1

# sütundaki en üst zemin karosu (duvarlar sayılmaz)
func _yuzey(zemin : TileMapLayer, x : int) -> int:
	for y in range(-8, 9):
		if zemin.get_cell_source_id(Vector2i(x, y)) != -1:
			return y if y >= 2 else -99
	return -99

func _bos(zemin : TileMapLayer, tuzak : TileMapLayer, dolu : Array[float], x : int, y : int, genis : int) -> bool:
	for i in genis + 1:
		if _yuzey(zemin, x + i) != y or tuzak.get_cell_source_id(Vector2i(x + i, y - 1)) != -1:
			return false
	for d in dolu:
		if d > (x - 1) * KARO and d < (x + genis + 2) * KARO:
			return false
	return true

func _dizi_ekle(sol : Vector2, sag : Vector2):
	var d := {sol = sol + Vector2(0, -128), sag = sag + Vector2(0, -116), ampuller = [], isiklar = []}
	for i in 7:
		var a := Efekt.isik(Color(AMPUL, 0.6), 34)
		add_child(a)
		d.ampuller.append(a)
	for i in 2:
		var l := Efekt.lamba(AMPUL, 330.0, 0.55)
		add_child(l)
		d.isiklar.append(l)
	diziler.append(d)

func _anten_ekle(yer : Vector2, boy : float):
	var g := Efekt.isik(Color(KIRMIZI, 0.8), 64)
	var l := Efekt.lamba(KIRMIZI, 300.0, 0.6)
	for n in [g, l]:
		n.position = yer + Vector2(0, -boy)
		add_child(n)
	antenler.append({yer = yer, boy = boy, hale = g, isik = l, kayma = yer.x * 0.01})

# kablo üstündeki nokta: o 0 sol direk, 1 sağ direk; rüzgârla sallanır
func _kablo(d : Dictionary, o : float) -> Vector2:
	var p : Vector2 = d.sol.lerp(d.sag, o)
	var sarkma := sin(o * PI)
	return p + Vector2(sin(zaman * 1.3 + d.sol.x) * 4.0 * sarkma, 30.0 * sarkma + sin(zaman * 1.9 + o * 5.0) * 1.2)

func _process(delta):
	zaman += delta
	for d in diziler:
		var guc := 1.0
		if titrek and sin(zaman * 1.7 + d.sol.x) > 0.93:
			guc = 0.35 + 0.65 * randf()
		for i in d.ampuller.size():
			d.ampuller[i].position = _kablo(d, (i + 1) / 8.0) + Vector2(0, 14)
			d.ampuller[i].modulate.a = 0.6 * guc
		for i in 2:
			d.isiklar[i].position = _kablo(d, 0.28 + 0.44 * i)
			d.isiklar[i].energy = 0.55 * guc
	for a in antenler:
		var yanma := pow(maxf(sin(zaman * 2.1 + a.kayma), 0.0), 2.0)
		a.hale.modulate.a = 0.15 + 0.85 * yanma
		a.isik.energy = 0.75 * yanma
	queue_redraw()

func _draw():
	for d in diziler:
		for p in [[d.sol, 128.0], [d.sag, 116.0]]:
			draw_texture_rect(DIREK_RESMI, Rect2(p[0] + Vector2(-9, -5), Vector2(18 if p[0] == d.sol else -18, p[1] + 5.0)), false)
		var kablo := PackedVector2Array()
		for i in 17:
			kablo.append(_kablo(d, i / 16.0))
		draw_polyline(kablo, DIREK, 1.5, true)
		for i in 7:
			var y := _kablo(d, (i + 1) / 8.0)
			draw_texture_rect(AMPUL_RESMI, Rect2(y + Vector2(-3.5, 0), Vector2(7, 20)), false)
	for a in antenler:
		var tepe : Vector2 = a.yer + Vector2(0, -a.boy)
		var en : float = a.boy * 0.34
		draw_texture_rect(ANTEN_RESMI, Rect2(tepe + Vector2(-en * 0.42, -4), Vector2(en, a.boy + 4.0)), false)
