extends Node2D

# Buhar çıkan baca. Şemsiyesi açık oyuncuyu yukarı taşır.

@export var yukseklik : float = 300.0

func _ready():
	var alan := Area2D.new()
	alan.collision_layer = 0
	var sekil := CollisionShape2D.new()
	sekil.shape = RectangleShape2D.new()
	sekil.shape.size = Vector2(96, yukseklik)
	sekil.position = Vector2(0, -yukseklik / 2.0)
	alan.add_child(sekil)
	add_child(alan)
	alan.body_entered.connect(func(b): if b.is_in_group("Player"): b.buhar_sayisi += 1)
	alan.body_exited.connect(func(b): if b.is_in_group("Player"): b.buhar_sayisi -= 1)

	var p := CPUParticles2D.new()
	p.texture = Efekt.BULUT
	p.amount = 46
	p.lifetime = (yukseklik - 60.0) / 260.0
	p.preprocess = 2.0
	p.position.y = -90
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(16, 2)
	p.direction = Vector2.UP
	p.spread = 5.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 200.0
	p.initial_velocity_max = 280.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.1
	var buyume := Curve.new()
	buyume.add_point(Vector2(0, 0.35))
	buyume.add_point(Vector2(1, 1))
	p.scale_amount_curve = buyume
	var renk := Gradient.new()
	renk.colors = PackedColorArray([Color(0.9, 0.93, 1, 0.42), Color(0.9, 0.93, 1, 0.22), Color(0.9, 0.93, 1, 0)])
	renk.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	p.color_ramp = renk
	add_child(p)

	var ses := AudioStreamPlayer2D.new()
	var parca : AudioStreamOggVorbis = load("res://Assets/Sound/Efekt/buhar.ogg")
	parca.loop = true
	ses.stream = parca
	ses.bus = "Efekt"
	ses.volume_db = -8.0
	ses.max_distance = 520.0
	add_child(ses)
	ses.play()

func _draw():
	draw_texture_rect(preload("res://Assets/Cati/baca.png"), Rect2(-26, -104, 52, 105), false)
