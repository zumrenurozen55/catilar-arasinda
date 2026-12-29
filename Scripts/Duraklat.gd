extends CanvasLayer

# ESC ile açılan duraklatma menüsü (autoload). F11 tam ekranı da burada.

const Arayuz := preload("res://Scripts/Arayuz.gd")

var panel : Control
var liste : VBoxContainer

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	hide()

func _unhandled_input(event):
	if event.is_action_pressed("TamEkran"):
		var tam := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if tam else DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif event.is_action_pressed("Duraklat"):
		if visible:
			kapat()
		elif GameManager.bolum_no() >= 0 and not SceneTransition.gecis_var:
			ac()

func ac():
	get_tree().paused = true
	if panel:
		panel.queue_free()
	panel = ColorRect.new()
	panel.color = Color(0.05, 0.02, 0.08, 0.94)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var orta := HBoxContainer.new()
	orta.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	orta.grow_horizontal = Control.GROW_DIRECTION_BOTH
	orta.grow_vertical = Control.GROW_DIRECTION_BOTH
	orta.add_theme_constant_override("separation", 80)
	panel.add_child(orta)
	liste = VBoxContainer.new()
	orta.add_child(liste)
	liste.add_child(Arayuz.yazi("MOLA", 56, Arayuz.TURUNCU))
	var devam := Arayuz.dugme("Devam", kapat)
	liste.add_child(devam)
	liste.add_child(Arayuz.dugme("Bölümü baştan başlat", func():
		kapat()
		GameManager.bolumu_yeniden_baslat()))
	liste.add_child(Arayuz.dugme("Ana menü", func():
		kapat()
		GameManager.menuye_don()))
	liste.add_child(Arayuz.ses_satiri("Müzik", "Muzik"))
	liste.add_child(Arayuz.ses_satiri("Efekt", "Efekt"))
	liste.add_child(Arayuz.gorsel_ayarlar())
	var sag := VBoxContainer.new()
	sag.alignment = BoxContainer.ALIGNMENT_CENTER
	# şef dövüşünde dövüş hamleleri görünsün
	var dovus := GameManager.bolum_no() == GameManager.BOLUMLER.size() - 1
	sag.add_child(Arayuz.kontrol_tablosu(20, Arayuz.HAMLELER) if dovus else Arayuz.kontrol_tablosu())
	orta.add_child(sag)
	show()
	devam.grab_focus()

func kapat():
	AudioManager.ayarlari_kaydet()
	hide()
	get_tree().paused = false