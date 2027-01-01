extends CharacterBody3D

var speed := 0.0
var steering := 0.0
var throttle := 0.0
var braking := 0.0
var camera_mode := 0
var bike_visual: Node3D
var camera: Camera3D
var chase_camera: Camera3D
var headlight: SpotLight3D

func _ready() -> void:
    # A physical body is required for move_and_slide() to collide with the road.
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(0.9, 1.25, 2.0)
    collision.shape = shape
    collision.position.y = 0.625
    add_child(collision)
    _build_bike()
    _build_cameras()

func _physics_process(delta: float) -> void:
    throttle = Input.get_action_strength("accelerate")
    braking = Input.get_action_strength("brake")
    var steer_input := Input.get_axis("steer_left", "steer_right")
    steering = move_toward(steering, steer_input, delta * 2.5)
    speed += throttle * 27.0 * delta
    speed -= braking * 48.0 * delta
    speed -= (2.0 + speed * 0.035) * delta
    speed = clampf(speed, 0.0, 78.0)
    velocity.x = steering * (3.0 + speed * 0.095)
    velocity.z = -speed
    if is_on_floor():
        velocity.y = -0.5
    else:
        velocity.y -= 18.0 * delta
    move_and_slide()
    position.x = clampf(position.x, -7.3, 7.3)
    bike_visual.rotation.z = -steering * minf(speed / 45.0, 0.55)
    bike_visual.rotation.x = sin(Time.get_ticks_msec() * 0.006) * 0.008
    if Input.is_action_just_pressed("camera_toggle"):
        camera_mode = 1 - camera_mode
        camera.current = camera_mode == 0
        chase_camera.current = camera_mode == 1

func _build_bike() -> void:
    bike_visual = Node3D.new()
    add_child(bike_visual)
    _part(bike_visual, Vector3(0, 0.72, 0.0), Vector3(0.58, 0.34, 1.55), Color(0.72, 0.035, 0.025), 0.55)
    _part(bike_visual, Vector3(0, 0.98, -0.18), Vector3(0.48, 0.22, 0.6), Color(0.08, 0.1, 0.13))
    _part(bike_visual, Vector3(0, 0.6, 0.1), Vector3(0.18, 0.55, 0.18), Color(0.12, 0.13, 0.15))
    _wheel(bike_visual, Vector3(0, 0.42, -0.62))
    _wheel(bike_visual, Vector3(0, 0.42, 0.66))
    _part(bike_visual, Vector3(0, 0.96, -0.87), Vector3(0.65, 0.09, 0.1), Color(0.08, 0.1, 0.12))
    var lamp := OmniLight3D.new()
    lamp.position = Vector3(0, 0.95, -1.0)
    lamp.light_color = Color(0.72, 0.84, 1.0)
    lamp.light_energy = 1.5
    lamp.omni_range = 28.0
    bike_visual.add_child(lamp)

func _build_cameras() -> void:
    camera = Camera3D.new()
    camera.name = "CockpitCamera"
    camera.position = Vector3(0, 1.42, -0.52)
    camera.rotation.x = deg_to_rad(-3)
    add_child(camera)
    camera.current = true
    chase_camera = Camera3D.new()
    chase_camera.name = "ChaseCamera"
    chase_camera.position = Vector3(0, 3.2, 6.7)
    chase_camera.rotation.x = deg_to_rad(-12)
    add_child(chase_camera)
    headlight = SpotLight3D.new()
    headlight.position = Vector3(0, 1.0, -1.0)
    headlight.rotation.x = deg_to_rad(-8)
    headlight.light_energy = 3.0
    headlight.spot_range = 48.0
    headlight.spot_angle = 35.0
    add_child(headlight)

func _part(parent: Node3D, pos: Vector3, size: Vector3, color: Color, metallic := 0.2) -> void:
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    mesh.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.metallic = metallic
    mat.roughness = 0.35
    mesh.material_override = mat
    parent.add_child(mesh)

func _wheel(parent: Node3D, pos: Vector3) -> void:
    var mesh := MeshInstance3D.new()
    var wheel := CylinderMesh.new()
    wheel.top_radius = 0.39
    wheel.bottom_radius = 0.39
    wheel.height = 0.18
    mesh.mesh = wheel
    mesh.rotation.z = deg_to_rad(90)
    mesh.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.012, 0.014, 0.018)
    mat.roughness = 0.95
    mesh.material_override = mat
    parent.add_child(mesh)
