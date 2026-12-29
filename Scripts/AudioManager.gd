extends Node

# Bütün sesler buradan çalınır (autoload).
# Müzik ve efekt ayrı bus'lara gider, ses ayarı menüden değiştirilir.

@onready var death_sfx = $DeathSfx
@onready var respawn_sfx = $RespawnSfx
@onready var level_complete_sfx = $LevelCompleteSfx

const MUZIK_YOLU := "res://Assets/Sound/Muzik/%s.ogg"
const EFEKT_YOLU := "res://Assets/Sound/Efekt/%s.ogg"
const AYAR_DOSYASI := "user://ayarlar.cfg"
const KANAL_SAYISI := 12

var muzik_calar : AudioStreamPlayer
var calan_muzik := ""
var ortamlar : Dictionary = {}
var kanallar : Array[AudioStreamPlayer] = []
var sira := 0
var gecis : Tween

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bus_ekle("Muzik")
	_bus_ekle("Efekt")
	for c in get_children():
		c.bus = "Efekt"
	muzik_calar = AudioStreamPlayer.new()
	muzik_calar.bus = "Muzik"
	add_child(muzik_calar)
	for i in KANAL_SAYISI:
		var k := AudioStreamPlayer.new()
		k.bus = "Efekt"
		add_child(k)
		kanallar.append(k)
	var ayar := ConfigFile.new()
	ayar.load(AYAR_DOSYASI)
	ses_ayarla("Muzik", ayar.get_value("ses", "Muzik", 0.7))
	ses_ayarla("Efekt", ayar.get_value("ses", "Efekt", 0.85))

func _bus_ekle(ad : String):
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, ad)

func ses_ayarla(bus : String, oran : float):
	var no := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(no, linear_to_db(maxf(oran, 0.0001)))
	AudioServer.set_bus_mute(no, oran <= 0.01)

func ses_oku(bus : String) -> float:
	var no := AudioServer.get_bus_index(bus)
	return 0.0 if AudioServer.is_bus_mute(no) else db_to_linear(AudioServer.get_bus_volume_db(no))

func ayarlari_kaydet():
	var ayar := ConfigFile.new()
	for b in ["Muzik", "Efekt"]:
		ayar.set_value("ses", b, ses_oku(b))
	ayar.set_value("oyun", "kan", Efekt.kan_acik)
	ayar.set_value("oyun", "parlama", Efekt.parlama_acik)
	ayar.save(AYAR_DOSYASI)

# Kısa efekt. perde: her çalışta sesin inceliği bu kadar değişsin (aynı ses tekrar edince sırıtmasın)
func ses(ad : String, db : float = 0.0, perde : float = 0.0):
	var k := kanallar[sira]
	sira = (sira + 1) % KANAL_SAYISI
	k.stream = load(EFEKT_YOLU % ad)
	k.volume_db = db
	k.pitch_scale = 1.0 + randf_range(-perde, perde)
	k.play()

# Aynı müzik zaten çalıyorsa baştan başlatmaz, farklıysa yumuşak geçer
func muzik(ad : String):
	if ad == calan_muzik:
		return
	calan_muzik = ad
	if gecis:
		gecis.kill()
	gecis = create_tween()
	if muzik_calar.playing:
		gecis.tween_property(muzik_calar, "volume_db", -40.0, 0.6)
	gecis.tween_callback(func():
		muzik_calar.stop()
		if ad == "":
			return
		var parca : AudioStreamOggVorbis = load(MUZIK_YOLU % ad)
		parca.loop = true
		muzik_calar.stream = parca
		muzik_calar.volume_db = -14.0
		muzik_calar.play())
	if ad != "":
		gecis.tween_property(muzik_calar, "volume_db", 0.0, 0.8)

# Sahnelerde konuşma öne çıksın diye müzik kısılır
func muzik_kis(db : float, sn : float):
	create_tween().tween_property(muzik_calar, "volume_db", db, sn)

# Döngüde çalan ortam sesi (rüzgâr, yağmur). Ses seviyesi sonradan değiştirilebilir.
func ortam(ad : String, db : float):
	if not ortamlar.has(ad):
		var o := AudioStreamPlayer.new()
		var parca : AudioStreamOggVorbis = load(EFEKT_YOLU % ad)
		parca.loop = true
		o.stream = parca
		o.bus = "Efekt"
		add_child(o)
		o.play()
		ortamlar[ad] = o
	ortamlar[ad].volume_db = db

func ortamlari_kapat():
	for o in ortamlar.values():
		o.queue_free()
	ortamlar.clear()