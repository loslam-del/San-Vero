extends CharacterBody3D
class_name SanVeroCitizen

signal player_entered(citizen: SanVeroCitizen)
signal player_exited(citizen: SanVeroCitizen)

var display_name: String = "Житель"
var occupation: String = "Горожанин"
var dialogue_lines: Array[String] = []
var dialogue_index: int = 0
var patrol_points: Array[Vector3] = []
var patrol_index: int = 1
var walk_speed: float = 1.15
var pause_timer: float = 0.0
var _visual_root: Node3D


func configure(person_name: String, person_job: String, tint: Color, route: Array[Vector3], lines: Array[String]) -> void:
    display_name = person_name
    occupation = person_job
    patrol_points = route.duplicate()
    dialogue_lines = lines.duplicate()
    _build_appearance(tint)


func _ready() -> void:
    add_to_group("city_citizens")
    var interaction_area := Area3D.new()
    interaction_area.name = "TalkRange"
    var area_shape := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 2.7
    area_shape.shape = sphere
    area_shape.position.y = 0.9
    interaction_area.add_child(area_shape)
    add_child(interaction_area)
    interaction_area.body_entered.connect(_on_body_entered)
    interaction_area.body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
    if patrol_points.size() < 2:
        return
    if pause_timer > 0.0:
        pause_timer -= delta
        return
    var target: Vector3 = patrol_points[patrol_index]
    var offset := target - global_position
    offset.y = 0.0
    if offset.length() < 0.65:
        patrol_index = (patrol_index + 1) % patrol_points.size()
        pause_timer = 1.0 + float((patrol_index * 3) % 4) * 0.45
        return
    var direction := offset.normalized()
    global_position += direction * walk_speed * delta
    if _visual_root != null:
        _visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, atan2(direction.x, direction.z), delta * 5.0)


func next_dialogue() -> String:
    if dialogue_lines.is_empty():
        return "Хорошего дня."
    var line: String = dialogue_lines[dialogue_index % dialogue_lines.size()]
    dialogue_index += 1
    return line


func _build_appearance(tint: Color) -> void:
    _visual_root = Node3D.new()
    _visual_root.name = "Appearance"
    add_child(_visual_root)

    var body := MeshInstance3D.new()
    var body_mesh := CapsuleMesh.new()
    body_mesh.radius = 0.34
    body_mesh.height = 1.45
    body.mesh = body_mesh
    body.position.y = 0.88
    var body_material := StandardMaterial3D.new()
    body_material.albedo_color = tint
    body_material.roughness = 0.82
    body.material_override = body_material
    _visual_root.add_child(body)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.25
    head_mesh.height = 0.5
    head.mesh = head_mesh
    head.position.y = 1.78
    var head_material := StandardMaterial3D.new()
    head_material.albedo_color = Color(0.82, 0.67, 0.54)
    head.material_override = head_material
    _visual_root.add_child(head)

    var name_tag := Label3D.new()
    name_tag.text = display_name + " · " + occupation
    name_tag.position.y = 2.25
    name_tag.font_size = 24
    name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    name_tag.modulate = Color(0.95, 0.94, 0.88)
    _visual_root.add_child(name_tag)

    var collision := CollisionShape3D.new()
    var capsule_shape := CapsuleShape3D.new()
    capsule_shape.radius = 0.34
    capsule_shape.height = 1.7
    collision.shape = capsule_shape
    collision.position.y = 0.88
    add_child(collision)


func _on_body_entered(body: Node3D) -> void:
    if body.is_in_group("player"):
        player_entered.emit(self)


func _on_body_exited(body: Node3D) -> void:
    if body.is_in_group("player"):
        player_exited.emit(self)
