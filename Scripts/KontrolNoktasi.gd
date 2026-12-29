extends Area2D

# Sokak lambası. Yanından geçince yanar ve doğuş noktası buraya taşınır.

const KAPALI := preload("res://Assets/Cati/lamba_kapali.png")
const ACIK := preload("res://Assets/Cati/lamba_acik.png")
const AMPUL := Vector2(34, -113)

var yandi := false
var isik : Sprite2D
var lamba : PointLight2D

func _ready():
	collision_layer = 0
	var sekil := CollisionShape2D.new()
	sekil.shape = RectangleShape2D.new()
	sekil.shape.size = Vector2(50, 220)
	sekil.position = Vector2(0, -110)
	add_child(sekil)
	isik = Efekt.isik(Color(1, 0.75, 0.35, 0.0), 260)
	isik.position = AMPUL
	add_child(isik)
	lamba = Efekt.lamba(Color(1, 0.78, 0.45), 460.0, 0.0)
	lamba.position = isik.position
	add_child(lamba)
	body_entered.connect(_on_body_entered)

func _draw():
	draw_texture_rect(ACIK if yandi else KAPALI, Rect2(-12, -150, 61, 150), false)

func _on_body_entered(body):
	if yandi or not body.is_in_group("Player"):
		return
	yandi = true
	queue_redraw()
	body.spawn_point.global_position = global_position + Vector2(0, -8)
	if GameManager.bolum_no() == GameManager.KOVALAMACA:
		GameManager.son_lamba = body.spawn_point.global_position
	AudioManager.ses("kontrol", -2.0)
	Efekt.kivilcim(to_global(AMPUL), Color(1, 0.8, 0.4))
	var tw := create_tween()
	tw.tween_property(isik, "modulate:a", 1.0, 0.1)
	tw.tween_property(isik, "modulate:a", 0.3, 0.08)
	tw.tween_property(isik, "modulate:a", 0.5, 0.3)
	tw.parallel().tween_property(lamba, "energy", 0.5, 0.3)