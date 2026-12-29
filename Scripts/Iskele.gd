extends StaticBody2D

# Dövüş alanındaki kalas iskele. Alttan geçilir, üstüne zıplanır. Dövüş bitince üstündeki yere iner.

func _ready():
	add_to_group("Iskele")

func birak():
	$CollisionShape2D.set_deferred("disabled", true)