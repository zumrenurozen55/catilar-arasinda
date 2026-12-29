extends Control

# Oyunun başındaki hikâye. Resimler sırayla gelir, yazılar daktilo gibi yazılır.
# SPACE: yazıyı tamamla / sonrakine geç, ESC: hikâyeyi atla.

const SAHNELER := [
	["res://Assets/Hikaye/hikaye_1_gun_batimi.webp", [
		"Uzun bir gündü. Alain'in tek istediği eve gitmek.",
		"Ama aşağıda sokaklar yine tıklım tıklım. Alain kalabalığı hiç sevmez.",
		"Neyse ki eskiden bildiği başka bir yol var: çatılar."]],
	["res://Assets/Hikaye/hikaye_2_bekci.webp", [
		"Yalnız çatılar artık eskisi gibi boş değil.",
		"Bina sahipleri kimse geçmesin diye tuzak kurmuş, her çatıya bekçi dikmiş.",
		"Biri onu gördü bile."]],
	["res://Assets/Textures/arkaplan_L1_gunbatimi_cati.webp", [
		"Ev şehrin öbür ucunda. Hava kararıyor, fırtına geliyor.",
		"Alain sigarasını söndürdü ve ilk çatıya atladı."]],
]
const HARF_SURESI := 0.032

@onready var resim : TextureRect = $Resim
@onready var yazi : Label = $Kutu/Yazi

var sahne := 0
var satir := -1
var harf := 0.0
var son_harf := 0
var kilitli := true
var bitti := false

func _ready():
	AudioManager.muzik("menu")
	resim.modulate.a = 0.0
	yazi.text = ""
	_resim_ac()

func _resim_ac():
	kilitli = true
	resim.texture = load(SAHNELER[sahne][0])
	resim.pivot_offset = resim.size / 2.0
	resim.scale = Vector2.ONE * 1.02
	var tw := create_tween()
	tw.tween_property(resim, "modulate:a", 1.0, 0.8)
	# resim yavaşça yaklaşsın
	resim.create_tween().tween_property(resim, "scale", Vector2.ONE * 1.12, 16.0)
	await tw.finished
	kilitli = false
	_sonraki()

func _process(delta):
	if satir < 0 or yazi.visible_ratio >= 1.0:
		$Kutu/Devam.modulate.a = 0.0 if kilitli else 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.005)
		return
	$Kutu/Devam.modulate.a = 0.0
	harf += delta / HARF_SURESI
	yazi.visible_characters = int(harf)
	if yazi.visible_characters >= yazi.text.length():
		yazi.visible_ratio = 1.0
	if int(harf) / 2 != son_harf:
		son_harf = int(harf) / 2
		AudioManager.ses("daktilo", -8.0, 0.15)

func _unhandled_input(event):
	if event.is_action_pressed("Duraklat"):
		_basla()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("Jump") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		if kilitli:
			return
		if yazi.visible_ratio < 1.0:
			yazi.visible_ratio = 1.0
		else:
			_sonraki()

func _sonraki():
	satir += 1
	if satir >= SAHNELER[sahne][1].size():
		sahne += 1
		if sahne >= SAHNELER.size():
			_basla()
			return
		satir = -1
		kilitli = true
		yazi.text = ""
		var tw := create_tween()
		tw.tween_property(resim, "modulate:a", 0.0, 0.6)
		await tw.finished
		_resim_ac()
		return
	yazi.text = SAHNELER[sahne][1][satir]
	yazi.visible_characters = 0
	harf = 0.0

func _basla():
	if bitti:
		return
	bitti = true
	kilitli = true
	GameManager.bolum_ac(0)