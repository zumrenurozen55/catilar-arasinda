extends CharacterBody2D

@export var move_speed : float = 400
@export var jump_force : float = 720
@export var gravity : float = 30
@export var max_jump_count : int = 2
var jump_count : int = 2

@export_group("Toggle Functions") # Çift zıplama kapalı, Inspector'dan açılabilir
@export var double_jump : = false

var is_grounded : bool = false
var movement_enabled : bool = true

# Zıplama hissi: kenardan düştükten hemen sonra da zıplayabilsin (coyote),
# yere inmeden az önce basılan zıplama kaybolmasın (buffer),
# tuşu erken bırakınca daha alçak zıplasın.
const COYOTE_SURE : float = 0.1
const BUFFER_SURE : float = 0.12
const MAX_DUSME_HIZI : float = 950.0
var coyote : float = 0.0
var buffer : float = 0.0

# Karakter boyu (grafik biraz büyütüldü)
const SPRITE_OLCEK : float = 0.56
const SPRITE_Y : float = -51.0 # arka ayak da zemine bassın

# Eğilme (S veya aşağı ok)
@export var crouch_speed : float = 170
const BOY_AYAKTA : float = 108.0
const BOY_EGIK : float = 60.0
var is_crouching : bool = false

# Saldırı (F tuşu): kolunu uzatıp önündeki düşmana vurur
const SALDIRI_SURE : float = 0.3
const SALDIRI_BEKLEME : float = 0.45
var saldiri_zaman : float = 0.0
var saldiri_bekleme : float = 0.0
var vurus_alani : Area2D

# Atılma (Shift): kısa süre düz ileri fırlar, bu sırada hasar almaz
const ATILMA_HIZI : float = 950.0
const ATILMA_SURESI : float = 0.16
const ATILMA_BEKLEME : float = 0.5
var atilma_zaman : float = 0.0
var atilma_bekleme : float = 0.0
var atilma_hakki : bool = true # havada bir kez, yere basınca yenilenir

# Şemsiye: havada SPACE basılı tutulursa süzülür, buharın üstünde yükselir
const SUZULME_HIZI : float = 130.0
const SUZULME_YATAY : float = 330.0
const BUHAR_HIZI : float = -430.0
var suzuluyor : bool = false
var buhar_sayisi : int = 0 # kaç buhar bacasının üstünde
var semsiye

const DOGUS_KORUMASI : float = 0.8
var koruma : float = 0.0
var yerdeydi : bool = true
var dusme_hizi : float = 0.0
var adim_karesi : int = -1

# Kapı animasyonu oynarken normal animasyonlar karışmasın
var kapi_sahnesi : bool = false

@onready var player_sprite = $AnimatedSprite2D
@onready var spawn_point = %SpawnPoint
@onready var particle_trails = $ParticleTrails
@onready var death_particles = $DeathParticles
@onready var body_shape = $CollisionShape2D
@onready var hurt_shape = $Collision/CollisionShape2D

func _ready():
	# şekilleri kopyala ki boyunu değiştirince sahnedeki asıl kaynak bozulmasın
	body_shape.shape = body_shape.shape.duplicate()
	hurt_shape.shape = hurt_shape.shape.duplicate()
	set_crouch(false)
	player_sprite.scale = Vector2.ONE * SPRITE_OLCEK
	player_sprite.position = Vector2(0, SPRITE_Y)
	_vurus_alani_olustur()
	semsiye = preload("res://Scripts/Semsiye.gd").new()
	semsiye.position = Vector2(8, -78)
	semsiye.scale = Vector2.ONE * 1.25
	semsiye.z_index = -1
	semsiye.hide()
	add_child(semsiye)
	add_child(preload("res://Scripts/Golge.gd").new())

func _physics_process(delta):
	movement(delta)
	handle_attack(delta)
	_yere_inis()
	_hasar_kontrol(delta)

func _process(delta):
	player_animations()
	flip_player()
	_adim_sesi()
	_semsiye_goster(delta)

# Yatay hareket, yer çekimi, zıplama ve atılma
func movement(delta):
	atilma_bekleme -= delta
	if atilma_zaman > 0.0:
		_atilma_ilerle(delta)
		return
	# yer çekimi (düşerken biraz daha hızlı, daha tok bir his veriyor)
	if !is_on_floor():
		velocity.y += gravity * (1.15 if velocity.y > 0 else 1.0)
		velocity.y = min(velocity.y, MAX_DUSME_HIZI)
		coyote -= delta
	else:
		jump_count = max_jump_count
		coyote = COYOTE_SURE
		atilma_hakki = true

	handle_crouch()
	handle_jumping(delta)
	_suzul()
	if _atilma_istendi():
		_atil()
		return

	var inputAxis = 0.0
	if movement_enabled:
		inputAxis = clampf(Input.get_axis("ui_left", "ui_right") + Input.get_axis("Left", "Right"), -1.0, 1.0)
	var speed : float = crouch_speed if is_crouching else (SUZULME_YATAY if suzuluyor else move_speed)
	velocity.x = inputAxis * speed
	# yerde vururken kayarak gitmesin
	if saldiri_zaman > 0.0 and is_on_floor():
		velocity.x = 0
	move_and_slide()

func _atilma_istendi() -> bool:
	return GameManager.atilma_acik and movement_enabled and atilma_hakki and atilma_bekleme <= 0.0 \
		and not is_crouching and Input.is_action_just_pressed("Atil")

func _atil():
	atilma_zaman = ATILMA_SURESI
	atilma_bekleme = ATILMA_BEKLEME
	atilma_hakki = false
	suzuluyor = false
	saldiri_zaman = 0.0
	var yon := Input.get_axis("ui_left", "ui_right") + Input.get_axis("Left", "Right")
	if yon != 0.0:
		player_sprite.flip_h = yon < 0.0
	velocity = Vector2(-ATILMA_HIZI if player_sprite.flip_h else ATILMA_HIZI, 0)
	AudioManager.ses("atilma", -2.0, 0.06)
	Efekt.sars(3.0, 0.15)
	Efekt.toz(global_position + Vector2(0, -20), 6)

func _atilma_ilerle(delta):
	atilma_zaman -= delta
	_golge_birak()
	move_and_slide()
	if atilma_zaman <= 0.0 or is_on_wall():
		atilma_zaman = 0.0
		velocity.x = 0.0

# Atılırken arkada kalan soluk görüntüler
func _golge_birak():
	var g := Sprite2D.new()
	g.texture = player_sprite.sprite_frames.get_frame_texture(player_sprite.animation, player_sprite.frame)
	g.flip_h = player_sprite.flip_h
	g.scale = player_sprite.scale
	g.modulate = Color(0.55, 0.8, 1.0, 0.45)
	g.z_index = -1
	get_parent().add_child(g)
	g.global_position = player_sprite.global_position
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.25)
	tw.tween_callback(g.queue_free)

func _suzul():
	var once := suzuluyor
	suzuluyor = GameManager.semsiye_acik and movement_enabled and not is_on_floor() \
		and Input.is_action_pressed("Jump") and (velocity.y > 0.0 or buhar_sayisi > 0)
	if not suzuluyor:
		return
	if not once:
		AudioManager.ses("semsiye", -6.0, 0.05)
	if buhar_sayisi > 0:
		velocity.y = move_toward(velocity.y, BUHAR_HIZI, 70.0)
	else:
		velocity.y = minf(velocity.y, SUZULME_HIZI)

func _semsiye_goster(delta):
	semsiye.aciklik = move_toward(semsiye.aciklik, 1.0 if suzuluyor else 0.0, delta * 9.0)
	semsiye.visible = semsiye.aciklik > 0.02
	var yon := -1.0 if player_sprite.flip_h else 1.0
	semsiye.position.x = 8.0 * yon
	semsiye.rotation = lerp_angle(semsiye.rotation, clampf(velocity.x / 2200.0, -0.16, 0.16), delta * 8.0)

func _yere_inis():
	if is_on_floor() and not yerdeydi:
		if dusme_hizi > 420.0:
			AudioManager.ses("inis", remap(clampf(dusme_hizi, 420.0, 950.0), 420.0, 950.0, -12.0, -2.0), 0.08)
			Efekt.toz(global_position + Vector2(0, -4), 6)
			_ezil()
		if dusme_hizi > 850.0:
			Efekt.sars(4.0, 0.2)
	yerdeydi = is_on_floor()
	dusme_hizi = velocity.y

# Yere inince kısa bir yaylanma
func _ezil():
	if not movement_enabled:
		return
	var tween = create_tween()
	tween.tween_property(player_sprite, "scale", Vector2(1.07, 0.93) * SPRITE_OLCEK, 0.05)
	tween.tween_property(player_sprite, "scale", Vector2.ONE * SPRITE_OLCEK, 0.1)

func _adim_sesi():
	if player_sprite.animation != "Walk" or not is_on_floor() or abs(velocity.x) < 10.0:
		adim_karesi = -1
		return
	if player_sprite.frame != adim_karesi:
		adim_karesi = player_sprite.frame
		if adim_karesi in [2, 6]: # ayağın yere bastığı kareler
			AudioManager.ses("adim%d" % randi_range(1, 3), -10.0, 0.1)

# Yerdeyken S / aşağı ok basılıysa eğil, bırakınca (üstü boşsa) kalk
func handle_crouch():
	var egil_istek : bool = movement_enabled and is_on_floor() and (Input.is_action_pressed("ui_down") or Input.is_physical_key_pressed(KEY_S))
	if egil_istek and not is_crouching:
		set_crouch(true)
	elif not egil_istek and is_crouching and can_stand():
		set_crouch(false)

func set_crouch(egik : bool):
	is_crouching = egik
	var boy : float = BOY_EGIK if egik else BOY_AYAKTA
	body_shape.shape.height = boy
	body_shape.position.y = -boy / 2.0
	# hasar alanı da küçülsün, alt kenarı ayak hizasında kalsın (Collision düğümü y=-48'de)
	hurt_shape.shape.size = Vector2(38, boy - 2.0)
	hurt_shape.position.y = 49.0 - (boy - 2.0) / 2.0

# Başın üstünde tavan var mı diye bakar
func can_stand() -> bool:
	return not test_move(global_transform, Vector2(0, -(BOY_AYAKTA - BOY_EGIK)))

# Zıplama: coyote ve buffer süreleri burada kullanılır
func handle_jumping(delta):
	buffer -= delta
	if Input.is_action_just_pressed("Jump") and movement_enabled:
		buffer = BUFFER_SURE
	# tuşu erken bırakınca zıplama kısalsın
	if Input.is_action_just_released("Jump") and velocity.y < -jump_force * 0.45:
		velocity.y = -jump_force * 0.45
	if buffer <= 0.0 or not movement_enabled:
		return
	if is_crouching:
		if not can_stand():
			return
		set_crouch(false)
	if (is_on_floor() or coyote > 0.0):
		buffer = 0.0
		coyote = 0.0
		jump()
	elif double_jump and jump_count > 0 and Input.is_action_just_pressed("Jump"):
		buffer = 0.0
		jump()
		jump_count -= 1

func jump():
	jump_tween()
	AudioManager.ses("zipla%d" % randi_range(1, 3), -2.0, 0.06)
	velocity.y = -jump_force
	player_sprite.play("Jump") # her zıplayışta baştan başlasın

# Saldırı: F'ye basınca kısa bir süre önündeki düşmanlara vurur
func handle_attack(delta):
	saldiri_bekleme -= delta
	if saldiri_zaman > 0.0:
		saldiri_zaman -= delta
		vurus_alani.position.x = -46.0 if player_sprite.flip_h else 46.0
		for body in vurus_alani.get_overlapping_bodies():
			if body.has_method("olum"):
				body.olum(global_position.x)
	elif movement_enabled and not kapi_sahnesi and not is_crouching and saldiri_bekleme <= 0.0 and Input.is_physical_key_pressed(KEY_F):
		saldiri_zaman = SALDIRI_SURE
		saldiri_bekleme = SALDIRI_BEKLEME
		AudioManager.ses("savur", -4.0, 0.08)
		player_sprite.play("Saldiri")

func _vurus_alani_olustur():
	vurus_alani = Area2D.new()
	vurus_alani.collision_layer = 0
	vurus_alani.collision_mask = 4 # düşmanlar
	var sekil := CollisionShape2D.new()
	var dikdortgen := RectangleShape2D.new()
	dikdortgen.size = Vector2(64, 70)
	sekil.shape = dikdortgen
	vurus_alani.add_child(sekil)
	vurus_alani.position = Vector2(46, -62)
	add_child(vurus_alani)

# Duruma göre animasyon seçer
func player_animations():
	particle_trails.emitting = false
	if kapi_sahnesi:
		return
	if saldiri_zaman > 0.0:
		return

	if is_on_floor() and is_crouching:
		if abs(velocity.x) > 0:
			player_sprite.play("EgilYuru")
		elif player_sprite.animation != "Egil":
			player_sprite.play("Egil") # döngüsüz, son karede çömelik kalır
	elif is_on_floor():
		if abs(velocity.x) > 0:
			particle_trails.emitting = true
			player_sprite.play("Walk", 1.5)
		else:
			player_sprite.play("Idle")
	elif player_sprite.animation != "Jump":
		# Jump döngüsüz; her karede play() çağrılırsa baştan başlayıp titriyordu
		player_sprite.play("Jump")
		player_sprite.frame = 1

# Gittiği yöne döner
func flip_player():
	if saldiri_zaman > 0.0:
		return # vururken arkasını dönmesin
	if velocity.x < 0:
		player_sprite.flip_h = true
	elif velocity.x > 0:
		player_sprite.flip_h = false

# Kısa esneme animasyonları
func death_tween():
	movement_enabled = false
	saldiri_zaman = 0.0
	var tween = create_tween()
	tween.tween_property(player_sprite, "scale", Vector2.ZERO, 0.15)
	tween.parallel().tween_property(player_sprite, "position", Vector2.ZERO, 0.15)
	await tween.finished
	global_position = spawn_point.global_position
	velocity = Vector2.ZERO
	suzuluyor = false
	yerdeydi = true
	if is_crouching:
		set_crouch(false)
	await get_tree().create_timer(0.3).timeout
	koruma = DOGUS_KORUMASI
	if not kapi_sahnesi:
		movement_enabled = true
	AudioManager.respawn_sfx.play()
	respawn_tween()

func respawn_tween():
	var tween = create_tween()
	tween.stop(); tween.play()
	tween.tween_property(player_sprite, "scale", Vector2.ONE * SPRITE_OLCEK, 0.15)
	tween.parallel().tween_property(player_sprite, "position", Vector2(0, SPRITE_Y), 0.15)

# Kapıya gelince: dur, kapıya uzan, kolu tutup aç. Kapı scripti bunu bekler.
func kapiyi_ac(kapi_x : float):
	kapi_sahnesi = true
	movement_enabled = false
	saldiri_zaman = 0.0
	atilma_zaman = 0.0
	GameManager.sure_isliyor = false
	# havadaysa önce yere insin (en fazla 1 saniye bekle)
	for i in 60:
		if is_on_floor():
			break
		await get_tree().physics_frame
	if is_crouching:
		set_crouch(false)
	velocity = Vector2.ZERO
	player_sprite.flip_h = kapi_x < global_position.x
	player_sprite.play("KapiyaUzan")
	await player_sprite.animation_finished
	player_sprite.play("KapiAc")
	await player_sprite.animation_finished

# Zıplarken hafif esneme.
func jump_tween():
	var tween = create_tween()
	tween.tween_property(player_sprite, "scale", Vector2(0.94, 1.06) * SPRITE_OLCEK, 0.08)
	tween.tween_property(player_sprite, "scale", Vector2.ONE * SPRITE_OLCEK, 0.12)

func _on_collision_body_entered(body):
	if body.is_in_group("Traps"):
		_hasar_al()

# Atılma ya da doğuş koruması bittiğinde hâlâ tuzağın içindeyse de can gitsin
func _hasar_kontrol(delta):
	koruma -= delta
	player_sprite.self_modulate.a = 0.45 if koruma > 0.0 and int(koruma * 14.0) % 2 == 0 else 1.0
	if koruma > 0.0 or atilma_zaman > 0.0 or not movement_enabled:
		return
	for body in $Collision.get_overlapping_bodies():
		if body.is_in_group("Traps"):
			_hasar_al()
			return

func _hasar_al():
	if not movement_enabled or koruma > 0.0 or atilma_zaman > 0.0:
		return
	AudioManager.death_sfx.play()
	Efekt.sars(10.0, 0.35)
	Efekt.kan(global_position + Vector2(0, -60), -1.0, 14)
	Efekt.kan(global_position + Vector2(0, -60), 1.0, 14)
	Efekt.donma(0.07)
	GameManager.lose_life()
	death_particles.emitting = true
	death_tween()