extends CharacterBody3D

var cruise_speed := 23.0
var lane_x := 0.0

func _ready() -> void:
    lane_x = position.x
    cruise_speed = randf_range(17.0, 30.0)
    var body := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(2.0, 1.05, 4.2)
    body.mesh = mesh
    body.position.y = 0.25
    var mat := StandardMaterial3D.new()
    mat.albedo_color = [Color(0.08,0.16,0.24), Color(0.34,0.35,0.37), Color(0.25,0.08,0.055), Color(0.08,0.22,0.16)].pick_random()
    mat.metallic = 0.55
    mat.roughness = 0.38
    body.material_override = mat
    add_child(body)
    for x in [-0.65, 0.65]:
        var tail := OmniLight3D.new()
        tail.position = Vector3(x, 0.35, 2.12)
        tail.light_color = Color(1.0, 0.025, 0.015)
        tail.light_energy = 0.8
        tail.omni_range = 3.0
        add_child(tail)

func _physics_process(delta: float) -> void:
    position.z += cruise_speed * delta
    if position.z > 18.0:
        position.z = -220.0 - randf_range(0.0, 90.0)
        position.x = [-5.7, 5.7].pick_random()
        lane_x = position.x
