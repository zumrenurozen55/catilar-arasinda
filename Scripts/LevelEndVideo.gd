extends Control

# Level sonu videosu. LevelFinishDoor, videoyu ve sonraki sahneyi GameManager'a yazar,
# bu sahne videoyu oynatir; video bitince (veya Space'e basinca) sonraki level acilir.

@onready var video_player = $VideoStreamPlayer

var finished := false

func _ready():
	video_player.stream = GameManager.pending_video
	video_player.finished.connect(_go_next)
	video_player.play()

func _unhandled_input(event):
	if event.is_action_pressed("Jump"):
		_go_next()

func _go_next():
	if finished:
		return
	finished = true
	video_player.stop()
	SceneTransition.load_scene(GameManager.pending_next_scene)
