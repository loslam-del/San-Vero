extends Node3D

const MIKU_PATH := "res://assets/characters/anime_npcs/miku_nakano.glb"
const WALK_ANIMATION_PATH := "res://assets/miku_nakano_walk.glb"
const SLAP_ANIMATION_PATH := "res://assets/miku_nakano_slap.glb"
const ROOM_SIZE := 80.0
const ROOM_HEIGHT := 24.0
const WALL_THICKNESS := 1.0

var miku: Node3D
var miku_animation_player: AnimationPlayer
var player_camera: Camera3D
var first_person_arm: Node3D
var opponent: Node3D
var opponent_animation_player: AnimationPlayer
var opponent_hp := 100
var opponent_dead := false
var attack_in_progress := false
var menu_layer: CanvasLayer
var game_layer: CanvasLayer
var idle_animation := ""
var walk_animation := "Test_Walk"
var slap_animation := "Test_Slap"
const ATTACK_RECOVERY_COOLDOWN := 0.3
var stacked_damage_label: Label3D
var stacked_damage_tween: Tween
var stacked_damage_total := 0
var last_damage_time_msec := 0
var corpse_root: Node3D
var corpse_carried := false
var interaction_button: Button
var move_input := Vector2.ZERO
var move_touch_index := -1
var look_touch_index := -1
var last_look_position := Vector2.ZERO
var sprint_held := false
var move_joystick: Panel
var move_knob: Panel
var sprint_button: Button
var ambient_npcs: Array[Node3D] = []
var player_was_moving := false

func _ready() -> void:
	_build_test_room()
	_spawn_miku()
	_build_ui()

func _process(delta: float) -> void:
	_update_interaction_button()
	_update_player_movement(delta)

func _input(event: InputEvent) -> void:
	var view_size := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if touch.position.x < view_size.x * 0.46 and touch.position.y > view_size.y * 0.48 and move_touch_index == -1:
				move_touch_index = touch.index
				_update_move_touch(touch.position, view_size)
			elif touch.position.x > view_size.x * 0.52 and not (touch.position.y > view_size.y * 0.76 and touch.position.x > view_size.x * 0.58):
				look_touch_index = touch.index
				last_look_position = touch.position
		else:
			if touch.index == move_touch_index:
				move_touch_index = -1
				move_input = Vector2.ZERO
				_update_joystick_visual()
			if touch.index == look_touch_index:
				look_touch_index = -1
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == move_touch_index:
			_update_move_touch(drag.position, view_size)
		elif drag.index == look_touch_index and miku != null and player_camera != null:
			var look_delta := drag.position - last_look_position
			miku.rotate_y(-look_delta.x * 0.006)
			player_camera.rotation.x = clamp(player_camera.rotation.x - look_delta.y * 0.004, -1.05, 1.05)
			last_look_position = drag.position

func _update_move_touch(position: Vector2, view_size: Vector2) -> void:
	var center := Vector2(105.0, view_size.y - 105.0)
	var offset := position - center
	if offset.length() > 62.0:
		offset = offset.normalized() * 62.0
	move_input = Vector2(offset.x / 62.0, offset.y / 62.0)
	_update_joystick_visual()

func _update_joystick_visual() -> void:
	if move_knob != null:
		move_knob.position = Vector2(75, 75) + move_input * 48.0 - Vector2(27, 27)

func _update_player_movement(delta: float) -> void:
	if miku == null or not is_instance_valid(miku) or not game_layer.visible:
		return
	var moving := move_input.length() > 0.12 and not attack_in_progress and not corpse_carried
	if moving:
		var local_direction := Vector3(move_input.x, 0.0, move_input.y)
		var world_direction := (miku.global_basis.x * local_direction.x + miku.global_basis.z * local_direction.z).normalized()
		var speed := 7.2 if sprint_held else 3.8
		miku.global_position += world_direction * speed * delta
		if miku_animation_player != null:
			var walk_path := "Walk/" + walk_animation
			if miku_animation_player.has_animation(walk_path):
				if not player_was_moving or miku_animation_player.current_animation != walk_path:
					miku_animation_player.play(walk_path, 0.12)
				miku_animation_player.speed_scale = 1.55 if sprint_held else 1.0
	else:
		if player_was_moving and not attack_in_progress:
			_play_idle()
		if miku_animation_player != null and not attack_in_progress:
			miku_animation_player.speed_scale = 1.0
	player_was_moving = moving


func _build_test_room() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.42, 0.45, 0.49)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.87, 0.92)
	env.ambient_light_energy = 0.85
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -25, 0)
	sun.light_energy = 1.0
	add_child(sun)

	var room := Node3D.new()
	room.name = "PlainTestCube"
	add_child(room)
	var wall_color := Color(0.48, 0.50, 0.53)
	_add_box_part(room, "Floor", Vector3(0, -0.5, 0), Vector3(30, 1, 30), Color(0.34, 0.36, 0.39))
	_add_box_part(room, "Ceiling", Vector3(0, 12.5, 0), Vector3(30, 1, 30), wall_color)
	_add_box_part(room, "BackWall", Vector3(0, 6, -15), Vector3(30, 12, 1), wall_color)
	_add_box_part(room, "FrontWall", Vector3(0, 6, 15), Vector3(30, 12, 1), wall_color)
	_add_box_part(room, "LeftWall", Vector3(-15, 6, 0), Vector3(1, 12, 30), wall_color)
	_add_box_part(room, "RightWall", Vector3(15, 6, 0), Vector3(1, 12, 30), wall_color)


func _add_cone(parent: Node, cone_position: Vector3, color: Color) -> void:
	var cone := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.04
	mesh.bottom_radius = 0.42
	mesh.height = 0.85
	cone.mesh = mesh
	cone.position = cone_position + Vector3(0, 0.43, 0)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	cone.material_override = material
	parent.add_child(cone)


func _add_box_part(parent: Node, part_name: String, part_position: Vector3, part_size: Vector3, color: Color) -> void:
	var part := StaticBody3D.new()
	part.name = part_name
	part.position = part_position
	parent.add_child(part)

	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = part_size
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	mesh_instance.material_override = material
	part.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = part_size
	collision.shape = shape
	part.add_child(collision)

func _spawn_miku() -> void:
	if not ResourceLoader.exists(MIKU_PATH):
		push_warning("Miku model not found: " + MIKU_PATH)
		return
	var packed := load(MIKU_PATH) as PackedScene
	if packed == null:
		push_warning("Miku model could not be loaded.")
		return
	miku = packed.instantiate() as Node3D
	if miku == null:
		push_warning("Miku model root is not Node3D.")
		return
	miku.name = "MikuNakano_Player"
	miku.position = Vector3.ZERO
	miku.rotation.y = PI
	miku.scale = Vector3.ONE
	add_child(miku)

	# Камеру создаём сразу после добавления модели. Даже если в GLB нет
	# AnimationPlayer, игрок всё равно должен видеть сцену, а не пустой экран.
	_setup_player_camera()

	miku_animation_player = _find_animation_player(miku)
	if miku_animation_player == null:
		push_warning("В базовой модели Мику не найден AnimationPlayer; камера оставлена активной.")
		return

	idle_animation = _find_idle_animation(miku_animation_player)
	_import_animation(WALK_ANIMATION_PATH, "Walk", walk_animation, true)
	_import_animation(SLAP_ANIMATION_PATH, "Slap", slap_animation, false)
	miku_animation_player.animation_finished.connect(_on_miku_animation_finished)
	if idle_animation != "":
		miku_animation_player.play(idle_animation)
	else:
		push_warning("В базовой модели не найдена Idle-анимация.")

func _setup_player_camera() -> void:
	var model_bounds := AABB()
	var has_bounds := false
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(miku, meshes)
	for mesh_instance in meshes:
		if mesh_instance.mesh == null:
			continue
		var local_transform := miku.global_transform.affine_inverse() * mesh_instance.global_transform
		var mesh_bounds: AABB = local_transform * mesh_instance.get_aabb()
		if not has_bounds:
			model_bounds = mesh_bounds
			has_bounds = true
		else:
			model_bounds = model_bounds.merge(mesh_bounds)

	var camera_height := 1.35
	if has_bounds:
		# Камера чуть ниже головы — примерно на уровне верхней части груди.
		camera_height = model_bounds.position.y + model_bounds.size.y * 0.73

	var camera := Camera3D.new()
	camera.name = "FirstPersonCamera"
	# Сдвиг вперёд выводит камеру из головы/туловища; наклон вниз убран.
	camera.position = Vector3(0.0, camera_height, -0.42)
	camera.rotation_degrees = Vector3.ZERO
	camera.fov = 82.0
	miku.add_child(camera)
	camera.current = true
	player_camera = camera
	_hide_player_model_and_create_arm(camera)


func _hide_player_model_and_create_arm(camera: Camera3D) -> void:
	# Исходная модель остаётся корнем игрока для движения и поворота,
	# но её геометрия скрывается: в первом лице видна только рука.
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(miku, meshes)
	for mesh_instance in meshes:
		mesh_instance.visible = false

	first_person_arm = Node3D.new()
	first_person_arm.name = "FirstPersonArm"
	first_person_arm.position = Vector3(0.39, -0.34, -0.62)
	first_person_arm.rotation_degrees = Vector3(-12.0, 0.0, -18.0)
	camera.add_child(first_person_arm)

	var sleeve_material := StandardMaterial3D.new()
	sleeve_material.albedo_color = Color(0.12, 0.14, 0.22)
	sleeve_material.roughness = 0.82
	var cuff_material := StandardMaterial3D.new()
	cuff_material.albedo_color = Color(0.92, 0.92, 0.88)
	cuff_material.roughness = 0.9
	var skin_material := StandardMaterial3D.new()
	skin_material.albedo_color = Color(0.91, 0.68, 0.57)
	skin_material.roughness = 0.88

	var sleeve := MeshInstance3D.new()
	sleeve.name = "UniformSleeve"
	var sleeve_mesh := CapsuleMesh.new()
	sleeve_mesh.radius = 0.095
	sleeve_mesh.height = 0.52
	sleeve.mesh = sleeve_mesh
	sleeve.position = Vector3(-0.025, -0.17, -0.015)
	sleeve.rotation_degrees = Vector3(12.0, 0.0, 12.0)
	sleeve.material_override = sleeve_material
	first_person_arm.add_child(sleeve)

	var cuff := MeshInstance3D.new()
	cuff.name = "WhiteCuff"
	var cuff_mesh := CylinderMesh.new()
	cuff_mesh.top_radius = 0.094
	cuff_mesh.bottom_radius = 0.094
	cuff_mesh.height = 0.075
	cuff.mesh = cuff_mesh
	cuff.position = Vector3(-0.005, -0.405, -0.035)
	cuff.rotation_degrees = Vector3(12.0, 0.0, 12.0)
	cuff.material_override = cuff_material
	first_person_arm.add_child(cuff)

	var palm := MeshInstance3D.new()
	palm.name = "HandPalm"
	var palm_mesh := SphereMesh.new()
	palm_mesh.radius = 0.095
	palm_mesh.height = 0.18
	palm.mesh = palm_mesh
	palm.position = Vector3(0.005, -0.49, -0.075)
	palm.scale = Vector3(0.82, 1.0, 0.72)
	palm.material_override = skin_material
	first_person_arm.add_child(palm)

	for i in range(4):
		var finger := MeshInstance3D.new()
		finger.name = "Finger" + str(i + 1)
		var finger_mesh := CapsuleMesh.new()
		finger_mesh.radius = 0.021
		finger_mesh.height = 0.105
		finger.mesh = finger_mesh
		finger.position = Vector3(-0.052 + float(i) * 0.034, -0.535, -0.12)
		finger.rotation_degrees = Vector3(18.0, 0.0, -8.0 + float(i) * 5.0)
		finger.material_override = skin_material
		first_person_arm.add_child(finger)

	var thumb := MeshInstance3D.new()
	thumb.name = "Thumb"
	var thumb_mesh := CapsuleMesh.new()
	thumb_mesh.radius = 0.025
	thumb_mesh.height = 0.105
	thumb.mesh = thumb_mesh
	thumb.position = Vector3(0.085, -0.49, -0.09)
	thumb.rotation_degrees = Vector3(22.0, 0.0, -48.0)
	thumb.material_override = skin_material
	first_person_arm.add_child(thumb)


func _animate_first_person_arm_attack() -> void:
	if first_person_arm == null or not is_instance_valid(first_person_arm):
		return
	var start_rotation := first_person_arm.rotation
	var punch := create_tween()
	punch.tween_property(first_person_arm, "rotation", start_rotation * Basis(Vector3.RIGHT, deg_to_rad(-42.0)), 0.11)
	punch.tween_property(first_person_arm, "rotation", start_rotation, 0.18)
	await punch.finished

func _collect_meshes(root: Node, result: Array[MeshInstance3D]) -> void:
	if root is MeshInstance3D:
		result.append(root as MeshInstance3D)
	for child in root.get_children():
		_collect_meshes(child, result)

func _on_miku_animation_finished(animation_name: StringName) -> void:
	if String(animation_name) == "Slap/" + slap_animation:
		_play_idle()

func _spawn_opponent() -> void:
	if corpse_root != null and is_instance_valid(corpse_root):
		corpse_root.queue_free()
	elif opponent != null and is_instance_valid(opponent):
		opponent.queue_free()
	corpse_root = null
	corpse_carried = false
	if interaction_button != null:
		interaction_button.visible = false
	opponent_dead = false
	opponent_hp = 100
	var packed := load(MIKU_PATH) as PackedScene
	if packed == null:
		push_warning("Не удалось загрузить модель Мику для тренировочной цели.")
		return
	opponent = packed.instantiate() as Node3D
	if opponent == null:
		return
	opponent.name = "MikuTrainingTarget"
	opponent.scale = Vector3.ONE
	if miku != null:
		opponent.global_position = miku.global_transform * Vector3(0.0, 0.0, -3.0)
		opponent.rotation.y = 0.0
	add_child(opponent)
	opponent_animation_player = _find_animation_player(opponent)
	if opponent_animation_player != null:
		var target_idle := _find_idle_animation(opponent_animation_player)
		if target_idle != "":
			opponent_animation_player.play(target_idle)

	var hit_body := StaticBody3D.new()
	hit_body.name = "TargetCollision"
	hit_body.collision_layer = 2
	hit_body.collision_mask = 0
	opponent.add_child(hit_body)
	var hit_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.75
	hit_shape.shape = capsule
	hit_shape.position = Vector3(0.0, 0.88, 0.0)
	hit_body.add_child(hit_shape)

func _show_damage_number(amount: int) -> void:
	if opponent == null or not is_instance_valid(opponent):
		return
	var now := Time.get_ticks_msec()
	var can_stack := stacked_damage_label != null and is_instance_valid(stacked_damage_label) and now - last_damage_time_msec <= 2000
	if can_stack:
		stacked_damage_total += amount
	else:
		stacked_damage_total = amount
		stacked_damage_label = Label3D.new()
		stacked_damage_label.font_size = 76
		stacked_damage_label.outline_size = 14
		stacked_damage_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		stacked_damage_label.position = Vector3(0.0, 1.75, 0.0)
		opponent.add_child(stacked_damage_label)
	last_damage_time_msec = now
	stacked_damage_label.text = "-" + str(stacked_damage_total)
	# Обычный урон белый; если серия ударов закончилась убийством — весь счётчик красный.
	stacked_damage_label.modulate = Color(1.0, 0.18, 0.18) if opponent_hp <= 0 else Color(1.0, 1.0, 1.0)
	stacked_damage_label.position = Vector3(0.0, 1.75, 0.0)
	stacked_damage_label.modulate.a = 1.0
	if stacked_damage_tween != null and stacked_damage_tween.is_running():
		stacked_damage_tween.kill()
	stacked_damage_tween = create_tween()
	stacked_damage_tween.set_parallel(true)
	stacked_damage_tween.tween_property(stacked_damage_label, "position:y", 2.65, 2.0)
	stacked_damage_tween.tween_property(stacked_damage_label, "modulate:a", 0.0, 2.0)
	stacked_damage_tween.chain().tween_callback(func():
		if is_instance_valid(stacked_damage_label) and Time.get_ticks_msec() - last_damage_time_msec >= 2000:
			stacked_damage_label.queue_free()
			stacked_damage_label = null
	)

func _damage_opponent() -> void:
	if opponent == null or not is_instance_valid(opponent) or opponent_dead or player_camera == null:
		return
	var target_position := opponent.global_position + Vector3(0.0, 0.9, 0.0)
	var to_target := target_position - player_camera.global_position
	var distance := to_target.length()
	if distance > 3.8:
		return
	var forward := -player_camera.global_basis.z
	if forward.dot(to_target.normalized()) < 0.72:
		return
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(player_camera.global_position, target_position)
	query.collision_mask = 2
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return
	if hit.get("collider") == null or not opponent.is_ancestor_of(hit["collider"]):
		return
	opponent_hp = max(0, opponent_hp - 20)
	_show_damage_number(20)
	if opponent_hp <= 0:
		_drop_opponent()

func _drop_opponent() -> void:
	if opponent_dead or opponent == null:
		return
	opponent_dead = true
	if opponent_animation_player != null:
		opponent_animation_player.stop()
	var skeleton := _find_skeleton(opponent)
	if skeleton != null:
		if skeleton.has_method("create_physical_skeleton"):
			skeleton.call("create_physical_skeleton")
		if skeleton.has_method("physical_bones_start_simulation"):
			skeleton.call("physical_bones_start_simulation")
			corpse_root = opponent
			return
	# Запасной вариант: физическое падение всей модели.
	var body := RigidBody3D.new()
	body.name = "FallenTargetBody"
	body.mass = 35.0
	body.global_transform = opponent.global_transform
	add_child(body)
	opponent.reparent(body, true)
	var shape_node := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.8
	shape_node.shape = shape
	shape_node.position = Vector3(0.0, 0.9, 0.0)
	body.add_child(shape_node)
	body.apply_impulse(Vector3(0.0, 0.0, -1.2))
	corpse_root = body

func _update_interaction_button() -> void:
	if interaction_button == null:
		return
	if corpse_carried:
		interaction_button.visible = game_layer.visible
		interaction_button.text = "БРОСИТЬ"
		return
	var can_pick_up := false
	if opponent_dead and corpse_root != null and is_instance_valid(corpse_root) and player_camera != null:
		can_pick_up = player_camera.global_position.distance_to(corpse_root.global_position) <= 2.8
	interaction_button.visible = game_layer.visible and can_pick_up
	interaction_button.text = "ВЗЯТЬ"

func _toggle_corpse_pickup() -> void:
	if corpse_root == null or not is_instance_valid(corpse_root) or player_camera == null:
		return
	if not corpse_carried:
		if player_camera.global_position.distance_to(corpse_root.global_position) > 2.8:
			return
		if corpse_root is RigidBody3D:
			var rigid_corpse := corpse_root as RigidBody3D
			rigid_corpse.freeze = true
			rigid_corpse.linear_velocity = Vector3.ZERO
			rigid_corpse.angular_velocity = Vector3.ZERO
		else:
			var skeleton := _find_skeleton(corpse_root)
			if skeleton != null and skeleton.has_method("physical_bones_stop_simulation"):
				skeleton.call("physical_bones_stop_simulation")
		corpse_root.reparent(player_camera, true)
		corpse_root.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, -0.75, -1.35))
		corpse_carried = true
	else:
		corpse_root.reparent(self, true)
		corpse_root.global_position = player_camera.global_position + (-player_camera.global_basis.z * 1.4) - Vector3(0.0, 0.9, 0.0)
		if corpse_root is RigidBody3D:
			var rigid_corpse := corpse_root as RigidBody3D
			rigid_corpse.freeze = false
			rigid_corpse.linear_velocity = Vector3.ZERO
			rigid_corpse.angular_velocity = Vector3.ZERO
		else:
			var skeleton := _find_skeleton(corpse_root)
			if skeleton != null and skeleton.has_method("physical_bones_start_simulation"):
				skeleton.call("physical_bones_start_simulation")
		corpse_carried = false

func _find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root as Skeleton3D
	for child in root.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null

func _find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for child in root.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null

func _find_idle_animation(player: AnimationPlayer) -> String:
	for animation_name in player.get_animation_list():
		if animation_name.to_lower().contains("idle"):
			return animation_name
	for animation_name in player.get_animation_list():
		if animation_name != "RESET":
			return animation_name
	return ""

func _import_animation(scene_path: String, library_name: String, target_name: String, loop: bool) -> void:
	if not ResourceLoader.exists(scene_path):
		push_warning("Файл анимации не найден: " + scene_path)
		return
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_warning("Не удалось загрузить сцену анимации: " + scene_path)
		return
	var source_root := packed.instantiate()
	var source_player := _find_animation_player(source_root)
	if source_player == null:
		push_warning("В файле анимации нет AnimationPlayer: " + scene_path)
		source_root.free()
		return

	var source_animation_name := ""
	for candidate in source_player.get_animation_list():
		if candidate != "RESET":
			source_animation_name = candidate
			break
	if source_animation_name == "":
		push_warning("В файле не найден клип анимации: " + scene_path)
		source_root.free()
		return

	var source_animation := source_player.get_animation(source_animation_name)
	var copied_animation := source_animation.duplicate(true) as Animation
	if loop:
		copied_animation.loop_mode = Animation.LOOP_LINEAR
	else:
		copied_animation.loop_mode = Animation.LOOP_NONE

	var library := AnimationLibrary.new()
	var error := library.add_animation(target_name, copied_animation)
	if error != OK:
		push_warning("Не удалось подготовить анимацию " + target_name)
		source_root.free()
		return

	var library_error := miku_animation_player.add_animation_library(library_name, library)
	if library_error != OK:
		push_warning("Не удалось подключить библиотеку " + library_name)
	else:
		print("Подключена анимация: ", target_name, " из ", scene_path)
	source_root.free()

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
	panel.position = Vector2(-210, -155)
	panel.size = Vector2(420, 310)
	menu_layer.add_child(panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.075, 0.09, 0.13, 0.97)
	panel_style.corner_radius_top_left = 18
	panel_style.corner_radius_top_right = 18
	panel_style.corner_radius_bottom_left = 18
	panel_style.corner_radius_bottom_right = 18
	panel.add_theme_stylebox_override("panel", panel_style)

	var title := Label.new()
	title.text = "SAN VERO"
	title.position = Vector2(35, 34)
	title.size = Vector2(350, 58)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	panel.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "ТЕСТОВАЯ ЛОКАЦИЯ"
	subtitle.position = Vector2(35, 105)
	subtitle.size = Vector2(350, 28)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.modulate = Color(0.68, 0.76, 0.86)
	panel.add_child(subtitle)

	var play_button := Button.new()
	play_button.text = "ИГРАТЬ"
	play_button.position = Vector2(55, 175)
	play_button.size = Vector2(310, 66)
	play_button.add_theme_font_size_override("font_size", 23)
	play_button.pressed.connect(_start_game)
	panel.add_child(play_button)

	game_layer = CanvasLayer.new()
	game_layer.name = "GameUI"
	add_child(game_layer)

	var hud := Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game_layer.add_child(hud)

	var back_button := Button.new()
	back_button.text = "В МЕНЮ"
	back_button.position = Vector2(28, 26)
	back_button.size = Vector2(140, 48)
	back_button.add_theme_font_size_override("font_size", 17)
	back_button.pressed.connect(_back_to_menu)
	hud.add_child(back_button)

	# Виртуальный джойстик слева внизу.
	move_joystick = Panel.new()
	move_joystick.name = "MoveJoystick"
	move_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	move_joystick.position = Vector2(30, -180)
	move_joystick.size = Vector2(150, 150)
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
	move_joystick.add_theme_stylebox_override("panel", joystick_style)
	move_joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(move_joystick)

	move_knob = Panel.new()
	move_knob.name = "MoveKnob"
	move_knob.position = Vector2(48, 48)
	move_knob.size = Vector2(54, 54)
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(0.76, 0.82, 0.87, 0.82)
	knob_style.corner_radius_top_left = 27
	knob_style.corner_radius_top_right = 27
	knob_style.corner_radius_bottom_left = 27
	knob_style.corner_radius_bottom_right = 27
	move_knob.add_theme_stylebox_override("panel", knob_style)
	move_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	move_joystick.add_child(move_knob)

	var attack_button := Button.new()
	attack_button.name = "AttackButton"
	attack_button.text = "УДАР"
	attack_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	attack_button.position = Vector2(-126, -122)
	attack_button.size = Vector2(104, 104)
	attack_button.add_theme_font_size_override("font_size", 19)
	var attack_style := StyleBoxFlat.new()
	attack_style.bg_color = Color(0.78, 0.055, 0.075, 0.96)
	attack_style.corner_radius_top_left = 18
	attack_style.corner_radius_top_right = 18
	attack_style.corner_radius_bottom_left = 18
	attack_style.corner_radius_bottom_right = 18
	attack_style.border_width_left = 2
	attack_style.border_width_top = 2
	attack_style.border_width_right = 2
	attack_style.border_width_bottom = 2
	attack_style.border_color = Color(1.0, 0.36, 0.38)
	attack_button.add_theme_stylebox_override("normal", attack_style)
	var attack_hover := attack_style.duplicate()
	attack_hover.bg_color = Color(0.92, 0.08, 0.10, 1.0)
	attack_button.add_theme_stylebox_override("hover", attack_hover)
	attack_button.add_theme_stylebox_override("pressed", attack_hover)
	attack_button.add_theme_color_override("font_color", Color.WHITE)
	attack_button.pressed.connect(_play_slap)
	hud.add_child(attack_button)

	sprint_button = Button.new()
	sprint_button.name = "SprintButton"
	sprint_button.text = "СПРИНТ"
	sprint_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	sprint_button.position = Vector2(-270, -112)
	sprint_button.size = Vector2(126, 70)
	sprint_button.add_theme_font_size_override("font_size", 17)
	sprint_button.button_down.connect(func(): sprint_held = true)
	sprint_button.button_up.connect(func(): sprint_held = false)
	hud.add_child(sprint_button)

	interaction_button = Button.new()
	interaction_button.name = "CorpseInteractionButton"
	interaction_button.text = "ВЗЯТЬ"
	interaction_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	interaction_button.position = Vector2(-232, -112)
	interaction_button.size = Vector2(108, 88)
	interaction_button.add_theme_font_size_override("font_size", 18)
	interaction_button.pressed.connect(_toggle_corpse_pickup)
	interaction_button.visible = false
	hud.add_child(interaction_button)

	game_layer.visible = false

func _start_game() -> void:
	menu_layer.visible = false
	game_layer.visible = true
	_spawn_opponent()
	_play_idle()

func _spawn_ambient_npcs() -> void:
	for npc in ambient_npcs:
		if is_instance_valid(npc):
			npc.queue_free()
	ambient_npcs.clear()
	var positions := [Vector3(-18, 0, -20), Vector3(18, 0, -20), Vector3(22, 0, 20)]
	for i in range(positions.size()):
		var packed := load(MIKU_PATH) as PackedScene
		if packed == null:
			return
		var npc := packed.instantiate() as Node3D
		if npc == null:
			continue
		npc.name = "TrainingNPC_" + str(i + 1)
		npc.position = positions[i]
		npc.rotation.y = PI * 0.5
		npc.scale = Vector3.ONE
		add_child(npc)
		var npc_anim := _find_animation_player(npc)
		if npc_anim != null:
			var npc_idle := _find_idle_animation(npc_anim)
			if npc_idle != "":
				npc_anim.play(npc_idle)
		ambient_npcs.append(npc)

func _back_to_menu() -> void:
	game_layer.visible = false
	menu_layer.visible = true
	_play_idle()

func _play_idle() -> void:
	if miku_animation_player == null:
		return
	if idle_animation != "":
		miku_animation_player.play(idle_animation)

func _play_walk() -> void:
	if miku_animation_player == null:
		return
	if miku_animation_player.has_animation("Walk/" + walk_animation):
		miku_animation_player.play("Walk/" + walk_animation)
	else:
		push_warning("Walk-анимация пока недоступна.")

func _play_slap() -> void:
	if attack_in_progress:
		return
	attack_in_progress = true
	var animation_path := "Slap/" + slap_animation
	if miku_animation_player != null and miku_animation_player.has_animation(animation_path):
		miku_animation_player.stop()
		miku_animation_player.play(animation_path, 0.08, 1.0, false)
		await get_tree().create_timer(0.22).timeout
		_damage_opponent()
		await miku_animation_player.animation_finished
		if is_instance_valid(miku_animation_player):
			_play_idle()
	else:
		# В текущем GLB персонаж статичный и без скелетной анимации,
		# поэтому удар выполняется движением отдельной FP-руки.
		_animate_first_person_arm_attack()
		await get_tree().create_timer(0.12).timeout
		_damage_opponent()
		await get_tree().create_timer(0.18).timeout
	await get_tree().create_timer(ATTACK_RECOVERY_COOLDOWN).timeout
	attack_in_progress = false
