extends "res://Scripts/player.gd"

# Alain'in dövüş hamleleri. Bölümlerde bu script çalışır, şef dövüşünde DovusOyuncu.gd bunun üstüne eklenir.
# Kombo ve tekme baştan açık; uçan diz ayakkabıyı, dalış ve korunma şemsiyeyi bulunca gelir.

const SHEET := preload("res://Assets/Spritesheet/Karakter/alain_dovus_sheet.png")
const KARE := Vector2(400, 240)
const HAMLE_SHEET := preload("res://Assets/Spritesheet/Karakter/alain_hamle_sheet.png")
const HAMLE_KARE := Vector2(400, 400)
const HAMLE_HAREKETLERI := {
	"Tekme": [[0, 1, 2, 2, 2, 3], 13.0, false],
	"Dalis": [[5, 6, 7], 14.0, false],
	"DalisIn": [[8], 5.0, false],
	"UcanDiz": [[15, 16], 9.0, false],
	"Tutuldu": [[10], 5.0, false],
	"Asili": [[11], 5.0, false],
	"Ucus": [[12], 5.0, false],
	"Carp": [[13], 5.0, false],
	"Toparlan": [[14], 5.0, false],
	"Bayil": [[20, 20, 21, 21, 22, 23], 4.5, false],
	"Yigil": [[23, 23, 22, 22, 22, 22, 23], 4.0, false],
	"Uyan": [[23, 23, 22, 22, 21, 20], 4.5, false],
}
const HAREKETLER := {
	"Gard": [[0], 4.0, true],
	"Yumruk1": [[0, 1, 1, 1], 18.0, false],
	"Yumruk2": [[0, 2, 2, 2], 18.0, false],
	"SemsiyeVur": [[3, 4, 5, 5, 5, 6], 15.0, false],
	"Korun": [[7, 8], 20.0, false],
	"KorunDarbe": [[9], 5.0, false],
	"Sendele": [[10, 11], 8.0, false],
	"Diz": [[12], 5.0, false],
	"Kalk": [[13], 5.0, false],
	"Kor": [[14, 15, 16, 16, 16, 17], 5.0, false],
	"Zafer": [[18, 19, 20, 20, 21], 1.6, false],
}
# sure: hareketin tamamı, an: yumruğun değdiği an
const VURUSLAR := [
	{ad = "Yumruk1", sure = 0.24, an = 0.07, hasar = 1, menzil = 88.0, hiz = 130.0},
	{ad = "Yumruk2", sure = 0.26, an = 0.07, hasar = 1, menzil = 92.0, hiz = 170.0},
	{ad = "SemsiyeVur", sure = 0.42, an = 0.15, hasar = 3, menzil = 128.0, hiz = 260.0},
]
# Özel hamleler. an: vurmaya başladığı an, menzil: yatay uzaklık
const HAMLELER := {
	"Tekme": {an = 0.1, hasar = 3, menzil = 104.0},
	"Dalis": {an = 0.12, hasar = 4, menzil = 92.0},
	"UcanDiz": {an = 0.04, hasar = 3, menzil = 84.0},
}
const KOMBO_ARASI := 0.45
const TAM_KORUNMA := 0.25   # şemsiye bu kadar taze açıldıysa çarpan bekçi yere serilir

var hamle := ""
var hamle_zaman := 0.0
var hamle_bekle := 0.0
var inis := 0.0
var diz_firsati := 0.0
var f_basili := false
var kombo := 0
var kombo_bekle := 0.0
var vurus : Dictionary = {}
var vurdu := false
var korunuyor := false
var korunma_sure := 0.0

func _ready():
	super()
	var kareler : SpriteFrames = player_sprite.sprite_frames.duplicate()
	_kareleri_ekle(kareler, HAREKETLER, SHEET, KARE, 6)
	_kareleri_ekle(kareler, HAMLE_HAREKETLERI, HAMLE_SHEET, HAMLE_KARE, 5)
	player_sprite.sprite_frames = kareler
func _kareleri_ekle(kareler : SpriteFrames, liste : Dictionary, resim : Texture2D, boy : Vector2, sutun : int):
	for ad in liste:
		var h : Array = liste[ad]
		kareler.add_animation(ad)
		kareler.set_animation_speed(ad, h[1])
		kareler.set_animation_loop(ad, h[2])
		for no in h[0]:
			var a := AtlasTexture.new()
			a.atlas = resim
			a.region = Rect2(Vector2(no % sutun, no / sutun) * boy, boy)
			kareler.add_frame(ad, a)

func yon() -> float:
	return -1.0 if player_sprite.flip_h else 1.0

func _physics_process(delta):
	hamle_bekle -= delta
	kombo_bekle -= delta
	diz_firsati = 0.14 if atilma_zaman > 0.0 else diz_firsati - delta
	super(delta)

func movement(delta):
	if hamle != "":
		_hamle_ilerle(delta)
		return
	if _bolum_korunma(delta):
		velocity.x = 0.0
		velocity.y += gravity
		move_and_slide()
		return
	super(delta)
# --- Özel hamleler ---
func _hamle_basla(ad : String):
	hamle = ad
	hamle_zaman = 0.0
	inis = 0.0
	vurdu = false
	kombo_bekle = 0.0
	saldiri_zaman = 0.0
	atilma_zaman = 0.0
	diz_firsati = 0.0
	suzuluyor = false
	if is_crouching:
		set_crouch(false)
	_hedefe_don()
	match ad:
		"Tekme": velocity = Vector2(yon() * 170.0, -560.0)
		"Dalis": velocity = Vector2(yon() * 120.0, -170.0)
		"UcanDiz": velocity = Vector2(yon() * 640.0, -300.0)
	AudioManager.ses("savur", 1.0, 0.1)
	AudioManager.ses("atilma", -7.0, 0.1)
	if is_on_floor():
		Efekt.toz(global_position + Vector2(0, -4), 8)
	player_sprite.play(ad)

func _hamle_ilerle(delta):
	hamle_zaman += delta
	atilma_bekleme -= delta
	if hamle == "Dalis" and hamle_zaman > 0.14 and inis <= 0.0:
		velocity = Vector2(yon() * 500.0, 820.0)
		_golge_birak()
	else:
		velocity.y = minf(velocity.y + gravity, MAX_DUSME_HIZI)
	if hamle == "UcanDiz" and int(hamle_zaman * 60.0) % 2 == 0:
		_golge_birak()
	if inis > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 3000.0 * delta)
	move_and_slide()
	var h : Dictionary = HAMLELER[hamle]
	if not vurdu and hamle_zaman >= h.an:
		_hamle_vur(h)
	if inis > 0.0:
		inis -= delta
		if inis <= 0.0:
			_hamle_bitir()
	elif is_on_floor() and hamle_zaman > 0.1:
		if hamle == "Dalis":
			inis = 0.2
			player_sprite.play("DalisIn")
			Efekt.toz(global_position + Vector2(yon() * 20.0, -4), 12)
			Efekt.sars(6.0, 0.2)
			AudioManager.ses("inis", 0.0, 0.08)
		else:
			_hamle_bitir()

func _hamle_bitir():
	hamle = ""
	hamle_bekle = 0.12

# F'ye basıldığı ana göre hangi özel hamle çıkacak
func _hamle_dene() -> bool:
	if hamle_bekle > 0.0 or korunuyor or not movement_enabled or not _hamle_olur():
		return false
	if hamle != "":
		# tekmeyle havalandıktan sonra F'ye basınca dalışa bağlanır
		if hamle == "Tekme" and GameManager.semsiye_acik and hamle_zaman > 0.22 and not is_on_floor():
			_hamle_basla("Dalis")
			return true
		return false
	if diz_firsati > 0.0:
		_hamle_basla("UcanDiz")
	elif GameManager.semsiye_acik and not is_on_floor() and coyote <= 0.0: # kenardan yeni ayrıldıysa dalmasın
		_hamle_basla("Dalis")
	elif is_on_floor() and can_stand() and (Input.is_physical_key_pressed(KEY_S) or Input.is_action_pressed("ui_down")):
		_hamle_basla("Tekme")
	else:
		return false
	return true

# --- Buradan sonrası bölümler için; şef dövüşü bunları değiştirir ---
func _hamle_olur() -> bool:
	return not kapi_sahnesi

func _hedefe_don():
	pass

func _hamle_vur(h : Dictionary):
	if _alandakilere_vur(h.menzil * 0.5, Vector2(h.menzil, 124.0)):
		vurdu = true
		if hamle == "Dalis":
			# bekçinin üstünden seker, ardından bir hamle daha yapabilir
			velocity = Vector2(yon() * 180.0, -480.0)
			koruma = maxf(koruma, 0.25)
			hamle = ""

func _alandakilere_vur(ileri : float, boy : Vector2) -> bool:
	var alan := RectangleShape2D.new()
	alan.size = boy
	var soru := PhysicsShapeQueryParameters2D.new()
	soru.shape = alan
	soru.transform = Transform2D(0.0, global_position + Vector2(yon() * ileri, -62.0))
	soru.collision_mask = 4 # düşmanlar
	var degdi := false
	for s in get_world_2d().direct_space_state.intersect_shape(soru):
		if s.collider.has_method("olum"):
			s.collider.olum(global_position.x)
			degdi = true
	return degdi

func handle_attack(delta):
	saldiri_bekleme -= delta
	var f := Input.is_physical_key_pressed(KEY_F)
	var f_yeni := f and not f_basili
	f_basili = f
	if f_yeni and _hamle_dene():
		return
	if saldiri_zaman > 0.0:
		saldiri_zaman -= delta
		if vurus.sure - saldiri_zaman >= vurus.an:
			_alandakilere_vur(vurus.menzil * 0.5, Vector2(vurus.menzil, 70.0))
		return
	if not f or hamle != "" or korunuyor or not movement_enabled or kapi_sahnesi or is_crouching or atilma_zaman > 0.0 or saldiri_bekleme > 0.0:
		return
	# şemsiye bulunana kadar iki yumruk, sonra üçlü kombo
	kombo = (kombo + 1) % (3 if GameManager.semsiye_acik else 2) if kombo_bekle > 0.0 else 0
	vurus = VURUSLAR[kombo]
	saldiri_zaman = vurus.sure
	saldiri_bekleme = vurus.sure + (0.2 if kombo == 2 else 0.06)
	kombo_bekle = vurus.sure + KOMBO_ARASI
	AudioManager.ses("savur", -4.0 + kombo * 2.0, 0.08)
	player_sprite.play(vurus.ad)

# E: şemsiyeyi öne açar. Bekçiyi durdurur, dikeni ve şefi durdurmaz
func _bolum_korunma(delta) -> bool:
	var istek := Input.is_physical_key_pressed(KEY_E) and GameManager.semsiye_acik and movement_enabled and not kapi_sahnesi \
		and is_on_floor() and not is_crouching and atilma_zaman <= 0.0 and saldiri_zaman <= 0.0
	if istek and not korunuyor:
		korunma_sure = 0.0
		AudioManager.ses("semsiye", -3.0, 0.05)
		player_sprite.play("Korun")
	korunma_sure += delta
	korunuyor = istek
	return istek

func _hasar_al():
	if not movement_enabled or koruma > 0.0 or atilma_zaman > 0.0:
		return
	if korunuyor and _bekciyi_durdur():
		return
	hamle = ""
	korunuyor = false
	super()

func _bekciyi_durdur() -> bool:
	var durdu := false
	for b in $Collision.get_overlapping_bodies():
		if not b.is_in_group("Traps"):
			continue
		if not b.has_method("itil") or (b.global_position.x - global_position.x) * yon() < -6.0:
			return false # tuzak ya da arkadan gelen
		if korunma_sure < TAM_KORUNMA:
			b.olum(global_position.x)
		else:
			b.itil(yon())
		Efekt.kivilcim(global_position + Vector2(yon() * 42.0, -72), Color(0.8, 0.85, 1.0), 12)
		durdu = true
	return durdu

func kapiyi_ac(kapi_x : float):
	hamle = ""
	korunuyor = false
	await super(kapi_x)

func player_animations():
	if (hamle != "" or korunuyor) and not kapi_sahnesi:
		particle_trails.emitting = false
		return
	super()

func flip_player():
	if hamle != "" or korunuyor:
		return
	super()