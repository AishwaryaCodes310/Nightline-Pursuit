extends CharacterBody3D

var cruise_speed := 23.0
var target: Node3D
var lane_x := 0.0
var travel_direction := -1.0

const ModelLoader = preload("res://scripts/vehicle_model_loader.gd")
const MODEL_SCENES := [
    preload("res://assets/vehicles/toyota_tacoma_double_cab_limited_2001.glb"),
    preload("res://assets/vehicles/ford_explorer_ii_1994.glb"),
    preload("res://assets/vehicles/pontiac__sunfire_mk1f_sedan_2003.glb")
]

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
    position.z += travel_direction * cruise_speed * delta
    if target and travel_direction < 0.0 and position.z > target.global_position.z + 12.0:
        position.z = target.global_position.z - randf_range(115.0, 280.0)
    elif target and travel_direction > 0.0 and position.z < target.global_position.z - 12.0:
        position.z = target.global_position.z + randf_range(115.0, 280.0)

func _build_car() -> void:
    var paint_colors := [
        Color(0.48, 0.57, 0.68), Color(0.72, 0.68, 0.56),
        Color(0.62, 0.16, 0.09), Color(0.12, 0.42, 0.30),
        Color(0.68, 0.43, 0.12), Color(0.34, 0.40, 0.52)
    ]
    var paint: Color = paint_colors.pick_random()
    var model_root := Node3D.new()
    model_root.name = "VehicleModel"
    add_child(model_root)
    var packed: PackedScene = MODEL_SCENES.pick_random()
    var loaded := ModelLoader.add_fitted_scene(model_root, packed, Vector3(2.05, 1.75, 4.45), Vector3.ZERO, true)
    if not loaded:
        model_root.queue_free()
        _build_fallback_car(paint)
    else:
        _tint_model(model_root, paint)
    _add_lights()

func _tint_model(root: Node3D, paint: Color) -> void:
    for item in root.find_children("*", "MeshInstance3D", true, false):
        var mesh_instance := item as MeshInstance3D
        if mesh_instance.mesh == null:
            continue
        var material := StandardMaterial3D.new()
        material.albedo_color = paint
        material.metallic = 0.32
        material.roughness = 0.38
        mesh_instance.material_override = material

func _build_fallback_car(color: Color) -> void:
    var body := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(2.0, 0.72, 4.15)
    body.mesh = mesh
    body.position.y = 0.55
    body.material_override = _mat(color, 0.22, 0.48)
    add_child(body)
    var cabin := MeshInstance3D.new()
    var cabin_mesh := BoxMesh.new()
    cabin_mesh.size = Vector3(1.68, 0.65, 1.85)
    cabin.mesh = cabin_mesh
    cabin.position = Vector3(0, 1.18, -0.15)
    cabin.material_override = _mat(Color(0.16, 0.23, 0.30), 0.12, 0.32)
    add_child(cabin)

func _add_lights() -> void:
    for x in [-0.68, 0.68]:
        _light(Vector3(x, 0.62, 2.08), Color(1.0, 0.035, 0.018), 1.35)
        _light(Vector3(x, 0.62, -2.08), Color(1.0, 0.92, 0.78), 1.2)

func _light(pos: Vector3, color: Color, energy: float) -> void:
    var light := OmniLight3D.new()
    light.position = pos
    light.light_color = color
    light.light_energy = energy * 1.8
    light.omni_range = 6.0
    add_child(light)

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metallic
    material.roughness = roughness
    return material
