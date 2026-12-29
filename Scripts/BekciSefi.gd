extends CharacterBody2D

# Son bölümde Alain'i kovalayan bekçi şefi.
# Oyuncunun geçtiği noktaları sırayla kaydeder ve birkaç saniye geriden aynı yolu koşar.
# Böylece oyuncunun geçebildiği her yerden geçer; oyuncu durursa yetişir.

@export var ilk_gecikme : float = 3.6
@export var son_gecikme : float = 2.6 # bölümün sonuna doğru bu kadar yaklaşır
@export var bolum_uzunlugu : float = 9600.0

const SERSEME : float = 0.7      # vurulunca bu kadar geri kalır
const SERSEME_BEKLEME : float = 3.0

@onready var sprite = $AnimatedSprite2D

var oyuncu
var iz : Array[Vector2] = []
var gecikme : float
var serseme_bekleme : float = 0.0
var kalp : float = 0.0
var tehlike : float = 0.0 # 0 uzak, 1 dibinde; Atmosfer ekran kenarını buna göre kızartır

func _ready():
	add_to_group("BekciSefi")
	oyuncu = get_tree().get_first_node_in_group("Player")
	sprite.play("Walk")
	sprite.speed_scale = 2.6
	sifirla()

# Oyuncu yeniden doğunca kovalamaca baştan başlar
func sifirla():
	iz.clear()
	gecikme = ilk_gecikme
	tehlike = 0.0
	hide()
	remove_from_group("Traps")
	global_position = Vector2(-500, -500)

func _physics_process(delta):
	if oyuncu == null or oyuncu.kapi_sahnesi:
		tehlike = 0.0
		return
	if not oyuncu.movement_enabled:
		if not iz.is_empty():
			sifirla()
		return
	# ilk harekete kadar bekle
	if iz.is_empty() and absf(oyuncu.velocity.x) < 1.0:
		return
	iz.append(oyuncu.global_position)
	serseme_bekleme -= delta
	var ilerleme := clampf(oyuncu.global_position.x / bolum_uzunlugu, 0.0, 1.0)
	gecikme = move_toward(gecikme, lerpf(ilk_gecikme, son_gecikme, ilerleme), delta * 0.12)
	var kare := int(gecikme * Engine.physics_ticks_per_second)
	if iz.size() <= kare:
		return
	if not visible:
		show()
		add_to_group("Traps")
		global_position = iz[0]
		AudioManager.ses("duduk", -2.0)
	# gecikme kısaldıkça birden fazla noktayı atlamak gerekir
	var hedef := iz[0]
	while iz.size() > kare:
		hedef = iz.pop_front()
	var fark := hedef.x - global_position.x
	if absf(fark) > 0.5:
		sprite.flip_h = fark < 0.0
	global_position = hedef
	_kalp_atisi(delta)

func _kalp_atisi(delta):
	var uzaklik := global_position.distance_to(oyuncu.global_position)
	tehlike = clampf(1.0 - (uzaklik - 120.0) / 480.0, 0.0, 1.0)
	kalp -= delta
	if kalp <= 0.0 and tehlike > 0.05:
		kalp = lerpf(1.1, 0.5, tehlike)
		AudioManager.ses("kalp", lerpf(-14.0, -2.0, tehlike))

# Şefi yere sermek mümkün değil, vurunca biraz sersemler
func olum(vuran_x : float):
	if serseme_bekleme > 0.0 or not visible:
		return
	serseme_bekleme = SERSEME_BEKLEME
	gecikme += SERSEME
	AudioManager.ses("vurus")
	Efekt.kivilcim(global_position + Vector2(0, -80), Color(1, 1, 1))
	Efekt.kan(global_position + Vector2(0, -85), 1.0 if global_position.x > vuran_x else -1.0, 26)
	Efekt.sars(8.0)
	Efekt.donma(0.08)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color(3, 3, 3), 0.05)
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.3)