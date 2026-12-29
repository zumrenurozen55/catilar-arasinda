extends Control

@onready var score_texture = %Score/ScoreTexture
@onready var score_label = %Score/ScoreLabel

# Can göstergesi: tilesheet'teki kalp karosundan 3 kalp
const HEART_REGION := Rect2(720, 272, 32, 32)
const KALP := 48.0
var hearts : Array[Control] = [] # dolu kısımlar, genişlikleri cana göre kısalır

func _ready():
	GameManager.level_started()
	var heart_texture := AtlasTexture.new()
	heart_texture.atlas = load("res://Assets/Spritesheet/platformPack_tilesheet.png")
	heart_texture.region = HEART_REGION
	var box := HBoxContainer.new()
	box.name = "Lives"
	box.position = Vector2(40, 92)
	box.add_theme_constant_override("separation", -8)
	add_child(box)
	for i in GameManager.MAX_LIVES / 2:
		var heart := TextureRect.new()
		heart.texture = heart_texture
		heart.custom_minimum_size = Vector2(KALP, KALP)
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		box.add_child(heart)
		var dolu := Control.new()
		dolu.clip_contents = true
		dolu.size = Vector2(KALP, KALP)
		var on := heart.duplicate()
		on.size = Vector2(KALP, KALP)
		dolu.add_child(on)
		heart.self_modulate.a = 0.2
		heart.add_child(dolu)
		hearts.append(dolu)

func _process(_delta):
	score_label.text = "x %d" % GameManager.score
	# Kaybedilen canlar soluk görünür
	for i in hearts.size():
		hearts[i].size.x = KALP * clampf((GameManager.lives - i * 2) / 2.0, 0.0, 1.0)
