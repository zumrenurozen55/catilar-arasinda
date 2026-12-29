extends Node2D

# Alain'in şemsiyesi. aciklik 0 iken kapalı, 1 iken tam açık.

const KOYU := Color(0.13, 0.11, 0.16)
const KIRMIZI := Color(0.66, 0.16, 0.2)
const ACIK_KIRMIZI := Color(0.82, 0.27, 0.27)

@export_range(0.0, 1.0) var aciklik : float = 0.0:
	set(d):
		aciklik = d
		queue_redraw()

func _draw():
	draw_line(Vector2(0, 0), Vector2(0, -50), KOYU, 3.0, true)
	draw_arc(Vector2(-4, 0), 4.0, 0.0, PI, 8, KOYU, 3.0, true)
	var en : float = lerpf(6.0, 48.0, aciklik)
	var alt : float = lerpf(-14.0, -36.0, aciklik)
	var tepe := Vector2(0, -62)
	var kenar := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		kenar.append(Vector2(cos(a) * en, alt + sin(a) * (alt - tepe.y)))
	# alt kenardaki dalgalar
	for i in range(1, 4):
		var x := en - en * 2.0 * i / 4.0
		kenar.append(Vector2(x, alt + 1.0))
		if i < 3:
			kenar.append(Vector2(x - en / 4.0, alt - 5.0 * aciklik))
	draw_colored_polygon(kenar, KIRMIZI)
	draw_colored_polygon(PackedVector2Array([tepe, Vector2(-en * 0.5, alt), Vector2(en * 0.05, alt)]), ACIK_KIRMIZI)
	kenar.append(kenar[0])
	draw_polyline(kenar, KOYU, 2.5, true)
	draw_line(tepe, tepe + Vector2(0, -7), KOYU, 3.0, true)