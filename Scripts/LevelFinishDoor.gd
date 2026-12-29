extends Area2D

# Kapıdan sonra açılacak sahne
@export var next_scene : PackedScene
# Alternatif: sahneyi dosya yolu olarak ver. Son level'dan başa dönmek gibi
# döngü oluşturan bağlantılarda bunu kullan (PackedScene döngüde yüklenemez).
@export_file("*.tscn") var next_scene_path : String = ""
# Doluysa kapıya girince önce bu video oynar (.ogv), bitince sonraki level açılır.
@export var ending_video : VideoStream

const LEVEL_END_VIDEO_SCENE := "res://Scenes/LevelEndVideo.tscn"

var used := false

func _on_body_entered(body):
	if body.is_in_group("Player") and not used:
		used = true
		var scene : PackedScene = next_scene
		if scene == null and next_scene_path != "":
			scene = load(next_scene_path)
		# Karakter kapıya uzanıp kolu çevirsin, bitince kapıdan ışık gelsin ve içeri girsin
		if body.has_method("kapiyi_ac"):
			await body.kapiyi_ac(global_position.x)
		AudioManager.level_complete_sfx.play()
		var tween := create_tween()
		tween.tween_property($Sprite2D, "modulate", Color(1.8, 1.5, 1.1), 0.25)
		tween.parallel().tween_property(body.player_sprite, "modulate:a", 0.0, 0.35)
		await tween.finished
		if ending_video != null:
			GameManager.pending_video = ending_video
			GameManager.pending_next_scene = scene
			SceneTransition.load_scene(load(LEVEL_END_VIDEO_SCENE))
		else:
			SceneTransition.load_scene(scene)
