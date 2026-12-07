extends Node3D

const MIKU_PATH := "res://assets/characters/anime_npcs/miku_nakano.glb"


func _ready() -> void:
	# Keep the scene intentionally empty: Miku is the only character and asset.
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.055, 0.065, 0.08)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.82, 0.86, 1.0)
	environment.ambient_light_energy = 0.8
	environment_node.environment = environment
	add_child(environment_node)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-25.0, -25.0, 0.0)
	key_light.light_energy = 1.1
	add_child(key_light)

	if not ResourceLoader.exists(MIKU_PATH):
		push_error("Miku model is missing: " + MIKU_PATH)
		return

	var packed := load(MIKU_PATH) as PackedScene
	if packed == null:
		push_error("Miku model could not be loaded.")
		return

	var miku := packed.instantiate() as Node3D
	if miku == null:
		push_error("Miku model root is not Node3D.")
		return

	miku.name = "MikuNakano"
	add_child(miku)

	var camera := Camera3D.new()
	camera.name = "MikuPreviewCamera"
	camera.position = Vector3(0.0, 1.45, 4.0)
	camera.fov = 42.0
	add_child(camera)
	camera.look_at(Vector3(0.0, 1.0, 0.0), Vector3.UP)
	camera.current = true
