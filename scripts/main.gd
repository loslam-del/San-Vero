extends Node3D

const MIKU_PATH := "res://assets/characters/anime_npcs/miku_nakano.glb"

var miku: Node3D
var mirror_miku: Node3D
var menu_layer: CanvasLayer
var game_layer: CanvasLayer
var status_label: Label
var slap_cooldown := false
var playing := false
var miku_skeleton: Skeleton3D
var gesture_time := 0.0
var gesture_duration := 0.62
var gesture_offsets: Dictionary = {}
var gesture_bones: Dictionary = {}

func _ready() -> void:
	_build_world()
	_spawn_miku()
	_build_ui()

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.48, 0.66, 0.78)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.86, 1.0)
	env.ambient_light_energy = 0.8
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.25
	add_child(sun)

	var floor_body := StaticBody3D.new()
	floor_body.name = "CleanField"
	add_child(floor_body)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 30)
	floor_mesh.mesh = plane
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.72, 0.76, 0.78)
	floor_mat.roughness = 0.82
	floor_mesh.material_override = floor_mat
	floor_body.add_child(floor_mesh)
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30, 0.12, 30)
	floor_shape.shape = box
	floor_shape.position.y = -0.07
	floor_body.add_child(floor_shape)

	var camera := Camera3D.new()
	camera.name = "MainCamera"
	camera.position = Vector3(0.1, 2.45, 7.6)
	camera.fov = 52
	add_child(camera)
	camera.look_at(Vector3(0.5, 1.1, 0), Vector3.UP)
	camera.current = true

	# Mirror frame and reflective-looking glass, positioned to the right.
	var frame := MeshInstance3D.new()
	var frame_mesh := BoxMesh.new()
	frame_mesh.size = Vector3(1.75, 2.85, 0.16)
	frame.mesh = frame_mesh
	frame.position = Vector3(2.45, 1.48, -0.35)
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.22, 0.25, 0.29)
	frame_mat.metallic = 0.72
	frame_mat.roughness = 0.24
	frame.material_override = frame_mat
	add_child(frame)

	var glass := MeshInstance3D.new()
	var glass_mesh := PlaneMesh.new()
	glass_mesh.size = Vector2(1.55, 2.65)
	glass.mesh = glass_mesh
	glass.position = Vector3(2.45, 1.49, -0.255)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.48, 0.63, 0.72, 0.48)
	glass_mat.metallic = 0.88
	glass_mat.roughness = 0.08
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.material_override = glass_mat
	add_child(glass)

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
	miku.name = "Miku"
	miku.position = Vector3(-0.75, 0.0, 0.0)
	miku.rotation.y = 0.22
	miku.scale = Vector3.ONE * 1.0
	add_child(miku)
	_find_miku_rig()
	_play_walk_animation()

	# A second, mirrored copy gives a clear mirror reflection placeholder.
	mirror_miku = packed.instantiate() as Node3D
	if mirror_miku != null:
		mirror_miku.name = "MikuMirrorReflection"
		mirror_miku.position = Vector3(2.45, 0.0, -0.12)
		mirror_miku.rotation.y = PI - miku.rotation.y
		mirror_miku.scale = Vector3(-1.0, 1.0, 1.0)
		add_child(mirror_miku)

func _build_ui() -> void:
	menu_layer = CanvasLayer.new()
	add_child(menu_layer)
	var panel := Panel.new()
	panel.position = Vector2(34, 34)
	panel.size = Vector2(340, 420)
	menu_layer.add_child(panel)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.10, 0.13, 0.92)
	style.corner_radius_top_left = 18
	style.corner_radius_top_right = 18
	style.corner_radius_bottom_left = 18
	style.corner_radius_bottom_right = 18
	panel.add_theme_stylebox_override("panel", style)

	var title := Label.new()
	title.text = "SAN VERO"
	title.position = Vector2(28, 24)
	title.add_theme_font_size_override("font_size", 36)
	panel.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Тестовая 3D-площадка"
	subtitle.position = Vector2(30, 76)
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.modulate = Color(0.78, 0.83, 0.88)
	panel.add_child(subtitle)

	var character_title := Label.new()
	character_title.text = "ПЕРСОНАЖ"
	character_title.position = Vector2(30, 142)
	character_title.add_theme_font_size_override("font_size", 13)
	character_title.modulate = Color(0.65, 0.76, 0.84)
	panel.add_child(character_title)
	var character_name := Label.new()
	character_name.text = "Мику Накано"
	character_name.position = Vector2(30, 166)
	character_name.add_theme_font_size_override("font_size", 23)
	panel.add_child(character_name)

	var play_button := Button.new()
	play_button.text = "ИГРАТЬ"
	play_button.position = Vector2(28, 238)
	play_button.size = Vector2(284, 58)
	play_button.add_theme_font_size_override("font_size", 21)
	play_button.pressed.connect(_start_game)
	panel.add_child(play_button)

	var hint := Label.new()
	hint.text = "Справа — зеркало. Осмотрись и проверь удар."
	hint.position = Vector2(30, 324)
	hint.size = Vector2(280, 54)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.modulate = Color(0.72, 0.78, 0.83)
	panel.add_child(hint)

	game_layer = CanvasLayer.new()
	add_child(game_layer)
	var hud := Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game_layer.add_child(hud)

	var back := Button.new()
	back.text = "МЕНЮ"
	back.position = Vector2(28, 26)
	back.size = Vector2(120, 46)
	back.pressed.connect(_back_to_menu)
	hud.add_child(back)

	var slap := Button.new()
	slap.text = "МАХНУТЬ"
	slap.position = Vector2(1040, 540)
	slap.size = Vector2(190, 120)
	slap.add_theme_font_size_override("font_size", 26)
	slap.pressed.connect(_slap)
	hud.add_child(slap)

	status_label = Label.new()
	status_label.text = "Мику смотрит на себя в зеркало"
	status_label.position = Vector2(430, 28)
	status_label.size = Vector2(440, 42)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 18)
	hud.add_child(status_label)
	game_layer.visible = false

func _start_game() -> void:
	playing = true
	menu_layer.visible = false
	game_layer.visible = true
	if status_label:
		status_label.text = "Свободный режим — нажми «УДАР»"

func _back_to_menu() -> void:
	playing = false
	menu_layer.visible = true
	game_layer.visible = false
	if miku:
		miku.rotation.y = 0.22
	if mirror_miku:
		mirror_miku.rotation.y = PI - 0.22

func _find_miku_rig() -> void:
	miku_skeleton = null
	gesture_bones.clear()
	if miku == null:
		return
	var skeletons := miku.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		push_warning("В модели Мику не найден Skeleton3D: анимация руки недоступна.")
		return
	miku_skeleton = skeletons[0] as Skeleton3D
	var upper := -1
	var lower := -1
	var hand := -1
	for i in range(miku_skeleton.get_bone_count()):
		var bone_name := miku_skeleton.get_bone_name(i).to_lower().replace("_", "").replace("-", "")
		if upper == -1 and (bone_name.contains("upperarm") or bone_name.contains("armupper") or bone_name.contains("shoulder")):
			upper = i
		elif lower == -1 and (bone_name.contains("lowerarm") or bone_name.contains("forearm") or bone_name.contains("armlower")):
			lower = i
		elif hand == -1 and (bone_name.contains("hand") or bone_name.contains("wrist")):
			hand = i
	if upper >= 0:
		gesture_bones["upper"] = upper
	if lower >= 0:
		gesture_bones["lower"] = lower
	if hand >= 0:
		gesture_bones["hand"] = hand
	if gesture_bones.is_empty():
		push_warning("Кости руки Мику не распознаны. Нужны точные имена костей рига.")
	else:
		for key in gesture_bones:
			gesture_offsets[key] = Quaternion.IDENTITY
		print("Miku arm bones found: ", gesture_bones)


func _play_walk_animation() -> void:
	if miku == null:
		return
	var players := miku.find_children("*", "AnimationPlayer", true, false)
	for item in players:
		var player := item as AnimationPlayer
		for animation_name in player.get_animation_list():
			if animation_name.to_lower().contains("walk"):
				player.play(animation_name)
				return


func _process(_delta: float) -> void:
	if miku_skeleton == null or gesture_offsets.is_empty():
		return
	for key in gesture_bones:
		var bone_index: int = gesture_bones[key]
		var previous: Quaternion = gesture_offsets.get(key, Quaternion.IDENTITY)
		var current_pose := miku_skeleton.get_bone_pose_rotation(bone_index)
		var base_pose := current_pose * previous.inverse()
		var amount := 0.0
		if gesture_time > 0.0:
			var phase := clampf(gesture_time / gesture_duration, 0.0, 1.0)
			amount = sin(phase * PI)
		var target := Quaternion.IDENTITY
		if key == "upper":
			target = Quaternion(Vector3.RIGHT, -0.78 * amount)
		elif key == "lower":
			target = Quaternion(Vector3.RIGHT, -0.42 * amount)
		elif key == "hand":
			target = Quaternion(Vector3.FORWARD, 0.22 * amount)
		miku_skeleton.set_bone_pose_rotation(bone_index, base_pose * target)
		gesture_offsets[key] = target
	if gesture_time > 0.0:
		gesture_time = maxf(0.0, gesture_time - _delta)


func _slap() -> void:
	if slap_cooldown or not playing:
		return
	if miku_skeleton == null or gesture_bones.is_empty():
		if status_label:
			status_label.text = "Не удалось найти кости руки Мику"
		return
	slap_cooldown = true
	gesture_time = gesture_duration
	if status_label:
		status_label.text = "Мику тянет руку вперёд и машет"
	await get_tree().create_timer(gesture_duration + 0.12).timeout
	slap_cooldown = false
	if status_label and playing:
		status_label.text = "Мику смотрит на себя в зеркало"
