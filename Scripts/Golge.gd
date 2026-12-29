extends Sprite2D

# Karakterin ayağının altındaki yumuşak gölge. Zemini bulup oraya oturur,
# karakter zıplayınca küçülüp solar.

const EN_FAZLA := 260.0
var genislik := 62.0

func _ready():
	texture = Efekt.isik_dokusu
	modulate = Color(0.02, 0.01, 0.05, 0.0)
	show_behind_parent = true

func _physics_process(_delta):
	var ust : Node2D = get_parent()
	visible = ust.is_visible_in_tree()
	var bas := ust.global_position + Vector2(0, -12)
	var carpan := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(bas, bas + Vector2(0, EN_FAZLA), 1, _haric(ust)))
	if carpan.is_empty():
		modulate.a = 0.0
		return
	var yukseklik := clampf((carpan.position.y - ust.global_position.y) / EN_FAZLA, 0.0, 1.0)
	global_position = carpan.position + Vector2(0, 4)
	global_rotation = 0.0
	global_scale = Vector2(genislik, 13.0) / 128.0 * lerpf(1.0, 0.5, yukseklik)
	modulate.a = lerpf(0.85, 0.0, yukseklik)

func _haric(ust : Node2D) -> Array[RID]:
	var r : Array[RID] = []
	if ust is CollisionObject2D:
		r.append(ust.get_rid())
	return r