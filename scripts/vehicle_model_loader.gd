extends RefCounted
class_name VehicleModelLoader

static func add_fitted(parent: Node3D, resource_path: String, target_size: Vector3, target_position: Vector3, flip_forward: bool = true) -> bool:
    if not ResourceLoader.exists(resource_path):
        push_warning("Vehicle model missing: " + resource_path)
        return false
    var packed := load(resource_path) as PackedScene
    if packed == null:
        push_warning("Vehicle model could not be loaded: " + resource_path)
        return false
    var model := packed.instantiate() as Node3D
    if model == null:
        push_warning("Vehicle model root is not Node3D: " + resource_path)
        return false
    parent.add_child(model)
    model.rotation.y = PI if flip_forward else 0.0
    var bounds := _combined_mesh_bounds(model)
    if bounds.size.x <= 0.001 or bounds.size.y <= 0.001 or bounds.size.z <= 0.001:
        model.queue_free()
        push_warning("Vehicle model has invalid mesh bounds: " + resource_path)
        return false
    var fit_scale := Vector3(target_size.x / bounds.size.x, target_size.y / bounds.size.y, target_size.z / bounds.size.z)
    model.scale = fit_scale
    model.position = target_position - bounds.get_center() * fit_scale
    return true

static func _combined_mesh_bounds(root: Node3D) -> AABB:
    var combined := AABB()
    var found := false
    for item in root.find_children("*", "MeshInstance3D", true, false):
        var mesh_instance := item as MeshInstance3D
        if mesh_instance.mesh == null:
            continue
        var relative_transform := root.global_transform.affine_inverse() * mesh_instance.global_transform
        var mesh_bounds := mesh_instance.get_aabb().transformed(relative_transform)
        if not found:
            combined = mesh_bounds
            found = true
        else:
            combined = combined.merge(mesh_bounds)
    return combined
