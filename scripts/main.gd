extends Node3D

const MIKU_PATH := "res://assets/characters/anime_npcs/miku_nakano.glb"

var player: Node3D
var camera: Camera3D
var hand_root: Node3D
var target: Node3D
var menu_layer: CanvasLayer
var game_layer: CanvasLayer
var move_input := Vector2.ZERO
var move_touch := -1
var look_touch := -1
var last_look := Vector2.ZERO
var sprint_held := false
var joystick_knob: Panel
var sprint_button: Button
var attack_button: Button
var player_speed := 3.8
var target_health := 100
var target_hp_label: Label3D
var damage_number_index := 0
var attack_cooldown := 0.0
var target_is_ragdoll := false
var ragdoll_body: RigidBody3D
var is_carrying_miku := false
var pickup_button: Button

func _ready() -> void:
	_build_world()
	_spawn_player()
	_build_ui()

func _process(delta: float) -> void:
	_update_movement(delta)
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	if target_hp_label != null and is_instance_valid(target_hp_label) and target != null and is_instance_valid(target):
		target_hp_label.global_position = target.global_position + Vector3(0, 2.35, 0)
	if is_carrying_miku and ragdoll_body != null and is_instance_valid(ragdoll_body) and camera != null:
		ragdoll_body.global_position = camera.global_position + (-camera.global_basis.z * 1.25) + Vector3(0, -0.55, 0)
		ragdoll_body.global_rotation = camera.global_rotation
	if pickup_button != null and is_instance_valid(pickup_button):
		var can_pickup := ragdoll_body != null and is_instance_valid(ragdoll_body) and not is_carrying_miku and player.global_position.distance_to(ragdoll_body.global_position) < 3.0
		pickup_button.visible = can_pickup or is_carrying_miku
		pickup_button.text = "ВЗАИМОДЕЙСТВИЕ" if is_carrying_miku else "ВЗАИМОДЕЙСТВИЕ"

func _input(event: InputEvent) -> void:
	var size := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if touch.position.x < size.x * 0.46 and touch.position.y > size.y * 0.48 and move_touch == -1:
				move_touch = touch.index
				_update_joystick(touch.position, size)
			elif touch.position.x > size.x * 0.50 and touch.position.y < size.y * 0.76 and look_touch == -1:
				look_touch = touch.index
				last_look = touch.position
		else:
			if touch.index == move_touch:
				move_touch = -1
				move_input = Vector2.ZERO
				_update_knob()
			if touch.index == look_touch:
				look_touch = -1
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == move_touch:
			_update_joystick(drag.position, size)
		elif drag.index == look_touch and player != null and camera != null:
			var difference := drag.position - last_look
			player.rotate_y(-difference.x * 0.006)
			camera.rotation.x = clamp(camera.rotation.x - difference.y * 0.004, -1.0, 1.0)
			last_look = drag.position

func _update_joystick(position: Vector2, view_size: Vector2) -> void:
	var center := Vector2(105.0, view_size.y - 105.0)
	var offset := position - center
	if offset.length() > 62.0:
		offset = offset.normalized() * 62.0
	move_input = Vector2(offset.x / 62.0, offset.y / 62.0)
	_update_knob()

func _update_knob() -> void:
	if joystick_knob != null:
		joystick_knob.position = Vector2(48, 48) + move_input * 48.0

func _update_movement(delta: float) -> void:
	if player == null or game_layer == null or not game_layer.visible:
		return
	if move_input.length() < 0.12:
		return
	var local_direction := Vector3(move_input.x, 0.0, move_input.y)
	var direction := (player.global_basis.x * local_direction.x + player.global_basis.z * local_direction.z).normalized()
	var speed := 7.2 if sprint_held else player_speed
	player.global_position += direction * speed * delta

func _build_world() -> void:
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.43, 0.46, 0.50)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.86, 0.88, 0.92)
	environment.ambient_light_energy = 0.9
	environment_node.environment = environment
	add_child(environment_node)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48, -25, 0)
	light.light_energy = 1.1
	add_child(light)

	var city_script = load("res://scripts/city_generator.gd")
	if city_script != null:
		var city = city_script.new()
		city.build(self)
	else:
		push_error("City generator missing")

func _add_box(parent: Node, node_name: String, at: Vector3, dimensions: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = at
	parent.add_child(body)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.9
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)

func _spawn_player() -> void:
	player = Node3D.new()
	player.name = "FirstPersonPlayer"
	player.rotation.y = PI
	add_child(player)

	camera = Camera3D.new()
	camera.name = "FirstPersonCamera"
	camera.position = Vector3(0, 1.45, -0.35)
	camera.fov = 82.0
	player.add_child(camera)
	camera.current = true

	if ResourceLoader.exists(MIKU_PATH):
		var packed := load(MIKU_PATH) as PackedScene
		if packed != null:
			var visual := packed.instantiate() as Node3D
			if visual != null:
				visual.name = "HiddenMikuBody"
				visual.position = Vector3.ZERO
				visual.rotation.y = PI
				player.add_child(visual)
				_hide_meshes(visual)
	else:
		push_warning("Miku model missing: " + MIKU_PATH)

	_create_first_person_hand()

func _hide_meshes(root: Node) -> void:
	if root is MeshInstance3D:
		(root as MeshInstance3D).visible = false
	for child in root.get_children():
		_hide_meshes(child)

func _create_first_person_hand() -> void:
	hand_root = Node3D.new()
	hand_root.name = "OnlyVisibleMikuHand"
	hand_root.position = Vector3(0.38, -0.34, -0.62)
	hand_root.rotation_degrees = Vector3(-12, 0, -18)
	camera.add_child(hand_root)

	var sleeve_material := _material(Color(0.12, 0.15, 0.25))
	var cuff_material := _material(Color(0.94, 0.93, 0.88))
	var skin_material := _material(Color(0.94, 0.73, 0.65))

	_add_capsule(hand_root, "MikuUniformSleeve", Vector3(-0.02, -0.16, -0.01), 0.095, 0.48, sleeve_material)
	_add_cylinder(hand_root, "WhiteCuff", Vector3(-0.005, -0.39, -0.03), 0.095, 0.07, cuff_material)
	_add_sphere(hand_root, "Palm", Vector3(0.005, -0.48, -0.07), Vector3(0.085, 0.09, 0.065), skin_material)
	for i in range(4):
		_add_capsule(hand_root, "Finger" + str(i), Vector3(-0.05 + float(i) * 0.033, -0.54, -0.12), 0.018, 0.105, skin_material)
	_add_capsule(hand_root, "Thumb", Vector3(0.085, -0.49, -0.09), 0.022, 0.10, skin_material)

func _material(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.86
	return material

func _add_capsule(parent: Node, node_name: String, at: Vector3, radius: float, height: float, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = node_name
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	part.mesh = mesh
	part.position = at
	part.material_override = material
	parent.add_child(part)

func _add_cylinder(parent: Node, node_name: String, at: Vector3, radius: float, height: float, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	part.mesh = mesh
	part.position = at
	part.material_override = material
	parent.add_child(part)

func _add_sphere(parent: Node, node_name: String, at: Vector3, dimensions: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = 0.1
	mesh.height = 0.2
	part.mesh = mesh
	part.position = at
	part.scale = dimensions / 0.1
	part.material_override = material
	parent.add_child(part)

func _spawn_target() -> void:
	if target != null and is_instance_valid(target):
		target.queue_free()
	if target_hp_label != null and is_instance_valid(target_hp_label):
		target_hp_label.queue_free()
	target = null
	target_is_ragdoll = false
	ragdoll_body = null
	is_carrying_miku = false
	target_health = 100
	if not ResourceLoader.exists(MIKU_PATH):
		push_warning("Miku model missing: " + MIKU_PATH)
		return
	var packed := load(MIKU_PATH) as PackedScene
	if packed == null:
		push_warning("Could not load Miku model")
		return
	target = packed.instantiate() as Node3D
	if target == null:
		return
	target.name = "MikuNPC"
	target.position = Vector3(0, 0, 4.0)
	target.rotation.y = 0.0
	add_child(target)
	_create_target_health_display()

func _create_target_health_display() -> void:
	target_hp_label = Label3D.new()
	target_hp_label.name = "MikuHealthDisplay"
	target_hp_label.text = "MIKU  100 / 100"
	target_hp_label.font_size = 48
	target_hp_label.pixel_size = 0.006
	target_hp_label.outline_size = 10
	target_hp_label.modulate = Color(1.0, 0.88, 0.68)
	target_hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	target_hp_label.no_depth_test = true
	target_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(target_hp_label)
	target_hp_label.global_position = target.global_position + Vector3(0, 2.35, 0)

func _try_hit_target() -> void:
	if attack_cooldown > 0.0 or target == null or not is_instance_valid(target) or target_is_ragdoll:
		return
	attack_cooldown = 0.42
	var to_target := target.global_position - player.global_position
	var flat_to_target := Vector3(to_target.x, 0.0, to_target.z)
	var forward := -player.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	if flat_to_target.length() > 2.5 or forward.dot(flat_to_target.normalized()) < 0.55:
		return
	var damage := 20
	target_health = maxi(0, target_health - damage)
	if target_hp_label != null and is_instance_valid(target_hp_label):
		# HP stays internal; the player only sees floating hit numbers.
	_show_damage_number(damage, target.global_position + Vector3(randf_range(-0.42, 0.42), 1.65 + float(damage_number_index % 4) * 0.16, 0))
	_react_to_hit()
	if target_health <= 0:
		_start_target_ragdoll()

func _show_damage_number(amount: int, at: Vector3) -> void:
	damage_number_index += 1
	var number := Label3D.new()
	number.name = "DamageNumber"
	number.text = str(amount)
	number.font_size = 88
	number.pixel_size = 0.009
	number.outline_size = 14
	number.modulate = Color(1.0, 0.92, 0.35)
	number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	number.no_depth_test = true
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(number)
	number.global_position = at
	number.scale = Vector3.ONE * 0.55
	var drift := Vector3(randf_range(-0.18, 0.18), 0.95 + float(damage_number_index % 3) * 0.12, 0)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(number, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(number, "position", number.position + drift, 0.82).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(number, "modulate:a", 0.0, 0.82).set_delay(0.18)
	tween.chain().tween_callback(number.queue_free)

func _react_to_hit() -> void:
	if target == null or not is_instance_valid(target):
		return
	var away := (target.global_position - player.global_position).normalized()
	var original := target.position
	var recoil := original + Vector3(away.x * 0.16, 0.04, away.z * 0.16)
	var tween := create_tween()
	tween.tween_property(target, "position", recoil, 0.07)
	tween.tween_property(target, "position", original, 0.18)

func _start_target_ragdoll() -> void:
	if target == null or not is_instance_valid(target):
		return
	target_is_ragdoll = true
	var old_transform := target.global_transform
	var old_parent := target.get_parent()
	old_parent.remove_child(target)
	var ragdoll := RigidBody3D.new()
	ragdoll_body = ragdoll
	ragdoll.name = "MikuRagdoll"
	ragdoll.mass = 48.0
	ragdoll.linear_damp = 0.35
	ragdoll.angular_damp = 1.2
	old_parent.add_child(ragdoll)
	ragdoll.global_transform = old_transform
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.65
	collision.shape = capsule
	collision.position.y = 0.85
	ragdoll.add_child(collision)
	ragdoll.add_child(target)
	target.transform = Transform3D.IDENTITY
	target = null
	if target_hp_label != null and is_instance_valid(target_hp_label):
		target_hp_label.text = "K.O."
		target_hp_label.modulate = Color(1.0, 0.78, 0.2)
		var label_to_remove := target_hp_label
		target_hp_label = null
		get_tree().create_timer(1.1).timeout.connect(func():
			if is_instance_valid(label_to_remove):
				label_to_remove.queue_free()
		)
	var away := (ragdoll.global_position - player.global_position).normalized()
	ragdoll.apply_central_impulse(away * 5.5 + Vector3.UP * 3.2)
	ragdoll.apply_torque_impulse(Vector3(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0), randf_range(-2.0, 2.0)))

func _toggle_pickup_miku() -> void:
	if ragdoll_body == null or not is_instance_valid(ragdoll_body):
		return
	if is_carrying_miku:
		is_carrying_miku = false
		ragdoll_body.freeze = false
		ragdoll_body.sleeping = false
		var throw_direction := -camera.global_basis.z
		ragdoll_body.apply_central_impulse(throw_direction * 2.0 + Vector3.UP * 0.6)
	else:
		if player.global_position.distance_to(ragdoll_body.global_position) > 3.0:
			return
		is_carrying_miku = true
		ragdoll_body.freeze = true
		ragdoll_body.linear_velocity = Vector3.ZERO
		ragdoll_body.angular_velocity = Vector3.ZERO

func _build_ui() -> void:
	menu_layer = CanvasLayer.new()
	menu_layer.name = "MainMenu"
	add_child(menu_layer)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.015, 0.02, 0.035, 0.72)
	menu_layer.add_child(shade)
	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-210, -145)
	panel.size = Vector2(420, 290)
	menu_layer.add_child(panel)
	var title := Label.new()
	title.text = "SAN VERO"
	title.position = Vector2(35, 35)
	title.size = Vector2(350, 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	panel.add_child(title)
	var play := Button.new()
	play.text = "ИГРАТЬ"
	play.position = Vector2(55, 170)
	play.size = Vector2(310, 66)
	play.add_theme_font_size_override("font_size", 23)
	play.pressed.connect(_start_game)
	panel.add_child(play)

	game_layer = CanvasLayer.new()
	game_layer.name = "GameUI"
	add_child(game_layer)
	var hud := Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game_layer.add_child(hud)

	var back := Button.new()
	back.text = "В МЕНЮ"
	back.position = Vector2(24, 22)
	back.size = Vector2(125, 46)
	back.pressed.connect(_back_to_menu)
	hud.add_child(back)

	var joystick := Panel.new()
	joystick.name = "MoveJoystick"
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.position = Vector2(30, -180)
	joystick.size = Vector2(150, 150)
	joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var joystick_style := StyleBoxFlat.new()
	joystick_style.bg_color = Color(0.05, 0.07, 0.09, 0.48)
	joystick_style.corner_radius_top_left = 75
	joystick_style.corner_radius_top_right = 75
	joystick_style.corner_radius_bottom_left = 75
	joystick_style.corner_radius_bottom_right = 75
	joystick_style.border_width_left = 2
	joystick_style.border_width_top = 2
	joystick_style.border_width_right = 2
	joystick_style.border_width_bottom = 2
	joystick_style.border_color = Color(0.75, 0.82, 0.88, 0.65)
	joystick.add_theme_stylebox_override("panel", joystick_style)
	hud.add_child(joystick)

	joystick_knob = Panel.new()
	joystick_knob.position = Vector2(48, 48)
	joystick_knob.size = Vector2(54, 54)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(0.76, 0.82, 0.87, 0.82)
	knob_style.corner_radius_top_left = 27
	knob_style.corner_radius_top_right = 27
	knob_style.corner_radius_bottom_left = 27
	knob_style.corner_radius_bottom_right = 27
	joystick_knob.add_theme_stylebox_override("panel", knob_style)
	joystick.add_child(joystick_knob)

	attack_button = Button.new()
	attack_button.text = "УДАР"
	attack_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	attack_button.position = Vector2(-126, -122)
	attack_button.size = Vector2(104, 104)
	attack_button.add_theme_font_size_override("font_size", 19)
	attack_button.pressed.connect(_animate_hand)
	hud.add_child(attack_button)

	sprint_button = Button.new()
	sprint_button.text = "СПРИНТ"
	sprint_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	sprint_button.position = Vector2(-270, -112)
	sprint_button.size = Vector2(126, 70)
	sprint_button.add_theme_font_size_override("font_size", 17)
	sprint_button.button_down.connect(func(): sprint_held = true)
	sprint_button.button_up.connect(func(): sprint_held = false)
	hud.add_child(sprint_button)

	pickup_button = Button.new()
	pickup_button.text = "ВЗАИМОДЕЙСТВИЕ"
	pickup_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	pickup_button.position = Vector2(-285, -205)
	pickup_button.size = Vector2(250, 64)
	pickup_button.add_theme_font_size_override("font_size", 19)
	pickup_button.visible = false
	pickup_button.pressed.connect(_toggle_pickup_miku)
	hud.add_child(pickup_button)

	game_layer.visible = false

func _animate_hand() -> void:
	if hand_root == null or not is_instance_valid(hand_root):
		return
	var start_rotation := hand_root.rotation
	var start_position := hand_root.position
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(hand_root, "rotation", start_rotation + Vector3(deg_to_rad(-42), 0, 0), 0.09)
	tween.tween_property(hand_root, "position", start_position + Vector3(0, 0.02, -0.24), 0.09)
	tween.chain().set_parallel(true)
	tween.tween_property(hand_root, "rotation", start_rotation, 0.17)
	tween.tween_property(hand_root, "position", start_position, 0.17)
	_try_hit_target()

func _start_game() -> void:
	menu_layer.visible = false
	game_layer.visible = true
	_spawn_target()

func _back_to_menu() -> void:
	game_layer.visible = false
	menu_layer.visible = true
	move_input = Vector2.ZERO
	sprint_held = false
