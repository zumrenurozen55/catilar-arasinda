extends AnimatableBody2D

# İki nokta arasında gidip gelen kalas. Üstündeki oyuncuyu da taşır.

@export var mesafe := Vector2(256, 0)
@export var sure : float = 4.0 # gidiş dönüş

var baslangic : Vector2
var zaman := 0.0

func _ready():
	baslangic = position

func _physics_process(delta):
	zaman += delta
	position = baslangic + mesafe * (0.5 - 0.5 * cos(TAU * zaman / sure))