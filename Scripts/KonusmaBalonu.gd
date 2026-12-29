extends Control

# Karakterin başının üstünde duran konuşma balonu

const Arayuz := preload("res://Scripts/Arayuz.gd")
const KREM := Color(0.98, 0.94, 0.86)

var hedef : Node2D
var yukseklik := 130.0
var kenar : Color
var kutu := StyleBoxFlat.new()

func kur(kimin : Node2D, boy : float, metin : String, renk : Color):
	hedef = kimin
	yukseklik = boy
	kenar = renk
	kutu.bg_color = KREM
	kutu.border_color = renk
	kutu.set_border_width_all(3)
	kutu.set_corner_radius_all(14)
	var l := Arayuz.yazi(metin, 21, Arayuz.KOYU)
	l.add_theme_constant_override("outline_size", 0)
	l.position = Vector2(16, 6)
	add_child(l)
	size = l.get_minimum_size() + Vector2(32, 14)
	pivot_offset = Vector2(size.x / 2.0, size.y)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	scale = Vector2.ONE * 0.4
	modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "scale", Vector2.ONE, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(self, "modulate:a", 1.0, 0.1)
	_process(0.0)

func _process(_delta):
	var g := hedef.get_global_transform_with_canvas()
	var yer : Vector2 = g.origin - Vector2(0, yukseklik * g.get_scale().y)
	var ekran := get_viewport_rect().size
	position.x = clampf(yer.x - size.x / 2.0, 12.0, ekran.x - size.x - 12.0)
	position.y = maxf(yer.y - size.y - 14.0, 96.0)
	queue_redraw()

func _draw():
	draw_style_box(kutu, Rect2(Vector2.ZERO, size))
	# balonun ucu konuşanı göstersin
	var x := clampf(hedef.get_global_transform_with_canvas().origin.x - position.x, 24.0, size.x - 24.0)
	var a := Vector2(x - 9, size.y - 3)
	var b := Vector2(x + 9, size.y - 3)
	var c := Vector2(x, size.y + 13)
	draw_colored_polygon(PackedVector2Array([a, b, c]), KREM)
	draw_polyline(PackedVector2Array([a, c, b]), kenar, 3.0, true)

func kapan():
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.18)
	tw.tween_callback(queue_free)