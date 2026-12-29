extends Sprite2D

# Dövüş alanındaki tuğla baca. Yakınına sert bir darbe inerse çatlar; şef koşarak çarparsa ya da
# ikinci darbede yıkılır, geriye alçak bir kütük kalır.

const CATLAK := preload("res://Assets/Cati/arena_baca_catlak.png")
const YIKIK := preload("res://Assets/Cati/arena_baca_yikik.png")
const YARICAP := 46.0

var catlak := false
var kirik := false
var parcalar : Array[Sprite2D] = []

func _ready():
	add_to_group("Baca")

func kir(taraf : float):
	if kirik:
		return
	kirik = true
	var boy := texture.get_height()
	var en := texture.get_width()
	var kalan := 70.0
	for i in 12: # üst kısmı parça parça savrulur
		var p := Sprite2D.new()
		p.texture = texture
		p.region_enabled = true
		p.region_rect = Rect2((i % 3) * en / 3.0, (i / 3) * (boy - kalan) / 4.0, en / 3.0, (boy - kalan) / 4.0)
		p.scale = scale
		p.modulate = modulate
		p.z_index = 2
		get_parent().add_child(p)
		p.global_position = global_position + Vector2(((i % 3) - 1) * en / 3.0, (i / 3 + 0.5) * (boy - kalan) / 4.0 - boy / 2.0) * scale
		p.set_meta("hiz", Vector2(taraf * randf_range(80.0, 420.0), randf_range(-420.0, -60.0)))
		p.set_meta("don", randf_range(-9.0, 9.0))
		parcalar.append(p)
	position.y += (boy - YIKIK.get_height()) / 2.0 * scale.y
	texture = YIKIK
	Efekt.toz(global_position, 26, Color(0.75, 0.5, 0.42, 0.7))
	Efekt.sars(16.0, 0.5)
	AudioManager.ses("cokme", 3.0, 0.08)

func catla():
	if kirik:
		return
	if catlak:
		kir([-1.0, 1.0].pick_random())
		return
	catlak = true
	texture = CATLAK
	Efekt.toz(global_position + Vector2(0, -30), 12, Color(0.75, 0.6, 0.6, 0.6))
	AudioManager.ses("cokme", -8.0, 0.15)

func _physics_process(delta):
	for p in parcalar:
		if p.has_meta("durdu"):
			continue
		var h : Vector2 = p.get_meta("hiz") + Vector2(0, 1500.0 * delta)
		p.global_position += h * delta
		p.rotation += p.get_meta("don") * delta
		if p.global_position.y > 440.0 and h.y > 0.0:
			p.global_position.y = 440.0
			h = Vector2(h.x * 0.4, -h.y * 0.25)
			p.set_meta("don", p.get_meta("don") * 0.4)
			if absf(h.y) < 40.0: # yerde kalan tuğlalar bir süre sonra kaybolur
				p.set_meta("durdu", true)
				var tw := p.create_tween()
				tw.tween_interval(3.0)
				tw.tween_property(p, "modulate:a", 0.0, 1.0)
		p.set_meta("hiz", h)