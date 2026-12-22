extends Node3D

var speed := 13.0
var cars: Array[MeshInstance3D] = []

func _ready() -> void:
    for i in range(8):
        var car := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = Vector3(3.2, 2.6, 7.0)
        car.mesh = mesh
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.35, 0.22, 0.16) if i % 2 == 0 else Color(0.22, 0.28, 0.32)
        car.material_override = mat
        car.position.z = i * 7.4
        add_child(car)
        cars.append(car)

func _process(delta: float) -> void:
    position.z += speed * delta
    if position.z > 130:
        queue_free()
