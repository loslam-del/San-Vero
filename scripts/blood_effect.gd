extends Node3D
class_name SanVeroBloodEffect

var _lifetime: float = 18.0

func configure(intensity: float = 1.0) -> void:
    var rng := RandomNumberGenerator.new()
    rng.randomize()
    var blob_count := int(round(3.0 + intensity * 3.0))
    for i in range(blob_count):
        var blob := MeshInstance3D.new()
        var mesh := SphereMesh.new()
        mesh.radius = rng.randf_range(0.07, 0.14) * intensity
        mesh.height = 0.025
        blob.mesh = mesh
        blob.position = Vector3(rng.randf_range(-0.22, 0.22), 0.018 + float(i) * 0.0005, rng.randf_range(-0.22, 0.22))
        blob.scale = Vector3(rng.randf_range(1.0, 1.8), 0.35, rng.randf_range(0.8, 1.5))
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.48, 0.035, 0.045, 0.82)
        material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        material.roughness = 1.0
        blob.material_override = material
        add_child(blob)
        var tween := create_tween()
        tween.tween_interval(_lifetime - 3.0)
        tween.tween_property(material, "albedo_color", Color(0.48, 0.035, 0.045, 0.0), 3.0)
        tween.tween_callback(blob.queue_free)
    var cleanup := create_tween()
    cleanup.tween_interval(_lifetime + 0.2)
    cleanup.tween_callback(queue_free)
