extends Area2D

# Paranın havada ne kadar ve ne hızla sallanacağı
@export var amplitude := 4
@export var frequency := 5

var time_passed = 0
var initial_position := Vector2.ZERO

func _ready():
	initial_position = position

func _process(delta):
	coin_hover(delta)

func coin_hover(delta):
	time_passed += delta
	
	var new_y = initial_position.y + amplitude * sin(frequency * time_passed)
	position.y = new_y

# Toplanınca küçülerek kaybolur
func _on_body_entered(body):
	if body.is_in_group("Player"):
		AudioManager.ses("para%d" % randi_range(1, 3), -2.0, 0.03)
		GameManager.add_score()
		var tween = create_tween()
		tween.tween_property(self, "scale", Vector2.ZERO, 0.1)
		await tween.finished
		queue_free()
