extends CharacterBody3D

var speed := 0.0
var steering := 0.0
var lateral_speed := 0.0
var camera_mode := 1
var bike_visual: Node3D
var cockpit_camera: Camera3D
var chase_camera: Camera3D
var impact_cooldown := 0.0

const MAX_SPEED := 78.0
const ACCELERATION := 24.0
const BRAKE_FORCE := 42.0
const DRAG := 1.4
const MAX_LATERAL_SPEED := 10.0

func _ready() -> void:
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.48
    shape.height = 1.55
    collision.shape = shape
    collision.position.y = 0.78
    add_child(collision)
    _build_bike()
    _build_cameras()

func _physics_process(delta: float) -> void:
    var throttle := Input.get_action_strength("accelerate")
    var brake := Input.get_action_strength("brake")
    var steer_input := Input.get_axis("steer_left", "steer_right")

    speed += throttle * ACCELERATION * delta
    speed -= brake * BRAKE_FORCE * delta
    speed -= (DRAG + speed * 0.018) * delta
    speed = clampf(speed, 0.0, MAX_SPEED)

    # Steering is a velocity, not a constant sideways push. At rest the bike
    # cannot slide between lanes; lateral response builds with road speed.
    var steering_authority := clampf(speed / 12.0, 0.0, 1.0)
    var target_lateral := steer_input * MAX_LATERAL_SPEED * steering_authority
    lateral_speed = move_toward(lateral_speed, target_lateral, delta * (13.0 if steer_input != 0.0 else 18.0))
    if speed < 0.8:
        lateral_speed = move_toward(lateral_speed, 0.0, delta * 20.0)
    velocity.x = lateral_speed
    velocity.z = -speed

    if is_on_floor():
        velocity.y = -0.35
    else:
        velocity.y -= 22.0 * delta
    move_and_slide()

    # A collision must remove forward momentum instead of letting the bike
    # continue at its pre-impact speed on the next physics frame.
    impact_cooldown = maxf(impact_cooldown - delta, 0.0)
    if get_slide_collision_count() > 0 and impact_cooldown <= 0.0:
        var hit := get_slide_collision(0)
        if hit.get_collider() is CharacterBody3D:
            speed = maxf(speed * 0.28 - 5.0, 0.0)
            lateral_speed *= 0.2
            velocity.z = -speed
            impact_cooldown = 0.65

    # Keep the player within the paved surface, with a soft recovery at edges.
    if position.x < -7.3:
        position.x = -7.3
        lateral_speed = maxf(lateral_speed, 0.0)
    elif position.x > 7.3:
        position.x = 7.3
        lateral_speed = minf(lateral_speed, 0.0)

    var lean_target := -steer_input * steering_authority * 0.42
    bike_visual.rotation.z = lerpf(bike_visual.rotation.z, lean_target, delta * 4.5)
    bike_visual.rotation.x = sin(Time.get_ticks_msec() * 0.006) * 0.006

    if Input.is_action_just_pressed("camera_toggle"):
        camera_mode = 1 - camera_mode
        cockpit_camera.current = camera_mode == 0
        chase_camera.current = camera_mode == 1

func _build_bike() -> void:
    bike_visual = Node3D.new()
    add_child(bike_visual)
    _part(bike_visual, Vector3(0, 0.75, 0.0), Vector3(0.52, 0.34, 1.55), Color(0.72, 0.025, 0.018), 0.55)
    _part(bike_visual, Vector3(0, 0.99, -0.28), Vector3(0.46, 0.23, 0.72), Color(0.055, 0.07, 0.09), 0.65)
    _part(bike_visual, Vector3(0, 0.62, 0.23), Vector3(0.2, 0.48, 0.25), Color(0.13, 0.14, 0.16))
    _part(bike_visual, Vector3(0, 0.91, 0.62), Vector3(0.56, 0.19, 0.46), Color(0.12, 0.13, 0.15))
    _part(bike_visual, Vector3(0, 1.12, -0.78), Vector3(0.48, 0.08, 0.18), Color(0.07, 0.08, 0.1), 0.8)
    _part(bike_visual, Vector3(0, 0.56, -0.55), Vector3(0.12, 0.55, 0.12), Color(0.5, 0.52, 0.55), 0.8)
    _part(bike_visual, Vector3(0, 0.56, 0.68), Vector3(0.12, 0.55, 0.12), Color(0.5, 0.52, 0.55), 0.8)
    _wheel(bike_visual, Vector3(0, 0.42, -0.68))
    _wheel(bike_visual, Vector3(0, 0.42, 0.72))
    _part(bike_visual, Vector3(0, 1.13, -0.88), Vector3(0.42, 0.045, 0.12), Color(0.8, 0.9, 1.0), 0.3)
    _part(bike_visual, Vector3(0, 0.98, 0.86), Vector3(0.32, 0.06, 0.06), Color(1.0, 0.025, 0.015))
    # Forward-facing low-beam headlight: a spot projects light onto the road.
    var lamp := SpotLight3D.new()
    lamp.position = Vector3(0, 1.02, -1.02)
    lamp.rotation = Vector3.ZERO
    lamp.light_color = Color(0.78, 0.88, 1.0)
    lamp.light_energy = 7.5
    lamp.spot_range = 58.0
    lamp.spot_angle = 48.0
    lamp.spot_angle_attenuation = 1.25
    lamp.shadow_enabled = false
    bike_visual.add_child(lamp)

    # Softer near-field fill keeps the bike's immediate lane readable.
    var fill := OmniLight3D.new()
    fill.position = Vector3(0, 0.85, -0.75)
    fill.light_color = Color(0.65, 0.76, 1.0)
    fill.light_energy = 2.2
    fill.omni_range = 13.0
    fill.shadow_enabled = false
    bike_visual.add_child(fill)

func _build_cameras() -> void:
    cockpit_camera = Camera3D.new()
    cockpit_camera.name = "CockpitCamera"
    cockpit_camera.position = Vector3(0, 1.55, -0.9)
    cockpit_camera.rotation.x = deg_to_rad(-3)
    add_child(cockpit_camera)
    chase_camera = Camera3D.new()
    chase_camera.name = "ChaseCamera"
    chase_camera.position = Vector3(0, 3.4, 7.2)
    chase_camera.rotation.x = deg_to_rad(-14)
    add_child(chase_camera)
    chase_camera.current = true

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
    wheel.top_radius = 0.4
    wheel.bottom_radius = 0.4
    wheel.height = 0.2
    mesh.mesh = wheel
    mesh.rotation.z = deg_to_rad(90)
    mesh.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.012, 0.014, 0.018)
    mat.roughness = 0.95
    mesh.material_override = mat
    parent.add_child(mesh)
