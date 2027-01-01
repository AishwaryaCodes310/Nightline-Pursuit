extends CharacterBody3D

var target: Node3D
var chase_speed := 27.0
var siren_time := 0.0
var red_light: OmniLight3D
var blue_light: OmniLight3D

func _ready() -> void:
    target = get_parent().get_parent().get_node_or_null("PlayerBike")
    var body_mesh := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(2.1, 1.15, 4.6)
    body_mesh.mesh = mesh
    body_mesh.position.y = 0.25
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.025, 0.035, 0.055)
    mat.metallic = 0.7
    mat.roughness = 0.3
    body_mesh.material_override = mat
    add_child(body_mesh)
    red_light = _beacon(Vector3(-0.45, 0.95, 0), Color(1.0, 0.015, 0.02))
    blue_light = _beacon(Vector3(0.45, 0.95, 0), Color(0.02, 0.22, 1.0))

func _physics_process(delta: float) -> void:
    if target == null:
        target = get_parent().get_parent().get_node_or_null("PlayerBike")
        return
    siren_time += delta
    red_light.visible = fposmod(siren_time, 0.32) < 0.16
    blue_light.visible = not red_light.visible
    var desired_x := clampf(target.global_position.x * 0.65, -5.7, 5.7)
    position.x = move_toward(position.x, desired_x, delta * 4.0)
    if target.speed > 18.0:
        position.z = move_toward(position.z, target.global_position.z + 13.0, delta * (chase_speed - 12.0))
    else:
        position.z = move_toward(position.z, target.global_position.z + 30.0, delta * 5.0)

func _beacon(pos: Vector3, color: Color) -> OmniLight3D:
    var light := OmniLight3D.new()
    light.position = pos
    light.light_color = color
    light.light_energy = 2.8
    light.omni_range = 8.0
    add_child(light)
    return light
