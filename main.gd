extends Node3D

const TRAIN_SCRIPT = preload("res://train.gd")
var player: CharacterBody3D
var camera: Camera3D
var move_vector := Vector2.ZERO
var look_touch := -1
var last_touch := Vector2.ZERO
var pitch := 0.0
var hud: CanvasLayer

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
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.72, 0.78, 0.86)
    e.ambient_light_energy = 0.8
    env.environment = e
    add_child(env)
    _box("Grassland", Vector3(0, -0.6, 0), Vector3(260, 1, 260), Color(0.25, 0.42, 0.22))
    _box("Main road", Vector3(0, -0.05, 0), Vector3(12, 0.15, 220), Color(0.17, 0.18, 0.19))
    _box("Station road", Vector3(25, -0.04, 0), Vector3(8, 0.16, 110), Color(0.2, 0.2, 0.2))
    _box("Rail bed", Vector3(-25, -0.12, 0), Vector3(7, 0.3, 230), Color(0.25, 0.22, 0.18))
    for z in range(-110, 111, 3):
        _box("Sleeper", Vector3(-25, 0.08, z), Vector3(5.5, 0.18, 0.35), Color(0.25, 0.16, 0.1))
    for x in [-27.1, -22.9]:
        _box("Rail", Vector3(x, 0.28, 0), Vector3(0.18, 0.22, 230), Color(0.55, 0.57, 0.58))
    _box("Station building", Vector3(-14, 2.2, 8), Vector3(13, 4.5, 10), Color(0.72, 0.66, 0.48))
    _box("Station roof", Vector3(-14, 4.7, 8), Vector3(14, 0.6, 11), Color(0.25, 0.2, 0.17))
    for z in range(-90, 101, 22):
        _house(Vector3(18, 0, z), Color(0.7, 0.55, 0.38))
        _house(Vector3(42, 0, z + 8), Color(0.62, 0.66, 0.58))
        _house(Vector3(-48, 0, z + 4), Color(0.72, 0.62, 0.48))
    for z in range(-90, 100, 30):
        _box("Road marking", Vector3(0, 0.04, z), Vector3(0.25, 0.04, 10), Color(0.85, 0.82, 0.65))

func _house(pos: Vector3, tint: Color) -> void:
    _box("Village house", pos + Vector3(0, 2, 0), Vector3(12, 4, 10), tint)
    _box("Roof", pos + Vector3(0, 4.5, 0), Vector3(13, 1, 11), Color(0.28, 0.18, 0.14))
    _box("Door", pos + Vector3(0, 1, 5.08), Vector3(1.4, 2, 0.12), Color(0.22, 0.12, 0.07))

func _box(label: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var node := MeshInstance3D.new()
    node.name = label
    node.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    node.material_override = mat
    node.position = pos
    add_child(node)
    return node

func _make_player() -> void:
    player = CharacterBody3D.new()
    player.position = Vector3(3, 1.2, 25)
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
    player.velocity.y -= 18.0 * delta
    player.move_and_slide()

func _spawn_train() -> void:
    var train := Node3D.new()
    train.set_script(TRAIN_SCRIPT)
    train.position = Vector3(-25, 0.5, -120)
    add_child(train)
