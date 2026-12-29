extends StaticBody2D

# Üstüne basılınca titreyip düşen çürük kalas. Bir süre sonra yerine gelir.

@export var dayanma : float = 0.45
@export var geri_gelme : float = 2.5

@onready var sprite = $Sprite2D
@onready var sekil = $CollisionShape2D
var dusuyor := false
var sprite_yeri : Vector2

func _ready():
	sprite_yeri = sprite.position
	$Ust.body_entered.connect(_on_ust_body_entered)

func _on_ust_body_entered(body):
	if dusuyor or not body.is_in_group("Player") or body.velocity.y < 0.0:
		return
	dusuyor = true
	AudioManager.ses("cokme", -4.0, 0.1)
	Efekt.toz(global_position + Vector2(0, 14), 6, Color(0.8, 0.7, 0.6, 0.6))
	var tw := create_tween()
	for i in int(dayanma / 0.05):
		tw.tween_property(sprite, "position", sprite_yeri + Vector2(3.0 if i % 2 else -3.0, 0), 0.05)
	tw.tween_callback(func(): sekil.set_deferred("disabled", true))
	tw.tween_property(sprite, "position", sprite_yeri + Vector2(0, 260), 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(sprite, "modulate:a", 0.0, 0.5)
	tw.parallel().tween_property(sprite, "rotation", 0.35, 0.5)
	tw.tween_interval(geri_gelme)
	tw.tween_callback(_yerine_don)
	tw.tween_property(sprite, "modulate:a", 1.0, 0.25)
	tw.tween_property(self, "dusuyor", false, 0.0)

func _yerine_don():
	sprite.position = sprite_yeri
	sprite.rotation = 0.0
	sekil.set_deferred("disabled", false)
