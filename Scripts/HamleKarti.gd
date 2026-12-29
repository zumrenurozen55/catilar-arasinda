extends CanvasLayer

# Dövüş başlamadan önce ve H'ye basınca açılan hamle listesi. Açıkken oyun durur.

signal kapandi

const Arayuz := preload("res://Scripts/Arayuz.gd")
const KAPATAN := [KEY_SPACE, KEY_F, KEY_H, KEY_ENTER, KEY_ESCAPE]

var hazir := false

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	get_tree().paused = true
	var zemin := ColorRect.new()
	zemin.color = Color(0.05, 0.02, 0.08, 0.82)
	zemin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(zemin)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.add_theme_constant_override("separation", 12)
	zemin.add_child(v)
	v.add_child(Arayuz.yazi("HAMLELER", 48, Arayuz.TURUNCU))
	v.add_child(Arayuz.kontrol_tablosu(26, Arayuz.HAMLELER))
	v.add_child(Arayuz.yazi("Hepsini ezberleme, dövüşürken ipucu çıkar.   SPACE: başla", 22))
	# basılı kalmış tuş kartı hemen kapatmasın
	await get_tree().create_timer(0.3, true, false, true).timeout
	hazir = true

func _input(event):
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if hazir and event.pressed and not event.echo and event.physical_keycode in KAPATAN:
			hazir = false
			AudioManager.ses("ui_sec")
			get_tree().paused = false
			kapandi.emit()
			queue_free()