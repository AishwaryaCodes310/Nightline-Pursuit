extends CharacterBody3D

var cruise_speed := 23.0
var target: Node3D
var lane_x := 0.0
var body_color := Color(0.1, 0.16, 0.24)
var travel_direction := -1.0

func _ready() -> void:
    lane_x = position.x
    cruise_speed = randf_range(18.0, 29.0)
    target = get_parent().get_parent().get_node_or_null("PlayerBike")
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.05, 1.45, 4.35)
    collision.shape = shape
    collision.position.y = 0.72
    add_child(collision)
    _build_car()

func _physics_process(delta: float) -> void:
    # Same direction as the player: both travel toward decreasing Z.
    position.z += travel_direction * cruise_speed * delta
    if target and travel_direction < 0.0 and position.z > target.global_position.z + 12.0:
        position.z = target.global_position.z - randf_range(115.0, 280.0)
    elif target and travel_direction > 0.0 and position.z < target.global_position.z - 12.0:
        position.z = target.global_position.z + randf_range(115.0, 280.0)

func _build_car() -> void:
    body_color = [Color(0.48,0.57,0.68), Color(0.72,0.68,0.56), Color(0.62,0.16,0.09), Color(0.12,0.42,0.30), Color(0.68,0.43,0.12), Color(0.34,0.40,0.52)].pick_random()
    var body := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(2.0, 0.72, 4.15)
    body.mesh = mesh
    body.position.y = 0.55
    body.material_override = _mat(body_color, 0.22, 0.48)
    add_child(body)

    var cabin := MeshInstance3D.new()
    var cabin_mesh := BoxMesh.new()
    cabin_mesh.size = Vector3(1.68, 0.65, 1.85)
    cabin.mesh = cabin_mesh
    cabin.position = Vector3(0, 1.18, -0.15)
    cabin.material_override = _mat(Color(0.16,0.23,0.30), 0.12, 0.32)
    add_child(cabin)

    for x in [-0.72, 0.72]:
        for z in [-1.35, 1.35]:
            var wheel := MeshInstance3D.new()
            var wm := CylinderMesh.new()
            wm.top_radius = 0.36
            wm.bottom_radius = 0.36
            wm.height = 0.18
            wheel.mesh = wm
            wheel.rotation.z = deg_to_rad(90)
            wheel.position = Vector3(x, 0.36, z)
            wheel.material_override = _mat(Color(0.012,0.014,0.018), 0.05, 0.9)
            add_child(wheel)
    for x in [-0.68, 0.68]:
        _light(Vector3(x, 0.62, 2.08), Color(1.0,0.035,0.018), 1.35)
        _light(Vector3(x, 0.62, -2.08), Color(1.0,0.92,0.78), 1.2)

func _light(pos: Vector3, color: Color, energy: float) -> void:
    var light := OmniLight3D.new()
    light.position = pos
    light.light_color = color
    light.light_energy = energy * 1.8
    light.omni_range = 6.0
    add_child(light)

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.metallic = metallic
    m.roughness = roughness
    return m
