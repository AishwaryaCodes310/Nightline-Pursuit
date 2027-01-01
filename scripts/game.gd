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
const LANE_CENTERS := [-16.0, -12.5, -9.0, -5.5, -2.0, 2.0, 5.5, 9.0, 12.5, 16.0]

func _ready() -> void:
    randomize()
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
        if bike.speed > 18.0:
            police_spawned = true
        $HUD/Panel/Status.text = "PURSUIT ACTIVE" if police_spawned else "ROAD OPEN  •  W/S ACCEL/BRAKE"

func _setup_environment() -> void:
    night_env = WorldEnvironment.new()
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
    env.ambient_light_color = Color(0.42, 0.48, 0.62)
    env.ambient_light_energy = 1.45
    env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.glow_enabled = true
    env.glow_intensity = 0.4
    night_env.environment = env
    add_child(night_env)
    var moon := DirectionalLight3D.new()
    moon.rotation_degrees = Vector3(-48, -25, 0)
    moon.light_color = Color(0.42, 0.52, 0.8)
    moon.light_energy = 0.22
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

    var road_center := Vector3(0, -0.22, -4980)
    var road_size := Vector3(38, 0.4, 10000)
    _box(road_root, road_center, road_size, Color(0.055, 0.065, 0.078))
    var road_body := StaticBody3D.new()
    road_body.position = road_center
    var road_shape := CollisionShape3D.new()
    var road_box := BoxShape3D.new()
    road_box.size = road_size
    road_shape.shape = road_box
    road_body.add_child(road_shape)
    road_root.add_child(road_body)

    # Ten lanes total: five lanes in each direction, separated by a raised median.
    _box(road_root, Vector3(0, 0.12, -4980), Vector3(1.35, 0.72, 10000), Color(0.24, 0.27, 0.3))
    _box(road_root, Vector3(-0.76, 0.53, -4980), Vector3(0.12, 0.12, 10000), Color(0.95, 0.82, 0.48))
    _box(road_root, Vector3(0.76, 0.53, -4980), Vector3(0.12, 0.12, 10000), Color(0.95, 0.82, 0.48))
    for z in range(-9990, 25, 12):
        for lane_x in [-14.25, -10.75, -7.25, -3.75, 3.75, 7.25, 10.75, 14.25]:
            _box(road_root, Vector3(lane_x, -0.005, float(z)), Vector3(0.13, 0.025, 5.4), Color(0.82, 0.85, 0.92))
    # Continuous solid outer shoulder lines, beyond the outside lanes.
    _box(road_root, Vector3(-18.75, 0.025, -4980), Vector3(0.16, 0.045, 10000), Color(0.96, 0.91, 0.76))
    _box(road_root, Vector3(18.75, 0.025, -4980), Vector3(0.16, 0.045, 10000), Color(0.96, 0.91, 0.76))

    # Half the previous lamp density: outer lamps every 96 m; median double-ended lamps every 48 m.
    for z in range(-9990, 25, 96):
        _lamp(float(z), -20.0)
        _lamp(float(z - 48), 20.0)
    for z in range(-9990, 25, 48):
        _median_lamp(float(z))
    for z in range(-9990, 25, 24):
        _tree(float(z - 8), -25.0)
        _tree(float(z - 2), 25.0)
        _tree(float(z - 19), -29.0)
        _tree(float(z - 15), 29.0)

func _median_lamp(z: float) -> void:
    var pole := MeshInstance3D.new()
    var pm := CylinderMesh.new()
    pm.top_radius = 0.10
    pm.bottom_radius = 0.16
    pm.height = 7.8
    pole.mesh = pm
    pole.position = Vector3(0.0, 3.7, z)
    pole.material_override = _mat(Color(0.24, 0.27, 0.32), 0.55)
    road_root.add_child(pole)

    var arm := MeshInstance3D.new()
    var am := BoxMesh.new()
    am.size = Vector3(10.8, 0.16, 0.16)
    arm.mesh = am
    arm.position = Vector3(0.0, 7.45, z)
    arm.material_override = pole.material_override
    road_root.add_child(arm)

    for side in [-1.0, 1.0]:
        var fixture := MeshInstance3D.new()
        var fm := BoxMesh.new()
        fm.size = Vector3(1.45, 0.18, 0.58)
        fixture.mesh = fm
        fixture.position = Vector3(side * 4.8, 7.30, z)
        var glow := StandardMaterial3D.new()
        glow.albedo_color = Color(1.0, 0.83, 0.62)
        glow.emission_enabled = true
        glow.emission = Color(1.0, 0.68, 0.38)
        glow.emission_energy_multiplier = 2.8
        fixture.material_override = glow
        road_root.add_child(fixture)

        var downlight := SpotLight3D.new()
        downlight.position = Vector3(side * 4.8, 7.08, z)
        downlight.rotation_degrees.x = -90.0
        downlight.light_color = Color(1.0, 0.78, 0.56)
        downlight.light_energy = 10.0
        downlight.spot_range = 34.0
        downlight.spot_angle = 78.0
        downlight.shadow_enabled = false
        road_root.add_child(downlight)

func _lamp(z: float, x: float) -> void:
    var inward := 1.0 if x < 0.0 else -1.0
    var pole := MeshInstance3D.new()
    var pm := CylinderMesh.new()
    pm.top_radius = 0.09
    pm.bottom_radius = 0.14
    pm.height = 7.2
    pole.mesh = pm
    pole.position = Vector3(x, 3.35, z)
    pole.material_override = _mat(Color(0.22, 0.24, 0.28), 0.55)
    road_root.add_child(pole)
    var arm := MeshInstance3D.new()
    var am := BoxMesh.new()
    am.size = Vector3(5.2, 0.13, 0.13)
    arm.mesh = am
    arm.position = Vector3(x + inward * 2.6, 6.85, z)
    arm.material_override = pole.material_override
    road_root.add_child(arm)
    var fixture := MeshInstance3D.new()
    var fm := BoxMesh.new()
    fm.size = Vector3(1.25, 0.16, 0.48)
    fixture.mesh = fm
    fixture.position = Vector3(x + inward * 5.0, 6.72, z)
    var glow := StandardMaterial3D.new()
    glow.albedo_color = Color(1.0, 0.78, 0.48)
    glow.emission_enabled = true
    glow.emission = Color(1.0, 0.62, 0.28)
    glow.emission_energy_multiplier = 3.5
    fixture.material_override = glow
    road_root.add_child(fixture)
    var bulb := OmniLight3D.new()
    bulb.position = Vector3(x + inward * 5.0, 6.55, z)
    bulb.light_color = Color(1.0, 0.72, 0.43)
    bulb.light_energy = 5.0
    bulb.omni_range = 34.0
    bulb.omni_attenuation = 1.0
    bulb.shadow_enabled = false
    road_root.add_child(bulb)
    var downlight := SpotLight3D.new()
    downlight.position = Vector3(x + inward * 5.0, 6.48, z)
    downlight.rotation_degrees.x = -90.0
    downlight.light_color = Color(1.0, 0.76, 0.5)
    downlight.light_energy = 16.0
    downlight.spot_range = 42.0
    downlight.spot_angle = 82.0
    downlight.spot_angle_attenuation = 1.0
    downlight.shadow_enabled = false
    road_root.add_child(downlight)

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
    bike.position = Vector3(-9.0, 0.0, 4)
    add_child(bike)

func _spawn_traffic() -> void:
    var same_direction_lanes := [-16.0, -12.5, -9.0, -5.5, -2.0]
    var opposing_lanes := [2.0, 5.5, 9.0, 12.5, 16.0]
    for i in range(15):
        var car := CharacterBody3D.new()
        car.set_script(TrafficScript)
        car.travel_direction = -1.0
        car.position = Vector3(same_direction_lanes[i % 5], 0.0, -55.0 - i * 48.0)
        traffic_root.add_child(car)
    for i in range(10):
        var car := CharacterBody3D.new()
        car.set_script(TrafficScript)
        car.travel_direction = 1.0
        car.position = Vector3(opposing_lanes[i % 5], 0.0, -160.0 - i * 62.0)
        traffic_root.add_child(car)

func _spawn_police() -> void:
    var car := CharacterBody3D.new()
    car.name = "PolicePursuitUnit"
    car.set_script(PoliceScript)
    car.position = Vector3(-9.0, 0.0, 34)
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
    help.text = "W/S THROTTLE/BRAKE   A/D STEER   C CAMERA"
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
