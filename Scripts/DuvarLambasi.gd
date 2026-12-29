extends Sprite2D

# Duvara asılı kafesli lamba. Şef dövüşünün ikinci aşamasında söner.

var isik : PointLight2D
var hale : Sprite2D

func _ready():
	add_to_group("DuvarLambasi")
	isik = Efekt.lamba(Color(1, 0.74, 0.42), 340.0, 0.75)
	hale = Efekt.isik(Color(1, 0.75, 0.4, 0.4), 90)
	for n in [isik, hale]:
		n.position = Vector2(-8 if flip_h else 8, 10)
		add_child(n)

func sondur():
	var tw := create_tween().set_parallel()
	tw.tween_property(isik, "energy", 0.0, 0.3)
	tw.tween_property(hale, "modulate:a", 0.0, 0.3)
	tw.tween_property(self, "self_modulate", Color(0.4, 0.4, 0.5), 0.3)