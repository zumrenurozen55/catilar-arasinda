extends Node2D

# Çatıya düşen yıldırım. Önce yeri belli olur, sonra çakar. Altında kim varsa ona çarpar, şef de dahil.

const YARICAP := 62.0
const TEPE := -420.0

var uyari := 1.15
var hasar := 18
var zaman := 0.0
var dustu := false
var oyuncu
var sef
var isaret : Sprite2D

func _ready():
	z_index = 5
	add_to_group("Yildirim")
	oyuncu = get_tree().get_first_node_in_group("Player")
	sef = get_tree().get_first_node_in_group("Boss")
	isaret = Efekt.isik(Color(0.75, 0.85, 1.0, 0.9), YARICAP * 2.6)
	isaret.scale.y *= 0.3
	isaret.position.y = -4.0
	add_child(isaret)

func _physics_process(delta):
	zaman += delta
	if dustu:
		return
	var oran := clampf(zaman / uyari, 0.0, 1.0)
	isaret.modulate.a = (0.25 + 0.75 * oran) * (0.7 + 0.3 * sin(zaman * (14.0 + 30.0 * oran)))
	if int(zaman * 60.0) % 7 == 0:
		Efekt.kivilcim(global_position + Vector2(randf_range(-YARICAP, YARICAP) * 0.8, -4), Color(0.8, 0.9, 1.0), 2)
	if zaman >= uyari:
		_dus()

func _dus():
	dustu = true
	var ana := _yol(Vector2(randf_range(-90.0, 90.0), TEPE), Vector2.ZERO)
	_ciz(ana, 1.0)
	for i in 4: # yana ayrılan ince dallar
		var k : Vector2 = ana[randi_range(3, ana.size() - 8)]
		_ciz(_yol(k, k + Vector2([-1.0, 1.0].pick_random() * randf_range(40.0, 110.0), randf_range(50.0, 120.0))), 0.45)
	AudioManager.ses("gok_gurultusu", 0.0, 0.12)
	Efekt.sars(15.0, 0.45)
	Efekt.toz(global_position + Vector2(0, -6), 16, Color(0.8, 0.85, 1.0, 0.6))
	Efekt.kivilcim(global_position + Vector2(0, -10), Color(0.85, 0.92, 1.0), 26)
	if absf(oyuncu.global_position.x - global_position.x) < YARICAP - 10.0:
		oyuncu.yildirim_carpti(global_position.x, hasar)
	if absf(sef.global_position.x - global_position.x) < YARICAP:
		sef.yildirim_carpti(global_position.x)
	for b in get_tree().get_nodes_in_group("Baca"):
		if absf(b.global_position.x - global_position.x) < YARICAP:
			b.catla()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.32)
	tw.tween_callback(queue_free)

# İki nokta arasında kırık kırık inen yol
func _yol(bas : Vector2, son : Vector2) -> PackedVector2Array:
	var n := maxi(int(bas.distance_to(son) / 14.0), 3)
	var p := PackedVector2Array([bas])
	var sapma := 0.0
	for i in range(1, n):
		sapma = clampf(sapma * 0.8 + randf_range(-13.0, 13.0), -34.0, 34.0)
		p.append(bas.lerp(son, float(i) / n) + Vector2(sapma * (1.0 - float(i) / n * 0.6), randf_range(-4.0, 4.0)))
	p.append(son)
	return p

# Üst üste binen soluk çizgiler kenarı yumuşatır
func _ciz(noktalar : PackedVector2Array, guc : float):
	for k in [[34.0, 0.04], [24.0, 0.05], [16.0, 0.08], [10.0, 0.13], [6.0, 0.25], [2.4, 1.0]]:
		var l := Line2D.new()
		l.points = noktalar
		l.width = k[0] * (0.4 + 0.6 * guc)
		l.default_color = Color(0.62, 0.72, 1.0, k[1] * guc) if k[1] < 1.0 else Color(1, 1, 1, 0.5 + 0.5 * guc)
		l.joint_mode = Line2D.LINE_JOINT_ROUND
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		l.material = m
		add_child(l)
