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

func _ready() -> void:
	_build_test_room()
	_spawn_miku()
	_build_ui()

func _process(_delta: float) -> void:
	_update_interaction_button()

func _build_test_room() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.065, 0.08)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.84, 0.95)
	env.ambient_light_energy = 0.8
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.15
	add_child(sun)

	var room := Node3D.new()
	room.name = "TestBox"
	add_child(room)

	_add_box_part(room, "Floor", Vector3(0, -0.5, 0), Vector3(ROOM_SIZE, 1.0, ROOM_SIZE), Color(0.22, 0.24, 0.28))
	_add_box_part(room, "Ceiling", Vector3(0, ROOM_HEIGHT + 0.5, 0), Vector3(ROOM_SIZE, 1.0, ROOM_SIZE), Color(0.16, 0.18, 0.22))
	_add_box_part(room, "NorthWall", Vector3(0, ROOM_HEIGHT * 0.5, -ROOM_SIZE * 0.5), Vector3(ROOM_SIZE, ROOM_HEIGHT, WALL_THICKNESS), Color(0.29, 0.32, 0.38))
	_add_box_part(room, "SouthWall", Vector3(0, ROOM_HEIGHT * 0.5, ROOM_SIZE * 0.5), Vector3(ROOM_SIZE, ROOM_HEIGHT, WALL_THICKNESS), Color(0.29, 0.32, 0.38))
	_add_box_part(room, "WestWall", Vector3(-ROOM_SIZE * 0.5, ROOM_HEIGHT * 0.5, 0), Vector3(WALL_THICKNESS, ROOM_HEIGHT, ROOM_SIZE), Color(0.25, 0.28, 0.34))
	_add_box_part(room, "EastWall", Vector3(ROOM_SIZE * 0.5, ROOM_HEIGHT * 0.5, 0), Vector3(WALL_THICKNESS, ROOM_HEIGHT, ROOM_SIZE), Color(0.25, 0.28, 0.34))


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

	miku_animation_player = _find_animation_player(miku)
	if miku_animation_player == null:
		push_warning("В базовой модели Мику не найден AnimationPlayer.")
		return

	idle_animation = _find_idle_animation(miku_animation_player)
	_import_animation(WALK_ANIMATION_PATH, "Walk", walk_animation, true)
	_import_animation(SLAP_ANIMATION_PATH, "Slap", slap_animation, false)
	miku_animation_player.animation_finished.connect(_on_miku_animation_finished)
	_setup_player_camera()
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

	var idle_button := Button.new()
	idle_button.text = "СТОЯТЬ"
	idle_button.position = Vector2(28, 590)
	idle_button.size = Vector2(150, 58)
	idle_button.pressed.connect(_play_idle)
	hud.add_child(idle_button)

	var walk_button := Button.new()
	walk_button.text = "ХОДЬБА"
	walk_button.position = Vector2(195, 590)
	walk_button.size = Vector2(150, 58)
	walk_button.pressed.connect(_play_walk)
	hud.add_child(walk_button)

	var slap_button := Button.new()
	slap_button.text = "ШЛЕПОК"
	slap_button.position = Vector2(362, 590)
	slap_button.size = Vector2(150, 58)
	slap_button.pressed.connect(_play_slap)
	hud.add_child(slap_button)

	var attack_button := Button.new()
	attack_button.name = "AttackButton"
	attack_button.text = ""
	attack_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	attack_button.position = Vector2(-112, -112)
	attack_button.size = Vector2(88, 88)
	attack_button.add_theme_font_size_override("font_size", 20)
	attack_button.pressed.connect(_play_slap)
	hud.add_child(attack_button)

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
	if miku_animation_player == null or attack_in_progress:
		return
	var animation_path := "Slap/" + slap_animation
	if miku_animation_player.has_animation(animation_path):
		attack_in_progress = true
		miku_animation_player.stop()
		miku_animation_player.play(animation_path, 0.08, 1.0, false)
		await get_tree().create_timer(0.22).timeout
		_damage_opponent()
		await miku_animation_player.animation_finished
		if is_instance_valid(miku_animation_player):
			_play_idle()
		# Небольшая пауза после завершения удара, чтобы Idle успела включиться.
		await get_tree().create_timer(ATTACK_RECOVERY_COOLDOWN).timeout
		attack_in_progress = false
	else:
		push_warning("Slap-анимация пока недоступна.")
