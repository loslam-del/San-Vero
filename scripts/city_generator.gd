extends RefCounted

const ROAD_WIDTH := 10.0
const BLOCK_SIZE := 25.0
const GRID_COUNT := 5
const CITY_EDGE := 180.0

var root: Node3D
var materials: Dictionary = {}

func build(parent: Node3D) -> void:
	root = Node3D.new()
	root.name = "SanVeroWorld"
	parent.add_child(root)
	_make_materials()
	_make_sea_and_land()
	_make_roads()
	_make_city_blocks()
	_make_park()
	_make_port()
	_make_bridge()
	_make_airport()
	_make_landmarks()

func _make_materials() -> void:
	materials = {
		"land": _mat(Color(0.29, 0.39, 0.31)),
		"road": _mat(Color(0.105, 0.12, 0.14)),
		"sidewalk": _mat(Color(0.58, 0.59, 0.55)),
		"line": _mat(Color(0.92, 0.79, 0.34)),
		"water": _mat(Color(0.035, 0.28, 0.39)),
		"glass": _mat(Color(0.16, 0.32, 0.39)),
		"white": _mat(Color(0.82, 0.83, 0.78)),
		"concrete": _mat(Color(0.43, 0.45, 0.45)),
		"green": _mat(Color(0.16, 0.32, 0.19)),
		"roof": _mat(Color(0.18, 0.19, 0.22))
	}

func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.88
	return m

func _box(parent: Node, label: String, pos: Vector3, size: Vector3, material: Material, collision := false) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	if collision:
		var body := StaticBody3D.new()
		body.name = label + "Body"
		body.position = pos
		parent.add_child(body)
		mesh_instance.position = Vector3.ZERO
		mesh_instance.reparent(body)
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		body.add_child(shape)
	return mesh_instance

func _make_sea_and_land() -> void:
	_box(root, "Ocean", Vector3(0, -2.2, 0), Vector3(900, 1, 900), materials.water)
	_box(root, "SanVeroPeninsula", Vector3(0, -0.65, 0), Vector3(210, 1.2, 250), materials.land, true)
	# Beaches wrap around the three exposed sides of the peninsula.
	_box(root, "WestBeach", Vector3(-101, -0.02, 0), Vector3(8, 0.12, 238), materials.white)
	_box(root, "EastBeach", Vector3(101, -0.02, 0), Vector3(8, 0.12, 238), materials.white)
	_box(root, "SouthBeach", Vector3(0, -0.02, 121), Vector3(200, 0.12, 8), materials.white)

func _make_roads() -> void:
	# A central avenue and four cross streets create a readable city grid.
	_box(root, "CentralAvenue", Vector3(0, 0.015, 0), Vector3(ROAD_WIDTH, 0.08, 205), materials.road)
	for i in range(-2, 3):
		var z := float(i) * 36.0
		_box(root, "CrossStreet_" + str(i), Vector3(0, 0.02, z), Vector3(190, 0.08, ROAD_WIDTH), materials.road)
		_box(root, "RoadMark_" + str(i), Vector3(0, 0.068, z), Vector3(190, 0.025, 0.18), materials.line)
	for x in [-45.0, 45.0]:
		_box(root, "SideStreet_" + str(x), Vector3(x, 0.02, 0), Vector3(ROAD_WIDTH, 0.08, 205), materials.road)
	for z in [-92.0, -56.0, -20.0, 16.0, 52.0, 88.0]:
		_box(root, "AvenueDash_" + str(z), Vector3(0, 0.07, z), Vector3(0.18, 0.025, 4.0), materials.white)
	# Sidewalks run along the central avenue.
	for x in [-7.0, 7.0]:
		_box(root, "AvenueSidewalk_" + str(x), Vector3(x, 0.08, 0), Vector3(3.0, 0.18, 205), materials.sidewalk)

func _make_city_blocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1476
	for gx in range(-2, 3):
		for gz in range(-2, 3):
			var center := Vector3(float(gx) * 36.0, 0, float(gz) * 36.0)
			# Leave the first intersection open around the player and NPC.
			if abs(center.x) < 25.0 and abs(center.z) < 25.0:
				continue
			if center.x < -50.0 and abs(center.z) < 35.0: # central park
				continue
			if center.x < -40.0 and center.z < -78.0: # airport grounds
				continue
			if center.x > 55.0 and center.z > 40.0: # harbor
				continue
			if center.x > 55.0 and center.z < -25.0: # historic quarter
				continue
			var count := 2 if abs(gx) + abs(gz) > 2 else 3
			for n in range(count):
				var w := rng.randf_range(7.0, 12.0)
				var d := rng.randf_range(8.0, 13.0)
				var x := center.x + rng.randf_range(-8.0, 8.0)
				var z := center.z + rng.randf_range(-8.0, 8.0)
				var floors := rng.randi_range(2, 7)
				if abs(gx) <= 1 and abs(gz) <= 1:
					floors += rng.randi_range(2, 8)
				var h := float(floors) * 3.2
				var tint := Color.from_hsv(rng.randf_range(0.48, 0.62), rng.randf_range(0.08, 0.22), rng.randf_range(0.48, 0.72))
				var building_mat := _mat(tint)
				_building("Building_%d_%d_%d" % [gx, gz, n], Vector3(x, h * 0.5, z), Vector3(w, h, d), building_mat)

func _building(label: String, center: Vector3, dimensions: Vector3, facade: Material) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = center
	root.add_child(body)
	_box(body, "Facade", Vector3.ZERO, dimensions, facade)
	_box(body, "Roof", Vector3(0, dimensions.y * 0.5 + 0.12, 0), Vector3(dimensions.x + 0.25, 0.24, dimensions.z + 0.25), materials.roof)
	var window_height := 0.62
	for floor_index in range(1, int(dimensions.y / 3.2)):
		var y := -dimensions.y * 0.5 + float(floor_index) * 3.2
		_box(body, "FrontWindows_" + str(floor_index), Vector3(0, y, -dimensions.z * 0.5 - 0.035), Vector3(dimensions.x * 0.72, window_height, 0.07), materials.glass)
		_box(body, "SideWindows_" + str(floor_index), Vector3(dimensions.x * 0.5 + 0.035, y, 0), Vector3(0.07, window_height, dimensions.z * 0.72), materials.glass)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = dimensions
	shape.shape = box_shape
	body.add_child(shape)

func _make_park() -> void:
	_box(root, "CentralPark", Vector3(-70, 0.04, -3), Vector3(36, 0.12, 48), materials.green)
	for i in range(9):
		var x := -84.0 + float(i % 3) * 13.0
		var z := -18.0 + float(i / 3) * 15.0
		_box(root, "ParkPath_" + str(i), Vector3(x, 0.12, z), Vector3(1.6, 0.08, 12), materials.sidewalk)
		_tree(Vector3(-82.0 + float(i % 3) * 12.0, 0, -20.0 + float(i / 3) * 15.0))

func _tree(pos: Vector3) -> void:
	_box(root, "TreeTrunk", pos + Vector3(0, 1.0, 0), Vector3(0.55, 2.0, 0.55), materials.roof)
	var crown := _mat(Color(0.12, 0.34, 0.18))
	var sphere := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.6
	mesh.height = 3.2
	sphere.mesh = mesh
	sphere.position = pos + Vector3(0, 3.0, 0)
	sphere.material_override = crown
	root.add_child(sphere)

func _make_port() -> void:
	_box(root, "HarborPier", Vector3(78, 0.25, 76), Vector3(18, 0.6, 54), materials.concrete)
	_box(root, "PortWarehouse", Vector3(77, 5, 62), Vector3(17, 10, 20), _mat(Color(0.55, 0.43, 0.31)))
	for i in range(4):
		_box(root, "Container_" + str(i), Vector3(73.0 + float(i % 2) * 6.0, 2.0, 75.0 + float(i / 2) * 9.0), Vector3(5.5, 4.0, 8.0), _mat(Color(0.62, 0.22 + float(i) * 0.07, 0.12)))

func _make_bridge() -> void:
	_box(root, "MainlandBridge", Vector3(0, 1.5, -169), Vector3(18, 1.2, 130), materials.concrete)
	for x in [-8.5, 8.5]:
		_box(root, "BridgeRail_" + str(x), Vector3(x, 3.0, -169), Vector3(0.5, 2.0, 130), materials.white)
	for z in range(-228, -108, 24):
		_box(root, "BridgePillar_" + str(z), Vector3(0, -2.5, float(z)), Vector3(2.2, 8.0, 2.2), materials.concrete)

func _make_airport() -> void:
	_box(root, "AirportRunway", Vector3(-67, 0.08, -94), Vector3(48, 0.16, 18), materials.road)
	for x in range(-88, -45, 8):
		_box(root, "RunwayMark_" + str(x), Vector3(float(x), 0.18, -94), Vector3(3, 0.03, 0.22), materials.white)
	_box(root, "AirportTerminal", Vector3(-67, 3, -111), Vector3(30, 6, 10), materials.glass)

func _make_landmarks() -> void:
	# Old district landmark: a small clock tower marks the historic quarter.
	_box(root, "OldTownSquare", Vector3(70, 0.06, -40), Vector3(25, 0.12, 25), materials.sidewalk)
	_box(root, "ClockTower", Vector3(70, 10, -40), Vector3(7, 20, 7), _mat(Color(0.66, 0.57, 0.43)))
	_box(root, "ClockTowerRoof", Vector3(70, 21, -40), Vector3(9, 2, 9), materials.roof)
	# Metro entrance at the edge of the old town.
	_box(root, "MetroEntrance", Vector3(58, 1.2, -27), Vector3(7, 2.4, 5), materials.concrete)
	_box(root, "MetroSign", Vector3(58, 2.8, -27), Vector3(4, 0.35, 0.25), _mat(Color(0.12, 0.48, 0.68)))
	# A sealed mine entrance foreshadows the underground mystery.
	_box(root, "MineEntrance", Vector3(82, 1.6, -48), Vector3(8, 3.2, 5), materials.roof)
	_box(root, "MineGate", Vector3(82, 1.5, -45.3), Vector3(5, 2.6, 0.2), materials.concrete)
