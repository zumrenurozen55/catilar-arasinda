extends Node2D

# Bölümler arasında kaybolmaması gereken her şey burada tutulur (autoload).

const MAX_LIVES : int = 6 # yarım kalp sayısı, ekranda 3 kalp görünür
const KAYIT_DOSYASI := "user://kayit.cfg"
const ANA_MENU := "res://Scenes/Arayuz/AnaMenu.tscn"
const BOLUMLER := [
	"res://Scenes/Levels/Level_01.tscn",
	"res://Scenes/Levels/Level_02.tscn",
	"res://Scenes/Levels/Level_03.tscn",
	"res://Scenes/Levels/Level_04.tscn",
	"res://Scenes/Levels/Level_05.tscn",
	"res://Scenes/Levels/BossDovusu.tscn",
]

var score : int = 0
var lives : int = MAX_LIVES
var level_start_score : int = 0 # canlar bitince skor bu değere geri döner

# Sonuç ekranında gösterilen sayılar
var sure : float = 0.0
var olum_sayisi : int = 0
var yenilen_bekci : int = 0
var sure_isliyor : bool = false

# Şefe kaç kere yenildi. Her yenilgide şefin canı biraz azalır, kimse sonda takılıp kalmasın
var sef_yenilgisi : int = 0
const KALKMA_HAKKI := 3
var kalkma_hakki := KALKMA_HAKKI # şefe yenilince kaç kere yerden kalkabilir
var dovus_hafiza := {} # söylenen laflar ve son yenilginin nasıl olduğu, Atisma.gd kullanır

# Kovalamacada canlar bitince bölüm en baştan değil, son yanan lambadan başlar
const KOVALAMACA := 4
var son_lamba := Vector2.INF

# Eşya bulununca açılan yetenekler
var atilma_acik : bool = false
var semsiye_acik : bool = false

# Bölüm sonu videosu için kapıdan LevelEndVideo sahnesine aktarılan bilgiler
var pending_video : VideoStream
var pending_next_scene : PackedScene

func _process(delta):
	if sure_isliyor:
		sure += delta

func add_score():
	score += 1

# Her bölüm açıldığında GameUI çağırır: canları doldur, ilerlemeyi kaydet
func level_started():
	lives = MAX_LIVES
	level_start_score = score
	sure_isliyor = true
	var no := bolum_no()
	if no < 0:
		return
	# yetenekler bölüme göre açılır; eşyanın olduğu bölümde tekrar bulmak gerekir
	atilma_acik = no >= 2
	semsiye_acik = no >= 3
	kaydet(no)

# Açık olan sahne kaçıncı bölüm? Bölüm değilse -1
func bolum_no() -> int:
	var sahne := get_tree().current_scene
	return BOLUMLER.find(sahne.scene_file_path) if sahne else -1

# Oyuncu tuzağa çarpınca çağrılır. Canlar bittiyse bölüm baştan yüklenir.
func lose_life():
	if lives <= 0:
		return
	lives -= 1
	olum_sayisi += 1
	if lives <= 0:
		if bolum_no() == BOLUMLER.size() - 1:
			sef_yenilgisi += 1
		bolumu_yeniden_baslat()

func bolumu_yeniden_baslat():
	score = level_start_score
	SceneTransition.load_scene(load(get_tree().current_scene.scene_file_path))

func yeni_oyun():
	score = 0
	sure = 0.0
	olum_sayisi = 0
	yenilen_bekci = 0
	sef_yenilgisi = 0
	dovus_hafiza = {}
	kalkma_hakki = KALKMA_HAKKI
	son_lamba = Vector2.INF

func bolum_ac(no : int):
	son_lamba = Vector2.INF
	SceneTransition.load_scene(load(BOLUMLER[no]))

func menuye_don():
	sure_isliyor = false
	SceneTransition.load_scene(load(ANA_MENU))

func kaydet(no : int):
	var k := ConfigFile.new()
	k.load(KAYIT_DOSYASI)
	k.set_value("oyun", "bolum", no)
	k.set_value("oyun", "en_ileri", maxi(no, k.get_value("oyun", "en_ileri", 0)))
	k.set_value("oyun", "skor", score)
	k.set_value("oyun", "sure", sure)
	k.set_value("oyun", "olum", olum_sayisi)
	k.set_value("oyun", "bekci", yenilen_bekci)
	k.save(KAYIT_DOSYASI)

func kayit_oku() -> Dictionary:
	var k := ConfigFile.new()
	if k.load(KAYIT_DOSYASI) != OK or not k.has_section("oyun"):
		return {}
	var s := {}
	for a in k.get_section_keys("oyun"):
		s[a] = k.get_value("oyun", a)
	return s

func devam_et():
	var k := kayit_oku()
	score = k.get("skor", 0)
	sure = k.get("sure", 0.0)
	olum_sayisi = k.get("olum", 0)
	yenilen_bekci = k.get("bekci", 0)
	bolum_ac(clampi(k.get("bolum", 0), 0, BOLUMLER.size() - 1))

func sure_yazi() -> String:
	return "%02d:%02d" % [int(sure) / 60, int(sure) % 60]