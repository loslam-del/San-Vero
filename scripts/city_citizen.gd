extends CharacterBody3D
class_name SanVeroCitizen

signal player_entered(citizen: SanVeroCitizen)
signal player_exited(citizen: SanVeroCitizen)

var display_name: String = "Житель"
var occupation: String = "Горожанин"
var dialogue_lines: Array[String] = []
var dialogue_index: int = 0
var patrol_points: Array[Vector3] = []
var leisure_points: Array[Vector3] = []
var patrol_index: int = 1
var walk_speed: float = 1.2
var pause_timer: float = 0.0
var schedule_phase: String = ""
var _visual_root: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _walk_clock: float = 0.0
var _home_position: Vector3 = Vector3.ZERO
var _skin_color: Color = Color(0.84, 0.65, 0.5)
var is_ambient: bool = false
var _logic_accumulator: float = 0.0


func configure(person_name: String, person_job: String, tint: Color, route: Array[Vector3], lines: Array[String], skin: Color = Color(0.84, 0.65, 0.5), hair: Color = Color(0.16, 0.12, 0.1), accessory: String = "none", ambient: bool = false) -> void:
    display_name = person_name
    occupation = person_job
    patrol_points = route.duplicate()
    leisure_points = route.duplicate()
    leisure_points.reverse()
    dialogue_lines = lines.duplicate()
    _home_position = route[0] if not route.is_empty() else Vector3.ZERO
    _skin_color = skin
    is_ambient = ambient
    walk_speed = 0.9 if ambient else 1.2
    if is_ambient:
        _build_ambient_appearance(tint, hair, accessory)
    else:
        _build_appearance(tint, hair, accessory)


func _ready() -> void:
    add_to_group("city_citizens")
    if is_ambient:
        return
    var interaction_area := Area3D.new()
    interaction_area.name = "TalkRange"
    var area_shape := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 2.8
    area_shape.shape = sphere
    area_shape.position.y = 0.9
    interaction_area.add_child(area_shape)
    add_child(interaction_area)
    interaction_area.body_entered.connect(_on_body_entered)
    interaction_area.body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
    _logic_accumulator += delta
    if _logic_accumulator < (0.12 if is_ambient else 0.08):
        return
    var step_delta := _logic_accumulator
    _logic_accumulator = 0.0
    if patrol_points.size() < 2:
        return
    var hour := GameData.get_game_hour()
    var next_phase := "sleep" if hour >= 22 or hour < 6 else ("commute" if hour < 9 else ("work" if hour < 17 else "leisure"))
    if next_phase != schedule_phase:
        schedule_phase = next_phase
        patrol_index = 0 if schedule_phase == "sleep" else 1
        pause_timer = 0.4
    if pause_timer > 0.0:
        pause_timer -= step_delta
        _animate_idle(step_delta)
        return
    var route: Array[Vector3] = patrol_points
    var target := _home_position
    if schedule_phase == "leisure":
        route = leisure_points
        target = route[patrol_index % route.size()]
    elif schedule_phase == "work" or schedule_phase == "commute":
        target = route[patrol_index % route.size()]
    else:
        target = _home_position
        if global_position.distance_to(target) < 0.55:
            _animate_idle(step_delta)
            return
    var offset := target - global_position
    offset.y = 0.0
    if offset.length() < 0.65:
        if schedule_phase != "sleep":
            patrol_index = (patrol_index + 1) % route.size()
        pause_timer = 0.8 + float((patrol_index * 3) % 4) * 0.35
        _animate_idle(step_delta)
        return
    var direction := offset.normalized()
    global_position += direction * walk_speed * (1.25 if schedule_phase == "commute" else 1.0) * step_delta
    _visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, atan2(direction.x, direction.z), step_delta * 6.0)
    _walk_clock += step_delta * 7.5
    _animate_walk()


func _animate_walk() -> void:
    var swing := sin(_walk_clock) * 0.62
    _left_arm.rotation.x = swing
    _right_arm.rotation.x = -swing
    _left_leg.rotation.x = -swing * 0.8
    _right_leg.rotation.x = swing * 0.8


func _animate_idle(delta: float) -> void:
    _walk_clock += delta
    _visual_root.position.y = sin(_walk_clock * 1.8) * 0.018
    _left_arm.rotation.x = lerp(_left_arm.rotation.x, 0.0, delta * 4.0)
    _right_arm.rotation.x = lerp(_right_arm.rotation.x, 0.0, delta * 4.0)
    _left_leg.rotation.x = lerp(_left_leg.rotation.x, 0.0, delta * 4.0)
    _right_leg.rotation.x = lerp(_right_leg.rotation.x, 0.0, delta * 4.0)


func next_dialogue() -> String:
    if dialogue_lines.is_empty():
        return "Хорошего дня."
    var line: String = dialogue_lines[dialogue_index % dialogue_lines.size()]
    dialogue_index += 1
    return line


func _build_appearance(clothing: Color, hair: Color, accessory: String) -> void:
    _visual_root = Node3D.new()
    _visual_root.name = "Appearance"
    add_child(_visual_root)

    var torso := MeshInstance3D.new()
    var torso_mesh := CapsuleMesh.new()
    torso_mesh.radius = 0.34
    torso_mesh.height = 0.92
    torso.mesh = torso_mesh
    torso.position.y = 1.12
    torso.scale = Vector3(1.0, 1.0, 0.72)
    torso.material_override = _material(clothing)
    _visual_root.add_child(torso)

    var shirt_panel := MeshInstance3D.new()
    var panel_mesh := BoxMesh.new()
    panel_mesh.size = Vector3(0.34, 0.48, 0.035)
    shirt_panel.mesh = panel_mesh
    shirt_panel.position = Vector3(0, 1.18, 0.25)
    shirt_panel.material_override = _material(clothing.lightened(0.18))
    _visual_root.add_child(shirt_panel)

    var neck := MeshInstance3D.new()
    var neck_mesh := CylinderMesh.new()
    neck_mesh.top_radius = 0.105
    neck_mesh.bottom_radius = 0.12
    neck_mesh.height = 0.2
    neck.mesh = neck_mesh
    neck.position.y = 1.63
    neck.material_override = _material(_skin_color)
    _visual_root.add_child(neck)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.27
    head_mesh.height = 0.54
    head.mesh = head_mesh
    head.position.y = 1.86
    head.material_override = _material(_skin_color)
    _visual_root.add_child(head)

    var hair_cap := MeshInstance3D.new()
    var hair_mesh := SphereMesh.new()
    hair_mesh.radius = 0.285
    hair_mesh.height = 0.31
    hair_cap.mesh = hair_mesh
    hair_cap.position = Vector3(0, 2.04, -0.015)
    hair_cap.material_override = _material(hair)
    _visual_root.add_child(hair_cap)
    for side in [-1.0, 1.0]:
        var lock := MeshInstance3D.new()
        var lock_mesh := CapsuleMesh.new()
        lock_mesh.radius = 0.075
        lock_mesh.height = 0.34
        lock.mesh = lock_mesh
        lock.position = Vector3(side * 0.22, 1.91, 0.035)
        lock.rotation.z = side * -0.22
        lock.material_override = _material(hair)
        _visual_root.add_child(lock)

    for side in [-1.0, 1.0]:
        var eye := MeshInstance3D.new()
        var eye_mesh := SphereMesh.new()
        eye_mesh.radius = 0.035
        eye_mesh.height = 0.055
        eye.mesh = eye_mesh
        eye.position = Vector3(side * 0.095, 1.88, 0.238)
        eye.material_override = _material(Color(0.08, 0.07, 0.08))
        _visual_root.add_child(eye)
    var nose := MeshInstance3D.new()
    var nose_mesh := SphereMesh.new()
    nose_mesh.radius = 0.045
    nose_mesh.height = 0.07
    nose.mesh = nose_mesh
    nose.position = Vector3(0, 1.82, 0.27)
    nose.material_override = _material(_skin_color.darkened(0.08))
    _visual_root.add_child(nose)

    _left_arm = _make_limb(Vector3(-0.39, 1.42, 0), clothing, 0.105, 0.66)
    _right_arm = _make_limb(Vector3(0.39, 1.42, 0), clothing, 0.105, 0.66)
    _left_leg = _make_limb(Vector3(-0.17, 0.72, 0), Color(0.16, 0.2, 0.28), 0.13, 0.72)
    _right_leg = _make_limb(Vector3(0.17, 0.72, 0), Color(0.16, 0.2, 0.28), 0.13, 0.72)
    _add_hand(_left_arm)
    _add_hand(_right_arm)
    _add_shoe(_left_leg)
    _add_shoe(_right_leg)

    if accessory == "backpack":
        _add_box(Vector3(0, 1.13, -0.28), Vector3(0.42, 0.48, 0.2), clothing.darkened(0.32))
    elif accessory == "cap":
        _add_box(Vector3(0, 2.13, 0.12), Vector3(0.42, 0.06, 0.25), hair)
    elif accessory == "beanie":
        _add_box(Vector3(0, 2.13, 0), Vector3(0.45, 0.16, 0.43), clothing.darkened(0.15))
    elif accessory == "headphones":
        _add_box(Vector3(0, 2.02, -0.005), Vector3(0.62, 0.07, 0.07), Color(0.12, 0.13, 0.16))
        for side in [-1.0, 1.0]:
            _add_sphere(Vector3(side * 0.28, 1.9, 0), 0.09, Color(0.12, 0.13, 0.16))
    elif accessory == "glasses":
        for side in [-1.0, 1.0]:
            _add_box(Vector3(side * 0.095, 1.9, 0.252), Vector3(0.12, 0.07, 0.025), Color(0.12, 0.14, 0.17))

    var name_tag := Label3D.new()
    name_tag.text = display_name + "  ·  " + occupation
    name_tag.position.y = 2.42
    name_tag.font_size = 24
    name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    name_tag.modulate = Color(0.97, 0.95, 0.87)
    name_tag.outline_size = 5
    _visual_root.add_child(name_tag)



func _build_ambient_appearance(clothing: Color, hair: Color, accessory: String) -> void:
    _visual_root = Node3D.new()
    _visual_root.name = "Appearance"
    add_child(_visual_root)
    var torso := MeshInstance3D.new()
    var torso_mesh := CapsuleMesh.new()
    torso_mesh.radius = 0.31
    torso_mesh.height = 0.9
    torso.mesh = torso_mesh
    torso.position.y = 1.12
    torso.material_override = _material(clothing)
    _visual_root.add_child(torso)
    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.24
    head_mesh.height = 0.48
    head.mesh = head_mesh
    head.position.y = 1.82
    head.material_override = _material(_skin_color)
    _visual_root.add_child(head)
    var hair_cap := MeshInstance3D.new()
    var hair_mesh := SphereMesh.new()
    hair_mesh.radius = 0.255
    hair_mesh.height = 0.25
    hair_cap.mesh = hair_mesh
    hair_cap.position.y = 2.0
    hair_cap.material_override = _material(hair)
    _visual_root.add_child(hair_cap)
    _left_arm = _make_limb(Vector3(-0.36, 1.4, 0), clothing, 0.09, 0.58)
    _right_arm = _make_limb(Vector3(0.36, 1.4, 0), clothing, 0.09, 0.58)
    _left_leg = _make_limb(Vector3(-0.15, 0.69, 0), Color(0.15, 0.18, 0.24), 0.115, 0.68)
    _right_leg = _make_limb(Vector3(0.15, 0.69, 0), Color(0.15, 0.18, 0.24), 0.115, 0.68)
    if accessory == "cap":
        _add_box(Vector3(0, 2.08, 0.1), Vector3(0.38, 0.05, 0.22), hair)
    elif accessory == "backpack":
        _add_box(Vector3(0, 1.12, -0.25), Vector3(0.36, 0.4, 0.16), clothing.darkened(0.3))


func _make_limb(origin: Vector3, tint: Color, radius: float, length: float) -> Node3D:
    var pivot := Node3D.new()
    pivot.position = origin
    _visual_root.add_child(pivot)
    var mesh_instance := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = length
    mesh_instance.mesh = mesh
    mesh_instance.position.y = -length * 0.42
    mesh_instance.material_override = _material(tint)
    pivot.add_child(mesh_instance)
    return pivot


func _add_hand(parent: Node3D) -> void:
    var hand := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.105
    mesh.height = 0.18
    hand.mesh = mesh
    hand.position.y = -0.65
    hand.material_override = _material(_skin_color)
    parent.add_child(hand)


func _add_shoe(parent: Node3D) -> void:
    var shoe := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.24, 0.13, 0.38)
    shoe.mesh = mesh
    shoe.position = Vector3(0, -0.68, 0.075)
    shoe.material_override = _material(Color(0.09, 0.1, 0.13))
    parent.add_child(shoe)


func _add_box(pos: Vector3, size: Vector3, tint: Color) -> void:
    var item := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    item.mesh = mesh
    item.position = pos
    item.material_override = _material(tint)
    _visual_root.add_child(item)


func _add_sphere(pos: Vector3, radius: float, tint: Color) -> void:
    var item := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    item.mesh = mesh
    item.position = pos
    item.material_override = _material(tint)
    _visual_root.add_child(item)


func _material(tint: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = 0.78
    return material


func _on_body_entered(body: Node3D) -> void:
    if body.is_in_group("player"):
        player_entered.emit(self)


func _on_body_exited(body: Node3D) -> void:
    if body.is_in_group("player"):
        player_exited.emit(self)
