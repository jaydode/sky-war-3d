extends Node3D
## Sky War 3D v2 - Campaign stages, Survival, Hangar (jets + helicopter),
## Weapons & equipment upgrades, coins and persistent save. Godot 4.

# ---------- Persistent data ----------
var coins := 0
var unlocked_stage := 1
var best_survival := 0
var selected_plane := 0
var owned_planes := [true, false, false, false]
var gun_level := 1
var missile_level := 1
var armor_level := 0
var engine_level := 0
var shield_level := 0

const PLANES := [
	{"name": "FALCON F-16", "desc": "Balanced fighter", "price": 0, "hp": 100.0, "speed": 1.0, "damage": 1.0, "heli": false, "color": Color(0.55, 0.62, 0.72), "accent": Color(0.1, 0.45, 1.0)},
	{"name": "VIPER X", "desc": "Fast, deadly, fragile", "price": 400, "hp": 75.0, "speed": 1.45, "damage": 1.6, "heli": false, "color": Color(0.2, 0.22, 0.28), "accent": Color(1.0, 0.75, 0.1)},
	{"name": "TITAN BOMBER", "desc": "Heavy armor, big guns", "price": 800, "hp": 190.0, "speed": 0.72, "damage": 1.35, "heli": false, "color": Color(0.32, 0.38, 0.3), "accent": Color(0.95, 0.4, 0.1)},
	{"name": "APACHE HELI", "desc": "Helicopter, missile pods", "price": 650, "hp": 130.0, "speed": 0.85, "damage": 1.2, "heli": true, "color": Color(0.28, 0.34, 0.24), "accent": Color(1.0, 0.55, 0.1)},
]
const TOTAL_STAGES := 12

# ---------- Runtime state ----------
var mode := "menu" # menu / campaign / survival
var playing := false
var paused := false
var game_over := false
var stage := 1
var stage_kills := 0
var stage_target := 10
var boss_spawned := false
var score := 0
var kills := 0
var wave := 1
var health := 100.0
var max_health := 100.0
var shield_hp := 0.0
var shield_max := 0.0
var last_hit_time := -99.0
var rapid_timer := 0.0
var target_pos := Vector2.ZERO
var dragging := false
var shake := 0.0
var time := 0.0
var spawn_timer := 0.0
var shoot_timer := 0.0
var missile_timer := 0.0
var smoke_timer := 0.0
var bullet_proto_friendly: Node3D
var bullet_proto_enemy: Node3D
var muzzle_proto: Node3D
var damage_smoke: GPUParticles3D
var boss: Dictionary = {}
var lock_target: Dictionary = {}
var lock_progress := 0.0
var was_locked := false
var lock_ring: MeshInstance3D
var lock_ring_mat: StandardMaterial3D
var lead_label: Label

var enemies: Array = []
var wind: Vector2
var wind_target: Vector2
var wind_timer: float
var in_cloud: bool
var cloud_overlay: ColorRect
var pullup_label: Label
var crash_cooldown: float
var was_fast: bool
var speed_lines: GPUParticles3D
var wrecks: Array = []
var bullets: Array = []
var enemy_bullets: Array = []
var missiles: Array = []
var powerups: Array = []
var clouds: Array = []
var islands: Array = []
var effects: Array = []
var enemy_missiles: Array = []
var flares: Array = []
var flare_cooldown: float = 0.0
var flare_btn: Button
var alert_label: Label
var player_vel := Vector2.ZERO
var airspeed := 34.0
var stream_speed := 34.0
var boost_held := false
var brake_held := false
var g_force := 1.0
var stalled := false
var bank_smooth := 0.0
var roll_timer := 0.0
var roll_dir := 1.0
var roll_angle := 0.0
var roll_cooldown := 0.0
var rolling := false
var boost_btn: Button = null
var brake_btn: Button = null
var roll_btn: Button = null
var flight_label: Label = null
var stall_label: Label = null

# ---------- Scene refs ----------
var player: Node3D
var player_rotor: Node3D
var camera: Camera3D
var sun: DirectionalLight3D
var sky_mat: ProceduralSkyMaterial
var env_ref: Environment
var ocean_mat: StandardMaterial3D
var snd_shoot: AudioStreamPlayer
var snd_boom: AudioStreamPlayer
var snd_hit: AudioStreamPlayer
var snd_coin: AudioStreamPlayer

# ---------- UI refs ----------
var hud: CanvasLayer
var hud_score: Label
var hud_info: Label
var hud_coins: Label
var hud_health: ProgressBar
var hud_shield: ProgressBar
var boss_bar: ProgressBar
var center_label: Label
var pause_btn: Button
var screens := {}
var screen_boxes := {}
var menu_coins_label: Label

func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "coins", coins)
	cfg.set_value("progress", "unlocked_stage", unlocked_stage)
	cfg.set_value("progress", "best_survival", best_survival)
	cfg.set_value("progress", "selected_plane", selected_plane)
	cfg.set_value("progress", "owned_planes", owned_planes)
	cfg.set_value("upgrades", "gun", gun_level)
	cfg.set_value("upgrades", "missile", missile_level)
	cfg.set_value("upgrades", "armor", armor_level)
	cfg.set_value("upgrades", "engine", engine_level)
	cfg.set_value("upgrades", "shield", shield_level)
	cfg.save("user://skywar_save.cfg")

func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://skywar_save.cfg") != OK:
		return
	coins = maxi(0, int(cfg.get_value("progress", "coins", 0)))
	unlocked_stage = clampi(int(cfg.get_value("progress", "unlocked_stage", 1)), 1, TOTAL_STAGES)
	best_survival = int(cfg.get_value("progress", "best_survival", 0))
	selected_plane = clampi(int(cfg.get_value("progress", "selected_plane", 0)), 0, PLANES.size() - 1)
	var owned = cfg.get_value("progress", "owned_planes", owned_planes)
	if owned is Array and owned.size() == PLANES.size():
		owned_planes = owned
	gun_level = clampi(int(cfg.get_value("upgrades", "gun", 1)), 1, 4)
	missile_level = clampi(int(cfg.get_value("upgrades", "missile", 1)), 1, 3)
	armor_level = clampi(int(cfg.get_value("upgrades", "armor", 0)), 0, 4)
	engine_level = clampi(int(cfg.get_value("upgrades", "engine", 0)), 0, 3)
	shield_level = clampi(int(cfg.get_value("upgrades", "shield", 0)), 0, 3)

# ---------- Mesh helpers ----------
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

const MODEL_PATHS := {
	"stealth-fighter-jet": "res://assets/models/stealth-fighter-jet.glb",
	"low-poly-fighter-jet": "res://assets/models/low-poly-fighter-jet.glb",
	"vtol-fixed-wing-drone": "res://assets/models/vtol-fixed-wing-drone.glb",
	"sci-fi-dropship": "res://assets/models/sci-fi-dropship.glb",
	"cartoon-toy-helicopter": "res://assets/models/cartoon-toy-helicopter.glb",
}
const MODEL_YAW_FIX := {}

var model_cache: Dictionary = {}
var tint_cache: Dictionary = {}

func load_model(model_name: String) -> PackedScene:
	if model_cache.has(model_name):
		return model_cache[model_name] as PackedScene
	var path: String = MODEL_PATHS.get(model_name, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var scene := ResourceLoader.load(path) as PackedScene
	if scene:
		model_cache[model_name] = scene
	return scene

func _tint_aircraft_meshes(node: Node, tint: Color) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mesh_instance := child as MeshInstance3D
			var base_material: Material = mesh_instance.material_override
			if base_material:
				var key := str(base_material.get_instance_id()) + "|" + str(tint)
				if tint_cache.has(key):
					var cached := tint_cache[key] as StandardMaterial3D
					if cached:
						mesh_instance.material_override = cached
				else:
					var tinted := base_material.duplicate() as StandardMaterial3D
					if tinted:
						tinted.albedo_color = tint
						tint_cache[key] = tinted
						mesh_instance.material_override = tinted
			else:
				for surface in mesh_instance.get_surface_override_material_count():
					var surface_material := mesh_instance.get_active_material(surface)
					if surface_material is StandardMaterial3D:
						var skey := str(surface_material.get_instance_id()) + "|" + str(tint)
						if tint_cache.has(skey):
							var scached := tint_cache[skey] as StandardMaterial3D
							if scached:
								mesh_instance.set_surface_override_material(surface, scached)
						else:
							var tinted := surface_material.duplicate() as StandardMaterial3D
							if tinted:
								tinted.albedo_color = tint
								tint_cache[skey] = tinted
								mesh_instance.set_surface_override_material(surface, tinted)
		_tint_aircraft_meshes(child, tint)

func make_model_aircraft(model_name: String, tint: Color, target_length: float, nose_plus_z: bool, for_player: bool) -> Node3D:
	var scene := load_model(model_name)
	if scene == null:
		var fallback := make_jet(tint, Color.WHITE, target_length / 5.0)
		if not for_player:
			fallback.rotation.y = PI
		return fallback
	var aircraft := scene.instantiate() as Node3D
	if aircraft == null:
		return make_jet(tint, Color.WHITE, target_length / 5.0)
	var wrapper := Node3D.new()
	var model_scale := target_length / 1.9
	aircraft.scale = Vector3.ONE * model_scale
	if for_player and nose_plus_z:
		aircraft.rotation.y = PI
	elif not for_player and not nose_plus_z:
		aircraft.rotation.y = PI
	aircraft.rotation.y += MODEL_YAW_FIX.get(model_name, 0.0)
	_tint_aircraft_meshes(aircraft, tint)
	wrapper.add_child(aircraft)
	if model_name == "cartoon-toy-helicopter":
		return wrapper
	var s := target_length / 5.0
	var rear := target_length * (0.48 if for_player else -0.48)
	var flames: Array = []
	var flame_z := rear + (0.08 * s if for_player else -0.08 * s)
	for sx in [-0.42, 0.42]:
		var flame := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.033 * s
		cone.bottom_radius = 0.10 * s
		cone.height = 0.62 * s
		cone.material = mat(Color(1.0, 0.55, 0.15, 0.85), 2.6)
		flame.mesh = cone
		flame.position = Vector3(sx * s, -0.12 * s, flame_z)
		flame.rotation.x = deg_to_rad(90 if for_player else -90)
		wrapper.add_child(flame)
		var core := MeshInstance3D.new()
		var core_mesh := CylinderMesh.new()
		core_mesh.top_radius = 0.02 * s
		core_mesh.bottom_radius = 0.052 * s
		core_mesh.height = 0.33 * s
		core_mesh.material = mat(Color(1.0, 0.85, 0.45, 0.9), 3.2)
		core.mesh = core_mesh
		core.position = Vector3(sx * s, -0.12 * s, flame_z)
		core.rotation.x = flame.rotation.x
		wrapper.add_child(core)
		flames.append(flame)
	wrapper.set_meta("flames", flames)
	for sx in [-1.0, 1.0]:
		sphere(wrapper, 0.09 * s, Vector3(sx * target_length * 0.30, 0, 0), mat(Color(1, 0.15, 0.15) if sx < 0 else Color(0.15, 1, 0.3), 2.2))
	if for_player:
		for sx in [-1.0, 1.0]:
			add_trail(wrapper, Vector3(sx * target_length * 0.30, 0, 0), Color(1, 1, 1, 0.30), 14, 5.0, 0.3)
	return wrapper

func make_jet(body_color: Color, accent: Color, s := 1.0) -> Node3D:
	var jet := Node3D.new()
	var body := mat(body_color, 0.0, 0.65, 0.35)
	var dark := mat(Color(0.12, 0.13, 0.16), 0.0, 0.5, 0.4)
	var acc := mat(accent, 0.4, 0.3, 0.4)
	cylinder(jet, 0.32 * s, 0.55 * s, 4.6 * s, Vector3(0, 0, 0.4 * s), body, Vector3(deg_to_rad(90), 0, 0))
	cylinder(jet, 0.02, 0.32 * s, 1.8 * s, Vector3(0, 0, -2.7 * s), acc, Vector3(deg_to_rad(-90), 0, 0))
	sphere(jet, 0.42 * s, Vector3(0, 0.38 * s, -0.9 * s), mat(Color(0.15, 0.55, 0.95, 0.85), 0.7, 0.9, 0.1), Vector3(0.85, 0.7, 1.9))
	box(jet, Vector3(3.4 * s, 0.09 * s, 1.15 * s), Vector3(-1.85 * s, -0.08 * s, 0.9 * s), body, Vector3(0, deg_to_rad(24), deg_to_rad(4)))
	box(jet, Vector3(3.4 * s, 0.09 * s, 1.15 * s), Vector3(1.85 * s, -0.08 * s, 0.9 * s), body, Vector3(0, deg_to_rad(-24), deg_to_rad(-4)))
	sphere(jet, 0.13 * s, Vector3(-3.35 * s, 0.05 * s, 1.62 * s), mat(Color(1, 0.15, 0.15), 2.5))
	sphere(jet, 0.13 * s, Vector3(3.35 * s, 0.05 * s, 1.62 * s), mat(Color(0.15, 1, 0.3), 2.5))
	box(jet, Vector3(0.09 * s, 1.15 * s, 0.95 * s), Vector3(-0.55 * s, 0.55 * s, 2.35 * s), acc, Vector3(0, 0, deg_to_rad(18)))
	box(jet, Vector3(0.09 * s, 1.15 * s, 0.95 * s), Vector3(0.55 * s, 0.55 * s, 2.35 * s), acc, Vector3(0, 0, deg_to_rad(-18)))
	box(jet, Vector3(2.1 * s, 0.08 * s, 0.8 * s), Vector3(0, 0.05 * s, 2.5 * s), body)
	for sx in [-0.42, 0.42]:
		cylinder(jet, 0.3 * s, 0.36 * s, 1.1 * s, Vector3(sx * s, -0.12 * s, 2.35 * s), dark, Vector3(deg_to_rad(90), 0, 0))
		sphere(jet, 0.27 * s, Vector3(sx * s, -0.12 * s, 2.95 * s), mat(Color(1.0, 0.55, 0.1), 3.5), Vector3(1, 1, 1.8))
	for sx in [-2.3, 2.3]:
		cylinder(jet, 0.13 * s, 0.13 * s, 1.7 * s, Vector3(sx * s, -0.38 * s, 0.75 * s), mat(Color(0.9, 0.9, 0.92), 0, 0.4), Vector3(deg_to_rad(90), 0, 0))
		cylinder(jet, 0.01, 0.13 * s, 0.45 * s, Vector3(sx * s, -0.38 * s, -0.32 * s), acc, Vector3(deg_to_rad(-90), 0, 0))
	# Accent stripes on wings + fuselage
	box(jet, Vector3(3.4 * s, 0.02 * s, 0.22 * s), Vector3(-1.85 * s, -0.02 * s, 0.9 * s), acc, Vector3(0, deg_to_rad(24), deg_to_rad(4)))
	box(jet, Vector3(3.4 * s, 0.02 * s, 0.22 * s), Vector3(1.85 * s, -0.02 * s, 0.9 * s), acc, Vector3(0, deg_to_rad(-24), deg_to_rad(-4)))
	box(jet, Vector3(0.16 * s, 0.02 * s, 2.2 * s), Vector3(0, 0.46 * s, 1.2 * s), acc)
	# Afterburner flame cones (emissive, pulsed in _process)
	var flames: Array = []
	for sx in [-0.42, 0.42]:
		var flame := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.05 * s
		cone.bottom_radius = 0.28 * s
		cone.height = 1.7 * s
		cone.material = mat(Color(1.0, 0.55, 0.1, 0.85), 3.0)
		flame.mesh = cone
		flame.position = Vector3(sx * s, -0.12 * s, 3.7 * s)
		flame.rotation.x = deg_to_rad(90)
		jet.add_child(flame)
		flames.append(flame)
	jet.set_meta("flames", flames)
	# Wingtip vapor trails (cheap, low particle count)
	for sx in [-3.35, 3.35]:
		add_trail(jet, Vector3(sx * s, 0.05 * s, 1.62 * s), Color(1, 1, 1, 0.45), 14, 5.0, 0.3)
	return jet

func make_heli(body_color: Color, accent: Color, s := 1.0) -> Node3D:
	var heli := Node3D.new()
	var body := mat(body_color, 0.0, 0.45, 0.45)
	var dark := mat(Color(0.12, 0.13, 0.16), 0.0, 0.5, 0.4)
	var acc := mat(accent, 0.4, 0.3, 0.4)
	# Fuselage + cockpit (nose -Z)
	sphere(heli, 0.95 * s, Vector3(0, 0, 0.2 * s), body, Vector3(0.95, 0.95, 1.9))
	sphere(heli, 0.68 * s, Vector3(0, 0.18 * s, -1.25 * s), mat(Color(0.15, 0.55, 0.95, 0.85), 0.7, 0.9, 0.1), Vector3(0.9, 0.85, 1.2))
	box(heli, Vector3(1.1 * s, 0.5 * s, 1.6 * s), Vector3(0, 0.85 * s, 0.1 * s), dark)
	# Tail boom + fin + tail rotor
	cylinder(heli, 0.16 * s, 0.3 * s, 3.6 * s, Vector3(0, 0.25 * s, 3.4 * s), body, Vector3(deg_to_rad(90), 0, 0))
	box(heli, Vector3(0.08 * s, 1.1 * s, 0.7 * s), Vector3(0, 0.75 * s, 5.0 * s), acc)
	var tail_rotor := Node3D.new()
	tail_rotor.position = Vector3(0.18 * s, 0.75 * s, 5.0 * s)
	heli.add_child(tail_rotor)
	box(tail_rotor, Vector3(0.05 * s, 1.5 * s, 0.16 * s), Vector3.ZERO, dark)
	box(tail_rotor, Vector3(0.05 * s, 0.16 * s, 1.5 * s), Vector3.ZERO, dark)
	heli.set_meta("tail_rotor", tail_rotor)
	# Main rotor
	var rotor := Node3D.new()
	rotor.position = Vector3(0, 1.35 * s, 0.1 * s)
	heli.add_child(rotor)
	cylinder(rotor, 0.14 * s, 0.14 * s, 0.4 * s, Vector3(0, -0.15 * s, 0), dark)
	for i in 4:
		var blade := box(rotor, Vector3(5.6 * s, 0.05 * s, 0.34 * s), Vector3.ZERO, dark)
		blade.rotation.y = deg_to_rad(45.0 * i)
	sphere(rotor, 0.24 * s, Vector3.ZERO, acc)
	heli.set_meta("rotor", rotor)
	# Translucent rotor blur disc
	cylinder(heli, 2.9 * s, 2.9 * s, 0.03, Vector3(0, 1.35 * s, 0.1 * s), mat(Color(0.1, 0.1, 0.12, 0.18), 0.0, 0.0, 1.0))
	# Stub wings with missile pods + chin gun
	box(heli, Vector3(3.6 * s, 0.12 * s, 0.8 * s), Vector3(0, -0.15 * s, 0.55 * s), body)
	for sx in [-1.75, 1.75]:
		cylinder(heli, 0.34 * s, 0.34 * s, 1.5 * s, Vector3(sx * s, -0.45 * s, 0.45 * s), dark, Vector3(deg_to_rad(90), 0, 0))
		for k in 4:
			var ang := TAU * k / 4.0
			sphere(heli, 0.11 * s, Vector3((sx + cos(ang) * 0.17) * s, (-0.45 + sin(ang) * 0.17) * s, -0.32 * s), mat(Color(1, 0.5, 0.1), 1.5))
	cylinder(heli, 0.09 * s, 0.09 * s, 1.1 * s, Vector3(0, -0.72 * s, -1.35 * s), dark, Vector3(deg_to_rad(90), 0, 0))
	# Skids
	for sx in [-0.75, 0.75]:
		cylinder(heli, 0.06 * s, 0.06 * s, 2.6 * s, Vector3(sx * s, -1.25 * s, 0), dark, Vector3(deg_to_rad(90), 0, 0))
		box(heli, Vector3(0.07 * s, 0.7 * s, 0.07 * s), Vector3(sx * s, -0.9 * s, -0.8 * s), dark)
		box(heli, Vector3(0.07 * s, 0.7 * s, 0.07 * s), Vector3(sx * s, -0.9 * s, 0.9 * s), dark)
	sphere(heli, 0.12 * s, Vector3(-1.85 * s, 0, 0.55 * s), mat(Color(1, 0.15, 0.15), 2.5))
	sphere(heli, 0.12 * s, Vector3(1.85 * s, 0, 0.55 * s), mat(Color(0.15, 1, 0.3), 2.5))
	return heli

static var _trail_tex: ImageTexture

func _trail_soft_texture() -> ImageTexture:
	if _trail_tex == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
				var t := clampf(1.0 - d, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, t * t * (3.0 - 2.0 * t)))
		_trail_tex = ImageTexture.create_from_image(img)
	return _trail_tex

func add_trail(parent: Node3D, pos: Vector3, color: Color, amount: int, vel: float, size := 0.3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.7
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0, 1)
	pm.spread = 12.0
	pm.initial_velocity_min = vel * 0.5
	pm.initial_velocity_max = vel
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.15
	pm.scale_max = 0.45
	pm.color = color
	var ramp := Gradient.new()
	ramp.set_color(0, Color(color.r, color.g, color.b, 0.5))
	ramp.set_color(1, Color(color.r, color.g, color.b, 0.0))
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	pm.color_ramp = ramp_tex
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var quad_mat := mat(color, 0.0, 0.0, 1.0)
	quad_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad_mat.vertex_color_use_as_albedo = true
	quad_mat.albedo_color = Color(1, 1, 1, 1)
	quad_mat.albedo_texture = _trail_soft_texture()
	quad.material = quad_mat
	p.draw_pass_1 = quad
	p.position = pos
	p.emitting = true
	parent.add_child(p)
	return p

func make_drone(s := 0.55) -> Node3D:
	var d := Node3D.new()
	var body := mat(Color(0.25, 0.25, 0.3), 0, 0.6, 0.35)
	sphere(d, 0.7 * s, Vector3.ZERO, body, Vector3(1, 0.6, 1.6))
	sphere(d, 0.3 * s, Vector3(0, 0, -0.9 * s), mat(Color(1, 0.1, 0.1), 3.0))
	box(d, Vector3(3.2 * s, 0.07 * s, 0.8 * s), Vector3(0, 0, 0.5 * s), body, Vector3(0, deg_to_rad(18), 0))
	return d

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
		var sample := (sin(phase) * (1.0 - noise_mix) + randf_range(-1.0, 1.0) * noise_mix) * (1.0 - t) * volume
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream

const OCEAN_SHADER_CODE := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec3 water_color : source_color = vec3(0.04, 0.35, 0.62);
uniform vec3 deep_color : source_color = vec3(0.01, 0.08, 0.2);
uniform vec3 horizon_color : source_color = vec3(0.75, 0.87, 1.0);
uniform vec3 sun_color : source_color = vec3(1.0, 0.98, 0.92);
uniform vec3 sun_dir = vec3(-0.38, 0.74, 0.55);
uniform float wave_speed = 1.1;
uniform float wave_height = 0.28;

void vertex() {
	float t = TIME * wave_speed;
	float w1 = sin(VERTEX.x * 0.14 + t);
	float w2 = sin(VERTEX.z * 0.21 + t * 1.35);
	VERTEX.y += (w1 + w2 * 0.6) * wave_height;
	float dx = cos(VERTEX.x * 0.14 + t) * 0.14;
	float dz = cos(VERTEX.z * 0.21 + t * 1.35) * 0.126;
	NORMAL = normalize(vec3(-dx, 1.0 / max(wave_height, 0.05), -dz));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float t = TIME * wave_speed * 2.0;
	vec3 n = normalize(NORMAL + vec3(sin(UV.x * 260.0 + t) * 0.035, 0.0, cos(UV.y * 200.0 - t * 1.3) * 0.035));
	float fres = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	vec3 col = mix(deep_color, water_color, clamp(0.45 + n.y * 0.55, 0.0, 1.0));
	col = mix(col, horizon_color, fres * 0.55);
	vec3 h = normalize(normalize(VIEW) + normalize(sun_dir));
	float spec = pow(max(dot(n, h), 0.0), 140.0);
	float foam = smoothstep(0.92, 1.0, noise(UV * 480.0 + vec2(t * 0.7, -t * 0.45))) * 0.25;
	ALBEDO = col + sun_color * spec * 1.6 + vec3(foam);
	EMISSION = sun_color * spec * 0.9;
	ROUGHNESS = mix(0.1, 0.5, fres);
	METALLIC = 0.25;
	SPECULAR = 0.6;
}
"""

var ocean_shader: ShaderMaterial

var quality_level: int = 0
var quality_frame_time: float = 0.0
var quality_frame_count: int = 0
var quality_cooldown: float = 0.0
var quality_high_fps_time: float = 0.0
var fps_update_time: float = 0.0
var fps_label: Label
const QUALITY_SCALES: Array[float] = [1.0, 0.85, 0.7]
const QUALITY_HIGH_FPS_HOLD: float = 5.0
func _ready() -> void:
	randomize()
	load_game()
	for model_name in MODEL_PATHS:
		load_model(model_name)
	Engine.max_physics_steps_per_frame = 4
	env_ref = Environment.new()
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sun_angle_max = 14.0
	sky_mat.sun_curve = 0.12
	sky.sky_material = sky_mat
	env_ref.sky = sky
	env_ref.background_mode = Environment.BG_SKY
	env_ref.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env_ref.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_ref.tonemap_exposure = 1.15
	env_ref.tonemap_white = 6.0
	env_ref.fog_enabled = true
	env_ref.fog_density = 0.008
	env_ref.fog_mode = Environment.FOG_MODE_DEPTH
	env_ref.fog_depth_begin = 90.0
	env_ref.fog_depth_end = 520.0
	env_ref.fog_depth_curve = 1.1
	env_ref.fog_sky_affect = 0.45
	env_ref.glow_enabled = true
	env_ref.glow_intensity = 0.55
	env_ref.glow_bloom = 0.08
	get_viewport().scaling_3d_scale = QUALITY_SCALES[quality_level]
	var fps_canvas := CanvasLayer.new()
	fps_canvas.layer = 10
	add_child(fps_canvas)
	fps_label = Label.new()
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fps_label.offset_left = -104.0
	fps_label.offset_right = -16.0
	fps_label.offset_top = 58.0
	fps_label.offset_bottom = 80.0
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.add_theme_font_size_override("font_size", 14)
	fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	fps_canvas.add_child(fps_label)
	fps_label.visible = OS.is_debug_build()
	env_ref.glow_hdr_threshold = 0.85
	env_ref.glow_strength = 0.9
	env_ref.set("glow_levels/3", 0.9)
	env_ref.set("glow_levels/5", 0.5)
	env_ref.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_ref.tonemap_exposure = 0.92
	env_ref.tonemap_white = 6.0
	env_ref.adjustment_enabled = true
	env_ref.adjustment_brightness = 1.0
	env_ref.adjustment_contrast = 1.08
	env_ref.adjustment_saturation = 1.18
	env_ref.ambient_light_energy = 0.55
	env_ref.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var we := WorldEnvironment.new()
	we.environment = env_ref
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	sun.shadow_blur = 1.0
	sun.light_angular_distance = 0.6
	add_child(sun)
	camera = Camera3D.new()
	camera.fov = 68
	camera.position = Vector3(0, 4.2, 13.5)
	camera.far = 900.0
	add_child(camera)
	var ocean := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(600, 900)
	plane.subdivide_width = 48
	plane.subdivide_depth = 48
	ocean.mesh = plane
	ocean_mat = mat(Color(0.04, 0.35, 0.62), 0.0, 0.25, 0.25)
	var osh := Shader.new()
	osh.code = OCEAN_SHADER_CODE
	ocean_shader = ShaderMaterial.new()
	ocean_shader.shader = osh
	ocean_shader.set_shader_parameter("water_color", Color(0.015, 0.24, 0.48))
	ocean_shader.set_shader_parameter("sun_dir", Vector3(-0.38, 0.74, 0.55).normalized())
	ocean.material_override = ocean_shader
	ocean.position = Vector3(0, -14, -220)
	add_child(ocean)
	for i in 14:
		var isl := Node3D.new()
		cylinder(isl, 9.5, 11.0, 1.2, Vector3(0, -2.4, 0), mat(Color(0.93, 0.82, 0.58), 0, 0, 0.95))
		cylinder(isl, 8.7, 9.8, 4.0, Vector3(-0.5, -0.2, 0.3), mat(Color(0.45, 0.38, 0.32), 0, 0, 1.0))
		cylinder(isl, 5.2, 6.5, 3.2, Vector3(5.3, -1.0, -1.7), mat(Color(0.40, 0.34, 0.29), 0, 0, 1.0))
		cylinder(isl, 9.2, 9.4, 0.45, Vector3(0, 1.95, 0), mat(Color(0.93, 0.82, 0.58), 0, 0, 0.95))
		sphere(isl, 8.9, Vector3(0, 2.35, 0), mat(Color(0.13, 0.45, 0.22), 0, 0, 0.9), Vector3(1.0, 0.12, 1.0))
		for t in randi_range(2, 3):
			var th := randf_range(1.0, 1.8)
			var ch := randf_range(1.5, 2.5)
			var tp := Vector3(randf_range(-4.0, 4.0), 3.1, randf_range(-4.0, 4.0))
			cylinder(isl, 0.14, 0.22, th, tp, mat(Color(0.42, 0.28, 0.15), 0, 0, 0.9))
			if t % 2 == 0:
				sphere(isl, ch * 0.48, tp + Vector3(0, th * 0.5 + ch * 0.45, 0), mat(Color(randf_range(0.08, 0.17), randf_range(0.35, 0.55), randf_range(0.14, 0.25)), 0, 0, 0.85), Vector3(1.15, 1.35, 1.15))
			else:
				cylinder(isl, 0.0, randf_range(0.8, 1.2), ch, tp + Vector3(0, th * 0.5 + ch * 0.5, 0), mat(Color(randf_range(0.08, 0.17), randf_range(0.35, 0.55), randf_range(0.14, 0.25)), 0, 0, 0.85))
		for r in 2:
			sphere(isl, randf_range(0.35, 0.7), Vector3(randf_range(-5.0, 5.0), 2.3, randf_range(-5.0, 5.0)), mat(Color(0.46, 0.45, 0.43), 0, 0, 0.95), Vector3(1.0, 0.7, 1.0))
		isl.scale = Vector3.ONE * randf_range(0.8, 1.6)
		isl.rotation.y = randf_range(0.0, TAU)
		isl.position = Vector3(randf_range(-90, 90), -12.5, randf_range(-420, 30))
		if absf(isl.position.x) < 22:
			isl.position.x += signf(isl.position.x + 0.1) * 30
		for child in isl.get_children():
			if child is MeshInstance3D:
				child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(isl)
		islands.append(isl)
	for i in 9:
		var mtn := Node3D.new()
		var mh := randf_range(45.0, 95.0) * 1.8
		var mr := mh * randf_range(0.55, 0.8)
		cylinder(mtn, 0.0, mr, mh, Vector3.ZERO, mat(Color(0.36, 0.42, 0.55), 0, 0, 1.0))
		cylinder(mtn, 0.0, mr * 0.48, mh * 0.48, Vector3(0, mh * 0.26, 0), mat(Color(0.95, 0.97, 1.0), 0, 0, 0.9))
		var sh := mh * randf_range(0.35, 0.5)
		cylinder(mtn, 0.0, mr * 0.45, sh, Vector3(mr * 0.65, -mh * 0.5 + sh * 0.5, mr * 0.15), mat(Color(0.36, 0.42, 0.55), 0, 0, 1.0))
		mtn.position = Vector3(randf_range(-280, 280), -14.0, randf_range(-760, -540))
		for child in mtn.get_children():
			if child is MeshInstance3D:
				child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mtn)
	for i in 26:
		var cloud := Node3D.new()
		var cm := mat(Color(0.95, 0.97, 1.0, 0.92), 0, 0, 1.0)
		cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for j in 7:
			if j < 4:
				sphere(cloud, randf_range(2.4, 4.2), Vector3(j * 3.2 - 4.8, randf_range(-0.6, 0.2), randf_range(-1.5, 1.5)), cm, Vector3(1.35, 0.75, 1.05))
			else:
				sphere(cloud, randf_range(2.2, 3.8), Vector3((j - 4) * 3.4 - 3.4, randf_range(1.3, 2.3), randf_range(-1.0, 1.0)), cm, Vector3(1.35, 0.75, 1.05))
		for child in cloud.get_children():
			if child is MeshInstance3D:
				child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.scale = Vector3.ONE * randf_range(0.9, 1.9)
		cloud.position = Vector3(randf_range(-80, 80), randf_range(8, 30), randf_range(-420, 20))
		add_child(cloud)
		clouds.append(cloud)
	snd_shoot = AudioStreamPlayer.new()
	snd_shoot.stream = make_sound(1400, 500, 0.09, 0.25, 0.22)
	add_child(snd_shoot)
	snd_boom = AudioStreamPlayer.new()
	snd_boom.stream = make_sound(160, 40, 0.55, 0.85, 0.8)
	add_child(snd_boom)
	snd_hit = AudioStreamPlayer.new()
	snd_hit.stream = make_sound(300, 90, 0.22, 0.6, 0.6)
	add_child(snd_hit)
	snd_coin = AudioStreamPlayer.new()
	snd_coin.stream = make_sound(900, 1600, 0.16, 0.05, 0.4)
	add_child(snd_coin)
	build_player()
	build_ui()
	apply_palette(1)
	show_screen("main")

func build_player() -> void:
	if player:
		player.queue_free()
	var p: Dictionary = PLANES[selected_plane]
	if p.heli:
		player = make_heli(p.color, p.accent)
		player_rotor = player.get_meta("rotor")
	else:
		var tint := Color(1.25, 1.3, 1.4)
		var length := 6.2
		if selected_plane == 1:
			tint = Color(0.75, 0.8, 0.95)
		elif selected_plane == 2:
			tint = Color(0.95, 1.05, 0.85)
			length = 7.6
		player = make_model_aircraft("stealth-fighter-jet", tint, length, true, true)
		player_rotor = null
	player.position = Vector3.ZERO
	add_child(player)

func apply_palette(n: int) -> void:
	# Stage looks: day, sunset, night, dawn repeating; boss stages darker/redder
	var idx := (n - 1) % 4
	var boss_stage := n % 3 == 0
	sky_mat.sky_curve = 0.12
	sky_mat.ground_curve = 0.08
	sky_mat.sun_angle_max = 25.0
	sky_mat.sun_curve = 0.08
	sky_mat.energy_multiplier = 1.0
	match idx:
		0:
			sky_mat.sky_top_color = Color(0.07, 0.3, 0.76)
			sky_mat.sky_horizon_color = Color(0.9, 0.88, 0.82)
			sun.light_color = Color(1, 0.98, 0.92)
			sun.light_energy = 1.25
			ocean_shader.set_shader_parameter("water_color", Color(0.04, 0.3, 0.56))
		1:
			sky_mat.sky_top_color = Color(0.35, 0.25, 0.65)
			sky_mat.sky_horizon_color = Color(1.0, 0.55, 0.3)
			sun.light_color = Color(1, 0.65, 0.4)
			sun.light_energy = 1.35
			ocean_shader.set_shader_parameter("water_color", Color(0.08, 0.25, 0.5))
		2:
			sky_mat.sky_top_color = Color(0.02, 0.05, 0.18)
			sky_mat.sky_horizon_color = Color(0.15, 0.25, 0.5)
			sun.light_color = Color(0.7, 0.8, 1.0)
			sun.light_energy = 0.85
			ocean_shader.set_shader_parameter("water_color", Color(0.035, 0.16, 0.38))
		3:
			sky_mat.sky_top_color = Color(0.22, 0.48, 0.85)
			sky_mat.sky_horizon_color = Color(1.0, 0.8, 0.6)
			sun.light_color = Color(1, 0.85, 0.65)
			sun.light_energy = 1.5
			ocean_shader.set_shader_parameter("water_color", Color(0.04, 0.34, 0.58))
	if boss_stage:
		sky_mat.sky_top_color = Color(0.10, 0.14, 0.34)
		sky_mat.sky_horizon_color = Color(0.52, 0.36, 0.42)
		sky_mat.sky_curve = 0.28
		sun.light_color = Color(1.0, 0.72, 0.58)
		sun.light_energy = 1.05
	ocean_shader.set_shader_parameter("horizon_color", sky_mat.sky_horizon_color)
	var water_col: Color = ocean_shader.get_shader_parameter("water_color")
	sky_mat.ground_bottom_color = water_col.darkened(0.4)
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	env_ref.fog_light_color = sky_mat.sky_horizon_color.darkened(0.25)

# ---------- UI ----------
func make_button(text: String, font_size := 30) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(460, 64)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	b.add_theme_constant_override("shadow_offset_x", 2)
	b.add_theme_constant_override("shadow_offset_y", 2)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.025, 0.07, 0.16, 0.72)
	normal.border_color = Color(0.2, 0.65, 1.0, 0.9)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(14)
	normal.content_margin_left = 18.0
	normal.content_margin_right = 18.0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.06, 0.18, 0.34, 0.94)
	hover.border_color = Color(0.45, 0.85, 1.0, 1.0)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.1, 0.28, 0.48, 1.0)
	pressed.border_color = Color(0.7, 0.95, 1.0, 1.0)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", hover)
	return b

func make_title(text: String, size := 64) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_shadow_color", Color.BLACK)
	l.add_theme_constant_override("shadow_offset_x", 3)
	l.add_theme_constant_override("shadow_offset_y", 3)
	return l

func make_screen(name: String) -> VBoxContainer:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.12, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	center.add_child(vbox)
	screens[name] = layer
	screen_boxes[name] = vbox
	layer.visible = false
	return vbox

func clear_box(vbox: VBoxContainer) -> void:
	for c in vbox.get_children():
		vbox.remove_child(c)
		c.queue_free()

func build_ui() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	hud_score = Label.new()
	hud_score.position = Vector2(24, 14)
	hud_score.add_theme_font_size_override("font_size", 38)
	hud.add_child(hud_score)
	hud_info = Label.new()
	hud_info.position = Vector2(24, 60)
	hud_info.add_theme_font_size_override("font_size", 27)
	hud.add_child(hud_info)
	hud_coins = Label.new()
	hud_coins.position = Vector2(24, 96)
	hud_coins.add_theme_font_size_override("font_size", 27)
	hud_coins.add_theme_color_override("font_color", Color(1, 0.85, 0.25))
	hud.add_child(hud_coins)
	hud_health = ProgressBar.new()
	hud_health.min_value = 0
	hud_health.max_value = 100
	hud_health.value = 100
	hud_health.custom_minimum_size = Vector2(320, 24)
	hud_health.position = Vector2(24, 134)
	hud_health.show_percentage = false
	var hp_background := StyleBoxFlat.new()
	hp_background.bg_color = Color(0.015, 0.02, 0.025, 0.94)
	hp_background.border_color = Color(0.85, 0.92, 1.0, 0.95)
	hp_background.set_border_width_all(2)
	hp_background.set_corner_radius_all(4)
	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = Color(0.15, 0.9, 0.25, 1.0)
	hp_fill.border_color = Color(0.85, 0.92, 1.0, 0.95)
	hp_fill.set_border_width_all(2)
	hp_fill.set_corner_radius_all(4)
	hud_health.add_theme_stylebox_override("background", hp_background)
	hud_health.add_theme_stylebox_override("fill", hp_fill)
	hud.add_child(hud_health)
	hud_shield = ProgressBar.new()
	hud_shield.min_value = 0
	hud_shield.max_value = 100
	hud_shield.value = 0
	hud_shield.custom_minimum_size = Vector2(320, 14)
	hud_shield.position = Vector2(24, 164)
	hud_shield.show_percentage = false
	hud.add_child(hud_shield)
	boss_bar = ProgressBar.new()
	boss_bar.min_value = 0
	boss_bar.max_value = 100
	boss_bar.value = 100
	boss_bar.custom_minimum_size = Vector2(520, 22)
	boss_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_bar.position = Vector2(-260, 24)
	boss_bar.show_percentage = false
	boss_bar.visible = false
	hud.add_child(boss_bar)
	var cross := Label.new()
	cross.text = "+"
	cross.add_theme_font_size_override("font_size", 44)
	cross.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.position = Vector2(-14, -34)
	hud.add_child(cross)
	center_label = Label.new()
	center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_label.add_theme_font_size_override("font_size", 52)
	center_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	center_label.add_theme_constant_override("shadow_offset_x", 3)
	center_label.add_theme_constant_override("shadow_offset_y", 3)
	center_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	center_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(center_label)
	pause_btn = Button.new()
	pause_btn.text = "II"
	pause_btn.custom_minimum_size = Vector2(64, 54)
	pause_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_btn.position = Vector2(-84, 16)
	pause_btn.add_theme_font_size_override("font_size", 28)
	pause_btn.pressed.connect(func() -> void:
		if playing and not game_over:
			paused = true
			show_screen("pause"))
	hud.add_child(pause_btn)
	lock_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.1
	torus.outer_radius = 2.2
	lock_ring.mesh = torus
	lock_ring_mat = StandardMaterial3D.new()
	lock_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lock_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lock_ring_mat.emission_enabled = true
	lock_ring_mat.emission_energy_multiplier = 5.0
	lock_ring.material_override = lock_ring_mat
	lock_ring.visible = false
	add_child(lock_ring)
	lead_label = Label.new()
	lead_label.text = "+"
	lead_label.add_theme_font_size_override("font_size", 40)
	lead_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.2))
	lead_label.visible = false
	hud.add_child(lead_label)
	boost_btn = Button.new()
	boost_btn.text = "BOOST"
	boost_btn.custom_minimum_size = Vector2(96, 54)
	boost_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	boost_btn.position = Vector2(-212, -190)
	boost_btn.add_theme_font_size_override("font_size", 18)
	boost_btn.modulate = Color(1, 1, 1, 0.55)
	boost_btn.button_down.connect(func() -> void: boost_held = true)
	boost_btn.button_up.connect(func() -> void: boost_held = false)
	hud.add_child(boost_btn)
	brake_btn = Button.new()
	brake_btn.text = "BRAKE"
	brake_btn.custom_minimum_size = Vector2(96, 54)
	brake_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	brake_btn.position = Vector2(-212, -128)
	brake_btn.add_theme_font_size_override("font_size", 18)
	brake_btn.modulate = Color(1, 1, 1, 0.55)
	brake_btn.button_down.connect(func() -> void: brake_held = true)
	brake_btn.button_up.connect(func() -> void: brake_held = false)
	hud.add_child(brake_btn)
	roll_btn = Button.new()
	roll_btn.text = "ROLL"
	roll_btn.custom_minimum_size = Vector2(96, 54)
	roll_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	roll_btn.position = Vector2(-212, -66)
	roll_btn.add_theme_font_size_override("font_size", 18)
	roll_btn.modulate = Color(1, 1, 1, 0.55)
	roll_btn.pressed.connect(func() -> void: try_roll())
	hud.add_child(roll_btn)
	flight_label = Label.new()
	flight_label.add_theme_font_size_override("font_size", 16)
	flight_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	flight_label.add_theme_constant_override("shadow_offset_x", 2)
	flight_label.add_theme_constant_override("shadow_offset_y", 2)
	flight_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	flight_label.position = Vector2(16, -40)
	flight_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(flight_label)
	cloud_overlay = ColorRect.new()
	cloud_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	cloud_overlay.color = Color(1,1,1,0)
	cloud_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(cloud_overlay)
	pullup_label = Label.new()
	pullup_label.text = "PULL UP"
	pullup_label.add_theme_font_size_override("font_size", 24)
	pullup_label.add_theme_color_override("font_color", Color.RED)
	pullup_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	pullup_label.add_theme_constant_override("shadow_offset_x",2)
	pullup_label.add_theme_constant_override("shadow_offset_y",2)
	pullup_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	pullup_label.position = Vector2(-55, -70)
	pullup_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pullup_label.visible = false
	hud.add_child(pullup_label)
	flare_btn = Button.new()
	flare_btn.text = "FLARES"
	flare_btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	flare_btn.position = Vector2(24, -150)
	flare_btn.size = Vector2(130, 54)
	flare_btn.modulate = Color(1, 1, 1, 0.6)
	flare_btn.pressed.connect(deploy_flares)
	hud.add_child(flare_btn)
	alert_label = Label.new()
	alert_label.text = "MISSILE ALERT"
	alert_label.add_theme_font_size_override("font_size", 40)
	alert_label.add_theme_color_override("font_color", Color(1, 0.1, 0.1))
	alert_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	alert_label.position = Vector2(-150, 64)
	alert_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	alert_label.visible = false
	hud.add_child(alert_label)
	stall_label = Label.new()
	stall_label.text = "STALL"
	stall_label.add_theme_font_size_override("font_size", 34)
	stall_label.add_theme_color_override("font_color", Color(1, 0.2, 0.2))
	stall_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	stall_label.position = Vector2(-60, 120)
	stall_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stall_label.visible = false
	hud.add_child(stall_label)
	for n in ["main", "stages", "hangar", "weapons", "result", "pause"]:
		make_screen(n)
	hud.visible = false

func show_screen(name: String) -> void:
	for key in screens:
		screens[key].visible = key == name
	if name == "":
		return
	match name:
		"main": build_main_menu()
		"stages": build_stage_select()
		"hangar": build_hangar()
		"weapons": build_weapons()
		"pause": build_pause()

func build_main_menu() -> void:
	var v: VBoxContainer = screen_boxes["main"]
	clear_box(v)
	v.add_child(make_title("SKY WAR 3D", 76))
	menu_coins_label = make_title("Coins: %d    Best Survival: %d" % [coins, best_survival], 30)
	menu_coins_label.add_theme_color_override("font_color", Color(1, 0.85, 0.25))
	v.add_child(menu_coins_label)
	var b1 := make_button("CAMPAIGN  -  STAGES")
	b1.pressed.connect(func() -> void: show_screen("stages"))
	v.add_child(b1)
	var b2 := make_button("SURVIVAL MODE")
	b2.pressed.connect(func() -> void: start_run("survival", 1))
	v.add_child(b2)
	var b3 := make_button("HANGAR  -  PLANES & HELI")
	b3.pressed.connect(func() -> void: show_screen("hangar"))
	v.add_child(b3)
	var b4 := make_button("WEAPONS & EQUIPMENT")
	b4.pressed.connect(func() -> void: show_screen("weapons"))
	v.add_child(b4)
	var p: Dictionary = PLANES[selected_plane]
	v.add_child(make_title("Flying: %s" % p.name, 26))

func build_stage_select() -> void:
	var v: VBoxContainer = screen_boxes["stages"]
	clear_box(v)
	v.add_child(make_title("SELECT STAGE", 54))
	v.add_child(make_title("Every 3rd stage is a BOSS stage", 26))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	for n in range(1, TOTAL_STAGES + 1):
		var locked := n > unlocked_stage
		var label := "%d" % n
		if n % 3 == 0:
			label += " BOSS"
		if locked:
			label += " LOCK"
		var b := make_button(label, 26)
		b.custom_minimum_size = Vector2(170, 62)
		b.disabled = locked
		var stage_num := n
		b.pressed.connect(func() -> void: start_run("campaign", stage_num))
		grid.add_child(b)
	var back := make_button("BACK")
	back.pressed.connect(func() -> void: show_screen("main"))
	v.add_child(back)

func build_hangar() -> void:
	var v: VBoxContainer = screen_boxes["hangar"]
	clear_box(v)
	v.add_child(make_title("HANGAR", 54))
	v.add_child(make_title("Coins: %d" % coins, 30))
	for i in PLANES.size():
		var p: Dictionary = PLANES[i]
		var status := ""
		if i == selected_plane:
			status = "  [SELECTED]"
		elif owned_planes[i]:
			status = "  [OWNED - tap to fly]"
		else:
			status = "  [%d coins]" % int(p.price)
		var b := make_button("%s - %s%s" % [p.name, p.desc, status], 25)
		b.custom_minimum_size = Vector2(760, 56)
		var idx := i
		b.pressed.connect(func() -> void: choose_plane(idx))
		v.add_child(b)
	var back := make_button("BACK")
	back.pressed.connect(func() -> void: show_screen("main"))
	v.add_child(back)

func choose_plane(idx: int) -> void:
	if owned_planes[idx]:
		selected_plane = idx
	elif coins >= int(PLANES[idx].price):
		coins -= int(PLANES[idx].price)
		owned_planes[idx] = true
		selected_plane = idx
		snd_coin.play()
	else:
		return
	save_game()
	build_player()
	build_hangar()

func upgrade_cost(level: int, base: int) -> int:
	return base * (level + 1)

func build_weapons() -> void:
	var v: VBoxContainer = screen_boxes["weapons"]
	clear_box(v)
	v.add_child(make_title("WEAPONS & EQUIPMENT", 48))
	v.add_child(make_title("Coins: %d" % coins, 30))
	var rows := [
		["GUNS", gun_level, 4, 150, "More barrels + damage"],
		["MISSILES", missile_level, 3, 200, "Homing missiles per volley"],
		["ARMOR", armor_level, 4, 120, "+25 hull each level"],
		["ENGINE", engine_level, 3, 120, "Faster maneuvering"],
		["SHIELD", shield_level, 3, 180, "Regenerating energy shield"],
	]
	for r in rows:
		var lvl := int(r[1])
		var max_lvl := int(r[2])
		var cost := upgrade_cost(lvl, int(r[3]))
		var label := "%s  Lv %d/%d - %s" % [r[0], lvl, max_lvl, r[4]]
		if lvl >= max_lvl:
			label += "  [MAX]"
		else:
			label += "  [%d coins]" % cost
		var b := make_button(label, 25)
		b.custom_minimum_size = Vector2(800, 54)
		b.disabled = lvl >= max_lvl or coins < cost
		var key := String(r[0])
		b.pressed.connect(func() -> void: buy_upgrade(key))
		v.add_child(b)
	var back := make_button("BACK")
	back.pressed.connect(func() -> void: show_screen("main"))
	v.add_child(back)

func buy_upgrade(key: String) -> void:
	match key:
		"GUNS":
			if gun_level < 4 and coins >= upgrade_cost(gun_level, 150):
				coins -= upgrade_cost(gun_level, 150); gun_level += 1
		"MISSILES":
			if missile_level < 3 and coins >= upgrade_cost(missile_level, 200):
				coins -= upgrade_cost(missile_level, 200); missile_level += 1
		"ARMOR":
			if armor_level < 4 and coins >= upgrade_cost(armor_level, 120):
				coins -= upgrade_cost(armor_level, 120); armor_level += 1
		"ENGINE":
			if engine_level < 3 and coins >= upgrade_cost(engine_level, 120):
				coins -= upgrade_cost(engine_level, 120); engine_level += 1
		"SHIELD":
			if shield_level < 3 and coins >= upgrade_cost(shield_level, 180):
				coins -= upgrade_cost(shield_level, 180); shield_level += 1
	snd_coin.play()
	save_game()
	build_weapons()

func build_pause() -> void:
	var v: VBoxContainer = screen_boxes["pause"]
	clear_box(v)
	v.add_child(make_title("PAUSED", 54))
	var resume := make_button("RESUME")
	resume.pressed.connect(func() -> void:
		paused = false
		show_screen(""))
	v.add_child(resume)
	var quit := make_button("QUIT TO MENU")
	quit.pressed.connect(func() -> void: to_menu())
	v.add_child(quit)

func show_result(title: String, lines: String, primary_text: String, primary: Callable) -> void:
	var v: VBoxContainer = screen_boxes["result"]
	clear_box(v)
	v.add_child(make_title(title, 58))
	v.add_child(make_title(lines, 32))
	var b := make_button(primary_text)
	b.pressed.connect(primary)
	v.add_child(b)
	var menu := make_button("MAIN MENU")
	menu.pressed.connect(func() -> void: to_menu())
	v.add_child(menu)
	show_screen("result")

func show_center(text: String) -> void:
	center_label.text = text
	center_label.visible = text != ""

func update_hud() -> void:
	hud_score.text = "SCORE  %d" % score
	if mode == "campaign":
		hud_info.text = "STAGE %d   %d / %d" % [stage, mini(stage_kills, stage_target), stage_target]
	else:
		hud_info.text = "SURVIVAL   WAVE %d   KILLS %d" % [wave, kills]
	hud_coins.text = "Coins: %d" % coins
	hud_health.max_value = max_health
	hud_health.value = health
	var hp_fraction := clampf(hud_health.value / maxf(hud_health.max_value, 1.0), 0.0, 1.0)
	var hp_fill := hud_health.get_theme_stylebox("fill") as StyleBoxFlat
	if hp_fill != null:
		hp_fill.bg_color = Color(0.92, 0.1, 0.06).lerp(Color(0.15, 0.9, 0.25), hp_fraction)
	hud_shield.visible = shield_max > 0
	hud_shield.max_value = maxf(shield_max, 1.0)
	hud_shield.value = shield_hp

# ---------- Game flow ----------
func clear_entities() -> void:
	for e in enemies:
		e.node.queue_free()
	for w in wrecks:
		w.node.queue_free()
	for b in bullets + enemy_bullets + missiles + powerups:
		b.node.queue_free()
	enemies.clear(); bullets.clear(); enemy_bullets.clear(); missiles.clear(); powerups.clear()
	wrecks.clear()
	for m in enemy_missiles:
		m.node.queue_free()
	for f in flares:
		f.node.queue_free()
	enemy_missiles.clear()
	flares.clear()
	flare_cooldown = 0.0
	alert_label.visible = false
	boss = {}
	boss_bar.visible = false

func deploy_flares() -> void:
	if flare_cooldown > 0.0 or not playing:
		return
	flare_cooldown = 4.0
	for i in range(6):
		var flare_node := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.18
		mesh.height = 0.36
		flare_node.mesh = mesh
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = Color(1, 0.35, 0.03)
		fmat.emission_enabled = true
		fmat.emission = Color(1, 0.2, 0.01)
		fmat.emission_energy_multiplier = 4.0
		flare_node.material_override = fmat
		add_child(flare_node)
		flare_node.position = player.position + Vector3(randf_range(-1.2, 1.2), randf_range(-0.7, 0.7), randf_range(-1.0, 1.0))
		var vel := Vector3(randf_range(-9, 9), randf_range(-5, -2), randf_range(12, 20))
		flares.append({"node": flare_node, "vel": vel, "ttl": 2.2})
		add_trail(flare_node, Vector3.ZERO, Color(1, 0.3, 0.03, 0.7), 8, 2.0, 0.3)

func hide_combat_fx() -> void:
	if is_instance_valid(lock_ring): lock_ring.visible = false
	if is_instance_valid(lead_label): lead_label.visible = false
	if is_instance_valid(pullup_label): pullup_label.visible = false
	if is_instance_valid(stall_label): stall_label.visible = false
	if is_instance_valid(alert_label): alert_label.visible = false
	if is_instance_valid(cloud_overlay): cloud_overlay.color.a = 0.0
	if is_instance_valid(speed_lines): speed_lines.emitting = false
	if is_instance_valid(damage_smoke): damage_smoke.emitting = false
	lock_target = {}
	lock_progress = 0.0
	boost_held = false
	brake_held = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if playing and not game_over and not paused:
			paused = true
			show_screen("pause")
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if playing and not game_over:
			if paused:
				paused = false
				show_screen("")
			else:
				paused = true
				show_screen("pause")
		else:
			var main_screen = screens.get("main")
			if main_screen == null or not main_screen.visible:
				to_menu()

func to_menu() -> void:
	if mode == "survival" and score > best_survival: best_survival = score
	save_game()
	playing = false
	paused = false
	game_over = false
	mode = "menu"
	clear_entities()
	hide_combat_fx()
	build_player()
	player.visible = true
	player.position = Vector3.ZERO
	player.rotation = Vector3.ZERO
	hud.visible = false
	apply_palette(1)
	show_center("")
	show_screen("main")

func start_run(run_mode: String, stage_num: int) -> void:
	mode = run_mode
	stage = stage_num
	clear_entities()
	build_player()
	var p: Dictionary = PLANES[selected_plane]
	max_health = float(p.hp) + armor_level * 25.0
	health = max_health
	shield_max = shield_level * 22.0
	shield_hp = shield_max
	score = 0
	kills = 0
	wave = 1
	stage_kills = 0
	boss_spawned = false
	stage_target = 8 + stage * 2
	rapid_timer = 0.0
	playing = true
	paused = false
	game_over = false
	player.visible = true
	player.position = Vector3.ZERO
	target_pos = Vector2.ZERO
	player.rotation = Vector3.ZERO
	lock_target = {}
	lock_progress = 0.0
	was_locked = false
	wind = Vector2.ZERO
	wind_target = Vector2.ZERO
	wind_timer = randf_range(6.0,11.0)
	in_cloud = false
	crash_cooldown = 0.0
	was_fast = false
	if cloud_overlay:
		cloud_overlay.color.a = 0.0
	if speed_lines == null:
		speed_lines = GPUParticles3D.new()
		speed_lines.amount = 40
		speed_lines.lifetime = 0.35
		speed_lines.local_coords = false
		var sl_pm := ParticleProcessMaterial.new()
		sl_pm.direction = Vector3(0, 0, 1)
		sl_pm.spread = 4.0
		sl_pm.initial_velocity_min = 55.0
		sl_pm.initial_velocity_max = 70.0
		sl_pm.gravity = Vector3.ZERO
		sl_pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		sl_pm.emission_box_extents = Vector3(9, 5, 2)
		speed_lines.process_material = sl_pm
		var sl_mat := StandardMaterial3D.new()
		sl_mat.albedo_color = Color(1,1,1,0.35)
		sl_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var sl_mesh := QuadMesh.new()
		sl_mesh.size = Vector2(0.15, 1.8)
		sl_mesh.material = sl_mat
		speed_lines.draw_pass_1 = sl_mesh
		speed_lines.emitting = false
		add_child(speed_lines)
	if is_instance_valid(lock_ring):
		lock_ring.visible = false
	if is_instance_valid(lead_label):
		lead_label.visible = false
	spawn_timer = 0.6
	shoot_timer = 0.0
	missile_timer = 1.2
	player_vel = Vector2.ZERO
	airspeed = 34.0
	boost_held = false
	brake_held = false
	g_force = 1.0
	stalled = false
	bank_smooth = 0.0
	roll_timer = 0.0
	roll_dir = 1.0
	roll_angle = 0.0
	roll_cooldown = 0.0
	rolling = false
	if stall_label:
		stall_label.visible = false
	hud.visible = true
	show_screen("")
	apply_palette(stage if mode == "campaign" else 1)
	if mode == "campaign":
		show_center("STAGE %d%s" % [stage, "  -  BOSS STAGE" if stage % 3 == 0 else ""])
	else:
		show_center("SURVIVAL - HOW LONG CAN YOU LAST?")
	get_tree().create_timer(1.8).timeout.connect(func() -> void:
		if playing and not game_over: show_center(""))
	update_hud()

func try_roll() -> void:
	if playing and not paused and not game_over and roll_cooldown <= 0.0 and roll_timer <= 0.0:
		roll_dir = 1.0 if randf() < 0.5 else -1.0
		roll_timer = 0.65
		roll_cooldown = 1.6
		rolling = true

func difficulty() -> float:
	if mode == "campaign":
		return 1.0 + (stage - 1) * 0.22
	return 1.0 + (wave - 1) * 0.18

class EnemyMarker:
	extends Sprite3D

	func _init() -> void:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
		gradient.colors = PackedColorArray([
			Color(1.0, 0.16, 0.1, 1.0),
			Color(1.0, 0.04, 0.02, 0.85),
			Color(1.0, 0.0, 0.0, 0.0)
		])
		var soft_texture := GradientTexture2D.new()
		soft_texture.gradient = gradient
		soft_texture.width = 32
		soft_texture.height = 32
		soft_texture.fill = GradientTexture2D.FILL_RADIAL
		soft_texture.fill_from = Vector2(0.5, 0.5)
		soft_texture.fill_to = Vector2(0.5, 0.0)
		texture = soft_texture
		pixel_size = 0.04
		billboard = BaseMaterial3D.BILLBOARD_ENABLED
		no_depth_test = true
		shaded = false
		visible = false

	func _process(_delta: float) -> void:
		var parent := get_parent() as Node3D
		if parent == null:
			visible = false
			return
		visible = parent.global_position.z < -55.0
		if not visible:
			return
		var camera := get_viewport().get_camera_3d()
		if camera == null:
			return
		var distance := global_position.distance_to(camera.global_position)
		scale = Vector3.ONE * clampf(distance * 0.018, 0.8, 4.5)


func spawn_enemy(is_boss := false) -> void:
	var diff := difficulty()
	var kind := "jet"
	var node: Node3D
	var hp := (3.0 + diff * 1.6)
	var speed := randf_range(30, 44) + diff * 3.0
	var radius := 3.4
	var reward := 100
	if is_boss:
		kind = "boss"
		var final_boss := mode == "campaign" and stage == TOTAL_STAGES
		node = make_model_aircraft("sci-fi-dropship", Color(0.72, 0.6, 0.62), 19.0 if final_boss else 15.0, false, false)
		hp = (150.0 if final_boss else 65.0) * diff
		speed = 24.0
		radius = 8.5
		reward = 1000 if final_boss else 500
	else:
		var roll := randf()
		var drone_chance := 0.22 if diff > 1.15 else 0.0
		var bomber_chance := 0.14 if diff > 1.5 else 0.0
		var heli_chance := 0.16 if diff > 1.3 else 0.0
		if roll < drone_chance:
			kind = "drone"
			node = make_model_aircraft("vtol-fixed-wing-drone", Color.WHITE, 4.2, true, false)
			hp = 1.5
			speed = randf_range(52, 66)
			radius = 2.2
			reward = 60
		elif roll < drone_chance + bomber_chance:
			kind = "bomber"
			node = make_model_aircraft("sci-fi-dropship", Color(0.95, 0.8, 0.7), 9.5, false, false)
			hp = 16.0 * diff
			speed = 21.0
			radius = 5.6
			reward = 250
		elif roll < drone_chance + bomber_chance + heli_chance:
			kind = "heli"
			node = make_model_aircraft("cartoon-toy-helicopter", Color(0.42, 0.45, 0.38), 5.2, true, false)
			var rotor := Node3D.new()
			rotor.position = Vector3(0, 1.65, 0)
			node.add_child(rotor)
			box(rotor, Vector3(5.0, 0.05, 0.18), Vector3.ZERO, mat(Color(0.08, 0.09, 0.1), 0.0, 0.5, 0.4))
			box(rotor, Vector3(0.18, 0.05, 5.0), Vector3.ZERO, mat(Color(0.08, 0.09, 0.1), 0.0, 0.5, 0.4))
			node.set_meta("rotor", rotor)
			hp = 9.0 * diff
			speed = 25.0
			radius = 4.2
			reward = 200
		else:
			node = make_model_aircraft("low-poly-fighter-jet", Color(1.0, 0.72, 0.68), 5.6, true, false)
	var x := 0.0 if is_boss else randf_range(-14, 14)
	var y := randf_range(-3, 8)
	node.position = Vector3(x, y, -170)
	if kind == "jet" or kind == "drone" or kind == "heli":
		node.scale *= 1.15
	node.set_meta("base_scale", node.scale)
	var marker := EnemyMarker.new()
	marker.position = Vector3(0.0, 7.0 if is_boss else 3.2, 0.0)
	node.add_child(marker)
	add_child(node)
	var e := {
		"node": node, "kind": kind, "hp": hp, "max_hp": hp, "speed": speed,
		"phase": randf() * TAU, "shoot": randf_range(1.2, 2.6), "boss": is_boss,
		"base_x": x, "base_y": y, "radius": radius, "reward": reward,
	}
	enemies.append(e)
	if is_boss:
		boss = e
		boss_spawned = true
		boss_bar.visible = true
		boss_bar.value = 100
		show_center("BOSS INCOMING")
		get_tree().create_timer(1.6).timeout.connect(func() -> void:
			if playing and not game_over: show_center(""))

func explode(pos: Vector3, big := false) -> void:
	if effects.size() > 34 and not big:
		return
	var fireball := MeshInstance3D.new()
	var fire_mesh := SphereMesh.new()
	fire_mesh.radius = 1.0
	fire_mesh.height = 2.0
	fire_mesh.radial_segments = 16
	fire_mesh.rings = 8
	fireball.mesh = fire_mesh
	var fire_mat := StandardMaterial3D.new()
	fire_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire_mat.albedo_color = Color(1.0, 0.42, 0.04, 0.9)
	fire_mat.emission_enabled = true
	fire_mat.emission = Color(1.0, 0.24, 0.02)
	fire_mat.emission_energy_multiplier = 4.0
	fireball.material_override = fire_mat
	fireball.position = pos
	fireball.scale = Vector3.ONE * (1.2 if big else 0.7)
	add_child(fireball)
	var fire_tween := create_tween().set_parallel(true)
	fire_tween.tween_property(fireball, "scale", Vector3.ONE * (7.0 if big else 3.8), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fire_tween.tween_property(fire_mat, "albedo_color", Color(0.3, 0.015, 0.005, 0.0), 0.55)
	effects.append({"node": fireball, "ttl": 0.6})
	var p := GPUParticles3D.new()
	p.amount = 70 if big else 34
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
	var spark_gradient := Gradient.new()
	spark_gradient.colors = PackedColorArray([Color(1.0, 0.72, 0.18, 1.0), Color(1.0, 0.3, 0.035, 0.9), Color(0.22, 0.008, 0.002, 0.0)])
	var spark_ramp := GradientTexture1D.new()
	spark_ramp.gradient = spark_gradient
	pm.color_ramp = spark_ramp
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.55, 0.55)
	var spark_mat := mat(Color.WHITE, 2.8)
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_mat.albedo_texture = _trail_soft_texture()
	spark_mat.vertex_color_use_as_albedo = true
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = spark_mat
	p.draw_pass_1 = quad
	p.position = pos
	add_child(p)
	p.emitting = true
	effects.append({"node": p, "ttl": 1.4})
	var shock_ring := MeshInstance3D.new()
	var shock_torus := TorusMesh.new()
	shock_torus.inner_radius = 0.86
	shock_torus.outer_radius = 1.0
	shock_torus.rings = 24
	shock_torus.ring_segments = 8
	shock_ring.mesh = shock_torus
	var shock_mat := StandardMaterial3D.new()
	shock_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shock_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shock_mat.albedo_color = Color(1.0, 0.55, 0.16, 0.75)
	shock_mat.emission_enabled = true
	shock_mat.emission = Color(1.0, 0.25, 0.03)
	shock_mat.emission_energy_multiplier = 2.5
	shock_ring.material_override = shock_mat
	shock_ring.position = pos
	shock_ring.scale = Vector3.ONE * 0.3
	add_child(shock_ring)
	var shock_tween := create_tween().set_parallel(true)
	shock_tween.tween_property(shock_ring, "scale", Vector3.ONE * (14.0 if big else 8.0), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	shock_tween.tween_property(shock_mat, "albedo_color:a", 0.0, 0.55)
	effects.append({"node": shock_ring, "ttl": 0.6})
	if big:
		var flash := OmniLight3D.new()
		flash.light_color = Color(1.0, 0.6, 0.2)
		flash.light_energy = 16.0
		flash.omni_range = 42.0
		flash.position = pos
		add_child(flash)
		create_tween().tween_property(flash, "light_energy", 0.0, 0.32)
		effects.append({"node": flash, "ttl": 0.34})
	var smoke := GPUParticles3D.new()
	smoke.amount = 16 if big else 10
	smoke.lifetime = 2.0 if big else 1.6
	smoke.one_shot = true
	smoke.explosiveness = 0.9
	var sm := ParticleProcessMaterial.new()
	sm.direction = Vector3(0, 1, 0)
	sm.spread = 60.0
	sm.initial_velocity_min = 0.8
	sm.initial_velocity_max = 2.2
	sm.gravity = Vector3(0, 0.45, 0)
	sm.scale_min = 0.8
	sm.scale_max = 1.6
	sm.color = Color(0.12, 0.12, 0.12, 0.65)
	var smoke_gradient := Gradient.new()
	smoke_gradient.colors = PackedColorArray([Color(0.16, 0.16, 0.16, 0.65), Color(0.07, 0.07, 0.07, 0.0)])
	var smoke_ramp := GradientTexture1D.new()
	smoke_ramp.gradient = smoke_gradient
	sm.color_ramp = smoke_ramp
	smoke.process_material = sm
	var smoke_quad := QuadMesh.new()
	smoke_quad.size = Vector2(2.0, 2.0)
	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.albedo_texture = _trail_soft_texture()
	smoke_mat.albedo_color = Color.WHITE
	smoke_mat.vertex_color_use_as_albedo = true
	smoke_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_quad.material = smoke_mat
	smoke.draw_pass_1 = smoke_quad
	smoke.position = pos
	add_child(smoke)
	smoke.emitting = true
	effects.append({"node": smoke, "ttl": 2.2})
	var sparks := GPUParticles3D.new()
	sparks.amount = 14
	sparks.lifetime = 0.5
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	var spm := ParticleProcessMaterial.new()
	spm.direction = Vector3(0, 1, 0)
	spm.spread = 180.0
	spm.initial_velocity_min = 18.0
	spm.initial_velocity_max = 30.0
	spm.gravity = Vector3(0, -14, 0)
	spm.scale_min = 0.08
	spm.scale_max = 0.18
	spm.color = Color(1.0, 0.9, 0.5)
	sparks.process_material = spm
	var spquad := QuadMesh.new()
	spquad.size = Vector2(0.2, 0.2)
	var sp_mat := mat(Color(1.0, 0.9, 0.5), 3.0)
	sp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sp_mat.albedo_texture = _trail_soft_texture()
	spquad.material = sp_mat
	sparks.draw_pass_1 = spquad
	sparks.position = pos
	add_child(sparks)
	sparks.emitting = true
	effects.append({"node": sparks, "ttl": 0.8})
	snd_boom.play()

func enemy_aim_vel(from: Vector3, speed_z: float) -> Vector3:
	var t := clampf((0.0 - from.z) / speed_z, 0.15, 3.0)
	var target := player.position + Vector3(player_vel.x, player_vel.y, 0.0) * t
	var v := (target - from) / t
	v.z = speed_z
	v.y += 1.75 * t
	v.x = clampf(v.x, -32.0, 32.0) + randf_range(-3.0, 3.0)
	v.y = clampf(v.y, -32.0, 32.0) + randf_range(-3.0, 3.0)
	return v

func _make_bullet_proto(friendly: bool) -> Node3D:
	var node := Node3D.new()
	var color := Color(1.0, 0.85, 0.25) if friendly else Color(1.0, 0.2, 0.25)
	cylinder(node, 0.045, 0.045, 2.6, Vector3.ZERO, mat(color, 3.2), Vector3(deg_to_rad(90), 0, 0))
	sphere(node, 0.11, Vector3(0, 0, -1.15 if friendly else 1.15), mat(color, 3.2))
	_set_mesh_shadows(node, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	return node

func fire_bullet(from: Vector3, friendly: bool, vel := Vector3.ZERO) -> void:
	if friendly and bullet_proto_friendly == null:
		bullet_proto_friendly = _make_bullet_proto(true)
	if not friendly and bullet_proto_enemy == null:
		bullet_proto_enemy = _make_bullet_proto(false)
	var node := (bullet_proto_friendly if friendly else bullet_proto_enemy).duplicate() as Node3D
	node.position = from
	add_child(node)
	if vel == Vector3.ZERO:
		if friendly:
			vel = Vector3(player_vel.x + randf_range(-1.6, 1.6), player_vel.y + randf_range(-1.6, 1.6), -(150.0 + (airspeed - 34.0) * 0.5))
		else:
			vel = Vector3(0, 0, 62)
	(bullets if friendly else enemy_bullets).append({"node": node, "vel": vel})

func fire_missiles() -> void:
	if missile_level <= 0 or lock_progress < 1.0 or lock_target.is_empty() or not enemies.has(lock_target):
		return
	var targets: Array = [lock_target]
	while targets.size() < missile_level:
		var nearest: Dictionary = {}
		var nearest_dist := INF
		for e: Dictionary in enemies:
			if targets.has(e):
				continue
			var d: float = e.node.position.distance_squared_to(player.position)
			if d < nearest_dist:
				nearest_dist = d
				nearest = e
		if nearest.is_empty():
			break
		targets.append(nearest)
	for i in targets.size():
		var target: Dictionary = targets[i]
		var node := Node3D.new()
		cylinder(node, 0.16, 0.16, 1.9, Vector3.ZERO, mat(Color(0.92, 0.92, 0.95), 0, 0.4), Vector3(deg_to_rad(90), 0, 0))
		cylinder(node, 0.01, 0.16, 0.55, Vector3(0, 0, -1.2), mat(Color(1, 0.3, 0.1), 0.6), Vector3(deg_to_rad(-90), 0, 0))
		sphere(node, 0.3, Vector3(0, 0, 1.15), mat(Color(1, 0.6, 0.1), 3.5), Vector3(1, 1, 1.7))
		var side := 2.3 if i % 2 == 0 else -2.3
		node.position = player.position + Vector3(side, -0.4, 0.5)
		add_child(node)
		add_trail(node, Vector3(0, 0, 1.3), Color(0.75, 0.75, 0.78, 0.5), 16, 3.0, 0.42)
		missiles.append({"node": node, "vel": Vector3(side * 4.0, 2.0, -55), "target": target, "age": 0.0, "speed": 55.0})

func update_lock(delta: float) -> void:
	var best: Dictionary = {}
	var best_score := INF
	for e: Dictionary in enemies:
		var pos: Vector3 = e.node.position
		var dx: float = absf(pos.x - player.position.x)
		var dy: float = absf(pos.y - player.position.y)
		if pos.z < -170.0 or pos.z > -15.0 or dx >= 26.0 or dy >= 18.0:
			continue
		var score: float = dx + dy * 1.35
		if score < best_score:
			best_score = score
			best = e
	if not best.is_empty():
		if lock_target == best:
			lock_progress = minf(lock_progress + delta / 0.9, 1.0)
		else:
			lock_target = best
			lock_progress = 0.3
	else:
		lock_progress = maxf(lock_progress - delta * 1.8, 0.0)
		if lock_progress <= 0.0:
			lock_target = {}
	var locked := lock_progress >= 1.0 and not lock_target.is_empty() and enemies.has(lock_target)
	if locked and not was_locked:
		snd_coin.play()
	was_locked = locked
	lock_ring.visible = false
	lead_label.visible = false
	if lock_target.is_empty() or not enemies.has(lock_target):
		return
	var pos: Vector3 = lock_target.node.position
	lock_ring.visible = true
	lock_ring.position = pos
	lock_ring.look_at(camera.global_position, Vector3.UP)
	lock_ring.rotate_object_local(Vector3.RIGHT, PI / 2.0)
	lock_ring.scale = Vector3.ONE * float(lock_target.radius) * 1.4 * (1.0 + 0.12 * sin(time * 10.0))
	var color := Color(1.0, 1.0, 0.0, 0.85).lerp(Color(1.0, 0.08, 0.02, 0.85), lock_progress)
	lock_ring_mat.albedo_color = color
	lock_ring_mat.emission = Color(color.r, color.g, color.b)
	if locked:
		var predicted: Vector3 = pos + Vector3(0, 0, float(lock_target.speed)) * (pos.distance_to(player.position) / 150.0)
		if not camera.is_position_behind(predicted):
			lead_label.position = camera.unproject_position(predicted) - Vector2(10, 22)
			lead_label.visible = true

func drop_powerup(pos: Vector3) -> void:
	var kinds := ["repair", "shield", "rapid", "coins"]
	var kind: String = kinds[randi() % kinds.size()]
	var colors := {"repair": Color(0.2, 1, 0.35), "shield": Color(0.25, 0.6, 1), "rapid": Color(1, 0.55, 0.1), "coins": Color(1, 0.85, 0.2)}
	var node := Node3D.new()
	sphere(node, 0.85, Vector3.ZERO, mat(colors[kind], 1.8))
	box(node, Vector3(1.9, 0.28, 0.28), Vector3.ZERO, mat(Color.WHITE, 1.2))
	box(node, Vector3(0.28, 1.9, 0.28), Vector3.ZERO, mat(Color.WHITE, 1.2))
	node.position = pos
	add_child(node)
	powerups.append({"node": node, "kind": kind})

func collect_powerup(kind: String) -> void:
	snd_coin.play()
	match kind:
		"repair":
			health = minf(max_health, health + 35.0)
			show_center("+ REPAIR")
		"shield":
			shield_max = maxf(shield_max, 30.0)
			shield_hp = shield_max
			show_center("SHIELD UP")
		"rapid":
			rapid_timer = 9.0
			show_center("RAPID FIRE")
		"coins":
			coins += 40
			show_center("+40 COINS")
	get_tree().create_timer(1.1).timeout.connect(func() -> void:
		if playing and not game_over: show_center(""))
	update_hud()

var dmg_overlay: ColorRect
var dmg_tween: Tween

func build_damage_overlay() -> void:
	if is_instance_valid(dmg_overlay):
		return
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	dmg_overlay = ColorRect.new()
	dmg_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	dmg_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dmg_overlay.color = Color(0.8, 0.0, 0.0, 0.0)
	layer.add_child(dmg_overlay)

func damage_player(amount: float) -> void:
	if game_over or not playing:
		return
	build_damage_overlay()
	dmg_overlay.color.a = 0.28
	if dmg_tween and dmg_tween.is_valid():
		dmg_tween.kill()
	dmg_tween = create_tween()
	dmg_tween.tween_property(dmg_overlay, "color:a", 0.0, 0.65)
	last_hit_time = time
	if shield_hp > 0:
		var absorbed := minf(shield_hp, amount)
		shield_hp -= absorbed
		amount -= absorbed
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
		hide_combat_fx()
		if mode == "survival" and score > best_survival:
			best_survival = score
		save_game()
		var retry_mode := mode
		var retry_stage := stage
		show_result("MISSION FAILED",
			"Score: %d    Kills: %d\nCoins: %d" % [score, kills, coins],
			"TRY AGAIN",
			func() -> void: start_run(retry_mode, retry_stage))

func stage_complete() -> void:
	if not playing: return
	playing = false
	hide_combat_fx()
	var bonus := 60 + stage * 25 + (200 if stage % 3 == 0 else 0)
	coins += bonus
	if stage >= unlocked_stage and stage < TOTAL_STAGES:
		unlocked_stage = stage + 1
	save_game()
	snd_coin.play()
	var next_stage := mini(stage + 1, TOTAL_STAGES)
	var finished_all := stage >= TOTAL_STAGES
	show_result("STAGE %d COMPLETE" % stage,
		"Score: %d    Kills: %d\nBonus: +%d coins%s" % [score, kills, bonus, "\nALL STAGES CLEARED" if finished_all else ""],
		"PLAY AGAIN" if finished_all else "NEXT STAGE",
		func() -> void: start_run("campaign", stage if finished_all else next_stage))

func hit_enemy(index: int, dmg: float) -> void:
	if not playing or index < 0 or index >= enemies.size():
		return
	var e: Dictionary = enemies[index]
	e.hp -= dmg
	if e.boss:
		boss_bar.value = clampf(e.hp / e.max_hp * 100.0, 0, 100)
	if e.hp > 0:
		if is_instance_valid(e.node):
			var base_scale: Vector3 = e.node.get_meta("base_scale", e.node.scale)
			var pulse: Tween = e.node.create_tween()
			pulse.tween_property(e.node, "scale", base_scale * 1.12, 0.055)
			pulse.tween_property(e.node, "scale", base_scale, 0.11)
		return
	explode(e.node.position, e.boss or e.kind == "bomber")
	score += int(e.reward)
	kills += 1
	coins += 15 if e.boss else 5
	if randf() < 0.16 and not e.boss:
		drop_powerup(e.node.position)
	var was_boss: bool = e.boss
	var spawn_wreck: bool = (not was_boss) and (randf() < 0.70)
	if spawn_wreck:
		for ch in e.node.get_children():
			if ch is EnemyMarker:
				ch.queue_free()
		var wvel: Vector3 = e.vel if e.has("vel") else Vector3(0.0, 0.0, e.speed)
		var wreck_dict: Dictionary = {
			"node": e.node,
			"vel": wvel,
			"spin": Vector3(randf_range(-2.2,2.2), randf_range(-2.2,2.2), randf_range(-2.2,2.2)),
			"splash": true,
			"ttl": 4.0
		}
		wrecks.append(wreck_dict)
		add_trail(e.node, Vector3.ZERO, Color(1.0, 0.45, 0.12, 0.7), 18, 3.0, 0.55)
		# spawn 3 small dark debris boxes
		for _d in range(3):
			var debris_node := Node3D.new()
			box(debris_node, Vector3(0.7, 0.25, 1.1), Vector3.ZERO, mat(Color(0.18, 0.16, 0.15), 0.0, 0.3, 0.8))
			debris_node.position = e.node.position
			add_child(debris_node)
			var dvel: Vector3 = wvel + Vector3(randf_range(-4,4), randf_range(-5,5), randf_range(-3,3))
			var debris_dict: Dictionary = {
				"node": debris_node,
				"vel": dvel,
				"spin": Vector3(randf_range(-5,5), randf_range(-5,5), randf_range(-5,5)),
				"ttl": 2.2
			}
			wrecks.append(debris_dict)
	else:
		e.node.queue_free()
	enemies.remove_at(index)
	if was_boss:
		boss = {}
		boss_bar.visible = false
		health = minf(max_health, health + 35.0)
		if mode == "campaign":
			stage_complete()
			return
		show_center("BOSS DESTROYED")
		get_tree().create_timer(1.5).timeout.connect(func() -> void:
			if playing and not game_over: show_center(""))
		boss_spawned = false
		if mode == "survival":
			if kills % 12 == 0:
				wave += 1
				apply_palette(wave)
				show_center("WAVE %d" % wave)
				get_tree().create_timer(1.4).timeout.connect(func() -> void:
					if playing and not game_over: show_center(""))
			if kills % 30 == 0 and boss.is_empty():
				spawn_enemy(true)
	elif mode == "campaign":
		stage_kills += 1
		if stage_kills >= stage_target:
			if stage % 3 == 0 and not boss_spawned:
				spawn_enemy(true)
			elif stage % 3 != 0:
				stage_complete()
				return
	elif mode == "survival":
		if kills % 12 == 0:
			wave += 1
			apply_palette(wave)
			show_center("WAVE %d" % wave)
			get_tree().create_timer(1.4).timeout.connect(func() -> void:
				if playing and not game_over: show_center(""))
		if kills % 30 == 0 and boss.is_empty():
			spawn_enemy(true)
	update_hud()

func update_world_physics(delta: float) -> void:
	# Wind update
	wind_timer -= delta
	if wind_timer <= 0.0:
		wind_timer = randf_range(6.0, 11.0)
		wind_target = Vector2(randf_range(-3.5,3.5), randf_range(-1.0,1.0))
	wind = wind.lerp(wind_target, delta * 0.25)
	player_vel += wind * delta * 0.55

	# Cloud proximity / turbulence
	in_cloud = false
	var pp := player.position
	for c in clouds:
		if pp.distance_to(c.position) < 9.0:
			in_cloud = true
			break
	if in_cloud:
		shake = maxf(shake, 0.22)
		airspeed = lerpf(airspeed, 26.0, delta * 1.4)
		lock_progress = maxf(lock_progress - delta * 1.6, 0.0)
		if lock_progress < 0.4:
			lock_target = {}
	cloud_overlay.color.a = lerpf(cloud_overlay.color.a, 0.55 if in_cloud else 0.0, delta * 3.0)

	# Pullup warning
	pullup_label.visible = player.position.y < -7.2

	# Ground / island collision + cushion
	crash_cooldown = maxf(crash_cooldown - delta, 0.0)
	var hit_ground := false
	for isl in islands:
		var dx: float = player.position.x - isl.position.x
		var dz: float = player.position.z - isl.position.z
		if absf(dx) < 8.0 and dz > -6.0 and dz < 6.0 and player.position.y < -6.5:
			hit_ground = true
			break
	if hit_ground and crash_cooldown <= 0.0:
		crash_cooldown = 1.5
		damage_player(30)
		player_vel.y = absf(player_vel.y) * 0.5
		shake = 1.0
	if player.position.y < -5.5 and not stalled:
		player_vel.y += 6.0 * delta

	# Altitude ceiling thin air bleed
	if player.position.y > 9.5:
		airspeed = lerpf(airspeed, 24.0, delta * 0.8)
		shake = maxf(shake, 0.08)

	# Speed lines
	if speed_lines:
		speed_lines.global_position = player.position
		speed_lines.emitting = airspeed > 46.0

	# Sonic ring crossing 52 upward
	if airspeed > 52.0 and not was_fast:
		was_fast = true
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.6
		tm.outer_radius = 0.9
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1,1,1,0.7)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tm.material = mat
		ring.mesh = tm
		add_child(ring)
		ring.global_position = player.position
		var tw := create_tween()
		tw.tween_property(ring, "scale", Vector3(9,9,9), 0.6)
		tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.6)
		effects.append({"node": ring, "ttl": 0.6})
	elif airspeed < 48.0:
		was_fast = false

func _unhandled_input(event: InputEvent) -> void:
	if not playing or paused:
		return
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		dragging = event.pressed
	elif event is InputEventScreenDrag:
		var vp := get_viewport().get_visible_rect().size
		target_pos.x = clampf(target_pos.x + event.relative.x / vp.x * 34.0, -15.0, 15.0)
		target_pos.y = clampf(target_pos.y - event.relative.y / vp.y * 22.0, -9.0, 9.0)
	elif event is InputEventMouseButton:
		dragging = event.pressed
	elif event is InputEventMouseMotion and dragging:
		var vp := get_viewport().get_visible_rect().size
		target_pos.x = clampf(target_pos.x + event.relative.x / vp.x * 34.0, -15.0, 15.0)
		target_pos.y = clampf(target_pos.y - event.relative.y / vp.y * 22.0, -9.0, 9.0)


func _set_quality_level(level: int) -> void:
	quality_level = clampi(level, 0, 2)
	get_viewport().scaling_3d_scale = QUALITY_SCALES[quality_level]
	if env_ref:
		env_ref.glow_enabled = quality_level == 0
	if sun:
		sun.shadow_enabled = quality_level < 2
	quality_cooldown = 3.0
	quality_high_fps_time = 0.0

func _set_mesh_shadows(node: Node, setting: GeometryInstance3D.ShadowCastingSetting) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = setting
	for child in node.get_children():
		_set_mesh_shadows(child, setting)

func _apply_aircraft_lod(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		mesh_instance.visibility_range_end = 420.0
		mesh_instance.visibility_range_end_margin = 40.0
		mesh_instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for child in node.get_children():
		_apply_aircraft_lod(child)

func _process(delta: float) -> void:
	quality_cooldown = maxf(quality_cooldown - delta, 0.0)
	quality_frame_time += delta
	quality_frame_count += 1
	fps_update_time += delta
	if fps_update_time >= 0.5:
		fps_update_time = fmod(fps_update_time, 0.5)
		if fps_label:
			fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	if quality_frame_count >= 60:
		var sample_time := quality_frame_time
		var average_fps := float(quality_frame_count) / maxf(sample_time, 0.0001)
		quality_frame_time = 0.0
		quality_frame_count = 0
		if average_fps < 45.0:
			quality_high_fps_time = 0.0
			if quality_level < 2 and quality_cooldown <= 0.0:
				_set_quality_level(quality_level + 1)
		elif average_fps > 57.0:
			quality_high_fps_time += sample_time
			if quality_level > 0 and quality_high_fps_time >= QUALITY_HIGH_FPS_HOLD and quality_cooldown <= 0.0:
				_set_quality_level(quality_level - 1)
		else:
			quality_high_fps_time = 0.0
	delta = minf(delta, 0.05)
	if paused:
		return
	time += delta
	stream_speed = airspeed if playing else 34.0
	for c in clouds:
		c.position.z += delta * stream_speed
		c.position.x += wind.x * delta * 0.8
		if c.position.z > 35:
			c.position.z = -420
			c.position.x = randf_range(-80, 80)
			c.position.y = randf_range(6, 26)
	for isl in islands:
		isl.position.z += delta * stream_speed
		if isl.position.z > 45:
			isl.position.z = -420
			isl.position.x = randf_range(-90, 90)
			if absf(isl.position.x) < 22:
				isl.position.x += signf(isl.position.x + 0.1) * 30
	for i in range(effects.size() - 1, -1, -1):
		effects[i].ttl -= delta
		if effects[i].ttl <= 0:
			if is_instance_valid(effects[i].node):
				effects[i].node.queue_free()
			effects.remove_at(i)
	if player_rotor:
		player_rotor.rotation.y += delta * 28.0
		var tail = player.get_meta("tail_rotor") if player.has_meta("tail_rotor") else null
		if tail:
			tail.rotation.x += delta * 35.0

	if not playing:
		player.position.y = sin(time * 1.4) * 0.35
		player.rotation.y = sin(time * 0.35) * 0.45
		player.rotation.z = sin(time * 0.9) * 0.06
		camera.position = Vector3(sin(time * 0.22) * 3.0, 3.4, 13.5)
		camera.look_at(Vector3(0, 0.3, -20))
		return

	var p: Dictionary = PLANES[selected_plane]
	var is_heli: bool = p.heli
	var speed_stat := float(p.speed)
	var max_vel := 24.0 * speed_stat * (1.0 + engine_level * 0.12)
	if is_heli:
		max_vel = clampf(max_vel, 12.0, 42.0)
	var target_airspeed := 26.0 if is_heli else 34.0
	if is_heli:
		if boost_held:
			target_airspeed = 42.0
		elif brake_held:
			target_airspeed = 12.0
	elif boost_held and brake_held:
		target_airspeed = 34.0
	elif boost_held:
		target_airspeed = 58.0
	elif brake_held:
		target_airspeed = 22.0
	airspeed = move_toward(airspeed, target_airspeed, (14.0 if is_heli else 22.0) * delta)
	var high_g := boost_held and brake_held and not is_heli
	if high_g:
		airspeed = maxf(airspeed - 14.0 * delta, 12.0)
	var control := 1.0
	if not is_heli:
		if stalled:
			var recover_th := 22.0 if boost_held or target_pos.y < player.position.y - 1.0 else 26.0
			if airspeed > recover_th:
				stalled = false
		elif airspeed < 20.0:
			stalled = true
		if stalled:
			control = 0.6
			airspeed = maxf(airspeed - 4.0 * delta, 10.0)
			if target_pos.y < player.position.y:
				airspeed += 8.0 * delta
	if stall_label:
		stall_label.visible = stalled and fmod(time, 0.4) < 0.25
	var to_target_pos := target_pos - Vector2(player.position.x, player.position.y)
	var desired := (to_target_pos * 3.2).limit_length(max_vel)
	var turn_mult := 1.9 if high_g else 1.0
	var accel := (80.0 if is_heli else 90.0 * speed_stat) * (1.0 + engine_level * 0.12) * turn_mult * control
	if stalled:
		desired.y -= 9.0
	player_vel = player_vel.move_toward(desired, accel * delta)
	if roll_timer > 0.0:
		player_vel.x += roll_dir * 48.0 * delta
	player.position.x += player_vel.x * delta
	player.position.y += player_vel.y * delta
	if player.position.x < -16.0:
		player.position.x = -16.0
		player_vel.x = absf(player_vel.x) * 0.35
	elif player.position.x > 16.0:
		player.position.x = 16.0
		player_vel.x = -absf(player_vel.x) * 0.35
	if player.position.y < -8.0:
		player.position.y = -8.0
		var impact := -player_vel.y
		player_vel.y = absf(player_vel.y) * 0.35
		if impact > 6.0 and crash_cooldown <= 0.0:
			crash_cooldown = 1.5
			damage_player(30)
			shake = 1.0
	elif player.position.y > 10.0:
		player.position.y = 10.0
		player_vel.y = -absf(player_vel.y) * 0.35
	var lat_accel := (desired.x - player_vel.x) * 0.4
	var turn := player_vel.x * 0.008 + lat_accel * 0.006
	turn = signf(turn) * maxf(absf(turn) - 0.04, 0.0)
	var bank := -clampf(turn, -0.32, 0.32)
	if is_heli:
		bank = -clampf(turn, -0.26, 0.26)
	var k := 1.0 - exp(-6.0 * delta)
	bank_smooth = lerpf(bank_smooth, bank, k)
	var pitch := clampf(player_vel.y * 0.05, -0.35, 0.35)
	if stalled:
		pitch = lerpf(pitch, -0.45, delta * 3.0)
	elif is_heli and boost_held:
		pitch = lerpf(pitch, -0.28, delta * 4.0)
	player.rotation.x = lerpf(player.rotation.x, pitch, delta * 5.0)
	if roll_timer > 0.0:
		roll_timer = maxf(0.0, roll_timer - delta)
		roll_angle += roll_dir * TAU * delta / 0.65
		if roll_timer <= 0.0:
			roll_angle = 0.0
			rolling = false
	else:
		roll_angle = lerpf(roll_angle, 0.0, delta * 10.0)
	roll_cooldown = maxf(0.0, roll_cooldown - delta)
	player.rotation.z = bank_smooth + roll_angle
	var heading := atan2(-player_vel.x, maxf(airspeed, 1.0))
	var yaw_target := clampf(heading, -0.15, 0.15)
	player.rotation.y = lerp_angle(player.rotation.y, yaw_target, k)
	var pitch_rate := absf(pitch - player.rotation.x) / maxf(delta, 0.001)
	g_force = clampf(1.0 + absf(lat_accel) * 0.3 + pitch_rate * 0.5 + (4.0 if high_g else 0.0), 0.0, 7.0)

	shake = maxf(0.0, shake - delta * 2.2)
	if high_g:
		shake = maxf(shake, 0.35)
	elif airspeed > 48.0:
		shake = maxf(shake, (airspeed - 48.0) * 0.03)
	camera.position = Vector3(player.position.x + randf_range(-shake, shake) * 0.35,
		4.2 + player.position.y * 0.75 + randf_range(-shake, shake) * 0.35, 13.5)
	camera.look_at(Vector3(player.position.x, player.position.y * 0.88 + 0.4, -30))
	update_world_physics(delta)
	var fov_target := 68.0 + (airspeed - 34.0) * 0.35 + clampf(absf(bank_smooth) * 11.0, 0.0, 9.0)
	if high_g:
		fov_target -= 4.0
	camera.fov = lerpf(camera.fov, fov_target, delta * 4.0)
	if player.has_meta("flames"):
		var boost_amt := clampf((airspeed - 34.0) / 24.0, 0.0, 1.0)
		var pulse := (1.0 + sin(time * 40.0) * 0.18) * (1.0 + boost_amt * 0.9)
		for flame in player.get_meta("flames"):
			flame.scale = Vector3(1.0, pulse, 1.0)
	if flight_label:
		var w_arrow := "-"
		if wind.x > 0.15: w_arrow = ">"
		elif wind.x < -0.15: w_arrow = "<"
		flight_label.text = "SPD %d  ALT %d  G %.1f  WIND %s%d" % [int(airspeed), int((player.position.y + 14.0) * 18.0), g_force, w_arrow, int(absf(wind.x))]
	if damage_smoke == null:
		damage_smoke = GPUParticles3D.new()
		damage_smoke.amount = 24
		damage_smoke.lifetime = 0.9
		damage_smoke.local_coords = false
		var ppm := ParticleProcessMaterial.new()
		ppm.direction = Vector3(0, 0.4, 1)
		ppm.spread = 35.0
		ppm.initial_velocity_min = 4.0
		ppm.initial_velocity_max = 7.0
		ppm.gravity = Vector3(0, 1.5, 0)
		ppm.scale_min = 0.6
		ppm.scale_max = 1.3
		ppm.color = Color(0.25, 0.25, 0.25, 0.65)
		damage_smoke.process_material = ppm
		var pquad := QuadMesh.new()
		pquad.size = Vector2(0.9, 0.9)
		var pmat := StandardMaterial3D.new()
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.albedo_color = Color(0.25, 0.25, 0.25, 0.6)
		pmat.albedo_texture = _trail_soft_texture()
		pmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pquad.material = pmat
		damage_smoke.draw_pass_1 = pquad
		add_child(damage_smoke)
		damage_smoke.emitting = false
	damage_smoke.position = player.position + Vector3(0, 0.3, 1.5)
	damage_smoke.emitting = health < max_health * 0.35 and playing and not game_over

	rapid_timer = maxf(0.0, rapid_timer - delta)
	if shield_max > 0 and time - last_hit_time > 5.0 and shield_hp < shield_max:
		shield_hp = minf(shield_max, shield_hp + delta * 5.0)
		update_hud()

	# Guns by level: 1=dual, 2=dual stronger, 3=quad, 4=quad + center cannon
	shoot_timer -= delta
	if shoot_timer <= 0:
		var interval := 0.15 - gun_level * 0.012
		if rapid_timer > 0:
			interval *= 0.5
		shoot_timer = interval
		var offsets: Array = [-2.9, 2.9]
		if gun_level >= 3:
			offsets = [-3.4, -1.4, 1.4, 3.4]
		if gun_level >= 4:
			offsets.append(0.0)
		for off in offsets:
			var bv := Vector3(player_vel.x - float(off) * 150.0 / 90.0 + randf_range(-1.6, 1.6), player_vel.y + randf_range(-1.6, 1.6), -(150.0 + (airspeed - 34.0) * 0.5))
			fire_bullet(player.position + Vector3(off, -0.1, -0.6), true, bv)
		if muzzle_proto == null:
			muzzle_proto = Node3D.new()
			sphere(muzzle_proto, 0.42, Vector3.ZERO, mat(Color(1.0, 0.8, 0.3), 4.0), Vector3(1.6, 0.7, 1.0))
			_set_mesh_shadows(muzzle_proto, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		var flash_node := muzzle_proto.duplicate() as Node3D
		flash_node.position = player.position + Vector3(0, -0.1, -1.4)
		add_child(flash_node)
		effects.append({"node": flash_node, "ttl": 0.05})
		snd_shoot.play()
	update_lock(delta)
	missile_timer -= delta
	if missile_timer <= 0 and lock_progress >= 1.0 and not lock_target.is_empty() and enemies.has(lock_target):
		missile_timer = 3.4 - missile_level * 0.45
		fire_missiles()

	# Spawning
	spawn_timer -= delta
	var boss_stage_waiting := mode == "campaign" and stage % 3 == 0 and stage_kills >= stage_target
	if spawn_timer <= 0 and boss.is_empty() and not boss_stage_waiting:
		var base := 2.3 - difficulty() * 0.35
		spawn_timer = maxf(0.7, base)
		spawn_enemy(false)
		if difficulty() > 1.6 and randf() < 0.4:
			spawn_enemy(false)

	# Enemies
	for i in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[i]
		var n: Node3D = e.node
		if n.has_meta("rotor"):
			n.get_meta("rotor").rotation.y += delta * 26.0
		# Lazy init enemy physics state
		if not e.has("vel"):
			e.vel = Vector3(0.0, 0.0, e.speed)
			e.bank = 0.0
			e.evade_timer = 0.0
			e.evade_dir = 1.0
			if not e.boss:
				e.formation = Vector2(randf_range(-3.0, 3.0), randf_range(-1.5, 1.5))
			else:
				e.formation = Vector2.ZERO
		var e_accel: float = 30.0
		match e.kind:
			"drone": e_accel = 90.0
			"jet": e_accel = 55.0
			"heli": e_accel = 40.0
			"bomber": e_accel = 30.0
		if e.boss:
			e_accel = 35.0
		var desired_pos: Vector3
		if e.boss:
			var px: float = sin(time * 0.55) * 9.0
			var py: float = e.base_y + sin(time * 1.1) * 1.6
			var pz: float = n.position.z
			if pz < -62:
				pz += e.speed * delta
			desired_pos = Vector3(px + e.formation.x, py + e.formation.y, pz)
		elif e.kind == "heli":
			var pz: float = n.position.z
			if pz < -38:
				pz += e.speed * delta
			else:
				pz += delta * 3.0
			var px: float = e.base_x + sin(time * 0.9 + e.phase) * 5.0
			var py: float = e.base_y + sin(time * 1.6 + e.phase) * 0.8
			desired_pos = Vector3(px + e.formation.x, py + e.formation.y, pz)
		elif e.kind == "drone":
			var pz: float = n.position.z + e.speed * delta
			var px: float = e.base_x + sin(time * 3.2 + e.phase) * 4.5
			var py: float = e.base_y + cos(time * 2.6 + e.phase) * 1.6
			desired_pos = Vector3(px + e.formation.x, py + e.formation.y, pz)
		else:
			var pz: float = n.position.z + e.speed * delta
			var px: float = e.base_x + sin(time * 1.7 + e.phase) * 3.2
			var py: float = e.base_y + cos(time * 1.3 + e.phase) * 1.1
			desired_pos = Vector3(px + e.formation.x, py + e.formation.y, pz)
		# Evasion
		var evade_active: bool = false
		if (e == lock_target and lock_progress > 0.55) or (e.hp < e.max_hp * 0.35):
			e.evade_timer -= delta
			if e.evade_timer <= 0.0:
				e.evade_timer = randf_range(0.7, 1.4)
				e.evade_dir = sign(randf() - 0.5)
				if e.evade_dir == 0.0:
					e.evade_dir = 1.0
			evade_active = true
			var evade_amp: float = 5.0 if e.boss else 10.0
			desired_pos.x += e.evade_dir * evade_amp
			desired_pos.y += sin(time * 6.0 + e.phase) * 3.0
			e_accel *= 1.8
		# Separation from nearby enemies
		for j in range(enemies.size()):
			if j == i:
				continue
			var oe: Dictionary = enemies[j]
			var on: Node3D = oe.node
			var diff: Vector3 = n.position - on.position
			var sep_dist: float = diff.length()
			if sep_dist > 0.0 and sep_dist < 7.0:
				desired_pos += diff.normalized() * (7.0 - sep_dist) * 0.45
		# Steering velocity
		var desired_vel: Vector3 = (desired_pos - n.position) * 1.6
		var max_speed: float = e.speed * 1.25
		if desired_vel.length() > max_speed:
			desired_vel = desired_vel.normalized() * max_speed
		# Keep z forward progress for non-hover
		var is_hover: bool = (e.boss and n.position.z >= -62.0) or (e.kind == "heli" and n.position.z >= -38.0)
		if not is_hover:
			var min_z_vel: float = e.speed * 0.55
			if desired_vel.z < min_z_vel:
				desired_vel.z = min_z_vel
		e.vel = e.vel.move_toward(desired_vel, e_accel * delta)
		n.position += e.vel * delta
		# Banking + pitch
		var target_bank: float = clampf(-e.vel.x * 0.045, -0.95, 0.95)
		e.bank = lerpf(e.bank, target_bank, delta * 6.0)
		if evade_active:
			e.bank = clampf(e.bank + e.evade_dir * 0.22, -0.95, 0.95)
		n.rotation.z = e.bank
		var target_pitch: float = clampf(-e.vel.y * 0.03, -0.4, 0.4)
		n.rotation.x = lerpf(n.rotation.x, target_pitch, delta * 6.0)
		e.shoot -= delta
		if e.shoot <= 0 and n.position.z > -150 and n.position.z < -12 and e.kind != "drone":
			e.shoot = randf_range(1.4, 2.8) / difficulty()
			if e.boss:
				e.shoot *= 0.6
				var from_pos := n.position + Vector3(0, -0.5, 3)
				for spread in [-14.0, 0.0, 14.0]:
					fire_bullet(n.position + Vector3(spread * 0.18, -0.5, 3), false, enemy_aim_vel(from_pos, 62.0) + Vector3(spread, 0, 0))
			elif e.kind == "bomber":
				var from_pos := n.position + Vector3(0, -0.5, 3)
				for spread in [-9.0, 9.0]:
					fire_bullet(from_pos, false, enemy_aim_vel(from_pos, 58.0) + Vector3(spread, 0, 0))
			else:
				fire_bullet(n.position + Vector3(-2.5, 0, 2), false, enemy_aim_vel(n.position + Vector3(-2.5, 0, 2), 62.0))
				fire_bullet(n.position + Vector3(2.5, 0, 2), false, enemy_aim_vel(n.position + Vector3(2.5, 0, 2), 62.0))
		if not e.has("msl_timer"):
			e.msl_timer = randf_range(1.5, 3.5)
		if e.kind in ["boss", "bomber", "heli"] and n.position.z > -140 and n.position.z < -35:
			e.msl_timer = float(e.msl_timer) - delta
			if e.msl_timer <= 0.0:
				e.msl_timer = randf_range(3.5, 5.5) if e.boss else randf_range(5.0, 8.0)
				var missile_node := Node3D.new()
				add_child(missile_node)
				missile_node.position = n.position + Vector3(0, -0.4, 2)
				var missile_mat := StandardMaterial3D.new()
				missile_mat.albedo_color = Color(0.8, 0.06, 0.02)
				missile_mat.emission_enabled = true
				missile_mat.emission = Color(1, 0.12, 0.01)
				missile_mat.emission_energy_multiplier = 1.8
				var body := MeshInstance3D.new()
				var cylinder := CylinderMesh.new()
				cylinder.top_radius = 0.12
				cylinder.bottom_radius = 0.12
				cylinder.height = 1.2
				body.mesh = cylinder
				body.material_override = missile_mat
				body.rotation.x = PI * 0.5
				missile_node.add_child(body)
				var nose := MeshInstance3D.new()
				var nose_mesh := SphereMesh.new()
				nose_mesh.radius = 0.14
				nose_mesh.height = 0.28
				nose.mesh = nose_mesh
				nose.material_override = missile_mat
				nose.position.z = -0.65
				missile_node.add_child(nose)
				var launch_dir: Vector3 = (player.position - missile_node.position).normalized()
				enemy_missiles.append({
					"node": missile_node,
					"vel": launch_dir * 46.0,
					"speed": 46.0,
					"age": 0.0,
					"evaded": false,
					"decoy": Vector3.ZERO,
					"has_decoy": false
				})
				add_trail(missile_node, Vector3(0, 0, 0.6), Color(0.65, 0.25, 0.12, 0.6), 14, 3.0, 0.4)
		if n.position.z > 16:
			var was_boss: bool = e.boss
			n.queue_free()
			enemies.remove_at(i)
			if was_boss:
				boss = {}
				boss_bar.visible = false
			damage_player(12.0)
			continue
		if n.position.distance_to(player.position) < e.radius + 1.2:
			explode(n.position, e.boss)
			var was_boss2: bool = e.boss
			n.queue_free()
			enemies.remove_at(i)
			if was_boss2:
				boss = {}
				boss_bar.visible = false
			var coll_dmg: float = clampf((e.speed + airspeed) * 0.22, 10.0, 34.0)
			damage_player(coll_dmg)
			var push_dir: float = signf(player.position.x - n.position.x)
			player_vel.x += push_dir * 8.0

	# Friendly bullets
	var gun_damage := (0.8 + gun_level * 0.35) * float(p.damage)
	for i in range(bullets.size() - 1, -1, -1):
		var b: Dictionary = bullets[i]
		var prev_pos: Vector3 = b.node.position
		b.vel.y -= 3.5 * delta
		b.vel.x += wind.x * delta * 0.35
		b.node.position += b.vel * delta
		var dead: bool = b.node.position.z < -190
		if not dead:
			for j in range(enemies.size() - 1, -1, -1):
				if Geometry3D.get_closest_point_to_segment(enemies[j].node.position, prev_pos, b.node.position).distance_to(enemies[j].node.position) < enemies[j].radius:
					dead = true
					hit_enemy(j, gun_damage)
					break
		if dead:
			b.node.queue_free()
			bullets.remove_at(i)

	# Homing missiles
	for i in range(missiles.size() - 1, -1, -1):
		var m: Dictionary = missiles[i]
		m.age += delta
		m.speed = minf(m.speed + 90.0 * delta, 115.0)
		var target: Dictionary = m.target
		if target.is_empty() or not enemies.has(target):
			target = {}
			m.target = {}
		var dir: Vector3 = m.vel.normalized()
		if not target.is_empty():
			var dist: float = m.node.position.distance_to(target.node.position)
			var intercept: Vector3 = target.node.position + Vector3(0, 0, float(target.speed)) * (dist / m.speed)
			var desired_dir: Vector3 = (intercept - m.node.position).normalized()
			var angle: float = dir.angle_to(desired_dir)
			if angle > 0.001:
				dir = dir.slerp(desired_dir, clampf(2.6 * delta / angle, 0.0, 1.0))
		m.vel = dir * m.speed
		m.node.position += m.vel * delta
		m.node.look_at(m.node.position + m.vel, Vector3.UP)
		var detonated := false
		for j in enemies.size():
			if m.node.position.distance_to(enemies[j].node.position) < 5.0:
				explode(m.node.position)
				hit_enemy(j, (4.0 + missile_level * 2.0) * float(p.damage))
				m.node.queue_free()
				missiles.remove_at(i)
				detonated = true
				break
		if detonated:
			continue
		if m.age > 6.0 or m.node.position.z < -230.0:
			explode(m.node.position)
			m.node.queue_free()
			missiles.remove_at(i)

	# Enemy bullets
	# Wreck physics update
	for wi in range(wrecks.size() - 1, -1, -1):
		var w: Dictionary = wrecks[wi]
		var wn: Node3D = w.node
		w.vel.y -= 22.0 * delta
		var drag: float = pow(0.4, delta)
		w.vel *= drag
		wn.position += w.vel * delta
		wn.rotation += w.spin * delta
		w.ttl -= delta
		if wn.position.y <= -13.0:
			if w.get("splash", false):
				explode(wn.position, false)
			wn.queue_free()
			wrecks.remove_at(wi)
			continue
		if w.ttl <= 0.0:
			wn.queue_free()
			wrecks.remove_at(wi)
	for i in range(enemy_bullets.size() - 1, -1, -1):
		var b: Dictionary = enemy_bullets[i]
		var prev_pos: Vector3 = b.node.position
		b.vel.y -= 3.5 * delta
		b.node.position += b.vel * delta
		var dead: bool = b.node.position.z > 20
		if not dead and Geometry3D.get_closest_point_to_segment(player.position, prev_pos, b.node.position).distance_to(player.position) < 2.6:
			dead = true
			if not (rolling and randf() < 0.65):
				damage_player(7.0 * difficulty())
		if dead:
			b.node.queue_free()
			enemy_bullets.remove_at(i)

	# Enemy missiles can be distracted by flares or broken with a hard turn
	for i in range(enemy_missiles.size() - 1, -1, -1):
		var em: Dictionary = enemy_missiles[i]
		em.age = float(em.age) + delta
		em.speed = minf(float(em.speed) + 26.0 * delta, 78.0)
		if not em.evaded and em.node.position.distance_to(player.position) < 26.0 and (absf(player_vel.x) > 14.0 or rolling):
			em.evaded = true
		if not em.has_decoy:
			for flare in flares:
				if em.node.position.distance_to(flare.node.position) < 60.0:
					em.has_decoy = true
					em.decoy_flare = flare
					em.decoy = flare.node.position
					break
		if em.has_decoy and em.has("decoy_flare") and is_instance_valid(em.decoy_flare.node):
			em.decoy = em.decoy_flare.node.position
		var target_point: Vector3 = em.decoy if em.has_decoy else player.position
		var current_dir: Vector3 = em.vel.normalized()
		var desired_dir: Vector3 = (target_point - em.node.position).normalized()
		var turn_rate: float = 0.8 if em.evaded else 1.7
		var turn_angle: float = current_dir.angle_to(desired_dir)
		if turn_angle > 0.001:
			em.vel = current_dir.slerp(desired_dir, minf(1.0, turn_rate * delta / turn_angle)) * float(em.speed)
		em.node.position += em.vel * delta
		if em.node.position.distance_to(target_point) > 0.001:
			em.node.look_at(target_point, Vector3.UP)
		var missile_hit: bool = em.node.position.distance_to(target_point) < 3.2
		var missile_dead: bool = missile_hit or float(em.age) > 7.0 or em.node.position.z > 24.0
		if missile_dead:
			explode(em.node.position, false)
			if missile_hit and not em.has_decoy:
				damage_player(16.0 * difficulty())
			em.node.queue_free()
			enemy_missiles.remove_at(i)
	alert_label.visible = not enemy_missiles.is_empty() and fmod(time, 0.5) < 0.32

	flare_cooldown = maxf(0.0, flare_cooldown - delta)
	flare_btn.text = "FLARES" if flare_cooldown <= 0.0 else "FLARES %d" % int(ceil(flare_cooldown))
	flare_btn.modulate = Color(1, 1, 1, 0.85 if flare_cooldown <= 0.0 else 0.4)
	for i in range(flares.size() - 1, -1, -1):
		var flare: Dictionary = flares[i]
		flare.ttl = float(flare.ttl) - delta
		flare.vel.y -= 6.0 * delta
		flare.node.position += flare.vel * delta
		if flare.ttl <= 0.0:
			flare.node.queue_free()
			flares.remove_at(i)

	# Powerups drift toward the player plane
	for i in range(powerups.size() - 1, -1, -1):
		var pu: Dictionary = powerups[i]
		pu.node.position.z += delta * 30.0
		pu.node.rotation.y += delta * 3.0
		pu.node.rotation.x += delta * 1.6
		if pu.node.position.distance_to(player.position) < 4.0:
			collect_powerup(pu.kind)
			pu.node.queue_free()
			powerups.remove_at(i)
		elif pu.node.position.z > 18:
			pu.node.queue_free()
			powerups.remove_at(i)
