extends Node
## City services, interiors, economy, story missions and vehicle physics for San Vero.

var world: Node
var shops: Array[Dictionary] = []
var interior_centers: Array[Vector3] = []
var inside_shop := -1
var shop_open := false
var shop_layer: CanvasLayer
var return_position := Vector3.ZERO
var inventory := {"snack": 0, "drink": 0, "meal": 0, "coffee": 0, "fuel_can": 0}
var quest_stage := 0
var quest_package: RigidBody3D
var quest_marker: Label3D
var quest_label: Label
var vehicle_label: Label
var map_label: Label
var map_points: Array[Dictionary] = []
var secrets: Array[Dictionary] = []
var discovered_points := {}
var found_secrets := {}
var city_traffic: Array[Dictionary] = []
var street_lamp_bulbs: Array[MeshInstance3D] = []
var traffic_light_lenses: Array[MeshInstance3D] = []
var city_life_clock := 0.0
var rng := RandomNumberGenerator.new()
var vehicle_specs := [
    {"name":"Compact S", "price":550, "color":Color(0.82,0.22,0.16), "type":"компакт"},
    {"name":"Ranger SUV", "price":850, "color":Color(0.18,0.38,0.24), "type":"внедорожник"},
    {"name":"Veloce GT", "price":1250, "color":Color(0.16,0.34,0.72), "type":"спорткар"},
    {"name":"Farm 4x4", "price":900, "color":Color(0.72,0.62,0.31), "type":"пикап"}
]

func setup(world_node: Node) -> void:
    world = world_node
    rng.seed = 9341
    _prepare_existing_vehicles()
    _build_city_services()
    _build_interiors()
    _build_breakables()
    _build_quest_package()
    _build_map_points()
    _build_secret_caches()
    _build_city_life()
    _build_hud()

func _process(_delta: float) -> void:
    if not is_instance_valid(world):
        return
    _update_nearby_map_points()
    if bool(world.get("game_started")) and not bool(world.get("game_paused")):
        _update_city_life(_delta)
    if vehicle_label:
        var active = world.get("active_vehicle")
        if active is CharacterBody3D:
            var damage := float(active.get_meta("damage", 0.0))
            var fuel := float(active.get_meta("fuel", 100.0))
            vehicle_label.text = "МАШИНА  •  СОСТОЯНИЕ %d%%  •  БЕНЗИН %d%%" % [int(100.0 - damage), int(fuel)]
            vehicle_label.visible = true
        else:
            vehicle_label.visible = false

func is_shop_open() -> bool:
    return shop_open

func _build_city_services() -> void:
    _add_shop("MINI MARKET", "market", Vector3(-63, 0, 105), Color(0.78, 0.52, 0.25))
    _add_shop("SUNSET DINER", "diner", Vector3(63, 0, 105), Color(0.72, 0.27, 0.2))
    _add_shop("GAS STATION", "gas", Vector3(145, 0, -20), Color(0.85, 0.24, 0.16))
    _add_shop("AUTO WORKS", "workshop", Vector3(63, 0, 147), Color(0.32, 0.48, 0.58))
    _add_shop("STYLE ROOM", "clothes", Vector3(-147, 0, 21), Color(0.58, 0.32, 0.65))
    _add_shop("SAN VERO MOTORS", "dealer", Vector3(147, 0, 21), Color(0.2, 0.58, 0.65))
    for shop in shops:
        var sign := Label3D.new()
        sign.text = str(shop["name"])
        sign.position = shop["position"] + Vector3(0, 5.4, -7.0)
        sign.font_size = 24
        sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        sign.modulate = shop["color"]
        world.add_child(sign)
    _build_dealer_lot()

func _add_shop(label: String, kind: String, pos: Vector3, tint: Color) -> void:
    shops.append({"name":label, "kind":kind, "position":pos, "color":tint})

func _build_dealer_lot() -> void:
    _visual_box(world, Vector3(147, 0.22, 21), Vector3(30, 0.18, 24), Color(0.24, 0.27, 0.29))
    _visual_box(world, Vector3(147, 0.34, 9.0), Vector3(30, 0.08, 0.5), Color(0.88, 0.83, 0.62))
    for i in range(3):
        var x := 137.0 + float(i) * 10.0
        _visual_box(world, Vector3(x, 0.42, 18), Vector3(0.18, 0.08, 12), Color(0.72, 0.74, 0.73))
    _world_label("АВТОСАЛОН • SAN VERO MOTORS", Vector3(147, 7, 7), 22)

func _build_interiors() -> void:
    for i in range(shops.size()):
        var center := Vector3(480.0 + float(i) * 34.0, 0.0, 0.0)
        interior_centers.append(center)
        var tint: Color = shops[i]["color"]
        _solid_box("InteriorFloor_%d" % i, center + Vector3(0, -0.18, 0), Vector3(20, 0.36, 16), Color(0.25, 0.28, 0.29))
        _solid_box("InteriorBack_%d" % i, center + Vector3(0, 3.0, -8), Vector3(20, 6, 0.5), Color(0.19, 0.23, 0.26))
        _solid_box("InteriorLeft_%d" % i, center + Vector3(-10, 3.0, 0), Vector3(0.5, 6, 16), Color(0.23, 0.27, 0.29))
        _solid_box("InteriorRight_%d" % i, center + Vector3(10, 3.0, 0), Vector3(0.5, 6, 16), Color(0.23, 0.27, 0.29))
        _solid_box("InteriorFrontL_%d" % i, center + Vector3(-7.3, 3.0, 8), Vector3(5.4, 6, 0.5), tint.darkened(0.28))
        _solid_box("InteriorFrontR_%d" % i, center + Vector3(7.3, 3.0, 8), Vector3(5.4, 6, 0.5), tint.darkened(0.28))
        _visual_box(world, center + Vector3(0, 5.9, 0), Vector3(20, 0.25, 16), Color(0.14, 0.18, 0.2))
        _visual_box(world, center + Vector3(0, 2.2, 5.2), Vector3(7.0, 1.3, 1.2), Color(0.38, 0.27, 0.18))
        _visual_box(world, center + Vector3(-6.5, 1.5, -2.0), Vector3(2.0, 2.6, 7.0), tint.darkened(0.15))
        _visual_box(world, center + Vector3(6.5, 1.5, -2.0), Vector3(2.0, 2.6, 7.0), tint.darkened(0.15))
        _world_label(str(shops[i]["name"]), center + Vector3(0, 4.4, -7.5), 24)
        _world_label("ВЫХОД", center + Vector3(0, 2.8, 6.7), 20)
        if str(shops[i]["kind"]) == "dealer":
            for j in range(3):
                _visual_box(world, center + Vector3(-5.5 + float(j) * 5.5, 0.7, -2.0), Vector3(3.2, 0.9, 5.4), vehicle_specs[j]["color"])
                _visual_box(world, center + Vector3(-5.5 + float(j) * 5.5, 1.45, -2.1), Vector3(2.5, 0.7, 2.4), Color(0.13, 0.22, 0.28))



func _build_city_life() -> void:
    _build_street_lighting()
    _build_bus_stops()
    _build_city_furniture()
    _build_traffic_lights()
    _build_traffic()

func _build_street_lighting() -> void:
    var positions := [
        Vector3(-168,0,-142), Vector3(-168,0,-70), Vector3(-168,0,70), Vector3(-168,0,142),
        Vector3(-126,0,-84), Vector3(-84,0,-126), Vector3(-42,0,-70), Vector3(-42,0,70),
        Vector3(42,0,-70), Vector3(42,0,70), Vector3(84,0,-126), Vector3(126,0,-84),
        Vector3(168,0,-142), Vector3(168,0,-70), Vector3(168,0,70), Vector3(168,0,142),
        Vector3(-105,0,-35), Vector3(-105,0,-7), Vector3(63,0,84), Vector3(-63,0,84)
    ]
    for pos in positions:
        _visual_box(world, pos + Vector3(0,3.0,0), Vector3(0.18,6.0,0.18), Color(0.17,0.19,0.2))
        _visual_box(world, pos + Vector3(0.75,5.85,0), Vector3(1.7,0.16,0.16), Color(0.17,0.19,0.2))
        var bulb := MeshInstance3D.new()
        var mesh := SphereMesh.new()
        mesh.radius = 0.28
        mesh.height = 0.56
        bulb.mesh = mesh
        bulb.position = pos + Vector3(1.35,5.7,0)
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(1.0,0.82,0.48)
        mat.emission_enabled = true
        mat.emission = Color(1.0,0.67,0.28)
        mat.emission_energy_multiplier = 1.8
        bulb.material_override = mat
        world.add_child(bulb)
        street_lamp_bulbs.append(bulb)

func _build_bus_stops() -> void:
    var stops := [Vector3(-84,0,0), Vector3(84,0,0), Vector3(-168,0,84), Vector3(168,0,-84)]
    for i in range(stops.size()):
        var p: Vector3 = stops[i]
        _visual_box(world, p + Vector3(0,1.3,0), Vector3(5.5,0.16,1.8), Color(0.19,0.25,0.28))
        for x in [-2.4,2.4]:
            _visual_box(world, p + Vector3(x,1.2,0), Vector3(0.16,2.4,1.5), Color(0.22,0.31,0.34))
        _visual_box(world, p + Vector3(0,2.5,0), Vector3(5.8,0.18,2.0), Color(0.17,0.22,0.25))
        _visual_box(world, p + Vector3(0,0.55,1.25), Vector3(2.2,0.9,0.18), Color(0.32,0.37,0.38))
        _world_label("BUS STOP  •  %02d" % (i + 1), p + Vector3(0,3.6,-1.2), 13)
        _visual_box(world, p + Vector3(-3.2,1.4,1.0), Vector3(0.18,2.8,0.18), Color(0.18,0.2,0.21))
        _visual_box(world, p + Vector3(-3.2,2.7,1.0), Vector3(0.8,0.6,0.12), Color(0.82,0.72,0.42))

func _build_city_furniture() -> void:
    # Benches and bins around the plaza, diner and seaside promenade.
    var benches := [Vector3(-117,0,-10),Vector3(-93,0,-10),Vector3(-105,0,-36),Vector3(53,0,116),Vector3(73,0,116),Vector3(-174,0,132),Vector3(-174,0,168)]
    for p in benches:
        _visual_box(world, p + Vector3(0,0.62,0), Vector3(2.8,0.18,0.7), Color(0.38,0.25,0.15))
        for x in [-1.0,1.0]:
            _visual_box(world, p + Vector3(x,0.32,0), Vector3(0.14,0.64,0.55), Color(0.19,0.2,0.2))
        _visual_box(world, p + Vector3(0,1.1,-0.28), Vector3(2.8,0.85,0.14), Color(0.38,0.25,0.15))
    var bins := [Vector3(-123,0,-21),Vector3(-87,0,-21),Vector3(58,0,118),Vector3(70,0,118),Vector3(-168,0,140)]
    for p in bins:
        _visual_box(world, p + Vector3(0,0.65,0), Vector3(0.75,1.3,0.75), Color(0.18,0.34,0.3))
        _visual_box(world, p + Vector3(0,1.34,0), Vector3(0.82,0.12,0.82), Color(0.12,0.16,0.16))
    # A small open-air market beside the old-town plaza.
    for i in range(3):
        var p := Vector3(-126.0 + float(i)*8.0,0,-8)
        _visual_box(world, p + Vector3(0,1.0,0), Vector3(4.5,0.18,3.2), Color(0.38,0.25,0.16))
        _visual_box(world, p + Vector3(0,2.5,0), Vector3(4.8,0.2,3.5), [Color(0.72,0.26,0.2),Color(0.82,0.68,0.35),Color(0.25,0.46,0.54)][i])
        _world_label(["FRUIT","FLOWERS","LOCAL GOODS"][i], p + Vector3(0,3.0,-1.8), 11)

func _build_traffic_lights() -> void:
    for p in [Vector3(-42,0,-112),Vector3(42,0,112),Vector3(-168,0,0),Vector3(168,0,0)]:
        _visual_box(world, p + Vector3(5.4,3.0,0), Vector3(0.18,6.0,0.18), Color(0.15,0.17,0.18))
        _visual_box(world, p + Vector3(5.4,5.4,0), Vector3(0.7,1.8,0.6), Color(0.08,0.09,0.1))
        for i in range(3):
            var lens := MeshInstance3D.new()
            var mesh := SphereMesh.new()
            mesh.radius = 0.19
            mesh.height = 0.38
            lens.mesh = mesh
            lens.position = p + Vector3(5.4,6.0 - float(i)*0.58,0.34)
            var mat := StandardMaterial3D.new()
            mat.albedo_color = [Color(0.82,0.12,0.1),Color(0.9,0.66,0.12),Color(0.16,0.72,0.28)][i]
            mat.emission_enabled = true
            mat.emission = mat.albedo_color
            mat.emission_energy_multiplier = 0.5
            lens.material_override = mat
            world.add_child(lens)
            traffic_light_lenses.append(lens)

func _build_traffic() -> void:
    var west_route: Array[Vector3] = [Vector3(-168,0.2,-168),Vector3(-42,0.2,-168),Vector3(-42,0.2,168),Vector3(-168,0.2,168)]
    var east_route: Array[Vector3] = [Vector3(42,0.2,-168),Vector3(168,0.2,-168),Vector3(168,0.2,168),Vector3(42,0.2,168)]
    var colors := [Color(0.75,0.2,0.15),Color(0.16,0.34,0.62),Color(0.78,0.68,0.42),Color(0.2,0.42,0.31),Color(0.68,0.68,0.65),Color(0.22,0.24,0.28),Color(0.72,0.4,0.16),Color(0.3,0.55,0.58)]
    for side in range(2):
        var route: Array[Vector3] = west_route if side == 0 else east_route
        for i in range(4):
            var car := Node3D.new()
            car.name = "TrafficCar_%02d" % (side*4+i)
            car.position = route[0].lerp(route[1], float(i)/4.0)
            var paint: Color = colors[side*4+i]
            _visual_box(car, Vector3(0,0.55,0), Vector3(1.9,0.65,3.8), paint)
            _visual_box(car, Vector3(0,1.02,-0.12), Vector3(1.55,0.62,1.85), Color(0.12,0.2,0.24))
            _visual_box(car, Vector3(0,0.88,-1.55), Vector3(1.7,0.12,0.7), paint.lightened(0.08))
            for x in [-0.98,0.98]:
                for z in [-1.15,1.15]:
                    var wheel := MeshInstance3D.new()
                    var wheel_mesh := CylinderMesh.new()
                    wheel_mesh.top_radius = 0.34
                    wheel_mesh.bottom_radius = 0.34
                    wheel_mesh.height = 0.2
                    wheel.mesh = wheel_mesh
                    wheel.position = Vector3(x,0.32,z)
                    wheel.rotation_degrees.z = 90
                    var wheel_mat := StandardMaterial3D.new()
                    wheel_mat.albedo_color = Color(0.07,0.08,0.09)
                    wheel.material_override = wheel_mat
                    car.add_child(wheel)
            world.add_child(car)
            city_traffic.append({"node":car,"route":route,"target":1,"speed":rng.randf_range(5.0,7.2)})

func _update_city_life(delta: float) -> void:
    city_life_clock += delta
    var hour := float(world.get("clock"))
    var night := hour < 6.0 or hour > 18.5
    for bulb in street_lamp_bulbs:
        if is_instance_valid(bulb):
            bulb.visible = night
    for i in range(city_traffic.size()):
        var traffic: Dictionary = city_traffic[i]
        var car = traffic["node"]
        if not is_instance_valid(car):
            continue
        var route: Array = traffic["route"]
        var target_index := int(traffic["target"])
        var target: Vector3 = route[target_index]
        var direction: Vector3 = target - (car as Node3D).position
        if direction.length() < 1.8:
            target_index = (target_index + 1) % route.size()
            traffic["target"] = target_index
            target = route[target_index]
            direction = target - (car as Node3D).position
        if direction.length() > 0.1:
            car.position = car.position.move_toward(target, float(traffic["speed"]) * delta)
            car.rotation.y = lerp_angle(car.rotation.y, atan2(-direction.x,-direction.z), minf(delta*3.0,1.0))
        city_traffic[i] = traffic
    # Cycle the four signal heads between red, amber and green.
    var phase := int(city_life_clock / 6.0) % 3
    for i in range(traffic_light_lenses.size()):
        var signal_index := i % 3
        traffic_light_lenses[i].visible = signal_index == phase

func _build_map_points() -> void:
    _add_map_point("OLD LIGHTHOUSE", "Старый маяк", Vector3(-185, 0, -58), Color(0.78, 0.72, 0.58), "Маяк Сан Веро — заброшенный, но всё ещё виден с моря")
    _add_map_point("SKATE PARK", "Скейт-парк", Vector3(-21, 0, -178), Color(0.34, 0.52, 0.58), "Площадка для трюков и отдыха")
    _add_map_point("OBSERVATORY", "Обсерватория", Vector3(150, 0, -178), Color(0.42, 0.48, 0.62), "Старая обсерватория на северном холме")
    _add_map_point("MEMORIAL GARDEN", "Мемориальный сад", Vector3(-18, 0, 178), Color(0.43, 0.57, 0.39), "Тихий сад у южного берега")
    _add_map_point("SCRAPYARD", "Авторазборка", Vector3(50, 0, 175), Color(0.52, 0.42, 0.3), "Старая площадка списанных машин")
    _add_map_point("CLIFF LOOKOUT", "Смотровая площадка", Vector3(-185, 0, -118), Color(0.52, 0.62, 0.65), "Вид на океан и мосты")
    _add_map_point("WEST BEACH", "Западный пляж", Vector3(-183, 0, 92), Color(0.72, 0.64, 0.46), "Песчаная бухта с видом на порт")
    _add_map_point("RACE CIRCUIT", "Гоночный круг", Vector3(88, 0, -178), Color(0.32, 0.34, 0.36), "Короткая трасса для тестирования машин")
    _add_map_point("OLD BUNKER", "Старый бункер", Vector3(-188, 0, 8), Color(0.32, 0.36, 0.37), "Закрытый военный склад времён старого порта")
    _add_map_point("FISHERMAN CAMP", "Лагерь рыбаков", Vector3(-174, 0, 178), Color(0.56, 0.42, 0.29), "Небольшой лагерь на краю гавани")
    _register_map_point("OLD TOWN", "Старый город", Vector3(-105,0,-105), "Исторический квартал Сан Веро")
    _register_map_point("RESIDENTIAL", "Жилой район", Vector3(-105,0,63), "Дома и тихие улицы")
    _register_map_point("CITY CENTER", "Центр города", Vector3(105,0,-105), "Высотки и главные улицы")
    _register_map_point("INDUSTRIAL", "Промзона", Vector3(105,0,63), "Склады и автомастерские")
    _register_map_point("CITY HALL", "Мэрия", Vector3(-63,0,-147), "Городская администрация")
    _register_map_point("HOTEL AURELIA", "Отель Аурелия", Vector3(63,0,-147), "Отель в северной части центра")
    _register_map_point("AUTO WORKS", "Автомастерская", Vector3(63,0,147), "Ремонт и обслуживание автомобилей")
    _register_map_point("FRIENDS HOUSE", "Дом друзей", Vector3(-63,0,147), "Небольшой дом на юге города")
    _register_map_point("TOWN PLAZA", "Центральная площадь", Vector3(-105,0,-21), "Фонтан и место встреч")
    _register_map_point("PORT", "Порт Сан Веро", Vector3(-174,0,152), "Причалы, контейнеры и кран")
    _register_map_point("MINE STATION", "Старая шахта", Vector3(-150,0,-150), "Закрытая шахтная станция")
    _register_map_point("VILLAGE", "Сельский район", Vector3(178,0,0), "Деревенские дома и поля")
    _register_map_point("MINI MARKET", "Мини-маркет", Vector3(-63,0,105), "Покупка еды и напитков")
    _register_map_point("SUNSET DINER", "Кафе Сансет", Vector3(63,0,105), "Кафе и горячая еда")
    _register_map_point("GAS STATION", "Заправка", Vector3(145,0,-20), "Топливо для автомобилей")
    _register_map_point("SAN VERO MOTORS", "Автосалон", Vector3(147,0,21), "Покупка новых машин")
    _build_scenic_routes()

func _register_map_point(code: String, label: String, pos: Vector3, description: String) -> void:
    map_points.append({"code":code, "label":label, "position":pos, "description":description})

func _add_map_point(code: String, label: String, pos: Vector3, tint: Color, description: String) -> void:
    map_points.append({"code":code, "label":label, "position":pos, "description":description})
    var base := StaticBody3D.new()
    base.name = "POI_" + code.replace(" ", "_")
    base.position = pos
    var collision := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = 1.3
    shape.height = 0.5
    collision.shape = shape
    collision.position.y = 0.25
    base.add_child(collision)
    _visual_box(base, Vector3(0, 0.28, 0), Vector3(6.4, 0.3, 6.4), tint.darkened(0.25))
    _visual_box(base, Vector3(0, 0.48, 0), Vector3(5.2, 0.12, 5.2), tint)
    world.add_child(base)
    _world_label(code, pos + Vector3(0, 7.0, 0), 19)
    match code:
        "OLD LIGHTHOUSE":
            _visual_box(world, pos + Vector3(0, 7.0, 0), Vector3(3.2, 13.0, 3.2), Color(0.77, 0.72, 0.62))
            _visual_box(world, pos + Vector3(0, 14.0, 0), Vector3(4.5, 1.0, 4.5), Color(0.2, 0.25, 0.29))
            _mesh_sphere_world(pos + Vector3(0, 15.0, 0), 1.0, Color(0.94, 0.82, 0.48))
        "SKATE PARK":
            for i in range(3):
                _visual_box(world, pos + Vector3(-5.0 + float(i) * 5.0, 0.7, 0), Vector3(3.0, 1.3, 7.0), Color(0.49, 0.53, 0.55))
            _visual_box(world, pos + Vector3(0, 0.18, 0), Vector3(22, 0.18, 18), Color(0.3, 0.32, 0.34))
        "OBSERVATORY":
            _visual_box(world, pos + Vector3(0, 2.0, 0), Vector3(11, 4, 10), tint)
            _visual_box(world, pos + Vector3(0, 4.8, 0), Vector3(7, 1.5, 7), tint.darkened(0.25))
            _visual_box(world, pos + Vector3(0, 7.0, 0), Vector3(1.0, 5.0, 1.0), Color(0.2, 0.24, 0.28))
        "MEMORIAL GARDEN":
            for i in range(5):
                _tree_world(pos + Vector3(-9.0 + float(i) * 4.5, 0, -5), 0.8)
            _visual_box(world, pos + Vector3(0, 1.2, 0), Vector3(2.0, 2.4, 0.6), Color(0.65, 0.65, 0.6))
        "SCRAPYARD":
            for i in range(4):
                _visual_box(world, pos + Vector3(-5.0 + float(i) * 3.3, 0.8, -3), Vector3(2.6, 1.0, 4.0), [Color(0.55,0.2,0.15),Color(0.18,0.32,0.58),Color(0.52,0.48,0.25),Color(0.3,0.38,0.32)][i])
            _visual_box(world, pos + Vector3(0, 2.0, -7), Vector3(12, 0.35, 0.4), Color(0.22,0.23,0.22))
        "CLIFF LOOKOUT":
            _visual_box(world, pos + Vector3(0, 1.0, 0), Vector3(13, 0.5, 10), Color(0.48,0.5,0.48))
            for x in [-6.0, 6.0]:
                _visual_box(world, pos + Vector3(x, 2.0, 0), Vector3(0.18, 2.0, 10), Color(0.24,0.29,0.31))
        "WEST BEACH":
            _visual_box(world, pos + Vector3(0, 0.12, 0), Vector3(24, 0.12, 16), Color(0.75,0.67,0.48))
            for i in range(3):
                _visual_box(world, pos + Vector3(-7.0 + float(i)*7.0, 1.3, -4), Vector3(0.18,2.6,0.18), Color(0.34,0.24,0.15))
        "RACE CIRCUIT":
            for i in range(4):
                _visual_box(world, pos + Vector3(0, 0.16, -12.0 + float(i)*8.0), Vector3(25,0.14,0.6), Color(0.22,0.23,0.24))
            _world_label("START / FINISH", pos + Vector3(0, 1.8, -13), 14)
        "OLD BUNKER":
            _visual_box(world, pos + Vector3(0, 1.5, 0), Vector3(10, 3, 8), Color(0.31,0.35,0.36))
            _visual_box(world, pos + Vector3(0, 3.2, 0), Vector3(11,0.45,9), Color(0.22,0.25,0.26))
            _visual_box(world, pos + Vector3(0, 1.3, 4.1), Vector3(3.0,2.6,0.18), Color(0.12,0.15,0.17))
        "FISHERMAN CAMP":
            _visual_box(world, pos + Vector3(0, 1.4, 0), Vector3(5,0.18,5), Color(0.43,0.31,0.21))
            _visual_box(world, pos + Vector3(0, 2.2, 0), Vector3(4.8,0.16,4.8), Color(0.6,0.28,0.19))


func _build_scenic_routes() -> void:
    _path_strip(Vector3(-176.5, 0.24, -58), Vector3(17, 0.14, 4.2))
    _path_strip(Vector3(-21, 0.24, -173), Vector3(18, 0.14, 4.0))
    _path_strip(Vector3(150, 0.24, -173), Vector3(4.0, 0.14, 18))
    _path_strip(Vector3(-18, 0.24, 173), Vector3(18, 0.14, 4.0))
    _path_strip(Vector3(46, 0.24, 171.5), Vector3(4.0, 0.14, 7.0))
    _path_strip(Vector3(-176.5, 0.24, -118), Vector3(17, 0.14, 4.0))
    _path_strip(Vector3(-175.5, 0.24, 92), Vector3(15, 0.14, 4.0))
    _path_strip(Vector3(88, 0.24, -173), Vector3(4.0, 0.14, 18))
    _path_strip(Vector3(-178, 0.24, 8), Vector3(20, 0.14, 4.0))
    _path_strip(Vector3(-174, 0.24, 173), Vector3(4.0, 0.14, 10))
    # A compact loop gives the racing point a drivable layout.
    var track := Color(0.13, 0.14, 0.15)
    _visual_box(world, Vector3(88, 0.22, -194), Vector3(48, 0.12, 1.8), track)
    _visual_box(world, Vector3(88, 0.22, -162), Vector3(48, 0.12, 1.8), track)
    _visual_box(world, Vector3(64, 0.22, -178), Vector3(1.8, 0.12, 32), track)
    _visual_box(world, Vector3(112, 0.22, -178), Vector3(1.8, 0.12, 32), track)
    # Harbor cargo details and a small loading crane.
    _visual_box(world, Vector3(-178, 1.3, 145), Vector3(5, 2.6, 4), Color(0.62,0.28,0.16))
    _visual_box(world, Vector3(-168, 1.3, 145), Vector3(5, 2.6, 4), Color(0.18,0.36,0.52))
    _visual_box(world, Vector3(-184, 5.0, 151), Vector3(0.5, 9.0, 0.5), Color(0.22,0.25,0.27))
    _visual_box(world, Vector3(-180, 9.0, 151), Vector3(8.5, 0.5, 0.5), Color(0.22,0.25,0.27))
    _visual_box(world, Vector3(-176, 6.0, 151), Vector3(0.3, 5.5, 0.3), Color(0.22,0.25,0.27))

func _path_strip(pos: Vector3, dims: Vector3) -> void:
    _visual_box(world, pos, dims, Color(0.28,0.27,0.23))

func _build_secret_caches() -> void:
    var positions := [
        Vector3(-184, 0, -58), Vector3(-21, 0, -178), Vector3(150, 0, -178),
        Vector3(-18, 0, 178), Vector3(50, 0, 175), Vector3(-185, 0, -118),
        Vector3(-183, 0, 92), Vector3(-188, 0, 8), Vector3(-174, 0, 178)
    ]
    var names := ["Маячный тайник", "Под рампой", "Звёздная заметка", "Садовый жетон", "Старый номер", "Монета смотрителя", "Бутылка с запиской", "Бункерный жетон", "Рыбацкий компас"]
    for i in range(positions.size()):
        var pos: Vector3 = positions[i] + Vector3(0, 0.7, 0)
        var chest := Node3D.new()
        chest.name = "SecretCache_%02d" % i
        chest.position = pos
        _visual_box(chest, Vector3(0,0.45,0), Vector3(1.4,0.9,1.0), Color(0.38,0.2,0.1))
        _visual_box(chest, Vector3(0,0.92,0), Vector3(1.45,0.16,1.04), Color(0.78,0.58,0.2))
        var marker := Label3D.new()
        marker.text = "✦"
        marker.position = Vector3(0,2.1,0)
        marker.font_size = 34
        marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        marker.modulate = Color(1.0,0.82,0.32)
        marker.visible = false
        chest.add_child(marker)
        world.add_child(chest)
        secrets.append({"name":names[i], "position":pos, "node":chest, "marker":marker, "reward":100 + i*25})

func _update_nearby_map_points() -> void:
    var player := world.get("player") as CharacterBody3D
    if not is_instance_valid(player):
        return
    var near_count := 0
    for point in map_points:
        var distance := player.global_position.distance_to(point["position"])
        if distance < 25.0:
            near_count += 1
            if not discovered_points.has(point["code"]):
                discovered_points[point["code"]] = true
                _message("Открыта локация: %s — %s" % [str(point["label"]), str(point["description"])])
    var secret_count := 0
    for secret in secrets:
        var marker = secret["marker"]
        var distance := player.global_position.distance_to(secret["position"])
        if is_instance_valid(marker):
            marker.visible = distance < 20.0
        if found_secrets.has(secret["name"]):
            secret_count += 1
    if is_instance_valid(map_label):
        map_label.text = "МЕСТА: %d/%d  •  СЕКРЕТЫ: %d/%d" % [discovered_points.size(), map_points.size(), secret_count, secrets.size()]

func _try_secret_interaction(player: CharacterBody3D) -> bool:
    for secret in secrets:
        if found_secrets.has(secret["name"]):
            continue
        if player.global_position.distance_to(secret["position"]) < 3.4:
            found_secrets[secret["name"]] = true
            var node = secret["node"]
            if is_instance_valid(node):
                node.queue_free()
            world.set("money", int(world.get("money")) + int(secret["reward"]))
            _message("Секрет найден: %s • +₡%d" % [str(secret["name"]), int(secret["reward"])])
            return true
    return false

func _tree_world(pos: Vector3, scale_value: float) -> void:
    var trunk := _mesh_cylinder_world(pos + Vector3(0, scale_value, 0), 0.24 * scale_value, 2.0 * scale_value, Color(0.28,0.18,0.11))
    var crown := _mesh_sphere_world(pos + Vector3(0,2.5*scale_value,0), 1.5*scale_value, Color(0.16,0.34,0.18))

func _mesh_cylinder_world(pos: Vector3, radius: float, height: float, tint: Color) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    node.mesh = mesh
    node.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    node.material_override = mat
    world.add_child(node)
    return node

func _mesh_sphere_world(pos: Vector3, radius: float, tint: Color) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    node.mesh = mesh
    node.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    node.material_override = mat
    world.add_child(node)
    return node

func _build_breakables() -> void:
    var positions := [
        Vector3(-150, 0.8, -126), Vector3(-40, 0.8, -84), Vector3(40, 0.8, -84),
        Vector3(126, 0.8, 84), Vector3(-126, 0.8, 126), Vector3(84, 0.8, 168),
        Vector3(-168, 0.8, 42), Vector3(168, 0.8, -126), Vector3(42, 0.8, 42)
    ]
    for i in range(positions.size()):
        var prop := RigidBody3D.new()
        prop.name = "BreakableStreetProp_%02d" % i
        prop.position = positions[i]
        prop.mass = 16.0
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = Vector3(1.2, 1.4, 1.2)
        collision.shape = shape
        prop.add_child(collision)
        _visual_box(prop, Vector3.ZERO, Vector3(1.2, 1.4, 1.2), Color(0.48, 0.31, 0.17))
        prop.set_meta("breakable", true)
        prop.set_meta("break_hits", 0)
        world.add_child(prop)

func _build_quest_package() -> void:
    quest_package = RigidBody3D.new()
    quest_package.name = "StoryParcel"
    quest_package.position = Vector3(-112, 0.55, -45)
    quest_package.mass = 2.0
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(0.85, 0.7, 0.85)
    collision.shape = shape
    quest_package.add_child(collision)
    _visual_box(quest_package, Vector3.ZERO, Vector3(0.85, 0.7, 0.85), Color(0.78, 0.58, 0.22))
    world.add_child(quest_package)
    quest_marker = Label3D.new()
    quest_marker.text = "ПОСЫЛКА"
    quest_marker.position = Vector3(-112, 2.0, -45)
    quest_marker.font_size = 18
    quest_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    quest_marker.modulate = Color(0.97, 0.9, 0.69)
    world.add_child(quest_marker)

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 7
    add_child(layer)
    quest_label = Label.new()
    quest_label.position = Vector2(22, 50)
    quest_label.size = Vector2(500, 48)
    quest_label.add_theme_font_size_override("font_size", 16)
    quest_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.56))
    quest_label.text = "ЗАДАНИЕ: Найди Элиаса в старом городе"
    layer.add_child(quest_label)
    vehicle_label = Label.new()
    vehicle_label.position = Vector2(22, 96)
    vehicle_label.add_theme_font_size_override("font_size", 15)
    vehicle_label.add_theme_color_override("font_color", Color(0.75, 0.9, 0.92))
    vehicle_label.visible = false
    layer.add_child(vehicle_label)
    map_label = Label.new()
    map_label.position = Vector2(22, 126)
    map_label.add_theme_font_size_override("font_size", 14)
    map_label.add_theme_color_override("font_color", Color(0.7, 0.88, 0.79))
    map_label.text = "МЕСТА: 0/%d  •  СЕКРЕТЫ: 0/%d" % [map_points.size(), secrets.size()]
    layer.add_child(map_label)

func try_interact() -> bool:
    var player := world.get("player") as CharacterBody3D
    if not is_instance_valid(player):
        return false
    if inside_shop >= 0:
        var exit_pos: Vector3 = interior_centers[inside_shop] + Vector3(0, 0, 6.7)
        if player.global_position.distance_to(exit_pos) < 3.6:
            _leave_shop()
            return true
        return false
    if _try_secret_interaction(player):
        return true
    if quest_stage == 1 and is_instance_valid(quest_package) and player.global_position.distance_to(quest_package.global_position) < 3.2:
        quest_package.queue_free()
        quest_package = null
        if is_instance_valid(quest_marker):
            quest_marker.queue_free()
        quest_stage = 2
        _set_quest("Отнеси посылку Маре в жилом районе")
        _message("Посылка найдена. Теперь отнеси её Маре.")
        return true
    for i in range(shops.size()):
        var pos: Vector3 = shops[i]["position"]
        if player.global_position.distance_to(pos) < 10.0:
            _enter_shop(i)
            return true
    return false

func _enter_shop(index: int) -> void:
    var player := world.get("player") as CharacterBody3D
    return_position = player.global_position
    inside_shop = index
    player.global_position = interior_centers[index] + Vector3(0, 1.0, 3.5)
    player.velocity = Vector3.ZERO
    _move_camera_to_player()
    _open_shop_menu(index)

func _leave_shop() -> void:
    var player := world.get("player") as CharacterBody3D
    player.global_position = return_position + Vector3(0, 0, 2.0)
    player.velocity = Vector3.ZERO
    inside_shop = -1
    _close_shop_menu()
    _move_camera_to_player()
    _message("Ты вышел на улицу.")

func _move_camera_to_player() -> void:
    var pivot = world.get("camera_pivot")
    var player = world.get("player")
    if is_instance_valid(pivot) and is_instance_valid(player):
        pivot.global_position = player.global_position + Vector3(0, 1.35, 0)

func _open_shop_menu(index: int) -> void:
    _close_shop_menu()
    shop_open = true
    shop_layer = CanvasLayer.new()
    shop_layer.layer = 25
    shop_layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(shop_layer)
    var shade := ColorRect.new()
    shade.color = Color(0.015, 0.025, 0.04, 0.76)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shop_layer.add_child(shade)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(470, 440)
    center.add_child(panel)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 10)
    panel.add_child(column)
    var title := Label.new()
    title.text = str(shops[index]["name"])
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 30)
    column.add_child(title)
    var money_label := Label.new()
    money_label.text = "Деньги: ₡%d" % int(world.get("money"))
    money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(money_label)
    for option in _shop_options(str(shops[index]["kind"])):
        var button := Button.new()
        button.text = "%s  •  ₡%d" % [str(option["label"]), int(option["price"])]
        button.custom_minimum_size.y = 48
        button.pressed.connect(_purchase.bind(str(shops[index]["kind"]), option))
        column.add_child(button)
    var explore := Button.new()
    explore.text = "ОСМОТРЕТЬ ПОМЕЩЕНИЕ"
    explore.custom_minimum_size.y = 44
    explore.pressed.connect(_close_shop_menu)
    column.add_child(explore)
    var exit := Button.new()
    exit.text = "ВЫЙТИ НА УЛИЦУ"
    exit.custom_minimum_size.y = 44
    exit.pressed.connect(_leave_shop)
    column.add_child(exit)

func _shop_options(kind: String) -> Array[Dictionary]:
    match kind:
        "market":
            return [{"label":"Сэндвич", "price":15, "item":"snack"}, {"label":"Вода", "price":10, "item":"drink"}]
        "diner":
            return [{"label":"Обед", "price":30, "item":"meal"}, {"label":"Кофе", "price":18, "item":"coffee"}]
        "gas":
            return [{"label":"Заправить ближайшую машину", "price":35, "item":"fuel"}]
        "workshop":
            return [{"label":"Полный ремонт машины", "price":75, "item":"repair"}, {"label":"Покраска машины", "price":45, "item":"paint"}]
        "clothes":
            return [{"label":"Синяя куртка", "price":35, "item":"blue"}, {"label":"Золотая куртка", "price":35, "item":"gold"}, {"label":"Розовая куртка", "price":35, "item":"pink"}]
        "dealer":
            var options: Array[Dictionary] = []
            for spec in vehicle_specs:
                options.append({"label":"%s (%s)" % [spec["name"], spec["type"]], "price":spec["price"], "item":"vehicle", "spec":spec})
            return options
    return []

func _purchase(kind: String, option: Dictionary) -> void:
    var cost := int(option["price"])
    var money := int(world.get("money"))
    if money < cost:
        _message("Не хватает денег. Нужно ещё ₡%d." % (cost - money))
        return
    var item := str(option["item"])
    if item == "fuel":
        var car := _nearest_vehicle()
        if car == null:
            _message("Подгони машину к заправке.")
            return
        world.set("money", money - cost)
        car.set_meta("fuel", minf(100.0, float(car.get_meta("fuel", 100.0)) + 45.0))
        _message("Бак заправлен.")
    elif item == "repair":
        var car := _nearest_vehicle()
        if car == null:
            _message("Сначала подъедь к автомастерской на машине.")
            return
        world.set("money", money - cost)
        _repair_vehicle(car)
        _message("Машина отремонтирована.")
    elif item == "paint":
        var car := _nearest_vehicle()
        if car == null:
            _message("Подгони машину к автомастерской.")
            return
        world.set("money", money - cost)
        var base_color: Color = car.get_meta("base_color", Color(0.3, 0.4, 0.6))
        var new_color := Color.from_hsv(rng.randf(), 0.65, 0.82)
        car.set_meta("base_color", new_color)
        var body = car.get_meta("body_mesh")
        if is_instance_valid(body):
            var mat := StandardMaterial3D.new()
            mat.albedo_color = new_color
            body.material_override = mat
        _message("Новый цвет кузова готов.")
    elif item == "vehicle":
        var spec: Dictionary = option["spec"]
        world.set("money", money - cost)
        var spawn := Vector3(151.0 + rng.randf_range(-4.0, 4.0), 0.8, 31.0 + rng.randf_range(-4.0, 4.0))
        var car := _spawn_vehicle(str(spec["name"]), spec["color"], spawn)
        var cars: Array = world.get("vehicle_list")
        cars.append(car)
        _message("Куплена машина %s. Она ждёт у автосалона." % str(spec["name"]))
    else:
        world.set("money", money - cost)
        inventory[item] = int(inventory.get(item, 0)) + 1
        if item == "blue":
            _set_clothes(Color(0.16, 0.38, 0.75))
        elif item == "gold":
            _set_clothes(Color(0.9, 0.65, 0.18))
        elif item == "pink":
            _set_clothes(Color(0.75, 0.28, 0.55))
        _message("Покупка добавлена. Спасибо!")
    _refresh_shop_money()

func _refresh_shop_money() -> void:
    if shop_open and inside_shop >= 0:
        _open_shop_menu(inside_shop)

func _set_clothes(tint: Color) -> void:
    var material = world.get("shirt_material")
    if material is StandardMaterial3D:
        material.albedo_color = tint

func _nearest_vehicle() -> CharacterBody3D:
    var origin := return_position
    var cars: Array = world.get("vehicle_list")
    var best: CharacterBody3D
    var best_distance := 18.0
    for car in cars:
        if is_instance_valid(car):
            var distance := origin.distance_to(car.global_position)
            if distance < best_distance:
                best = car
                best_distance = distance
    return best

func handle_npc_interaction(npc: Node3D) -> bool:
    if quest_stage == 0 and npc.name == "Элиас":
        quest_stage = 1
        _set_quest("Найди посылку возле склада у старого города")
        _message("Элиас: Забери мою посылку у склада и отнеси её Маре.")
        return true
    if quest_stage == 2 and npc.name == "Мара":
        quest_stage = 3
        world.set("money", int(world.get("money")) + 300)
        _set_quest("Поговори с механиком Виктором у AUTO WORKS")
        _message("Мара: Спасибо за доставку! Вот ₡300. Виктору нужна помощь.")
        return true
    if quest_stage == 3 and npc.name == "Виктор":
        quest_stage = 4
        world.set("money", int(world.get("money")) + 250)
        _set_quest("Цепочка заданий завершена • Исследуй San Vero")
        _message("Виктор: Отличная работа. Держи ₡250!")
        return true
    _message("%s: Привет! В городе открылись магазины и автосалон." % npc.name)
    return true

func _set_quest(value: String) -> void:
    if quest_label:
        quest_label.text = "ЗАДАНИЕ: " + value

func _prepare_existing_vehicles() -> void:
    var cars: Array = world.get("vehicle_list")
    for car in cars:
        if is_instance_valid(car):
            _prepare_vehicle(car)

func _prepare_vehicle(car: CharacterBody3D) -> void:
    if car.has_meta("suspension_ready"):
        return
    car.set_meta("suspension_ready", true)
    car.set_meta("damage", 0.0)
    car.set_meta("fuel", 100.0)
    car.set_meta("damage_cooldown", 0.0)
    var wheels: Array[MeshInstance3D] = []
    for child in car.get_children():
        if child is MeshInstance3D and child.mesh is CylinderMesh:
            wheels.append(child)
    car.set_meta("wheel_meshes", wheels)
    var rays: Array[RayCast3D] = []
    for x in [-0.82, 0.82]:
        for z in [-1.25, 1.25]:
            var ray := RayCast3D.new()
            ray.position = Vector3(x, 0.12, z)
            ray.target_position = Vector3(0, -1.12, 0)
            ray.enabled = true
            ray.exclude_parent = true
            ray.collision_mask = 1
            car.add_child(ray)
            rays.append(ray)
    car.set_meta("suspension_rays", rays)
    var base_color := Color(0.5, 0.5, 0.5)
    for child in car.get_children():
        if child is MeshInstance3D and child.mesh is BoxMesh:
            base_color = (child.material_override as StandardMaterial3D).albedo_color if child.material_override is StandardMaterial3D else base_color
            car.set_meta("body_mesh", child)
            break
    car.set_meta("base_color", base_color)
    var hood := _visual_box(car, Vector3(0, 0.76, -1.45), Vector3(1.72, 0.16, 1.0), base_color.lightened(0.08))
    car.set_meta("hood_mesh", hood)
    var front := _visual_box(car, Vector3(0, 0.02, -2.04), Vector3(2.05, 0.18, 0.18), Color(0.12, 0.13, 0.14))
    var rear := _visual_box(car, Vector3(0, 0.02, 2.04), Vector3(2.05, 0.18, 0.18), Color(0.12, 0.13, 0.14))
    car.set_meta("front_bumper", front)
    car.set_meta("rear_bumper", rear)
    _visual_box(car, Vector3(-0.74, 0.42, -1.2), Vector3(0.08, 0.28, 0.12), Color(0.94, 0.87, 0.62))
    _visual_box(car, Vector3(0.74, 0.42, -1.2), Vector3(0.08, 0.28, 0.12), Color(0.94, 0.87, 0.62))
    _visual_box(car, Vector3(-0.74, 0.42, 1.2), Vector3(0.08, 0.28, 0.12), Color(0.8, 0.12, 0.08))
    _visual_box(car, Vector3(0.74, 0.42, 1.2), Vector3(0.08, 0.28, 0.12), Color(0.8, 0.12, 0.08))

func _spawn_vehicle(label: String, tint: Color, pos: Vector3) -> CharacterBody3D:
    var car := CharacterBody3D.new()
    car.name = label
    car.position = pos
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.0, 1.0, 4.2)
    collision.shape = shape
    car.add_child(collision)
    var body := _visual_box(car, Vector3(0, 0.35, 0), Vector3(2.0, 0.75, 4.2), tint)
    car.set_meta("body_mesh", body)
    _visual_box(car, Vector3(0, 1.0, -0.12), Vector3(1.65, 0.72, 1.95), Color(0.12, 0.23, 0.29))
    _visual_box(car, Vector3(0, 0.78, -1.45), Vector3(1.72, 0.16, 1.0), tint.lightened(0.08))
    _visual_box(car, Vector3(0, 0.28, -2.13), Vector3(0.72, 0.22, 0.08), Color(0.08, 0.1, 0.11))
    for side in [-1.0, 1.0]:
        _visual_box(car, Vector3(side * 1.01, 0.38, 0.05), Vector3(0.08, 0.5, 1.42), tint.darkened(0.12))
        _visual_box(car, Vector3(side * 0.84, 0.98, -0.68), Vector3(0.06, 0.42, 0.7), Color(0.16, 0.29, 0.34))
        _visual_box(car, Vector3(side * 0.84, 0.98, 0.48), Vector3(0.06, 0.42, 0.62), Color(0.16, 0.29, 0.34))
        _visual_box(car, Vector3(side * 1.12, 0.82, -0.78), Vector3(0.24, 0.12, 0.22), Color(0.12, 0.13, 0.14))
    for x in [-0.98, 0.98]:
        for z in [-1.28, 1.28]:
            var wheel := MeshInstance3D.new()
            var mesh := CylinderMesh.new()
            mesh.top_radius = 0.39
            mesh.bottom_radius = 0.39
            mesh.height = 0.24
            wheel.mesh = mesh
            wheel.position = Vector3(x, -0.12, z)
            wheel.rotation_degrees.z = 90
            var mat := StandardMaterial3D.new()
            mat.albedo_color = Color(0.025, 0.03, 0.035)
            wheel.material_override = mat
            car.add_child(wheel)
    world.add_child(car)
    _prepare_vehicle(car)
    return car

func drive_vehicle(delta: float) -> void:
    var car := world.get("active_vehicle") as CharacterBody3D
    if not is_instance_valid(car):
        return
    var interact := bool(world.get("interact_requested")) or Input.is_action_just_pressed("interact")
    if interact:
        var player := world.get("player") as CharacterBody3D
        player.global_position = car.global_position + car.global_basis.x * 2.4 + Vector3.UP
        player.visible = true
        world.set("active_vehicle", null)
        world.set("vehicle_speed", 0.0)
        world.set("interact_requested", false)
        _message("Ты вышел из машины.")
        return
    var axis: Vector2 = world.get("move_axis")
    var throttle := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
    var steer := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
    if axis.length() > 0.08:
        throttle = -axis.y
        steer = axis.x
    var speed := float(world.get("vehicle_speed"))
    var fuel := float(car.get_meta("fuel", 100.0))
    if fuel <= 0.0:
        throttle = minf(throttle, 0.0)
    speed = move_toward(speed, throttle * 27.0, 13.0 * delta)
    if absf(speed) > 0.15:
        car.rotation.y -= steer * 1.45 * delta * signf(speed) * clampf(absf(speed) / 5.0, 0.35, 1.0)
        car.set_meta("fuel", maxf(0.0, fuel - absf(speed) * delta * 0.018))
    var rays: Array = car.get_meta("suspension_rays", [])
    var total := 0.0
    var front_sum := 0.0
    var rear_sum := 0.0
    var left_sum := 0.0
    var right_sum := 0.0
    var hit_count := 0
    for i in range(rays.size()):
        var ray := rays[i] as RayCast3D
        ray.force_raycast_update()
        var compression := 0.0
        if ray.is_colliding():
            var distance := ray.global_position.distance_to(ray.get_collision_point())
            compression = clampf((0.82 - distance) / 0.34, 0.0, 1.0)
            hit_count += 1
        total += compression
        if i < 2:
            front_sum += compression
        else:
            rear_sum += compression
        if i % 2 == 0:
            left_sum += compression
        else:
            right_sum += compression
        var wheels: Array = car.get_meta("wheel_meshes", [])
        if i < wheels.size() and is_instance_valid(wheels[i]):
            (wheels[i] as MeshInstance3D).position.y = -0.12 - compression * 0.22
            (wheels[i] as MeshInstance3D).rotate_object_local(Vector3.RIGHT, speed * delta / 0.39)
    if hit_count > 0:
        var average := total / 4.0
        car.velocity.y += (average * 40.0 - 9.8 - car.velocity.y * 7.0) * delta
    else:
        car.velocity.y -= 18.0 * delta
    var pitch_target := (rear_sum - front_sum) * 0.045
    var roll_target := (left_sum - right_sum) * 0.045
    car.rotation.x = lerp_angle(car.rotation.x, pitch_target, minf(delta * 4.0, 1.0))
    car.rotation.z = lerp_angle(car.rotation.z, roll_target, minf(delta * 4.0, 1.0))
    var forward := -car.global_basis.z
    car.velocity.x = forward.x * speed
    car.velocity.z = forward.z * speed
    car.move_and_slide()
    var cooldown := maxf(0.0, float(car.get_meta("damage_cooldown", 0.0)) - delta)
    car.set_meta("damage_cooldown", cooldown)
    if absf(speed) > 8.0 and cooldown <= 0.0 and car.get_slide_collision_count() > 0:
        _damage_vehicle(car, minf(14.0, (absf(speed) - 6.0) * 0.42))
        car.set_meta("damage_cooldown", 0.55)
        for i in range(car.get_slide_collision_count()):
            var collider = car.get_slide_collision(i).get_collider()
            if collider is RigidBody3D and collider.has_meta("breakable"):
                var hits := int(collider.get_meta("break_hits", 0)) + 1
                collider.set_meta("break_hits", hits)
                collider.apply_central_impulse(forward * absf(speed) * 0.7 + Vector3.UP * 2.0)
                if hits >= 2:
                    collider.queue_free()
                    _message("Объект разрушен!")
    world.set("vehicle_speed", speed)
    var pivot = world.get("camera_pivot")
    if is_instance_valid(pivot):
        pivot.global_position = car.global_position + Vector3(0, 2.0, 0)

func _damage_vehicle(car: CharacterBody3D, amount: float) -> void:
    var damage := minf(100.0, float(car.get_meta("damage", 0.0)) + amount)
    car.set_meta("damage", damage)
    var body = car.get_meta("body_mesh")
    var base: Color = car.get_meta("base_color", Color(0.5, 0.5, 0.5))
    if is_instance_valid(body):
        var mat := StandardMaterial3D.new()
        mat.albedo_color = base.darkened(damage / 180.0)
        body.material_override = mat
    if damage > 28.0:
        var bumper = car.get_meta("front_bumper")
        if is_instance_valid(bumper):
            bumper.visible = false
    if damage > 62.0:
        var rear = car.get_meta("rear_bumper")
        if is_instance_valid(rear):
            rear.visible = false
    if damage > 88.0:
        car.set_meta("fuel", 0.0)
    _message("Повреждение машины: %d%%" % int(damage))

func _repair_vehicle(car: CharacterBody3D) -> void:
    car.set_meta("damage", 0.0)
    car.set_meta("fuel", 100.0)
    var body = car.get_meta("body_mesh")
    if is_instance_valid(body):
        var mat := StandardMaterial3D.new()
        mat.albedo_color = car.get_meta("base_color", Color(0.5, 0.5, 0.5))
        body.material_override = mat
    var front = car.get_meta("front_bumper")
    var rear = car.get_meta("rear_bumper")
    if is_instance_valid(front):
        front.visible = true
    if is_instance_valid(rear):
        rear.visible = true

func _close_shop_menu() -> void:
    shop_open = false
    if is_instance_valid(shop_layer):
        shop_layer.queue_free()
    shop_layer = null

func _message(value: String) -> void:
    if is_instance_valid(world):
        world.call("_show_message", value)

func _world_label(value: String, pos: Vector3, size: int) -> void:
    var label := Label3D.new()
    label.text = value
    label.position = pos
    label.font_size = size
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.modulate = Color(0.97, 0.9, 0.69)
    world.add_child(label)

func _visual_box(parent: Node3D, pos: Vector3, dims: Vector3, tint: Color) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = dims
    node.mesh = mesh
    node.position = pos
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = 0.82
    node.material_override = material
    parent.add_child(node)
    return node

func _solid_box(label: String, pos: Vector3, dims: Vector3, tint: Color) -> void:
    var body := StaticBody3D.new()
    body.name = label
    body.position = pos
    _visual_box(body, Vector3.ZERO, dims, tint)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dims
    collision.shape = shape
    body.add_child(collision)
    world.add_child(body)
