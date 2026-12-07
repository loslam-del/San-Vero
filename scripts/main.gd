extends Node3D

const MIKU_PATH := "res://assets/characters/anime_npcs/miku_nakano.glb"
const ROOM_SIZE := 80.0
const ROOM_HEIGHT := 24.0
const WALL_THICKNESS := 1.0

var miku: Node3D
var menu_layer: CanvasLayer
var game_layer: CanvasLayer

func _ready() -> void:
	_build_test_room()
	_spawn_miku()
	_build_ui()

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

	var room := StaticBody3D.new()
	room.name = "TestBox"
	add_child(room)

	_add_box_part(room, "Floor", Vector3(0, -0.5, 0), Vector3(ROOM_SIZE, 1.0, ROOM_SIZE), Color(0.22, 0.24, 0.28))
	_add_box_part(room, "Ceiling", Vector3(0, ROOM_HEIGHT + 0.5, 0), Vector3(ROOM_SIZE, 1.0, ROOM_SIZE), Color(0.16, 0.18, 0.22))
	_add_box_part(room, "NorthWall", Vector3(0, ROOM_HEIGHT * 0.5, -ROOM_SIZE * 0.5), Vector3(ROOM_SIZE, ROOM_HEIGHT, WALL_THICKNESS), Color(0.29, 0.32, 0.38))
	_add_box_part(room, "SouthWall", Vector3(0, ROOM_HEIGHT * 0.5, ROOM_SIZE * 0.5), Vector3(ROOM_SIZE, ROOM_HEIGHT, WALL_THICKNESS), Color(0.29, 0.32, 0.38))
	_add_box_part(room, "WestWall", Vector3(-ROOM_SIZE * 0.5, ROOM_HEIGHT * 0.5, 0), Vector3(WALL_THICKNESS, ROOM_HEIGHT, ROOM_SIZE), Color(0.25, 0.28, 0.34))
	_add_box_part(room, "EastWall", Vector3(ROOM_SIZE * 0.5, ROOM_HEIGHT * 0.5, 0), Vector3(WALL_THICKNESS, ROOM_HEIGHT, ROOM_SIZE), Color(0.25, 0.28, 0.34))

	var camera := Camera3D.new()
	camera.name = "TestCamera"
	camera.position = Vector3(0, 4.0, 13.0)
	camera.fov = 55.0
	add_child(camera)
	camera.look_at(Vector3(0, 1.1, 0), Vector3.UP)
	camera.current = true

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

	game_layer.visible = false

func _start_game() -> void:
	menu_layer.visible = false
	game_layer.visible = true

func _back_to_menu() -> void:
	game_layer.visible = false
	menu_layer.visible = true
