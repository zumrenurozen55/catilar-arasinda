extends Node2D

# Firlayan diken tuzagi. Animasyon AnimationPlayer'da ("dongu"):
# yerde saklanir -> titreyip kirmizilasir + ses (ipucu) -> firlar -> geri iner.
# Ayni level'daki dikenler ayni anda firlamasin diye her birine farkli gecikme ver.
@export var baslangic_gecikmesi : float = 0.0

@onready var anim = $AnimationPlayer

func _ready():
	var resim : Sprite2D = $Govde/Sprite2D
	resim.texture = preload("res://Assets/Cati/diken.png")
	resim.region_enabled = false
	resim.scale = Vector2.ONE * 0.5
	if baslangic_gecikmesi > 0.0:
		await get_tree().create_timer(baslangic_gecikmesi).timeout
	anim.play("dongu")
