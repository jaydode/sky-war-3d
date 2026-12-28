extends Node3D
## Sky War 3D - a 3D jet combat game built entirely in code with Godot 4.

var player: Node3D
var camera: Camera3D
var hud_score: Label
var hud_health: ProgressBar
var hud_wave: Label
var center_label: Label
var boss_bar: ProgressBar

var playing := false
var game_over := false
var score := 0
var kills := 0
var health := 100.0
var wave := 1
var target_pos := Vector2.ZERO
var dragging := false
var shake := 0.0
var time := 0.0

var enemies: Array = []
var bullets: Array = []
var enemy_bullets: Array = []
var missiles: Array = []
var clouds: Array = []
var islands: Array = []
var effects: Array = []

var spawn_timer := 0.0
var shoot_timer := 0.0
var missile_timer := 0.0
var boss: Dictionary = {}

var snd_shoot: AudioStreamPlayer
var snd_boom: AudioStreamPlayer
var snd_hit: AudioStreamPlayer

func mat(color: Color, emission := 0.0, metallic := 0.0, rough := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = rough
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

func sphere(parent: Node3D, radius: float, pos: Vector3, material: Material, scale_v := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.scale = scale_v
	parent.add_child(mi)
	return mi

func cylinder(parent: Node3D, r_top: float, r_bottom: float, height: float, pos: Vector3, material: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bottom
	mesh.height = height
	mesh.radial_segments = 20
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

func make_jet(body_color: Color, accent: Color, big := false) -> Node3D:
	var jet := Node3D.new()
	var s := 1.9 if big else 1.0
	var body := mat(body_color, 0.0, 0.65, 0.35)
	var dark := mat(Color(0.12, 0.13, 0.16), 0.0, 0.5, 0.4)
	var acc := mat(accent, 0.4, 0.3, 0.4)
	# Fuselage pointing -Z
	cylinder(jet, 0.32 * s, 0.55 * s, 4.6 * s, Vector3(0, 0, 0.4 * s), body, Vector3(deg_to_rad(90), 0, 0))
	cylinder(jet, 0.02, 0.32 * s, 1.8 * s, Vector3(0, 0, -2.7 * s), acc, Vector3(deg_to_rad(-90), 0, 0))
	# Cockpit
	sphere(jet, 0.42 * s, Vector3(0, 0.38 * s, -0.9 * s), mat(Color(0.15, 0.55, 0.95, 0.85), 0.7, 0.9, 0.1), Vector3(0.85, 0.7, 1.9))
	# Swept wings
	box(jet, Vector3(3.4 * s, 0.09 * s, 1.15 * s), Vector3(-1.85 * s, -0.08 * s, 0.9 * s), body, Vector3(0, deg_to_rad(24), deg_to_rad(4)))
	box(jet, Vector3(3.4 * s, 0.09 * s, 1.15 * s), Vector3(1.85 * s, -0.08 * s, 0.9 * s), body, Vector3(0, deg_to_rad(-24), deg_to_rad(-4)))
	# Wing tips with lights
	sphere(jet, 0.13 * s, Vector3(-3.35 * s, 0.05 * s, 1.62 * s), mat(Color(1, 0.15, 0.15), 2.5))
	sphere(jet, 0.13 * s, Vector3(3.35 * s, 0.05 * s, 1.62 * s), mat(Color(0.15, 1, 0.3), 2.5))
	# Tail fins
	box(jet, Vector3(0.09 * s, 1.15 * s, 0.95 * s), Vector3(-0.55 * s, 0.55 * s, 2.35 * s), acc, Vector3(0, 0, deg_to_rad(18)))
	box(jet, Vector3(0.09 * s, 1.15 * s, 0.95 * s), Vector3(0.55 * s, 0.55 * s, 2.35 * s), acc, Vector3(0, 0, deg_to_rad(-18)))
	box(jet, Vector3(2.1 * s, 0.08 * s, 0.8 * s), Vector3(0, 0.05 * s, 2.5 * s), body)
	# Engines + glow
	for sx in [-0.42, 0.42]:
		cylinder(jet, 0.3 * s, 0.36 * s, 1.1 * s, Vector3(sx * s, -0.12 * s, 2.35 * s), dark, Vector3(deg_to_rad(90), 0, 0))
		sphere(jet, 0.27 * s, Vector3(sx * s, -0.12 * s, 2.95 * s), mat(Color(1.0, 0.55, 0.1), 3.5), Vector3(1, 1, 1.8))
	# Missiles under wings
	for sx in [-2.3, 2.3]:
		cylinder(jet, 0.13 * s, 0.13 * s, 1.7 * s, Vector3(sx * s, -0.38 * s, 0.75 * s), mat(Color(0.9, 0.9, 0.92), 0, 0.4), Vector3(deg_to_rad(90), 0, 0))
		cylinder(jet, 0.01, 0.13 * s, 0.45 * s, Vector3(sx * s, -0.38 * s, -0.32 * s), acc, Vector3(deg_to_rad(-90), 0, 0))
	return jet

func make_sound(freq_from: float, freq_to: float, dur: float, noise_mix: float, volume: float) -> AudioStreamWAV:
	var rate := 22050
	var frames := int(rate * dur)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var phase := 0.0
	for i in frames:
		var t := float(i) / frames
		var freq := lerpf(freq_from, freq_to, t)
		phase += TAU * freq / rate
		var tone := sin(phase)
		var noise := randf_range(-1.0, 1.0)
		var sample := (tone * (1.0 - noise_mix) + noise * noise_mix) * (1.0 - t) * volume
		var v := int(clampf(sample, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream

func _ready() -> void:
	randomize()
	# Environment: sky, sun, fog
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12, 0.38, 0.85)
	sky_mat.sky_horizon_color = Color(0.75, 0.87, 1.0)
	sky_mat.ground_bottom_color = Color(0.05, 0.25, 0.45)
	sky_mat.ground_horizon_color = Color(0.65, 0.8, 0.95)
	sky_mat.sun_angle_max = 25.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.75, 0.86, 1.0)
	env.fog_density = 0.0035
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	add_child(sun)

	camera = Camera3D.new()
	camera.fov = 68
	camera.position = Vector3(0, 4.2, 13.5)
	camera.rotation_degrees = Vector3(-9, 0, 0)
	add_child(camera)

	# Ocean
	var ocean := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(600, 900)
	ocean.mesh = plane
	ocean.material_override = mat(Color(0.04, 0.35, 0.62), 0.0, 0.25, 0.25)
	ocean.position = Vector3(0, -14, -220)
	add_child(ocean)

	# Islands and clouds that stream past
	for i in 14:
		var isl := Node3D.new()
		var green := mat(Color(0.16, 0.55, 0.25), 0, 0, 0.9)
		var sand := mat(Color(0.9, 0.8, 0.55), 0, 0, 0.95)
		cylinder(isl, 2.0, 9.0, 5.0, Vector3.ZERO, green)
		cylinder(isl, 9.0, 11.0, 1.2, Vector3(0, -2.4, 0), sand)
		isl.position = Vector3(randf_range(-90, 90), -12.5, randf_range(-420, 30))
		if absf(isl.position.x) < 22:
			isl.position.x += signf(isl.position.x + 0.1) * 30
		add_child(isl)
		islands.append(isl)
	for i in 26:
		var cloud := Node3D.new()
		var cm := mat(Color(1, 1, 1, 0.82), 0, 0, 1.0)
		for j in 5:
			sphere(cloud, randf_range(2.2, 4.2), Vector3(j * 3.2 - 6.0, randf_range(-0.8, 0.8), randf_range(-1.5, 1.5)), cm, Vector3(1.5, 0.55, 1.0))
		cloud.position = Vector3(randf_range(-80, 80), randf_range(6, 26), randf_range(-420, 20))
		add_child(cloud)
		clouds.append(cloud)

	player = make_jet(Color(0.55, 0.62, 0.72), Color(0.1, 0.45, 1.0))
	player.position = Vector3(0, 0, 0)
	add_child(player)
	target_pos = Vector2.ZERO

	# Sounds (synthesized, no audio files needed)
	snd_shoot = AudioStreamPlayer.new()
	snd_shoot.stream = make_sound(1400, 500, 0.09, 0.25, 0.25)
	add_child(snd_shoot)
	snd_boom = AudioStreamPlayer.new()
	snd_boom.stream = make_sound(160, 40, 0.55, 0.85, 0.8)
	add_child(snd_boom)
	snd_hit = AudioStreamPlayer.new()
	snd_hit.stream = make_sound(300, 90, 0.22, 0.6, 0.6)
	add_child(snd_hit)

	build_hud()
	show_center("SKY WAR 3D\n\nTap to take off\nDrag to fly - guns fire automatically")

func build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud_score = Label.new()
	hud_score.position = Vector2(24, 16)
	hud_score.add_theme_font_size_override("font_size", 40)
	hud_score.add_theme_color_override("font_shadow_color", Color.BLACK)
	hud_score.add_theme_constant_override("shadow_offset_x", 2)
	hud_score.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(hud_score)
	hud_wave = Label.new()
	hud_wave.position = Vector2(24, 66)
	hud_wave.add_theme_font_size_override("font_size", 28)
	layer.add_child(hud_wave)
	hud_health = ProgressBar.new()
	hud_health.min_value = 0
	hud_health.max_value = 100
	hud_health.value = 100
	hud_health.custom_minimum_size = Vector2(320, 26)
	hud_health.position = Vector2(24, 108)
	hud_health.show_percentage = false
	layer.add_child(hud_health)
	boss_bar = ProgressBar.new()
	boss_bar.min_value = 0
	boss_bar.max_value = 100
	boss_bar.value = 100
	boss_bar.custom_minimum_size = Vector2(520, 22)
	boss_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_bar.position = Vector2(-260, 24)
	boss_bar.show_percentage = false
	boss_bar.visible = false
	layer.add_child(boss_bar)
	# Crosshair
	var cross := Label.new()
	cross.text = "+"
	cross.add_theme_font_size_override("font_size", 44)
	cross.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.position = Vector2(-14, -34)
	layer.add_child(cross)
	center_label = Label.new()
	center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_label.add_theme_font_size_override("font_size", 54)
	center_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	center_label.add_theme_constant_override("shadow_offset_x", 3)
	center_label.add_theme_constant_override("shadow_offset_y", 3)
	center_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layer.add_child(center_label)
	update_hud()

func show_center(text: String) -> void:
	center_label.text = text
	center_label.visible = text != ""

func update_hud() -> void:
	hud_score.text = "SCORE  %d" % score
	hud_wave.text = "WAVE %d    KILLS %d" % [wave, kills]
	hud_health.value = health

func start_game() -> void:
	for e in enemies:
		e.node.queue_free()
	for b in bullets + enemy_bullets + missiles:
		b.node.queue_free()
	enemies.clear(); bullets.clear(); enemy_bullets.clear(); missiles.clear()
	boss = {}
	boss_bar.visible = false
	score = 0; kills = 0; health = 100.0; wave = 1
	playing = true; game_over = false
	player.visible = true
	player.position = Vector3.ZERO
	target_pos = Vector2.ZERO
	show_center("")
	update_hud()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if not playing or game_over:
				start_game()
			dragging = true
		else:
			dragging = false
	elif event is InputEventScreenDrag and playing:
		var vp := get_viewport().get_visible_rect().size
		target_pos.x = clampf(target_pos.x + event.relative.x / vp.x * 34.0, -15.0, 15.0)
		target_pos.y = clampf(target_pos.y - event.relative.y / vp.y * 22.0, -7.0, 9.0)
	elif event is InputEventMouseButton and event.pressed:
		if not playing or game_over:
			start_game()
		dragging = true
	elif event is InputEventMouseMotion and playing and dragging:
		var vp := get_viewport().get_visible_rect().size
		target_pos.x = clampf(target_pos.x + event.relative.x / vp.x * 34.0, -15.0, 15.0)
		target_pos.y = clampf(target_pos.y - event.relative.y / vp.y * 22.0, -7.0, 9.0)

func spawn_enemy(is_boss := false) -> void:
	var jet := make_jet(Color(0.45, 0.16, 0.16), Color(1.0, 0.25, 0.1), is_boss)
	jet.rotation.y = PI
	var x := 0.0 if is_boss else randf_range(-14, 14)
	var y := randf_range(-3, 8)
	jet.position = Vector3(x, y, -170)
	add_child(jet)
	var e := {
		"node": jet, "hp": 60.0 if is_boss else 3.0 + wave * 0.7,
		"max_hp": 60.0 if is_boss else 3.0 + wave * 0.7,
		"speed": 26.0 if is_boss else randf_range(30, 44) + wave * 1.6,
		"phase": randf() * TAU, "shoot": randf_range(1.2, 2.6), "boss": is_boss,
		"base_x": x, "base_y": y,
	}
	enemies.append(e)
	if is_boss:
		boss = e
		boss_bar.visible = true
		boss_bar.value = 100
		show_center("⚠ BOSS INCOMING ⚠")
		get_tree().create_timer(1.6).timeout.connect(func() -> void:
			if playing and not game_over: show_center(""))

func explode(pos: Vector3, big := false) -> void:
	var p := GPUParticles3D.new()
	p.amount = 90 if big else 42
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 0.95
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0, 1)
	pm.spread = 180.0
	pm.initial_velocity_min = 7.0
	pm.initial_velocity_max = 20.0 if big else 13.0
	pm.gravity = Vector3(0, -6, 0)
	pm.scale_min = 0.25
	pm.scale_max = 0.7 if big else 0.45
	pm.color = Color(1.0, 0.55, 0.12)
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.55, 0.55)
	quad.material = mat(Color(1.0, 0.6, 0.15), 2.2)
	quad.orientation = PlaneMesh.FACE_Z
	p.draw_pass_1 = quad
	p.position = pos
	add_child(p)
	p.emitting = true
	effects.append({"node": p, "ttl": 1.4})
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.6, 0.2)
	flash.light_energy = 6.0
	flash.omni_range = 22.0
	flash.position = pos
	add_child(flash)
	effects.append({"node": flash, "ttl": 0.28})
	snd_boom.play()

func fire_bullet(from: Vector3, friendly: bool) -> void:
	var node := Node3D.new()
	var color := Color(1.0, 0.85, 0.25) if friendly else Color(1.0, 0.2, 0.25)
	cylinder(node, 0.07, 0.07, 1.7, Vector3.ZERO, mat(color, 3.0), Vector3(deg_to_rad(90), 0, 0))
	sphere(node, 0.16, Vector3(0, 0, -0.8 if friendly else 0.8), mat(color, 3.5))
	node.position = from
	add_child(node)
	var vel := Vector3(0, 0, -150) if friendly else Vector3(0, 0, 62)
	(bullets if friendly else enemy_bullets).append({"node": node, "vel": vel})

func fire_missile() -> void:
	if enemies.is_empty():
		return
	var node := Node3D.new()
	cylinder(node, 0.16, 0.16, 1.9, Vector3.ZERO, mat(Color(0.92, 0.92, 0.95), 0, 0.4), Vector3(deg_to_rad(90), 0, 0))
	cylinder(node, 0.01, 0.16, 0.55, Vector3(0, 0, -1.2), mat(Color(1, 0.3, 0.1), 0.6), Vector3(deg_to_rad(-90), 0, 0))
	sphere(node, 0.3, Vector3(0, 0, 1.15), mat(Color(1, 0.6, 0.1), 3.5), Vector3(1, 1, 1.7))
	node.position = player.position + Vector3(2.3 if missiles.size() % 2 == 0 else -2.3, -0.4, 0.5)
	add_child(node)
	missiles.append({"node": node, "vel": Vector3(0, 0, -55), "target": enemies[0]})

func damage_player(amount: float) -> void:
	if game_over:
		return
	health -= amount
	shake = minf(shake + 0.55, 1.1)
	snd_hit.play()
	Input.vibrate_handheld(90)
	update_hud()
	if health <= 0.0:
		health = 0.0
		game_over = true
		playing = false
		explode(player.position, true)
		player.visible = false
		boss_bar.visible = false
		show_center("MISSION FAILED\n\nScore: %d   Kills: %d\n\nTap to fly again" % [score, kills])

func _process(delta: float) -> void:
	time += delta
	# World streaming
	for c in clouds:
		c.position.z += delta * 34.0
		if c.position.z > 35:
			c.position.z = -420
			c.position.x = randf_range(-80, 80)
			c.position.y = randf_range(6, 26)
	for isl in islands:
		isl.position.z += delta * 34.0
		if isl.position.z > 45:
			isl.position.z = -420
			isl.position.x = randf_range(-90, 90)
			if absf(isl.position.x) < 22:
				isl.position.x += signf(isl.position.x + 0.1) * 30
	# Effects cleanup
	for i in range(effects.size() - 1, -1, -1):
		effects[i].ttl -= delta
		if effects[i].ttl <= 0:
			effects[i].node.queue_free()
			effects.remove_at(i)

	if not playing:
		# Gentle menu hover
		player.position.y = sin(time * 1.4) * 0.35
		player.rotation.z = sin(time * 0.9) * 0.08
		camera.position = Vector3(sin(time * 0.25) * 2.0, 4.2, 13.5)
		camera.look_at(Vector3(0, 0.5, -20))
		return

	# Player movement with banking
	var prev_x := player.position.x
	player.position.x = lerpf(player.position.x, target_pos.x, delta * 6.5)
	player.position.y = lerpf(player.position.y, target_pos.y, delta * 6.5)
	var bank := clampf((prev_x - player.position.x) * 1.5, -0.85, 0.85)
	player.rotation.z = lerpf(player.rotation.z, bank, delta * 7.0)
	player.rotation.x = lerpf(player.rotation.x, clampf((target_pos.y - player.position.y) * 0.06, -0.3, 0.3), delta * 5.0)

	shake = maxf(0.0, shake - delta * 2.2)
	camera.position = Vector3(player.position.x * 0.45 + randf_range(-shake, shake) * 0.35,
		4.2 + player.position.y * 0.35 + randf_range(-shake, shake) * 0.35, 13.5)
	camera.look_at(Vector3(player.position.x * 0.7, player.position.y * 0.7 + 0.4, -30))

	# Weapons
	shoot_timer -= delta
	if shoot_timer <= 0:
		shoot_timer = 0.13
		fire_bullet(player.position + Vector3(-2.9, -0.1, -0.6), true)
		fire_bullet(player.position + Vector3(2.9, -0.1, -0.6), true)
		snd_shoot.play()
	missile_timer -= delta
	if missile_timer <= 0:
		missile_timer = 2.6
		fire_missile()

	# Spawning / waves
	spawn_timer -= delta
	if spawn_timer <= 0 and boss.is_empty():
		spawn_timer = maxf(0.85, 2.3 - wave * 0.18)
		spawn_enemy(false)
		if wave >= 3 and randf() < 0.35:
			spawn_enemy(false)

	# Enemies
	for i in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[i]
		var n: Node3D = e.node
		if e.boss:
			if n.position.z < -62:
				n.position.z += e.speed * delta
			e.base_x = sin(time * 0.55) * 9.0
			n.position.x = lerpf(n.position.x, e.base_x, delta * 1.6)
			n.position.y = e.base_y + sin(time * 1.1) * 1.6
		else:
			n.position.z += e.speed * delta
			n.position.x = e.base_x + sin(time * 1.7 + e.phase) * 3.2
			n.position.y = e.base_y + cos(time * 1.3 + e.phase) * 1.1
		n.rotation.z = sin(time * 1.7 + e.phase) * 0.35
		e.shoot -= delta
		if e.shoot <= 0 and n.position.z > -150 and n.position.z < -12:
			e.shoot = randf_range(1.4, 2.8) / (1.6 if e.boss else 1.0)
			fire_bullet(n.position + Vector3(-2.5, 0, 2), false)
			fire_bullet(n.position + Vector3(2.5, 0, 2), false)
			if e.boss:
				fire_bullet(n.position + Vector3(0, -0.5, 3), false)
		if n.position.z > 16:
			n.queue_free()
			enemies.remove_at(i)
			if e.boss:
				boss = {}
				boss_bar.visible = false
			damage_player(12.0)
			continue
		if n.position.distance_to(player.position) < (7.5 if e.boss else 3.6):
			explode(n.position, e.boss)
			n.queue_free()
			enemies.remove_at(i)
			if e.boss:
				boss = {}
				boss_bar.visible = false
			damage_player(26.0)

	# Friendly bullets
	for i in range(bullets.size() - 1, -1, -1):
		var b: Dictionary = bullets[i]
		b.node.position += b.vel * delta
		var dead: bool = b.node.position.z < -190
		if not dead:
			for j in range(enemies.size() - 1, -1, -1):
				var e: Dictionary = enemies[j]
				var radius := 8.0 if e.boss else 3.4
				if b.node.position.distance_to(e.node.position) < radius:
					dead = true
					hit_enemy(j, 1.0)
					break
		if dead:
			b.node.queue_free()
			bullets.remove_at(i)

	# Missiles home in
	for i in range(missiles.size() - 1, -1, -1):
		var m: Dictionary = missiles[i]
		var target: Dictionary = m.target
		if target.is_empty() or not enemies.has(target):
			if enemies.is_empty():
				m.node.queue_free()
				missiles.remove_at(i)
				continue
			target = enemies[0]
			m.target = target
		var to_target: Vector3 = target.node.position - m.node.position
		m.vel = (m.vel + to_target.normalized() * delta * 260.0).limit_length(105.0)
		m.node.position += m.vel * delta
		m.node.look_at(m.node.position + m.vel, Vector3.UP)
		if to_target.length() < 4.2:
			explode(m.node.position)
			var idx := enemies.find(target)
			if idx >= 0:
				hit_enemy(idx, 6.0)
			m.node.queue_free()
			missiles.remove_at(i)
		elif m.node.position.z < -210:
			m.node.queue_free()
			missiles.remove_at(i)

	# Enemy bullets
	for i in range(enemy_bullets.size() - 1, -1, -1):
		var b: Dictionary = enemy_bullets[i]
		b.node.position += b.vel * delta
		var dead: bool = b.node.position.z > 20
		if not dead and b.node.position.distance_to(player.position) < 2.6:
			dead = true
			damage_player(7.0)
		if dead:
			b.node.queue_free()
			enemy_bullets.remove_at(i)

func hit_enemy(index: int, dmg: float) -> void:
	if index < 0 or index >= enemies.size():
		return
	var e: Dictionary = enemies[index]
	e.hp -= dmg
	if e.boss:
		boss_bar.value = clampf(e.hp / e.max_hp * 100.0, 0, 100)
	if e.hp <= 0:
		explode(e.node.position, e.boss)
		score += 500 if e.boss else 100
		kills += 1
		e.node.queue_free()
		enemies.remove_at(index)
		if e.boss:
			boss = {}
			boss_bar.visible = false
			health = minf(100.0, health + 35.0)
			show_center("BOSS DESTROYED  +500")
			get_tree().create_timer(1.6).timeout.connect(func() -> void:
				if playing and not game_over: show_center(""))
		elif kills % 10 == 0:
			wave += 1
			spawn_enemy(true)
		update_hud()
