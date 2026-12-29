extends Node2D

# Alain yaralanınca yukarıdan süzülen kalp. Yanına gidince can verir, beklerse söner.

const Arayuz := preload("res://Scripts/Arayuz.gd")
const CAN := 30
const OMUR := 13.0
var zemin := 448.0
var zaman := 0.0
var oyuncu
var resim : Sprite2D

func _ready():
	add_to_group("Sifa")
	z_index = 3
	oyuncu = get_tree().get_first_node_in_group("Player")
	var hale : Sprite2D = Efekt.isik(Color(1.0, 0.3, 0.3, 0.6), 110)
	add_child(hale)
	resim = Sprite2D.new()
	var a := AtlasTexture.new()
	a.atlas = preload("res://Assets/Spritesheet/platformPack_tilesheet.png")
	a.region = Rect2(720, 272, 32, 32)
	resim.texture = a
	resim.scale = Vector2.ONE * 1.5
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	resim.material = m
	add_child(resim)

func _physics_process(delta):
	zaman += delta
	position.y = minf(position.y + 130.0 * delta, zemin - 44.0)
	resim.position = Vector2(sin(zaman * 2.4) * 8.0, sin(zaman * 4.0) * 4.0)
	if zaman > OMUR - 3.0:
		modulate.a = 1.0 if int(zaman * 8.0) % 2 else 0.35
	if zaman > OMUR:
		queue_free()
	elif not oyuncu.bitti and global_position.distance_to(oyuncu.global_position + Vector2(0, -50)) < 64.0:
		_al()

func _al():
	oyuncu.iyiles(CAN)
	var atisma = get_tree().get_first_node_in_group("Arena").atisma
	if oyuncu.ucuyor:
		atisma._kapat() # fırlatırken söylediğinin yerine bu geçsin
		atisma.replik(atisma.sec("kalbe_firlatti"))
	else:
		atisma.fark_et("kalp")
	AudioManager.ses("kontrol", 1.0)
	Efekt.kivilcim(global_position, Color(1, 0.45, 0.45), 18)
	var l := Arayuz.yazi("+%d" % CAN, 26, Color(0.6, 0.95, 0.6))
	l.z_index = 8
	get_parent().add_child(l)
	l.global_position = global_position + Vector2(-20, -50)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 46.0, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)
	queue_free()