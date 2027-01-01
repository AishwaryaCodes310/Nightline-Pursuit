extends Node3D

const BikeScript = preload("res://scripts/player_bike.gd")
const TrafficScript = preload("res://scripts/traffic_car.gd")
const PoliceScript = preload("res://scripts/police_car.gd")

var bike: CharacterBody3D
var traffic_root: Node3D
var police_root: Node3D
var road_root: Node3D
var ui: CanvasLayer
var distance := 0.0
var police_spawned := false
var night_env: WorldEnvironment

func _ready() -> void:
    _setup_environment()
    _build_world()
    _spawn_bike()
    _spawn_traffic()
    _spawn_police()
    _build_ui()

func _process(delta: float) -> void:
    if bike:
        distance += maxf(bike.speed, 0.0) * delta
        $HUD/Panel/Speed.text = "%03d km/h" % int(bike.speed * 1.35)
        $HUD/Panel/Distance.text = "DIST  %05d m" % int(distance)
        $HUD/Panel/Gear.text = "GEAR  %s" % ("N" if bike.speed < 2.0 else str(clampi(int(bike.speed / 32.0) + 1, 1, 6)))
        if bike.speed > 18.0 and not police_spawned:
            police_spawned = true
            $HUD/Panel/Status.text = "POLICE ALERT  •  PURSUIT INCOMING"
            $HUD/Panel/Status.modulate = Color(1.0, 0.25, 0.2)
        if police_spawned:
            $HUD/Panel/Status.text = "PURSUIT ACTIVE  •  KEEP RIDING"
        else:
            $HUD/Panel/Status.text = "ROAD OPEN  •  W A S D TO RIDE"

func _setup_environment() -> void:
    night_env = WorldEnvironment.new()
    night_env.name = "WorldEnvironment"
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.008, 0.015, 0.045)
    sky_mat.sky_horizon_color = Color(0.035, 0.045, 0.075)
    sky_mat.ground_bottom_color = Color(0.006, 0.008, 0.014)
    sky_mat.ground_horizon_color = Color(0.025, 0.03, 0.045)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.24, 0.29, 0.42)
    env.ambient_light_energy = 0.45
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.glow_enabled = true
    env.glow_intensity = 0.35
    night_env.environment = env
    add_child(night_env)
    var moon := DirectionalLight3D.new()
    moon.rotation_degrees = Vector3(-48, -25, 0)
    moon.light_color = Color(0.42, 0.52, 0.8)
    moon.light_energy = 0.18
    add_child(moon)

func _build_world() -> void:
    road_root = Node3D.new()
    road_root.name = "RoadAndScenery"
    add_child(road_root)
    traffic_root = Node3D.new()
    traffic_root.name = "Traffic"
    add_child(traffic_root)
    police_root = Node3D.new()
    police_root.name = "Police"
    add_child(police_root)

    # Road surface and matching physics collider. The original road was only a mesh,
    # so CharacterBody3D had nothing to stand on and fell through it.
    var road_center := Vector3(0, -0.22, -4980)
    var road_size := Vector3(17, 0.4, 10000)
    _box(road_root, road_center, road_size, Color(0.055, 0.065, 0.078))
    var road_body := StaticBody3D.new()
    road_body.name = "RoadCollision"
    road_body.position = road_center
    var road_shape := CollisionShape3D.new()
    var road_box := BoxShape3D.new()
    road_box.size = road_size
    road_shape.shape = road_box
    road_body.add_child(road_shape)
    road_root.add_child(road_body)

    _box(road_root, Vector3(-8.55, -0.12, -4980), Vector3(0.28, 0.24, 10000), Color(0.85, 0.78, 0.52))
    _box(road_root, Vector3(8.55, -0.12, -4980), Vector3(0.28, 0.24, 10000), Color(0.85, 0.78, 0.52))
    for lane_x in [-2.85, 2.85]:
        for z in range(-285, 35, 12):
            _box(road_root, Vector3(lane_x, -0.005, z), Vector3(0.12, 0.025, 5.4), Color(0.72, 0.74, 0.77))
    _box(road_root, Vector3(-13.5, -0.35, -4980), Vector3(10, 0.25, 10000), Color(0.012, 0.025, 0.022))
    _box(road_root, Vector3(13.5, -0.35, -4980), Vector3(10, 0.25, 10000), Color(0.012, 0.025, 0.022))
    for z in range(-300, 25, 24):
        _lamp(float(z), -10.2)
        _lamp(float(z - 12), 10.2)
        _tree(float(z - 8), -18.0)
        _tree(float(z - 2), 18.0)
        _tree(float(z - 19), -23.0)
        _tree(float(z - 15), 23.0)

func _lamp(z: float, x: float) -> void:
    var pole := MeshInstance3D.new()
    var pm := CylinderMesh.new()
    pm.top_radius = 0.07
    pm.bottom_radius = 0.11
    pm.height = 6.0
    pole.mesh = pm
    pole.position = Vector3(x, 2.8, z)
    pole.material_override = _mat(Color(0.16, 0.18, 0.21), 0.7)
    road_root.add_child(pole)
    var arm := MeshInstance3D.new()
    var am := BoxMesh.new()
    am.size = Vector3(2.0, 0.09, 0.09)
    arm.mesh = am
    arm.position = Vector3(x + (1.0 if x < 0 else -1.0), 5.65, z)
    arm.material_override = pole.material_override
    road_root.add_child(arm)
    var bulb := OmniLight3D.new()
    bulb.position = Vector3(x + (2.0 if x < 0 else -2.0), 5.5, z)
    bulb.light_color = Color(1.0, 0.69, 0.38)
    bulb.light_energy = 1.5
    bulb.omni_range = 17.0
    bulb.omni_attenuation = 1.8
    road_root.add_child(bulb)

func _tree(z: float, x: float) -> void:
    var trunk := MeshInstance3D.new()
    var tm := CylinderMesh.new()
    tm.top_radius = 0.18
    tm.bottom_radius = 0.28
    tm.height = 2.4
    trunk.mesh = tm
    trunk.position = Vector3(x, 1.0, z)
    trunk.material_override = _mat(Color(0.12, 0.075, 0.045))
    road_root.add_child(trunk)
    var crown := MeshInstance3D.new()
    var cm := SphereMesh.new()
    cm.radius = 2.0
    cm.height = 4.4
    crown.mesh = cm
    crown.position = Vector3(x, 3.2, z)
    crown.material_override = _mat(Color(0.018, 0.075, 0.052), 0.0)
    road_root.add_child(crown)

func _spawn_bike() -> void:
    bike = CharacterBody3D.new()
    bike.name = "PlayerBike"
    bike.set_script(BikeScript)
    bike.position = Vector3(0, 0.0, 4)
    add_child(bike)

func _spawn_traffic() -> void:
    for i in range(8):
        var car := CharacterBody3D.new()
        car.set_script(TrafficScript)
        car.position = Vector3([-5.7, 5.7, -5.7, 5.7][i % 4], 0.65, -38.0 - i * 31.0)
        traffic_root.add_child(car)

func _spawn_police() -> void:
    var car := CharacterBody3D.new()
    car.name = "PolicePursuitUnit"
    car.set_script(PoliceScript)
    car.position = Vector3(0, 0.65, 34)
    police_root.add_child(car)

func _build_ui() -> void:
    ui = CanvasLayer.new()
    ui.name = "HUD"
    add_child(ui)
    var panel := PanelContainer.new()
    panel.name = "Panel"
    panel.position = Vector2(26, 22)
    panel.custom_minimum_size = Vector2(340, 136)
    ui.add_child(panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 5)
    panel.add_child(box)
    var title := Label.new()
    title.text = "N I G H T L I N E   /   PURSUIT"
    title.add_theme_font_size_override("font_size", 16)
    title.add_theme_color_override("font_color", Color(0.55, 0.82, 1.0))
    box.add_child(title)
    for n in ["Speed", "Gear", "Distance", "Status"]:
        var label := Label.new()
        label.name = n
        label.text = "..."
        label.add_theme_font_size_override("font_size", 17 if n != "Status" else 13)
        label.add_theme_color_override("font_color", Color(0.91, 0.94, 1.0))
        box.add_child(label)
    var help := Label.new()
    help.text = "WASD  RIDE     C  CAMERA     ESC  MOUSE"
    help.position = Vector2(28, 674)
    help.add_theme_font_size_override("font_size", 13)
    help.add_theme_color_override("font_color", Color(0.7, 0.76, 0.85))
    ui.add_child(help)

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> void:
    var m := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    m.mesh = mesh
    m.position = pos
    m.material_override = _mat(color)
    parent.add_child(m)

func _mat(color: Color, metallic: float = 0.15) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.metallic = metallic
    m.roughness = 0.72
    return m
