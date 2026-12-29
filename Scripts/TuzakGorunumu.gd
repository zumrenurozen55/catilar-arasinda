extends Node2D

# Tuzaklar karanlıkta da belli olsun: parlak demir dikenler, altlarında yanıp sönen kırmızı ışık.
# Çarpışmalar eski yerinde (Level/Traps), burada sadece görüntü var.

const DIKEN := preload("res://Assets/Cati/diken.png")
const KIRMIZI := Color(1.0, 0.16, 0.1)

var yerler : Array[Vector2] = []
var firlayan : Array[Vector2] = []
var haleler : Array[Sprite2D] = []
var zaman := 0.0

func kur(kok : Node):
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	# siyah süs çiçekler dikenle karışıyordu
	if kok.has_node("Level/Dekor"):
		kok.get_node("Level/Dekor").hide()
	if kok.has_node("Level/Traps"):
		var t : TileMapLayer = kok.get_node("Level/Traps")
		t.self_modulate.a = 0.0
		for h in t.get_used_cells():
			yerler.append(Vector2(h) * 64.0)
			_hale(self, Vector2(h) * 64.0 + Vector2(32, 44), 75)
	if not kok.has_node("HareketliTuzaklar"):
		return
	for c in kok.get_node("HareketliTuzaklar").get_children():
		if c.name.begins_with("Testere"):
			c.get_node("Govde/Sprite2D").self_modulate = Color(2.0, 1.8, 1.8)
			_hale(c.get_node("Govde"), Vector2.ZERO, 95)
		else:
			firlayan.append(c.position)
			_hale(self, c.position + Vector2(0, 28), 70)

func _hale(ust : Node, yer : Vector2, cap : float):
	var s : Sprite2D = Efekt.isik(Color(KIRMIZI, 0.5), cap)
	s.position = yer
	s.show_behind_parent = true
	ust.add_child(s)
	haleler.append(s)

func _process(delta):
	zaman += delta
	for h in haleler:
		h.modulate.a = 0.42 + 0.2 * sin(zaman * 4.0)

func _draw():
	for i in yerler.size():
		draw_texture_rect(DIKEN, Rect2(yerler[i], Vector2(-64 if i % 2 else 64, 64)), false)
	# fırlayan dikenin çıktığı demir ızgara
	for y in firlayan:
		draw_rect(Rect2(y + Vector2(-34, 30), Vector2(68, 6)), Color(0.12, 0.09, 0.11))
		for k in 6:
			draw_rect(Rect2(y + Vector2(-30 + k * 11, 31.5), Vector2(6, 3)), Color(0.95, 0.25, 0.16))