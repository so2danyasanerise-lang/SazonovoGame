extends Node3D

const TRAIN_SCRIPT = preload("res://train.gd")
var player: CharacterBody3D
var camera: Camera3D
var move_vector := Vector2.ZERO
var look_touch := -1
var last_touch := Vector2.ZERO
var pitch := 0.0
var hud: CanvasLayer
var ground_noise: NoiseTexture2D

func _ready() -> void:
    _make_world()
    _make_player()
    _make_hud()
    var train_timer := Timer.new()
    train_timer.wait_time = 300.0
    train_timer.autostart = true
    train_timer.timeout.connect(_spawn_train)
    add_child(train_timer)
    _spawn_train()

func _make_world() -> void:
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.20, 0.36, 0.57)
    sky_mat.sky_horizon_color = Color(0.68, 0.75, 0.82)
    sky_mat.ground_bottom_color = Color(0.12, 0.15, 0.12)
    sky_mat.ground_horizon_color = Color(0.48, 0.53, 0.48)
    sky.sky_material = sky_mat
    e.sky = sky
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.58, 0.64, 0.72)
    e.ambient_light_energy = 0.65
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    e.tonemap_exposure = 1.0
    e.tonemap_white = 6.0
    e.reflected_light_source = Environment.REFLECTION_SOURCE_BG
    env.environment = e
    add_child(env)

    var sun := DirectionalLight3D.new()
    sun.name = "Sun"
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_color = Color(1.0, 0.91, 0.78)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 100.0
    add_child(sun)

    var noise := FastNoiseLite.new()
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    noise.frequency = 0.035
    noise.fractal_octaves = 4
    ground_noise = NoiseTexture2D.new()
    ground_noise.noise = noise
    ground_noise.width = 512
    ground_noise.height = 512
    ground_noise.seamless = true

    _box("Grassland", Vector3(0, -0.6, 0), Vector3(260, 1, 260), Color(0.48, 0.55, 0.34))
    _box("Main road", Vector3(0, -0.05, 0), Vector3(12, 0.15, 220), Color(0.24, 0.25, 0.25))
    _box("Station road", Vector3(25, -0.04, 0), Vector3(8, 0.16, 110), Color(0.29, 0.29, 0.27))
    _box("Rail bed", Vector3(-25, -0.12, 0), Vector3(7, 0.3, 230), Color(0.31, 0.27, 0.21))
    for z in range(-110, 111, 3):
        _box("Sleeper", Vector3(-25, 0.08, z), Vector3(5.5, 0.18, 0.35), Color(0.30, 0.21, 0.14))
    for x in [-27.1, -22.9]:
        _box("Rail", Vector3(x, 0.28, 0), Vector3(0.18, 0.22, 230), Color(0.55, 0.58, 0.60))
    _box("Station building", Vector3(-14, 2.2, 8), Vector3(13, 4.5, 10), Color(0.68, 0.61, 0.48))
    _box("Station roof", Vector3(-14, 4.7, 8), Vector3(14, 0.6, 11), Color(0.22, 0.19, 0.17))
    for z in range(-90, 101, 22):
        _house(Vector3(18, 0, z), Color(0.68, 0.48, 0.32))
        _house(Vector3(42, 0, z + 8), Color(0.52, 0.57, 0.49))
        _house(Vector3(-48, 0, z + 4), Color(0.69, 0.59, 0.45))
    for z in range(-90, 100, 30):
        _box("Road marking", Vector3(0, 0.04, z), Vector3(0.25, 0.04, 10), Color(0.83, 0.80, 0.68))

func _house(pos: Vector3, tint: Color) -> void:
    _box("Village house", pos + Vector3(0, 2, 0), Vector3(12, 4, 10), tint)
    _box("Roof", pos + Vector3(0, 4.5, 0), Vector3(13, 1, 11), Color(0.25, 0.17, 0.14))
    _box("Door", pos + Vector3(0, 1, 5.08), Vector3(1.4, 2, 0.12), Color(0.19, 0.11, 0.07))
    for x in [-3.5, 3.5]:
        _box("Window frame", pos + Vector3(x, 2.5, 5.08), Vector3(2.0, 1.7, 0.14), Color(0.17, 0.13, 0.10))
        _box("Window glass", pos + Vector3(x, 2.5, 5.17), Vector3(1.55, 1.25, 0.05), Color(0.25, 0.38, 0.43))

func _box(label: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var node := MeshInstance3D.new()
    node.name = label
    node.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.88
    mat.metallic = 0.0
    if label == "Grassland" or label == "Main road" or label == "Station road" or label == "Rail bed":
        mat.albedo_texture = ground_noise
        mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    node.material_override = mat
    node.position = pos
    add_child(node)

    var body := StaticBody3D.new()
    body.name = label + "Collision"
    body.position = pos
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    add_child(body)
    return node

func _make_player() -> void:
    player = CharacterBody3D.new()
    player.position = Vector3(3, 1.2, 25)
    player.floor_snap_length = 0.35
    player.floor_max_angle = deg_to_rad(50.0)
    add_child(player)
    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.height = 1.8
    capsule.radius = 0.35
    collision.shape = capsule
    player.add_child(collision)
    camera = Camera3D.new()
    camera.position.y = 0.55
    camera.current = true
    camera.fov = 78.0
    player.add_child(camera)

func _make_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var label := Label.new()
    label.text = "САЗОНОВО  •  прототип"
    label.position = Vector2(18, 16)
    label.add_theme_font_size_override("font_size", 22)
    hud.add_child(label)
    var hint := Label.new()
    hint.text = "Левая сторона: движение  •  Правая: обзор"
    hint.position = Vector2(18, 48)
    hint.add_theme_font_size_override("font_size", 16)
    hud.add_child(hint)

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x > get_viewport().size.x * 0.5:
                look_touch = event.index
                last_touch = event.position
            else:
                last_touch = event.position
                move_vector = Vector2.ZERO
        else:
            if event.index == look_touch:
                look_touch = -1
            move_vector = Vector2.ZERO
    elif event is InputEventScreenDrag:
        if event.index == look_touch:
            var touch_delta: Vector2 = event.position - last_touch
            player.rotate_y(-touch_delta.x * 0.004)
            pitch = clamp(pitch - touch_delta.y * 0.004, -1.2, 1.2)
            camera.rotation.x = pitch
            last_touch = event.position
        elif event.position.x < get_viewport().size.x * 0.5:
            var move_delta: Vector2 = event.position - last_touch
            move_vector = Vector2(clamp(move_delta.x / 90.0, -1.0, 1.0), clamp(move_delta.y / 90.0, -1.0, 1.0))

func _physics_process(delta: float) -> void:
    var input_dir := Vector2.ZERO
    if Input.is_key_pressed(KEY_W): input_dir.y -= 1
    if Input.is_key_pressed(KEY_S): input_dir.y += 1
    if Input.is_key_pressed(KEY_A): input_dir.x -= 1
    if Input.is_key_pressed(KEY_D): input_dir.x += 1
    if move_vector.length() > 0.08:
        input_dir = move_vector
    var direction := (player.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
    player.velocity.x = direction.x * 5.0
    player.velocity.z = direction.z * 5.0
    if not player.is_on_floor():
        player.velocity.y -= 18.0 * delta
    else:
        player.velocity.y = 0.0
    player.move_and_slide()

func _spawn_train() -> void:
    var train := Node3D.new()
    train.set_script(TRAIN_SCRIPT)
    train.position = Vector3(-25, 0.5, -120)
    add_child(train)
