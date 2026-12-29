extends "res://Scripts/HamleliOyuncu.gd"

# Alain'in şef dövüşündeki hâli. Hamleler HamleliOyuncu.gd'den gelir;
# burada can çubuğu, şemsiyeyle korunma, savrulma, tutulma ve kör olma var.

const TUTULMA_SHEET := preload("res://Assets/Spritesheet/Karakter/alain_tutulma_sheet.png")
const TUTULMA := {
	"Yakada": [[0], 5.0, false],
	"Asilma": [[1], 5.0, false],
	"Sallan": [[2], 5.0, false],
	"DizAt": [[3], 5.0, false],
	"Kopus": [[4], 5.0, false],
	"KolTut": [[5], 5.0, false],
	"KolBuk": [[6, 7], 3.0, true],
	"KolItis": [[8], 5.0, false],
	"Dirsek": [[9], 5.0, false],
}
const TAM_CAN := 100
const KOR_DONMA := 0.6       # ışık gözüne gelince bu kadar hiç kımıldayamaz
const KOR_YAVAS := 0.35      # sonra el yordamıyla yürür
const KURTULMA_VURUSU := 5   # şef tutunca F'ye kaç kere basmak gerekiyor
const TAM_ZAMAN := 0.25      # şemsiye bu kadar taze açıldıysa darbe geri döner
const KORUNMA_GUCU := 3.0

signal can_degisti(can)

var can := TAM_CAN
var sef
var tutuldu := false
var cirpinma := 0
var ucuyor := false
var ucus_zaman := 0.0
var yerde_kalma := -1.0
var korunma_zaman := 0.0
var korunma_gucu := KORUNMA_GUCU
var darbe_zaman := 0.0
var itme := 0.0
var savrulma := 0.0
var kor := 0.0
var kor_gecen := 0.0
var bitti := false
var kazandi := false
var kalkiyor := false
var arena
var yildirimdan := false
var sahne_yuru := 0.0 # son sahnede yürüdüğü yön

func _ready():
	super()
	_kareleri_ekle(player_sprite.sprite_frames, TUTULMA, TUTULMA_SHEET, HAMLE_KARE, 5)
	sef = get_tree().get_first_node_in_group("Boss")
	arena = get_tree().get_first_node_in_group("Arena")

func _sefe_don():
	player_sprite.flip_h = sef.global_position.x < global_position.x

func movement(delta):
	kor -= delta
	darbe_zaman -= delta
	korunma_zaman += delta
	if not korunuyor:
		korunma_gucu = minf(korunma_gucu + delta * 0.9, KORUNMA_GUCU)
	if sahne_yuru != 0.0:
		velocity = Vector2(sahne_yuru * 120.0, velocity.y + gravity)
		move_and_slide()
		return
	if tutuldu:
		velocity = Vector2.ZERO # yerini şef belirler
		return
	if ucuyor:
		_uc(delta)
		return
	if hamle != "":
		_hamle_ilerle(delta)
		return
	if kor > 0.0 and savrulma <= 0.0 and atilma_zaman <= 0.0:
		_kor_yuru(delta)
		return
	_korunma_kontrol()
	var istek := saldiri_zaman > 0.0 and is_on_floor() and _atilma_istendi()
	if atilma_zaman > 0.0 or istek or (savrulma <= 0.0 and not korunuyor and not (saldiri_zaman > 0.0 and is_on_floor())):
		super(delta)
		return
	# savrulurken, korunurken ve vururken yön tuşları karışmaz
	atilma_bekleme -= delta
	savrulma -= delta
	if not is_on_floor():
		velocity.y = minf(velocity.y + gravity, MAX_DUSME_HIZI)
	if savrulma > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	elif korunuyor:
		itme = move_toward(itme, 0.0, 1100.0 * delta)
		velocity.x = itme
	elif saldiri_zaman > 0.0:
		velocity.x = yon() * vurus.hiz * clampf(saldiri_zaman / vurus.sure, 0.0, 1.0)
		if absf(sef.global_position.x - global_position.x) < 52.0:
			velocity.x = 0.0
	move_and_slide()

# Gözü kamaşınca önce donar, sonra yavaş yürür. Zıplayamaz, atılamaz, vuramaz; şemsiyesini açabilir
func _kor_yuru(delta):
	kor_gecen += delta
	var donuk := kor_gecen < KOR_DONMA
	if not donuk:
		_korunma_kontrol()
	itme = move_toward(itme, 0.0, 1100.0 * delta)
	var tus := clampf(Input.get_axis("ui_left", "ui_right") + Input.get_axis("Left", "Right"), -1.0, 1.0)
	velocity.x = itme if donuk or korunuyor or not movement_enabled else tus * move_speed * KOR_YAVAS
	velocity.y = minf(velocity.y + gravity, MAX_DUSME_HIZI)
	move_and_slide()

func _hamle_olur() -> bool:
	return not bitti and savrulma <= 0.0 and kor <= 0.0

func _bolum_korunma(_delta) -> bool:
	return false # burada _korunma_kontrol çalışır

func _hedefe_don():
	if absf(sef.global_position.x - global_position.x) < 200.0:
		_sefe_don()

func _hamle_vur(h : Dictionary):
	var fark : Vector2 = sef.global_position - global_position
	if fark.x * yon() > -40.0 and absf(fark.x) < h.menzil and absf(fark.y) < 125.0:
		vurdu = true
		arena.atisma.say(hamle)
		sef.hamle_yedi(hamle, h.hasar, global_position.x, global_position + Vector2(yon() * minf(absf(fark.x), 60.0), -84))
		if hamle == "UcanDiz":
			velocity.x *= 0.25

# --- Şef yakasından tutunca ---
func tutulabilir() -> bool:
	return not (bitti or kazandi or tutuldu or ucuyor or koruma > 0.0 or atilma_zaman > 0.0)

func tutul():
	_her_seyi_birak()
	tutuldu = true
	cirpinma = 0
	player_sprite.flip_h = sef.yon > 0.0
	player_sprite.play(["Tutuldu", "Yakada"].pick_random())

func _her_seyi_birak():
	hamle = ""
	saldiri_zaman = 0.0
	atilma_zaman = 0.0
	savrulma = 0.0
	kor = 0.0
	korunuyor = false
	suzuluyor = false
	if is_crouching:
		set_crouch(false)

func kurtul(taraf : float):
	tutuldu = false
	_savrul(taraf, 260.0, 0.22)
	player_sprite.flip_h = taraf > 0.0
	player_sprite.play("Kopus")
	koruma = 0.7

func firlatil(taraf : float, hiz := Vector2(760.0, -430.0), kare_adi := "Ucus"):
	tutuldu = false
	ucuyor = true
	ucus_zaman = 0.0
	yerde_kalma = -1.0
	velocity = Vector2(taraf * hiz.x, hiz.y)
	player_sprite.play(kare_adi)

func _uc(delta):
	ucus_zaman += delta
	velocity.y = minf(velocity.y + gravity, MAX_DUSME_HIZI)
	if yerde_kalma >= 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
	var hiz_x := velocity.x
	move_and_slide()
	if is_on_wall() and absf(hiz_x) > 200.0: # duvara çarpıp seker
		velocity.x = -hiz_x * 0.25
		Efekt.sars(8.0, 0.25)
	if yerde_kalma < 0.0: # uçarken önüne çıkan bacayı da yıkar
		for b in get_tree().get_nodes_in_group("Baca"):
			if not b.kirik and absf(b.global_position.x - global_position.x) < b.YARICAP and global_position.y > 330.0:
				b.kir(signf(velocity.x))
				velocity.x *= 0.45
	if yerde_kalma >= 0.0:
		yerde_kalma += delta
		if yerde_kalma > 0.36 and player_sprite.animation == "Carp":
			player_sprite.play("Toparlan")
		elif yerde_kalma > 0.66:
			ucuyor = false
			koruma = 1.4
	elif is_on_floor() and ucus_zaman > 0.1:
		yerde_kalma = 0.0
		velocity.x *= 0.45
		player_sprite.play("Carp")
		AudioManager.ses("cokme", -3.0, 0.08)
		Efekt.toz(global_position + Vector2(0, -4), 14)
		Efekt.sars(12.0, 0.35)
		_can_azalt(20)

func _can_azalt(hasar : int):
	can = maxi(can - ceili(hasar * 1.15 / sef.yorgun), 0)
	can_degisti.emit(can)
	if can > 0:
		return
	bitti = true
	movement_enabled = false
	savrulma = 999.0 # sahne bitene kadar yerde kalsın
	arena.atisma.yenilgiyi_yaz(_neden_dustu())
	ucuyor = false
	arena.alain_dustu()

func _neden_dustu() -> String:
	if yildirimdan:
		return "yildirim"
	if ucuyor:
		return "firlatma"
	match sef.durum:
		sef.SALLA, sef.TEKME_AT, sef.INDIR, sef.KARSILA: return "vurus"
		sef.KOS: return "hucum"
		sef.SIC: return "sicrama"
	return "dalga"

# Yenilgiden sonra dövüş, düştüğü yerde yatarken başlar
func yat():
	kalkiyor = true
	player_sprite.play("Uyan")
	player_sprite.pause()

func kalk():
	player_sprite.play("Uyan")

# Son denemede ellerinin üstüne doğrulur ama kalkamaz
func dogrulamadi():
	player_sprite.play("Yigil")

func iyiles(ne_kadar : int):
	can = mini(can + ne_kadar, TAM_CAN)
	can_degisti.emit(can)

func _korunma_kontrol():
	var istek := Input.is_physical_key_pressed(KEY_E) and movement_enabled and is_on_floor() \
		and savrulma <= 0.0 and atilma_zaman <= 0.0 and (saldiri_zaman <= 0.0 or vurdu) and korunma_gucu > 0.0
	if istek and not korunuyor:
		korunma_zaman = 0.0
		saldiri_zaman = 0.0
		itme = 0.0
		if is_crouching and can_stand():
			set_crouch(false)
		_sefe_don()
		AudioManager.ses("semsiye", -3.0, 0.05)
		player_sprite.play("Korun")
	korunuyor = istek

func handle_attack(delta):
	saldiri_bekleme -= delta
	var f := Input.is_physical_key_pressed(KEY_F)
	var f_yeni := f and not f_basili
	f_basili = f
	if tutuldu:
		if f_yeni:
			cirpinma += 1
			Efekt.sars(3.0, 0.1)
			AudioManager.ses("savur", -6.0, 0.2)
		return
	if ucuyor:
		return
	if f_yeni and _hamle_dene():
		return
	if saldiri_zaman > 0.0:
		saldiri_zaman -= delta
		if not vurdu and vurus.sure - saldiri_zaman >= vurus.an:
			vurdu = true
			_vurmayi_dene()
		return
	if bitti or not movement_enabled or savrulma > 0.0 or kor > 0.0 or korunuyor or is_crouching or atilma_zaman > 0.0 or saldiri_bekleme > 0.0 \
			or hamle != "" or not is_on_floor():
		return
	if not Input.is_physical_key_pressed(KEY_F):
		return
	kombo = (kombo + 1) % VURUSLAR.size() if kombo_bekle > 0.0 else 0
	vurus = VURUSLAR[kombo]
	vurdu = false
	saldiri_zaman = vurus.sure
	saldiri_bekleme = vurus.sure + (0.22 if kombo == 2 else 0.03)
	kombo_bekle = vurus.sure + KOMBO_ARASI
	if absf(sef.global_position.x - global_position.x) < 170.0:
		_sefe_don()
	AudioManager.ses("savur", -4.0 + kombo * 2.0, 0.08)
	player_sprite.play(vurus.ad)

func _vurmayi_dene():
	var fark : Vector2 = sef.global_position - global_position
	if fark.x * yon() > -30.0 and absf(fark.x) < vurus.menzil + 26.0 and absf(fark.y) < 120.0:
		arena.atisma.say("Yumruk")
		sef.vurul(vurus.hasar, global_position.x, global_position + Vector2(yon() * minf(absf(fark.x), vurus.menzil), -84))

# Şefin bütün saldırıları buraya gelir. Sonuç: "iska", "blok", "karsilik" ya da "vurdu"
func darbe_al(kaynak_x : float, guc : float, agirlik : float = 1.0, hasar : int = 14) -> String:
	if atilma_zaman > 0.0 and koruma <= 0.0 and not (bitti or kazandi or tutuldu or ucuyor):
		arena.kil_payi() # tam vururken içinden geçti
	if bitti or kazandi or tutuldu or ucuyor or koruma > 0.0 or atilma_zaman > 0.0:
		return "iska"
	var taraf := 1.0 if global_position.x >= kaynak_x else -1.0
	var ucu := global_position + Vector2(yon() * 42.0, -72)
	if korunuyor and yon() == -taraf:
		if korunma_zaman < TAM_ZAMAN:
			AudioManager.ses("yetenek", 0.0, 0.05)
			Efekt.kivilcim(ucu, Color(1, 0.95, 0.7), 34)
			Efekt.sars(9.0, 0.3)
			Efekt.donma(0.14)
			arena.atisma.fark_et("karsilik")
			return "karsilik"
		korunma_gucu -= agirlik
		arena.atisma.say("Korunma")
		itme = taraf * guc * 0.9
		darbe_zaman = 0.22
		AudioManager.ses("vurus", -7.0, 0.1)
		Efekt.kivilcim(ucu, Color(0.8, 0.85, 1.0), 16)
		Efekt.sars(6.0, 0.2)
		if korunma_gucu <= 0.0: # şemsiye elinden kayar, can gitmez ama açık kalır
			_savrul(taraf, guc * 0.7, 0.7)
		return "blok"
	AudioManager.death_sfx.play()
	AudioManager.ses("vurus", 2.0, 0.06)
	Efekt.kan(global_position + Vector2(0, -80), taraf, 34)
	Efekt.sars(15.0, 0.4)
	_savrul(taraf, guc, 0.5)
	koruma = 1.8
	Efekt.donma(0.1)
	_can_azalt(hasar)
	return "vurdu"

# Şemsiye yıldırımı durdurmaz, altından çekilmek ya da atılmak gerekir
func yildirim_carpti(x : float, hasar : int):
	korunuyor = false
	yildirimdan = true
	darbe_al(x, 260.0, 1.0, hasar)
	yildirimdan = false

func _savrul(taraf : float, guc : float, sn : float):
	savrulma = sn
	hamle = ""
	saldiri_zaman = 0.0
	korunuyor = false
	kor = 0.0
	if is_crouching and can_stand():
		set_crouch(false)
	velocity = Vector2(taraf * guc, -230.0)
	player_sprite.flip_h = taraf > 0.0
	player_sprite.play("Sendele")

func kor_ol(sn : float):
	kor = sn
	kor_gecen = 0.0
	itme = 0.0
	suzuluyor = false
	korunuyor = false
	if hamle != "":
		return
	saldiri_zaman = 0.0
	player_sprite.play("Kor")

func kazan():
	kazandi = true
	movement_enabled = false
	_her_seyi_birak()

func player_animations():
	if kalkiyor:
		particle_trails.emitting = false
		if player_sprite.frame == 5 and not player_sprite.is_playing():
			kalkiyor = false
		return
	if kazandi:
		particle_trails.emitting = false
		if sahne_yuru != 0.0:
			player_sprite.flip_h = sahne_yuru < 0.0
			player_sprite.play("Walk", 0.9)
			return
		velocity.x = 0.0
		if player_sprite.animation in ["Walk", "Idle"]: # yürüyüp durdu, zafer duruşuna dönmesin
			if global_position.distance_to(sef.global_position) > 150.0 and arena.sahneler.suruyor:
				player_sprite.play("Idle")
				return
		if is_on_floor() and player_sprite.animation != "Zafer":
			_sefe_don()
			player_sprite.play("Zafer")
		return
	if tutuldu or ucuyor or hamle != "":
		particle_trails.emitting = false
		return
	if savrulma > 0.0:
		particle_trails.emitting = false
		if is_on_floor() and velocity.y >= 0.0 and bitti:
			_bayil()
		elif is_on_floor() and velocity.y >= 0.0:
			player_sprite.play("Diz" if savrulma > 0.15 else "Kalk")
		return
	if saldiri_zaman > 0.0:
		return
	if korunuyor:
		particle_trails.emitting = false
		if darbe_zaman > 0.0:
			player_sprite.play("KorunDarbe")
		elif player_sprite.animation != "Korun":
			player_sprite.play("Korun")
			player_sprite.frame = 1
		return
	var duruyor : bool = is_on_floor() and not is_crouching and absf(velocity.x) < 1.0 and atilma_zaman <= 0.0
	if duruyor and kor > 0.0:
		particle_trails.emitting = false
		if player_sprite.animation != "Kor":
			player_sprite.play("Kor")
		return
	if duruyor and movement_enabled:
		particle_trails.emitting = false
		player_sprite.play("Gard")
		return
	super()

# Canı bitince dizlerinin üstüne çöküp yere yığılır
func _bayil():
	if player_sprite.animation in ["Bayil", "Yigil"]:
		return
	var yerdeydi_zaten : bool = player_sprite.animation == "Carp" # fırlatılınca zaten yerdedir
	player_sprite.play("Bayil")
	if yerdeydi_zaten:
		player_sprite.frame = 2

func flip_player():
	if kalkiyor or savrulma > 0.0 or korunuyor or kazandi or tutuldu or ucuyor or hamle != "":
		return
	super()
