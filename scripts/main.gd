extends Node3D

const MIKU_PATH := "res://assets/characters/anime_npcs/miku_nakano.glb"

const WALK_SPEED := 5.2
const RUN_SPEED := 8.0
const JUMP_VELOCITY := 5.0
const GRAVITY := 18.0
const CITY_SPACING := 28.0

var player: CharacterBody3D
var miku_visual: Node3D
var camera_rig: Node3D
var camera: Camera3D
var status_label: Label
var camera_yaw := 0.0
var camera_pitch := -0.18
var look_touch_active := false
var last_touch_position := Vector2.ZERO
var animation_player: AnimationPlayer


func _ready() -> void:
	_setup_input()
	_build_world()
	_spawn_player()
	_build_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _setup_input() -> void:
	var actions := ["move_forward", "move_back", "move_left", "move_right", "jump", "sprint", "interact"]
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)

	_add_key("move_forward", KEY_W)
	_add_key("move_forward", KEY_UP)
	_add_key("move_back", KEY_S)
	_add_key("move_back", KEY_DOWN)
	_add_key("move_left", KEY_A)
	_add_key("move_left", KEY_LEFT)
	_add_key("move_right", KEY_D)
	_add_key("move_right", KEY_RIGHT)
	_add_key("jump", KEY_SPACE)
	_add_key("sprint", KEY_SHIFT)
	_add_key("interact", KEY_E)


func _add_key(action: String, keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	InputMap.action_add_event(action, event)


func _build_world() -> void:
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.48, 0.68, 0.82)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.78, 0.84, 0.94)
	environment.ambient_light_energy = 0.85
	environment_node.environment = environment
	add_child(environment_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = 1.25
	add_child(sun)

	_make_ground()
	_make_city()
	_make_decor()


func _make_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	add_child(ground)

	var mesh_instance := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(220.0, 220.0)
	mesh_instance.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.31, 0.48, 0.34)
	material.roughness = 1.0
	mesh_instance.material_override = material
	ground.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(220.0, 0.3, 220.0)
	collision.shape = shape
	collision.position.y = -0.16
	ground.add_child(collision)


func _make_city() -> void:
	var road_material := _material(Color(0.13, 0.15, 0.17))
	var line_material := _material(Color(0.88, 0.82, 0.56))
	for offset in [-CITY_SPACING, 0.0, CITY_SPACING]:
		_add_box("Road_X", Vector3(12.0, 0.04, 220.0), Vector3(offset, 0.015, 0.0), road_material, false)
		_add_box("Road_Z", Vector3(220.0, 0.04, 12.0), Vector3(0.0, 0.016, offset), road_material, false)
		_add_box("RoadLine_X", Vector3(0.12, 0.025, 220.0), Vector3(offset, 0.045, 0.0), line_material, false)
		_add_box("RoadLine_Z", Vector3(220.0, 0.025, 0.12), Vector3(0.0, 0.046, offset), line_material, false)

	var building_colors := [
		Color(0.70, 0.72, 0.76),
		Color(0.77, 0.68, 0.57),
		Color(0.55, 0.66, 0.72),
		Color(0.78, 0.77, 0.68),
		Color(0.62, 0.66, 0.60)
	]
	var index := 0
	for x in [-1, 0, 1]:
		for z in [-1, 0, 1]:
			if x == 0 and z == 0:
				continue
			var center := Vector3(float(x) * CITY_SPACING + 14.0, 0.0, float(z) * CITY_SPACING + 14.0)
			var width := 9.0 + float((index % 3) * 1.5)
			var depth := 9.0 + float(((index + 1) % 3) * 1.2)
			var height := 7.0 + float((index % 4) * 3.0)
			var color: Color = building_colors[index % building_colors.size()]
			_add_building("Building_%02d" % index, Vector3(width, height, depth), center + Vector3(0.0, height * 0.5, 0.0), color)
			index += 1


func _make_decor() -> void:
	for x in [-18.0, 18.0]:
		for z in [-12.0, 12.0]:
			var trunk_material := _material(Color(0.34, 0.23, 0.15))
			var leaves_material := _material(Color(0.18, 0.42, 0.25))
			_add_box("TreeTrunk", Vector3(0.45, 2.0, 0.45), Vector3(x, 1.0, z), trunk_material, false)
			var crown := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 1.25
			sphere.height = 2.5
			crown.mesh = sphere
			crown.position = Vector3(x, 2.8, z)
			crown.material_override = leaves_material
			add_child(crown)


func _material(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.88
	return result


func _add_box(node_name: String, size: Vector3, position: Vector3, material: Material, solid: bool) -> void:
	var mesh_instance := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = material
	mesh_instance.position = position
	mesh_instance.name = node_name
	if solid:
		var body := StaticBody3D.new()
		body.position = position
		add_child(body)
		mesh_instance.position = Vector3.ZERO
		body.add_child(mesh_instance)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		body.add_child(collision)
	else:
		add_child(mesh_instance)


func _add_building(node_name: String, size: Vector3, position: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = position
	add_child(body)

	var mesh_instance := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = _material(color)
	body.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

	# Simple window bands make the block read as a small city rather than empty boxes.
	var windows := MeshInstance3D.new()
	var window_mesh := BoxMesh.new()
	window_mesh.size = Vector3(size.x * 0.82, 0.12, 0.025)
	windows.mesh = window_mesh
	windows.position = Vector3(0.0, 0.0, -size.z * 0.5 - 0.02)
	windows.material_override = _material(Color(0.25, 0.39, 0.48))
	body.add_child(windows)


func _spawn_player() -> void:
	player = CharacterBody3D.new()
	player.name = "MikuPlayer"
	player.position = Vector3(0.0, 0.4, 5.0)
	add_child(player)

	var capsule := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.36
	capsule_shape.height = 1.65
	capsule.shape = capsule_shape
	capsule.position.y = 0.82
	player.add_child(capsule)

	if ResourceLoader.exists(MIKU_PATH):
		var packed := load(MIKU_PATH) as PackedScene
		if packed:
			miku_visual = packed.instantiate() as Node3D
			if miku_visual:
				miku_visual.name = "MikuNakano"
				miku_visual.position.y = -0.82
				miku_visual.scale = Vector3.ONE
				player.add_child(miku_visual)
				_find_animation_player()
	else:
		push_warning("Miku model is missing: " + MIKU_PATH)

	camera_rig = Node3D.new()
	camera_rig.name = "ThirdPersonCameraRig"
	add_child(camera_rig)
	camera_rig.global_position = player.global_position + Vector3(0.0, 1.45, 0.0)

	var spring_arm := SpringArm3D.new()
	spring_arm.spring_length = 5.2
	spring_arm.margin = 0.15
	camera_rig.add_child(spring_arm)

	camera = Camera3D.new()
	camera.current = true
	camera.fov = 72.0
	spring_arm.add_child(camera)
	_update_camera_rotation()


func _find_animation_player() -> void:
	if miku_visual == null:
		return
	var players := miku_visual.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	animation_player = players[0] as AnimationPlayer


func _play_miku_animation(moving: bool, running: bool) -> void:
	if animation_player == null:
		return
	var wanted := "idle"
	if running:
		wanted = "run"
	elif moving:
		wanted = "walk"
	for animation_name in animation_player.get_animation_list():
		var lower := animation_name.to_lower()
		if lower.contains(wanted):
			if animation_player.current_animation != animation_name:
				animation_player.play(animation_name)
			return


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if Input.is_action_just_pressed("interact") and status_label:
		status_label.text = "Пока здесь нет объектов для взаимодействия."

	var input_vector := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	input_vector = input_vector.limit_length()

	var move_direction := Vector3.ZERO
	if input_vector.length() > 0.05:
		var basis := Basis(Vector3.UP, camera_yaw)
		move_direction = (basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()

	var speed := RUN_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED
	player.velocity.x = move_direction.x * speed
	player.velocity.z = move_direction.z * speed

	if not player.is_on_floor():
		player.velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump"):
		player.velocity.y = JUMP_VELOCITY

	player.move_and_slide()

	if move_direction.length() > 0.05 and miku_visual:
		var target_angle := atan2(-move_direction.x, -move_direction.z)
		miku_visual.rotation.y = lerp_angle(miku_visual.rotation.y, target_angle, delta * 10.0)

	_play_miku_animation(move_direction.length() > 0.05, speed == RUN_SPEED and move_direction.length() > 0.05)
	if camera_rig:
		camera_rig.global_position = player.global_position + Vector3(0.0, 1.45, 0.0)


func _update_camera_rotation() -> void:
	if camera_rig:
		camera_rig.rotation.y = camera_yaw
		camera_rig.rotation.x = camera_pitch


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw -= event.relative.x * 0.003
		camera_pitch = clampf(camera_pitch - event.relative.y * 0.0025, -0.85, 0.35)
		_update_camera_rotation()
	elif event is InputEventScreenTouch:
		if event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * 0.42:
			look_touch_active = true
			last_touch_position = event.position
		elif not event.pressed:
			look_touch_active = false
	elif event is InputEventScreenDrag and look_touch_active:
		camera_yaw -= event.relative.x * 0.006
		camera_pitch = clampf(camera_pitch - event.relative.y * 0.004, -0.85, 0.35)
		_update_camera_rotation()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	add_child(hud)

	var hint := Label.new()
	hint.text = "SAN VERO  •  СВОБОДНОЕ ИССЛЕДОВАНИЕ"
	hint.position = Vector2(22.0, 18.0)
	hint.add_theme_font_size_override("font_size", 18)
	hud.add_child(hint)

	status_label = Label.new()
	status_label.text = "WASD — движение  •  мышь — камера  •  E — действие"
	status_label.position = Vector2(22.0, 48.0)
	status_label.add_theme_font_size_override("font_size", 14)
	status_label.modulate = Color(0.9, 0.94, 0.97)
	hud.add_child(status_label)

	_add_touch_button(hud, "↑", Vector2(92.0, -174.0), "move_forward", false)
	_add_touch_button(hud, "↓", Vector2(92.0, -76.0), "move_back", false)
	_add_touch_button(hud, "←", Vector2(42.0, -125.0), "move_left", false)
	_add_touch_button(hud, "→", Vector2(142.0, -125.0), "move_right", false)
	_add_touch_button(hud, "БЕГ", Vector2(-210.0, -92.0), "sprint", false)
	_add_touch_button(hud, "ПРЫЖОК", Vector2(-210.0, -158.0), "jump", false)


func _add_touch_button(parent: CanvasLayer, caption: String, offset: Vector2, action: String, just_pressed: bool) -> void:
	var button := Button.new()
	button.text = caption
	button.size = Vector2(76.0, 58.0)
	button.position = offset
	button.anchor_left = 0.0 if offset.x >= 0.0 else 1.0
	button.anchor_right = button.anchor_left
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = offset.x
	button.offset_right = offset.x + 76.0
	button.offset_top = offset.y
	button.offset_bottom = offset.y + 58.0
	button.modulate = Color(1.0, 1.0, 1.0, 0.78)
	parent.add_child(button)
	if just_pressed:
		button.pressed.connect(func() -> void: Input.action_press(action))
	else:
		button.button_down.connect(func() -> void: Input.action_press(action))
		button.button_up.connect(func() -> void: Input.action_release(action))
