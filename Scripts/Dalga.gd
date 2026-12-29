extends Node2D

# Şef yere vurunca zeminde ilerleyen şok dalgası. Üstünden zıplanır ya da atılarak geçilir.

const HIZ := 430.0
const OMUR := 1.5
var yon := 1.0
var zaman := 0.0
var oyuncu

func _ready():
	z_index = 4
	oyuncu = get_tree().get_first_node_in_group("Player")

func _physics_process(delta):
	zaman += delta
	global_position.x += yon * HIZ * delta
	if int(zaman * 60.0) % 5 == 0:
		Efekt.toz(global_position + Vector2(0, -6), 2, Color(0.8, 0.8, 0.9, 0.45))
	var fark : Vector2 = oyuncu.global_position - global_position
	if absf(fark.x) < 24.0 and fark.y > -34.0:
		if oyuncu.darbe_al(global_position.x - yon * 20.0, 300.0, 0.6, 10) != "iska":
			queue_free()
			return
	if zaman > OMUR:
		queue_free()
	queue_redraw()

func _draw():
	var g := clampf((OMUR - zaman) * 3.0, 0.0, 1.0)
	for i in 4:
		var x := -yon * i * 15.0
		var boy := (46.0 - i * 9.0) * g * (0.85 + 0.15 * sin(zaman * 40.0 + i))
		var u := PackedVector2Array([Vector2(x - 11, 0), Vector2(x + yon * 9.0, -boy), Vector2(x + 11, 0)])
		draw_colored_polygon(u, Color(1.0, 0.93, 0.72, 0.85 - i * 0.2))