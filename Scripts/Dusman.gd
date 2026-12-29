extends CharacterBody2D

# Silüet hâlindeki bekçi (renkli olan sadece bekçi şefi). Başlangıç noktasının etrafında devriye gezer;
# duvara, platformun kenarına ya da devriye sınırına gelince geri döner.
# "Traps" grubunda olduğu için oyuncu değince can gider.
# Fenerli olanlar ışıkta gördüğü oyuncuya doğru koşar. Işık bel hizasının
# üstünden geçtiği için eğilen oyuncuyu göremezler.

@export var hiz : float = 110.0
@export var devriye_mesafesi : float = 128.0
@export var baslangic_yonu : int = -1 # -1 sol, 1 sağ
@export var gravity : float = 30
@export var fenerli : bool = false

const GORUS : float = 300.0
const KOSMA_HIZI : float = 260.0
const KOSMA_SURESI : float = 1.8
const TEPKI_SURESI : float = 0.35 # görünce önce düdük çalar, sonra koşar

@onready var sprite = $AnimatedSprite2D
@onready var kenar_ray = $KenarRay

var yon : int = -1
var baslangic_x : float
var oldu : bool = false
var kosma : float = 0.0
var tepki : float = 0.0
var fener : Polygon2D
var unlem : Label

func _ready():
	yon = baslangic_yonu
	baslangic_x = global_position.x
	sprite.play("Walk")
	sprite.material = ShaderMaterial.new()
	sprite.material.shader = preload("res://Shaders/siluet.gdshader")
	sprite.material.set_shader_parameter("parlama", 0.0)
	sprite.position.y += 3.0 # arka ayak da zemine bassın
	add_child(preload("res://Scripts/Golge.gd").new())
	if fenerli:
		_fener_olustur()
	_yonu_uygula()

func _physics_process(delta):
	if oldu:
		return
	if !is_on_floor():
		velocity.y += gravity
	if fenerli:
		_etrafa_bak(delta)

	if tepki > 0.0:
		velocity.x = 0.0
	elif kosma > 0.0:
		velocity.x = yon * KOSMA_HIZI
	else:
		velocity.x = yon * hiz
	sprite.speed_scale = 0.0 if tepki > 0.0 else (2.2 if kosma > 0.0 else 1.0)
	move_and_slide()

	var uzaklik := global_position.x - baslangic_x
	var sinira_geldi : bool = kosma <= 0.0 and abs(uzaklik) > devriye_mesafesi and sign(uzaklik) == yon
	var kenara_geldi : bool = is_on_floor() and !kenar_ray.is_colliding()
	if is_on_wall() or sinira_geldi or kenara_geldi:
		kosma = 0.0
		yon = -yon
		_yonu_uygula()

func _yonu_uygula():
	sprite.flip_h = yon < 0 # çizimler sağa bakıyor
	kenar_ray.position.x = yon * 20
	kenar_ray.force_raycast_update()
	if fener:
		fener.scale.x = yon

func _etrafa_bak(delta):
	if tepki > 0.0:
		tepki -= delta
		if tepki <= 0.0:
			kosma = KOSMA_SURESI
		return
	unlem.visible = kosma > 0.0
	kosma -= delta
	if kosma <= 0.0 and _oyuncuyu_goruyor():
		tepki = TEPKI_SURESI
		unlem.show()
		AudioManager.ses("duduk", -4.0)

func _oyuncuyu_goruyor() -> bool:
	var oyuncu = get_tree().get_first_node_in_group("Player")
	if oyuncu == null or oyuncu.is_crouching or not oyuncu.movement_enabled or oyuncu.koruma > 0.0:
		return false
	var fark : Vector2 = oyuncu.global_position - global_position
	if fark.x * yon < 0.0 or abs(fark.x) > GORUS or abs(fark.y) > 70.0:
		return false
	# arada duvar var mı
	var isin := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -80), oyuncu.global_position + Vector2(0, -80), 1)
	isin.exclude = [oyuncu.get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(isin).is_empty()

func _fener_olustur():
	fener = Polygon2D.new()
	fener.polygon = PackedVector2Array([Vector2(12, -74), Vector2(GORUS, -132), Vector2(GORUS, -58), Vector2(12, -66)])
	fener.vertex_colors = PackedColorArray([Color(1, 0.92, 0.6, 0.55), Color(1, 0.9, 0.55, 0), Color(1, 0.9, 0.55, 0), Color(1, 0.92, 0.6, 0.55)])
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	fener.material = m
	add_child(fener)
	var ampul : Sprite2D = Efekt.isik(Color(1, 0.9, 0.6, 0.9), 40)
	ampul.position = Vector2(12, -70)
	fener.add_child(ampul)
	var aydinlik := Efekt.lamba(Color(1, 0.9, 0.6), 128.0, 0.7)
	aydinlik.position = Vector2(GORUS * 0.5, -60)
	aydinlik.scale = Vector2(2.7, 1.5)
	fener.add_child(aydinlik)
	unlem = Label.new()
	unlem.text = "!"
	unlem.add_theme_font_override("font", load("res://Assets/Fonts/Oswald_Bold.tres"))
	unlem.add_theme_font_size_override("font_size", 40)
	unlem.add_theme_color_override("font_color", Color(1, 0.35, 0.25))
	unlem.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.1))
	unlem.add_theme_constant_override("outline_size", 8)
	unlem.position = Vector2(-7, -178)
	unlem.hide()
	add_child(unlem)

# Açık şemsiyeye çarpınca geri sekip arkasını döner
func itil(taraf : float):
	if oldu:
		return
	global_position.x += taraf * 14.0
	kosma = 0.0
	yon = int(taraf)
	_yonu_uygula()
	AudioManager.ses("vurus", -7.0, 0.1)

# Oyuncunun vuruşu: artık can götürmesin, geri savrulup kaybolsun
func olum(vuran_x : float):
	if oldu:
		return
	oldu = true
	remove_from_group("Traps")
	$CollisionShape2D.set_deferred("disabled", true)
	sprite.stop()
	if fener:
		fener.hide()
		unlem.hide()
	AudioManager.ses("vurus", 0.0, 0.08)
	Efekt.kivilcim(global_position + Vector2(0, -70), Color(1, 0.95, 0.85), 4)
	Efekt.sars(7.0)
	Efekt.donma()
	GameManager.add_score()
	GameManager.yenilen_bekci += 1
	var geri : float = 1.0 if global_position.x > vuran_x else -1.0
	Efekt.kan(global_position + Vector2(0, -75), geri, 48)
	var tween := create_tween()
	tween.tween_property(sprite, "material:shader_parameter/parlama", 1.0, 0.06)
	tween.tween_property(sprite, "material:shader_parameter/parlama", 0.0, 0.06)
	tween.tween_property(self, "position", position + Vector2(36 * geri, -10), 0.25).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(sprite, "rotation", 1.4 * geri, 0.35)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, 0.35)
	await tween.finished
	queue_free()