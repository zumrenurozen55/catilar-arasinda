# Sahne geçişleri (autoload). SceneTransition.load_scene(sahne) ile her yerden çağrılır.

extends CanvasLayer

@onready var scene_transition_anim = $SceneTransitionAnim
@onready var dissolve_rect = $DissolveRect

enum state {FADE, SCALE}
@export var transition_type : state
var gecis_var := false # geçiş sürerken ikinci bir geçiş başlamasın

func _ready():
	dissolve_rect.hide()

func load_scene(target_scene: PackedScene):
	if gecis_var:
		return
	gecis_var = true
	match transition_type:
		state.FADE:
			transition_animation("fade", target_scene)
		state.SCALE:
			transition_animation("scale", target_scene)

# Önce ekran kararır, sahne değişir, sonra aynı animasyon tersten oynar
func transition_animation(animation_name: String, scene: PackedScene):
	scene_transition_anim.play(animation_name)
	await scene_transition_anim.animation_finished
	get_tree().change_scene_to_packed(scene)
	gecis_var = false
	scene_transition_anim.play_backwards(animation_name)
