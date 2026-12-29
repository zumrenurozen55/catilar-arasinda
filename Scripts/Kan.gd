extends Node2D

# Vuruşta sıçrayan kan. Çoğu damla ufacıktır, birkaç tanesi iridir.
# Zemine değince küçük, düzensiz bir leke bırakır; leke zamanla koyulaşıp silinir.

const YERCEKIMI := 1500.0
const EN_FAZLA_OBEK := 10
const TAZE := Color(0.36, 0.015, 0.025, 0.95)
const KURU := Color(0.13, 0.015, 0.02, 0.8)
const KURUMA := 5.0
const SILINME := 22.0

var damlalar : Array[Dictionary] = []
var lekeler : Array[Dictionary] = []
var zaman := 0.0

func sac(yer : Vector2, yon : float, adet : int):
	add_to_group("Kan")
	z_index = 2
	var obekler := get_tree().get_nodes_in_group("Kan")
	if obekler.size() > EN_FAZLA_OBEK:
		obekler[0].queue_free()
	# hepsi aynı yöne giden dar bir yelpaze, küçükler daha hızlı uçar
	var egim := randf_range(-0.55, -0.1)
	for i in adet:
		var iri := pow(randf(), 3.0)
		var hiz := lerpf(420.0, 170.0, iri) * randf_range(0.35, 1.0)
		var aci := egim + randfn(0.0, 0.3)
		damlalar.append({
			yer = yer + Vector2(randf_range(-3, 3), randf_range(-4, 4)),
			hiz = Vector2(cos(aci) * yon, sin(aci)) * hiz,
			boy = lerpf(0.9, 3.0, iri),
			omur = 1.6,
		})

func _physics_process(delta):
	zaman += delta
	if zaman > SILINME:
		queue_free()
		return
	if damlalar.is_empty():
		# leke yavaş değişir, her karede çizmeye gerek yok
		if Engine.get_physics_frames() % 12 == 0:
			queue_redraw()
		return
	var uzay := get_world_2d().direct_space_state
	for i in range(damlalar.size() - 1, -1, -1):
		var d := damlalar[i]
		d.hiz.y += YERCEKIMI * delta
		d.hiz.x *= 1.0 - 1.2 * delta
		d.omur -= delta
		var sonraki : Vector2 = d.yer + d.hiz * delta
		var carpan := uzay.intersect_ray(PhysicsRayQueryParameters2D.create(d.yer, sonraki, 1))
		# sadece binalarda leke kalsın, hareket eden şeylerde kalmasın
		if carpan and carpan.collider is TileMapLayer:
			_leke_birak(carpan.position, carpan.normal, d)
			damlalar.remove_at(i)
		elif d.omur <= 0.0:
			damlalar.remove_at(i)
		else:
			d.yer = sonraki
	queue_redraw()

func _leke_birak(yer : Vector2, normal : Vector2, d : Dictionary):
	var duvar := absf(normal.x) > 0.5
	# ne kadar hızlı çarparsa o kadar uzun leke
	var uzun : float = d.boy * clampf(absf(d.hiz.y if duvar else d.hiz.x) / 110.0, 1.3, 2.8)
	var boyut := Vector2(d.boy * 0.5, uzun) if duvar else Vector2(uzun, d.boy * 0.5)
	var kenar := PackedVector2Array()
	for i in 9:
		kenar.append(Vector2.from_angle(TAU * i / 9.0) * boyut * randf_range(0.65, 1.2))
	# zeminin üst yüzüne biraz dağılsınlar, tek çizgide sıralanmasınlar
	var ic := randf_range(0.5, 2.0) if duvar else randf_range(1.0, 6.5)
	lekeler.append({
		yer = yer - normal * ic,
		kenar = kenar,
		akma = randf_range(3.0, 9.0) if duvar and d.boy > 1.3 else 0.0,
		dogum = zaman,
	})

func _draw():
	var solma := clampf((SILINME - zaman) / 5.0, 0.0, 1.0)
	for l in lekeler:
		var renk := TAZE.lerp(KURU, clampf((zaman - l.dogum) / KURUMA, 0.0, 1.0))
		renk.a *= solma
		draw_set_transform(l.yer)
		draw_colored_polygon(l.kenar, renk)
		draw_set_transform(Vector2.ZERO)
		if l.akma > 0.0:
			var boy : float = l.akma * clampf((zaman - l.dogum) / 2.5, 0.0, 1.0)
			draw_line(l.yer, l.yer + Vector2(0, boy), renk, 1.0)
	for d in damlalar:
		draw_line(d.yer, d.yer - d.hiz * 0.012, TAZE, d.boy)
		draw_circle(d.yer, d.boy * 0.5, TAZE)