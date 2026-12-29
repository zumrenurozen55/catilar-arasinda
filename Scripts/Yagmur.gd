extends Node2D

# Level 3 yağmuru. Bölüm açılınca birkaç damlayla başlar,
# yavaş yavaş artıp sağanağa döner ve fırtına olarak kalır.
# Fırtına büyüdükçe ekran hafifçe kararır, tam oturunca ara sıra şimşek çakar.
# Damlalar dünyada düşer ve zemine (TileSet'teki occluder şekilleri) çarpınca sıçrar.

@export var baslama_gecikmesi : float = 1.5   # ilk damlalardan önce bekleme
@export var buyume_suresi : float = 30.0      # çisentiden tam fırtınaya kaç saniyede çıksın
@export var en_fazla_karanlik : float = 0.28  # fırtınada ekran ne kadar kararsın

@onready var damlalar : GPUParticles2D = $Damlalar
@onready var uzak_damlalar : GPUParticles2D = $UzakDamlalar
@onready var karanlik : ColorRect = $Ekran/Karanlik
@onready var simsek : ColorRect = $Ekran/Simsek

var siddet : float = 0.0
var rng := RandomNumberGenerator.new()

# tarayıcıda çarpma hesabı çok ağır, orada damlalar sadece yağar
func _web_icin_hafiflet():
	var m := damlalar.process_material as ParticleProcessMaterial
	m.sub_emitter_mode = ParticleProcessMaterial.SUB_EMITTER_DISABLED
	m.collision_mode = ParticleProcessMaterial.COLLISION_DISABLED
	damlalar.sub_emitter = NodePath()
	for p in [damlalar, uzak_damlalar]:
		p.preprocess = 0.0
	damlalar.amount = 420
	uzak_damlalar.amount = 500

func _ready():
	if OS.has_feature("web"):
		_web_icin_hafiflet()
	rng.randomize()
	_siddet_ayarla(0.0)
	simsek.modulate.a = 0.0
	if not Efekt.parlama_acik:
		simsek.color = Color(simsek.color, simsek.color.a * 0.25)
	await get_tree().create_timer(baslama_gecikmesi).timeout
	# yavaş başlayıp sona doğru hızlanarak büyüsün
	var tw := create_tween()
	tw.tween_method(_siddet_ayarla, 0.04, 1.0, buyume_suresi).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_simsek_dongusu()

# yağmur bulutu kamerayla birlikte gitsin, ekranın biraz üstünden yağsın
func _process(_delta):
	var kamera := get_viewport().get_camera_2d()
	if kamera == null:
		return
	var orta := kamera.get_screen_center_position()
	var yari_boy : float = get_viewport_rect().size.y / kamera.zoom.y / 2.0
	var ust := Vector2(orta.x - 80.0, orta.y - yari_boy + 4.0)
	damlalar.global_position = ust
	uzak_damlalar.global_position = ust

func _siddet_ayarla(s : float):
	siddet = s
	damlalar.amount_ratio = s
	uzak_damlalar.amount_ratio = clamp(s * 1.3, 0.0, 1.0) # uzaktakiler biraz önden başlasın
	karanlik.color.a = en_fazla_karanlik * s
	AudioManager.ortam("yagmur", linear_to_db(maxf(s, 0.02)) - 6.0)
	# fırtına büyüdükçe rüzgâr artsın, damlalar daha eğik düşsün
	var egim := 0.12 + 0.22 * s
	(damlalar.process_material as ParticleProcessMaterial).direction = Vector3(egim, 1.0, 0.0)
	(uzak_damlalar.process_material as ParticleProcessMaterial).direction = Vector3(egim * 0.8, 1.0, 0.0)

func _simsek_dongusu():
	while is_inside_tree():
		await get_tree().create_timer(rng.randf_range(4.0, 9.0)).timeout
		if not is_inside_tree():
			return
		if siddet > 0.85:
			get_tree().call_group("Atmosfer", "simsek_cak")
			var tw := create_tween()
			tw.tween_property(simsek, "modulate:a", 0.5, 0.05)
			tw.tween_property(simsek, "modulate:a", 0.08, 0.08)
			tw.tween_property(simsek, "modulate:a", 0.35, 0.05)
			tw.tween_property(simsek, "modulate:a", 0.0, 0.6)
			# ses ışıktan sonra gelir
			await get_tree().create_timer(rng.randf_range(0.3, 1.1)).timeout
			AudioManager.ses("gok_gurultusu", -3.0, 0.12)
			Efekt.sars(2.5, 0.7)
