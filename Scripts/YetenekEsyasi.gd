extends Area2D

# Çatıda bulunan eşya. Alınca yeni bir hareket açılır ve nasıl kullanılacağı ekrana yazılır.

@export_enum("atilma", "semsiye") var tur : String = "atilma"

var zaman := 0.0
var cizim : Node2D

func _ready():
	collision_layer = 0
	var sekil := CollisionShape2D.new()
	sekil.shape = CircleShape2D.new()
	sekil.shape.radius = 36.0
	add_child(sekil)
	add_child(Efekt.isik(Color(1, 0.85, 0.5, 0.6) if tur == "semsiye" else Color(0.5, 0.8, 1, 0.6), 190))
	add_child(Efekt.lamba(Color(1, 0.85, 0.5) if tur == "semsiye" else Color(0.5, 0.8, 1), 330.0, 0.8))
	cizim = Node2D.new()
	add_child(cizim)
	if tur == "semsiye":
		var s = preload("res://Scripts/Semsiye.gd").new()
		s.aciklik = 0.85
		s.position = Vector2(0, 28)
		s.scale = Vector2.ONE * 0.9
		cizim.add_child(s)
	else:
		cizim.draw.connect(_ayakkabi_ciz)
	body_entered.connect(_on_body_entered)

func _ayakkabi_ciz():
	var koyu := Color(0.1, 0.1, 0.16)
	var govde := PackedVector2Array([Vector2(-22, -14), Vector2(-6, -14), Vector2(2, -4), Vector2(20, 1), Vector2(25, 10), Vector2(-22, 10)])
	cizim.draw_colored_polygon(govde, Color(0.27, 0.58, 0.88))
	cizim.draw_rect(Rect2(-23, 9, 49, 6), Color(0.95, 0.95, 0.92))
	cizim.draw_line(Vector2(-5, -4), Vector2(3, -9), Color.WHITE, 2.5)
	cizim.draw_line(Vector2(1, 0), Vector2(9, -5), Color.WHITE, 2.5)
	govde.append(govde[0])
	cizim.draw_polyline(govde, koyu, 2.0, true)
	for i in 3:
		cizim.draw_line(Vector2(-32 - i * 3, -8 + i * 8), Vector2(-46 + i * 4, -8 + i * 8), Color(0.75, 0.92, 1, 0.8), 2.5)

func _process(delta):
	zaman += delta
	cizim.position.y = sin(zaman * 2.5) * 7.0
	cizim.rotation = sin(zaman * 1.7) * 0.08

func _on_body_entered(body):
	if not body.is_in_group("Player"):
		return
	set_deferred("monitoring", false)
	if tur == "semsiye":
		GameManager.semsiye_acik = true
		get_tree().call_group("Atmosfer", "duyuru", "ŞEMSİYE", "SPACE'i basılı tut: süzül   Havada F: dalış   E: korun")
	else:
		GameManager.atilma_acik = true
		get_tree().call_group("Atmosfer", "duyuru", "KOŞU AYAKKABISI", "SHIFT: atıl, sana bir şey olmaz   Hemen ardından F: uçan diz")
	AudioManager.ses("yetenek")
	Efekt.kivilcim(global_position, Color(1, 0.95, 0.7), 24)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE * 1.5, 0.12)
	tw.tween_property(self, "scale", Vector2.ZERO, 0.15)
	tw.tween_callback(queue_free)