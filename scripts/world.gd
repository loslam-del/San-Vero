extends Node3D

var player: SanVeroPlayer
var hud_label: Label
var message_label: Label
var _message_time: float = 0.0
var day_label: Label
var hero_label: Label
var music_label: Label
var event_director: SanVeroEventDirector
var device_menu: SanVeroDeviceMenu
var game_menu: SanVeroGameMenu
var phone_flashlight: SpotLight3D
var nearby_city_job: Dictionary = {}
var nearby_citizen: SanVeroCitizen = null
var citizen_visual_index: int = 0

func _ready() -> void:
    _create_environment()
    _create_city_streets()
    _create_player()
    _create_city_citizens()
    _create_ambient_crowd()
    _create_vehicle(Vector3(8, 0.8, 1), "car", "Красный седан")
    _create_vehicle(Vector3(-14, 0.8, 8), "car", "Городской хэтчбек")
    _create_vehicle(Vector3(22, 0.8, -18), "car", "Спортивное купе")
    _create_vehicle(Vector3(-25, 0.8, -20), "car", "Старый внедорожник")
    _create_vehicle(Vector3(0, 0.25, -25), "boat", "Моторная лодка")
    _create_vehicle(Vector3(0, 0.25, 0), "boat", "Рыбацкая лодка")
    _create_vehicle(Vector3(0, 0.25, 25), "boat", "Скоростной катер")
    _create_secret(Vector3(15, 1, -12), "Тайник у берега")
    _create_secret(Vector3(-18, 1, 16), "Старая отметка шахты")
    _create_secret(Vector3(0, 1, -25), "Тайный отсек моторной лодки")
    _create_secret(Vector3(0, 1, 25), "Записка, спрятанная на катере")
    _create_pickup(Vector3(4, 1, 6), "food", "Перекус")
    _create_pickup(Vector3(-5, 1, 10), "water", "Бутылка воды")
    event_director = SanVeroEventDirector.new()
    add_child(event_director)
    event_director.event_message.connect(_show_message)
    _create_hud()
    device_menu = SanVeroDeviceMenu.new()
    add_child(device_menu)
    game_menu = SanVeroGameMenu.new()
    add_child(game_menu)
    game_menu.save_slot_requested.connect(_save_slot)
    game_menu.load_slot_requested.connect(_load_slot)
    player.stats_changed.connect(_update_stats)
    player.interact_pressed.connect(_on_player_interact)
    player.hero_changed.connect(_update_hero_label)
    MusicPlayer.track_changed.connect(_update_music_label)
    DeviceManager.flashlight_changed.connect(_set_phone_flashlight)
    GameData.day_changed.connect(_update_day_label)
    _update_hero_label(player.active_hero)
    _update_day_label(GameData.current_day)
    _update_music_label(MusicPlayer.current_track_name())
    player.discovered_secret.connect(_on_secret_found)
    _show_message("Добро пожаловать в San Vero. Найди транспорт и исследуй остров.")

func _process(delta: float) -> void:
    GameData.advance_time(delta)
    if Input.is_action_just_pressed("music_toggle"):
        _toggle_music()
    if _message_time > 0.0:
        _message_time -= delta
        if _message_time <= 0.0 and message_label:
            message_label.text = ""


func spawn_blood_effect(world_position: Vector3, intensity: float = 1.0) -> void:
    # Stylized, non-graphic ground splashes; called by character damage events.
    var effect := SanVeroBloodEffect.new()
    effect.configure(clampf(intensity, 0.2, 1.0))
    effect.global_position = world_position
    add_child(effect)


func _create_environment() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.sky.sky_material = ProceduralSkyMaterial.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.72, 0.78, 0.9)
    env.ambient_light_energy = 0.8
    world_env.environment = env
    add_child(world_env)

    var ground := StaticBody3D.new()
    ground.name = "IslandGround"
    var ground_mesh := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(100, 100)
    ground_mesh.mesh = plane
    var ground_material := StandardMaterial3D.new()
    ground_material.albedo_color = Color(0.24, 0.42, 0.25)
    ground_mesh.material_override = ground_material
    ground.add_child(ground_mesh)
    var ground_collision := CollisionShape3D.new()
    var ground_shape := BoxShape3D.new()
    ground_shape.size = Vector3(100, 0.5, 100)
    ground_collision.shape = ground_shape
    ground_collision.position.y = -0.25
    ground.add_child(ground_collision)
    add_child(ground)

    var water := MeshInstance3D.new()
    water.name = "SurroundingSea"
    var water_mesh := PlaneMesh.new()
    water_mesh.size = Vector2(180, 180)
    water.mesh = water_mesh
    var water_material := StandardMaterial3D.new()
    water_material.albedo_color = Color(0.04, 0.28, 0.48, 0.88)
    water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    water_material.roughness = 0.25
    water.material_override = water_material
    water.position = Vector3(0, -0.05, 0)
    water.scale = Vector3(1.0, 1.0, 1.0)
    add_child(water)

    # A simple central channel divides the first test island into two banks.
    var channel := MeshInstance3D.new()
    var channel_mesh := BoxMesh.new()
    channel_mesh.size = Vector3(12, 0.08, 100)
    channel.mesh = channel_mesh
    var channel_material := StandardMaterial3D.new()
    channel_material.albedo_color = Color(0.04, 0.3, 0.52)
    channel.material_override = channel_material
    channel.position.y = 0.02
    add_child(channel)

    for bridge_z in [-28.0, 0.0, 28.0]:
        var bridge := MeshInstance3D.new()
        var bridge_mesh := BoxMesh.new()
        bridge_mesh.size = Vector3(15, 0.7, 3.5)
        bridge.mesh = bridge_mesh
        var bridge_material := StandardMaterial3D.new()
        bridge_material.albedo_color = Color(0.36, 0.34, 0.31)
        bridge.material_override = bridge_material
        bridge.position = Vector3(0, 0.45, bridge_z)
        add_child(bridge)


func _create_city_streets() -> void:
    # Main roads run along both banks; the three existing bridges remain the only main crossings.
    for road_x in [-22.0, 22.0]:
        _city_box("MainRoad", Vector3(road_x, 0.015, 0), Vector3(8.0, 0.06, 94.0), Color(0.12, 0.13, 0.15), false)
        _city_box("Sidewalk", Vector3(road_x - 5.2, 0.08, 0), Vector3(2.2, 0.16, 94.0), Color(0.55, 0.54, 0.49), false)
        _city_box("Sidewalk", Vector3(road_x + 5.2, 0.08, 0), Vector3(2.2, 0.16, 94.0), Color(0.55, 0.54, 0.49), false)
        for z in range(-42, 44, 8):
            _city_box("LaneMarking", Vector3(road_x, 0.055, float(z)), Vector3(0.16, 0.025, 3.2), Color(0.92, 0.88, 0.68), false)

    # A small plaza on the older bank.
    _city_box("OldTownSquare", Vector3(-10.5, 0.07, 8.0), Vector3(8.0, 0.14, 11.0), Color(0.62, 0.57, 0.46), false)
    _city_box("FountainBase", Vector3(-10.5, 0.24, 8.0), Vector3(2.4, 0.45, 2.4), Color(0.35, 0.48, 0.52), false)
    _city_box("FountainWater", Vector3(-10.5, 0.49, 8.0), Vector3(1.8, 0.06, 1.8), Color(0.12, 0.55, 0.72), false)
    _city_label("ПЛОЩАДЬ СТАРОГО ГОРОДА", Vector3(-10.5, 2.0, 14.0), 30.0)

    # Distinct landmarks on the two halves of the island.
    _city_building(Vector3(-36, 0, -30), Vector3(10, 8, 12), Color(0.58, 0.42, 0.31), "АРХИВ")
    _city_building(Vector3(-36, 0, -8), Vector3(10, 6, 12), Color(0.72, 0.62, 0.46), "КАФЕ")
    _city_building(Vector3(-36, 0, 20), Vector3(10, 9, 14), Color(0.49, 0.52, 0.57), "ЖИЛОЙ ДОМ")
    _city_building(Vector3(36, 0, -30), Vector3(10, 10, 12), Color(0.42, 0.49, 0.55), "МАСТЕРСКАЯ")
    _city_building(Vector3(36, 0, -8), Vector3(10, 7, 12), Color(0.56, 0.58, 0.52), "МАРКЕТ")
    _city_building(Vector3(36, 0, 20), Vector3(10, 11, 14), Color(0.38, 0.42, 0.48), "ОФИСЫ")

    # Street lamps, trees, benches and bus stops make the streets feel inhabited.
    for z in [-38.0, -18.0, 4.0, 26.0, 42.0]:
        for side in [-1.0, 1.0]:
            var lamp_x: float = side * 16.0
            _city_cylinder("StreetLampPole", Vector3(lamp_x, 2.0, z), 0.09, 4.0, Color(0.16, 0.17, 0.19))
            _city_box("StreetLampHead", Vector3(lamp_x, 4.05, z), Vector3(0.65, 0.18, 0.35), Color(0.95, 0.83, 0.55), false)
            var lamp_light := OmniLight3D.new()
            lamp_light.position = Vector3(lamp_x, 3.8, z)
            lamp_light.light_color = Color(1.0, 0.78, 0.48)
            lamp_light.light_energy = 0.35
            lamp_light.omni_range = 6.0
            add_child(lamp_light)

    for tree_pos in [Vector3(-29, 0, -18), Vector3(-29, 0, 12), Vector3(-29, 0, 36), Vector3(29, 0, -18), Vector3(29, 0, 12), Vector3(29, 0, 36)]:
        _city_cylinder("TreeTrunk", tree_pos + Vector3(0, 1.1, 0), 0.28, 2.2, Color(0.28, 0.17, 0.1))
        _city_sphere("TreeCanopy", tree_pos + Vector3(0, 2.7, 0), 1.35, Color(0.16, 0.38, 0.2))

    _city_box("BusStopBench", Vector3(13.0, 0.55, -12.0), Vector3(2.4, 0.18, 0.55), Color(0.34, 0.23, 0.15), false)
    _city_box("BusStopRoof", Vector3(13.0, 2.5, -12.0), Vector3(3.0, 0.18, 1.6), Color(0.22, 0.3, 0.36), false)
    _city_box("BusStopPostA", Vector3(11.8, 1.3, -12.0), Vector3(0.12, 2.5, 0.12), Color(0.2, 0.22, 0.24), false)
    _city_box("BusStopPostB", Vector3(14.2, 1.3, -12.0), Vector3(0.12, 2.5, 0.12), Color(0.2, 0.22, 0.24), false)
    _city_label("АВТОБУСНАЯ ОСТАНОВКА", Vector3(13.0, 3.2, -13.0), 24.0)

    _city_box("NoticeBoard", Vector3(-13.0, 1.4, -18.0), Vector3(1.8, 1.8, 0.18), Color(0.28, 0.19, 0.12), false)
    _city_label("ОБЪЯВЛЕНИЯ", Vector3(-13.0, 2.6, -18.0), 22.0)
    _city_label("ПОРТ  →", Vector3(22.0, 2.3, 44.0), 26.0)
    _city_label("СТАРЫЙ ГОРОД  →", Vector3(-22.0, 2.3, -44.0), 26.0)

    _create_city_job(Vector3(-28, 0.8, -30), "archive_package", "Доставка документов в архив", 45)
    _create_city_job(Vector3(28, 0.8, -30), "workshop_parts", "Поиск деталей для мастерской", 55)
    _create_city_job(Vector3(28, 0.8, 20), "office_envelope", "Потерянный конверт у офисов", 65)



func _create_city_citizens() -> void:
    # Residents use sidewalk patrol routes and can be approached for short conversations.
    _spawn_citizen("Элиас", "Курьер", Color(0.78, 0.43, 0.27),
        [Vector3(-27, 0, -39), Vector3(-27, 0, -22), Vector3(-27, 0, -5), Vector3(-27, 0, 12)],
        ["Опять доставка в архив. В этом городе письма иногда приходят раньше, чем их отправляют.",
         "Если ищешь старые документы, попробуй начать с городского архива.",
         "На площади сегодня тихо. Слишком тихо для San Vero."])
    _spawn_citizen("Мара", "Бариста", Color(0.35, 0.62, 0.48),
        [Vector3(-27, 0, -13), Vector3(-27, 0, -4), Vector3(-25, 0, 4), Vector3(-18, 0, 8)],
        ["В кафе сегодня новый сорт кофе. Правда, поставщик опять перепутал накладные.",
         "Говорят, в старой части города есть дома, которых нет ни на одной карте.",
         "Заглядывай в кафе. Иногда за чашкой кофе узнаёшь больше, чем из газет."])
    _spawn_citizen("Том", "Механик", Color(0.35, 0.48, 0.72),
        [Vector3(27, 0, -38), Vector3(27, 0, -25), Vector3(27, 0, -12), Vector3(27, 0, 1)],
        ["Мастерская открыта, но редкие детали достать всё сложнее.",
         "Старые моторы острова устроены странно. Некоторые детали не похожи ни на одну известную модель.",
         "Если найдёшь запчасти возле офисов, отнеси их в мастерскую."])
    _spawn_citizen("Лина", "Студентка", Color(0.73, 0.42, 0.66),
        [Vector3(27, 0, 8), Vector3(27, 0, 20), Vector3(27, 0, 33), Vector3(27, 0, 41)],
        ["Я собираю истории жителей для университетского проекта.",
         "Ты замечал, что некоторые улицы выглядят старше самих зданий?",
         "В архиве есть записи о первом появлении острова. Но часть страниц вырвана."])
    _spawn_citizen("Рен", "Работник порта", Color(0.72, 0.63, 0.36),
        [Vector3(16.8, 0, 39), Vector3(16.8, 0, 25), Vector3(16.8, 0, 11), Vector3(16.8, 0, -3)],
        ["В порту ночью слышны шаги, хотя причалы пустые.",
         "Море вокруг острова иногда приносит вещи с очень старыми датами.",
         "Не уходи далеко от берега в туман. Тут легко потерять ориентиры."])
    _spawn_citizen("Сора", "Фотограф", Color(0.42, 0.68, 0.78),
        [Vector3(-16.8, 0, 38), Vector3(-16.8, 0, 23), Vector3(-16.8, 0, 8), Vector3(-16.8, 0, -7)],
        ["Я фотографирую город каждый день. На снимках иногда появляются лишние окна.",
         "На третьем мосту свет отражается не так, как должен.",
         "Если увидишь необычное свечение, не спеши подходить. Сначала сделай снимок."])
    _spawn_citizen("Виктор", "Охранник", Color(0.38, 0.4, 0.46),
        [Vector3(16.8, 0, -38), Vector3(16.8, 0, -25), Vector3(16.8, 0, -12), Vector3(16.8, 0, 1)],
        ["Следи за своими вещами. В последнее время пропадают конверты и посылки.",
         "Я не верю слухам о шахте. Но вход туда лучше не искать в одиночку.",
         "У офисов потеряли важный конверт. Если найдёшь — отнеси его владельцу."])
    _spawn_citizen("Ника", "Жительница", Color(0.78, 0.58, 0.48),
        [Vector3(-27, 0, 18), Vector3(-27, 0, 29), Vector3(-27, 0, 40), Vector3(-21, 0, 40)],
        ["Я живу здесь давно, но до сих пор не понимаю, почему город не отмечен на картах.",
         "В некоторые дни часы на площади отстают ровно на семь минут.",
         "Санни, кажется, знает короткий путь через узкие переулки."])


    _spawn_citizen("Оскар", "Курьер на велосипеде", Color(0.82, 0.39, 0.22),
        [Vector3(-16.8, 0, -40), Vector3(-16.8, 0, -24), Vector3(-16.8, 0, -8), Vector3(-16.8, 0, 8)],
        ["У меня сегодня двенадцать доставок. И одна из них почему-то адресована дому, которого нет.",
         "На набережной часто можно встретить рыбаков. Они знают все городские слухи.",
         "Если увидишь жёлтый конверт, не выбрасывай его. В городе сейчас ищут одну важную посылку."])
    _spawn_citizen("Вера", "Врач", Color(0.72, 0.82, 0.78),
        [Vector3(16.8, 0, -8), Vector3(16.8, 0, 4), Vector3(16.8, 0, 16), Vector3(16.8, 0, 28)],
        ["В клинике всё спокойно. Но некоторые пациенты рассказывают одинаковые странные сны.",
         "Не забывай отдыхать и пить воду, особенно после долгих прогулок.",
         "Я изучаю старые медицинские записи, и некоторые даты в них не сходятся."])
    _spawn_citizen("Артём", "Уличный музыкант", Color(0.42, 0.35, 0.62),
        [Vector3(-13, 0, 13), Vector3(-8, 0, 13), Vector3(-8, 0, 5), Vector3(-13, 0, 5)],
        ["Сегодня я сочинил мелодию по шуму волн. Хочешь, сыграю её позже?",
         "На площади лучше всего звучит музыка после заката.",
         "Иногда радио ловит мелодии, которых никто здесь не передавал."])
    _spawn_citizen("Юна", "Флорист", Color(0.82, 0.48, 0.62),
        [Vector3(-27, 0, 4), Vector3(-27, 0, 15), Vector3(-27, 0, 26), Vector3(-27, 0, 37)],
        ["Я выращиваю цветы, которые почему-то распускаются только в туманные дни.",
         "В лесу есть поляна, где растения растут кругом. Очень необычное место.",
         "Для букета мне нужны синие цветы с побережья. Но туда лучше идти утром."])
    _spawn_citizen("Марк", "Водитель такси", Color(0.83, 0.72, 0.3),
        [Vector3(27, 0, 39), Vector3(27, 0, 25), Vector3(27, 0, 11), Vector3(27, 0, -3)],
        ["Такси в San Vero — работа непредсказуемая. Иногда пассажиры называют адреса из прошлого.",
         "Три моста — главные ориентиры. Но ночью я предпочитаю объезжать старый.",
         "Если найдёшь машину с включёнными фарами и без водителя, лучше не садись."])
    _spawn_citizen("Ирис", "Библиотекарь", Color(0.42, 0.48, 0.68),
        [Vector3(-27, 0, -35), Vector3(-27, 0, -27), Vector3(-27, 0, -19), Vector3(-27, 0, -11)],
        ["В архиве хранятся копии некоторых книг из нашей библиотеки.",
         "Самая старая карта острова датирована 1476 годом. На ней нарисован четвёртый мост.",
         "Книги о шахте постоянно возвращают не на те полки."])
    _spawn_citizen("Павел", "Рыбак", Color(0.38, 0.56, 0.62),
        [Vector3(16.8, 0, 42), Vector3(11, 0, 42), Vector3(6, 0, 42), Vector3(1, 0, 42)],
        ["Сегодня море спокойное. Но глубже у старых причалов эхолот показывает странную форму.",
         "Я однажды выловил карманные часы с датой на сто лет вперёд.",
         "Не вся рыба здесь похожа на обычную. Особенно после сильного тумана."])
    _spawn_citizen("Эмма", "Журналистка", Color(0.65, 0.42, 0.32),
        [Vector3(-16.8, 0, -38), Vector3(-16.8, 0, -25), Vector3(-16.8, 0, -12), Vector3(-16.8, 0, 1)],
        ["Я пишу материал о пропавших городских документах. Никто не хочет говорить об этом.",
         "Вчера у офисов видели человека с папкой без опознавательных знаков.",
         "Если найдёшь необычную улику, запиши место и время. Это может пригодиться."])
    _spawn_citizen("Кай", "Скейтбордист", Color(0.3, 0.62, 0.72),
        [Vector3(-13, 0, -2), Vector3(-8, 0, -2), Vector3(-8, 0, 3), Vector3(-13, 0, 3)],
        ["На площади классный асфальт для трюков. Только не мешай прохожим.",
         "Я нашёл под мостом старую металлическую табличку с номером 04.",
         "Вечером здесь собираются ребята. Иногда мы устраиваем небольшие заезды."])
    _spawn_citizen("Роза", "Владелица маркета", Color(0.7, 0.52, 0.38),
        [Vector3(27, 0, -16), Vector3(27, 0, -8), Vector3(27, 0, 0), Vector3(27, 0, 8)],
        ["У меня можно купить всё необходимое для долгой прогулки. Когда-нибудь ассортимент станет больше.",
         "Поставки задерживаются из-за странных отметок в накладных.",
         "Некоторые покупатели расплачиваются монетами, которых больше нигде не принимают."])
    _spawn_citizen("Денис", "Электрик", Color(0.82, 0.58, 0.24),
        [Vector3(16.8, 0, 4), Vector3(16.8, 0, 16), Vector3(16.8, 0, 28), Vector3(16.8, 0, 40)],
        ["Фонари на старой улице иногда включаются до наступления темноты.",
         "В подземных кабелях есть ответвление, которого нет на схемах.",
         "Если услышишь гул под мостом, сообщи в мастерскую."])
    _spawn_citizen("Ая", "Туристка", Color(0.52, 0.66, 0.82),
        [Vector3(-16.8, 0, 4), Vector3(-16.8, 0, 17), Vector3(-16.8, 0, 30), Vector3(-16.8, 0, 42)],
        ["Я приехала на один день, но никак не могу найти дорогу к пристани.",
         "Этот город выглядит знакомым, хотя я здесь впервые.",
         "Ты тоже заметил, что на старых фотографиях улицы немного другие?"])



func _create_ambient_crowd() -> void:
    # 100 low-cost background residents; named story NPCs remain individually interactive.
    var outfits: Array[Color] = [
        Color(0.22, 0.34, 0.48), Color(0.68, 0.31, 0.25), Color(0.28, 0.48, 0.38),
        Color(0.72, 0.58, 0.32), Color(0.43, 0.34, 0.58), Color(0.68, 0.68, 0.64),
        Color(0.24, 0.48, 0.58), Color(0.58, 0.38, 0.3), Color(0.72, 0.42, 0.55),
        Color(0.34, 0.38, 0.42)
    ]
    var skins: Array[Color] = [
        Color(0.95, 0.76, 0.62), Color(0.72, 0.49, 0.36), Color(0.84, 0.64, 0.48),
        Color(0.55, 0.37, 0.29), Color(0.96, 0.81, 0.69), Color(0.65, 0.45, 0.34)
    ]
    var hairs: Array[Color] = [
        Color(0.1, 0.08, 0.07), Color(0.3, 0.17, 0.1), Color(0.76, 0.55, 0.22),
        Color(0.16, 0.2, 0.28), Color(0.62, 0.29, 0.18), Color(0.7, 0.68, 0.62)
    ]
    var jobs: Array[String] = ["Житель", "Покупатель", "Студент", "Работник", "Турист", "Горожанин", "Посетитель кафе", "Пассажир"]
    var first_names: Array[String] = ["Алекс", "Мия", "Даня", "Ева", "Леон", "Кира", "Сэм", "Алиса", "Рэй", "Нора", "Илья", "Мила", "Тим", "Эли", "Лев", "Саша"]
    var lanes: Array[float] = [-27.0, -16.8, 16.8, 27.0]
    var rng := RandomNumberGenerator.new()
    rng.seed = 14762026
    for i in range(100):
        var lane := lanes[i % lanes.size()]
        var shift := rng.randf_range(-1.0, 1.0)
        var start_z := rng.randf_range(-40.0, 40.0)
        var route: Array[Vector3] = [
            Vector3(lane + shift, 0, -40.0),
            Vector3(lane + shift, 0, -12.0),
            Vector3(lane + shift, 0, 16.0),
            Vector3(lane + shift, 0, 40.0)
        ]
        if i % 5 == 0:
            route = [
                Vector3(-14.0, 0, 7.0 + shift),
                Vector3(-8.0, 0, 7.0 + shift),
                Vector3(-8.0, 0, 14.0 + shift),
                Vector3(-14.0, 0, 14.0 + shift)
            ]
        elif i % 5 == 1:
            route = [
                Vector3(14.0, 0, -14.0 + shift),
                Vector3(8.0, 0, -14.0 + shift),
                Vector3(8.0, 0, -7.0 + shift),
                Vector3(14.0, 0, -7.0 + shift)
            ]
        var tint: Color = outfits[rng.randi_range(0, outfits.size() - 1)]
        var skin: Color = skins[rng.randi_range(0, skins.size() - 1)]
        var hair: Color = hairs[rng.randi_range(0, hairs.size() - 1)]
        var person_name: String = first_names[rng.randi_range(0, first_names.size() - 1)] + " " + str(100 + i)
        var job: String = jobs[rng.randi_range(0, jobs.size() - 1)]
        var citizen := SanVeroCitizen.new()
        citizen.name = "AmbientCitizen_%03d" % i
        citizen.configure(person_name, job, tint, route, [], skin, hair, "none", true)
        citizen.position = Vector3(route[0].x, 0, start_z)
        add_child(citizen)


func _spawn_citizen(person_name: String, occupation: String, tint: Color, route: Array[Vector3], lines: Array[String]) -> void:
    var citizen := SanVeroCitizen.new()
    citizen.name = "Citizen_" + person_name
    var skin_palette: Array[Color] = [Color(0.94, 0.75, 0.61), Color(0.72, 0.49, 0.36), Color(0.84, 0.64, 0.48), Color(0.55, 0.37, 0.29), Color(0.96, 0.81, 0.69)]
    var hair_palette: Array[Color] = [Color(0.12, 0.09, 0.08), Color(0.32, 0.18, 0.1), Color(0.78, 0.57, 0.24), Color(0.16, 0.2, 0.28), Color(0.62, 0.3, 0.2), Color(0.78, 0.75, 0.68)]
    var accessories: Array[String] = ["backpack", "cap", "glasses", "headphones", "beanie", "none"]
    var visual_id := citizen_visual_index
    citizen_visual_index += 1
    citizen.configure(person_name, occupation, tint, route, lines,
        skin_palette[visual_id % skin_palette.size()],
        hair_palette[visual_id % hair_palette.size()],
        accessories[visual_id % accessories.size()])
    citizen.position = route[0]
    citizen.player_entered.connect(_on_citizen_entered)
    citizen.player_exited.connect(_on_citizen_exited)
    add_child(citizen)


func _on_citizen_entered(citizen: SanVeroCitizen) -> void:
    nearby_citizen = citizen
    _show_message(citizen.display_name + " — " + citizen.occupation + ". Нажми E, чтобы поговорить.")


func _on_citizen_exited(citizen: SanVeroCitizen) -> void:
    if nearby_citizen == citizen:
        nearby_citizen = null


func _talk_to_citizen(citizen: SanVeroCitizen) -> void:
    if not is_instance_valid(citizen):
        nearby_citizen = null
        return
    _show_message(citizen.display_name + ": " + citizen.next_dialogue())


func _create_city_job(pos: Vector3, job_id: String, title: String, reward: int) -> void:
    if GameData.completed_city_jobs.has(job_id):
        return
    var area := Area3D.new()
    area.name = "CityErrand_" + job_id
    area.position = pos
    var collision := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 2.8
    collision.shape = sphere
    area.add_child(collision)
    var marker := MeshInstance3D.new()
    var marker_mesh := SphereMesh.new()
    marker_mesh.radius = 0.38
    marker_mesh.height = 0.76
    marker.mesh = marker_mesh
    var marker_material := StandardMaterial3D.new()
    marker_material.albedo_color = Color(1.0, 0.72, 0.2)
    marker_material.emission_enabled = true
    marker_material.emission = Color(1.0, 0.42, 0.06)
    marker.material_override = marker_material
    area.add_child(marker)
    var label := Label3D.new()
    label.text = "ЗАДАНИЕ\n" + title
    label.position = Vector3(0, 1.25, 0)
    label.font_size = 24
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    area.add_child(label)
    add_child(area)
    var job := {"id": job_id, "title": title, "reward": reward, "area": area}
    area.body_entered.connect(_on_city_job_entered.bind(job))
    area.body_exited.connect(_on_city_job_exited.bind(job))

func _on_city_job_entered(body: Node3D, job: Dictionary) -> void:
    if body == player:
        nearby_city_job = job
        _show_message(str(job["title"]) + ". Нажми E, чтобы выполнить.")

func _on_city_job_exited(body: Node3D, job: Dictionary) -> void:
    if body == player and nearby_city_job.get("id", "") == job.get("id", ""):
        nearby_city_job = {}

func _on_player_interact() -> void:
    if is_instance_valid(nearby_citizen):
        _talk_to_citizen(nearby_citizen)
        return
    if nearby_city_job.is_empty():
        return
    var job_id := str(nearby_city_job["id"])
    var title := str(nearby_city_job["title"])
    var reward := int(nearby_city_job["reward"])
    if GameData.complete_city_job(job_id, reward):
        var area: Area3D = nearby_city_job["area"]
        if is_instance_valid(area):
            area.queue_free()
        nearby_city_job = {}
        _show_message("Задание выполнено: " + title + ". Получено " + str(reward) + " кредитов.")
    else:
        _show_message("Это городское задание уже выполнено.")

func _city_box(object_name: String, pos: Vector3, dimensions: Vector3, tint: Color, solid: bool = true) -> void:
    var node: Node3D = StaticBody3D.new() if solid else MeshInstance3D.new()
    node.name = object_name
    node.position = pos
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    mesh_instance.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    mesh_instance.material_override = material
    node.add_child(mesh_instance)
    if solid:
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = dimensions
        collision.shape = shape
        node.add_child(collision)
    add_child(node)

func _city_building(pos: Vector3, dimensions: Vector3, tint: Color, sign_text: String) -> void:
    _city_box("CityBuilding", pos + Vector3(0, dimensions.y * 0.5, 0), dimensions, tint, true)
    _city_box("Shopfront", pos + Vector3(0, 1.3, dimensions.z * 0.5 + 0.08), Vector3(3.2, 1.8, 0.12), Color(0.12, 0.2, 0.24), false)
    _city_label(sign_text, pos + Vector3(0, dimensions.y + 1.0, dimensions.z * 0.5 + 0.25), 28.0)

func _city_cylinder(object_name: String, pos: Vector3, radius: float, height: float, tint: Color) -> void:
    var visual := MeshInstance3D.new()
    visual.name = object_name
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    visual.mesh = mesh
    visual.position = pos
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    visual.material_override = material
    add_child(visual)

func _city_sphere(object_name: String, pos: Vector3, radius: float, tint: Color) -> void:
    var visual := MeshInstance3D.new()
    visual.name = object_name
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    visual.mesh = mesh
    visual.position = pos
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    visual.material_override = material
    add_child(visual)

func _city_label(text_value: String, pos: Vector3, size: float) -> void:
    var label := Label3D.new()
    label.text = text_value
    label.position = pos
    label.font_size = int(size)
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.modulate = Color(0.95, 0.91, 0.78)
    add_child(label)

func _create_player() -> void:
    player = SanVeroPlayer.new()
    player.name = "Niko"
    player.position = Vector3(0, 1, 8)
    var mesh_instance := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.42
    capsule.height = 1.8
    mesh_instance.mesh = capsule
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.22, 0.55, 0.85)
    mesh_instance.material_override = mat
    player.add_child(mesh_instance)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.42
    shape.height = 1.8
    collision.shape = shape
    player.add_child(collision)

    var camera := Camera3D.new()
    camera.name = "Camera3D"
    camera.position = Vector3(0, 5, 8)
    camera.rotation_degrees = Vector3(-25, 0, 0)
    camera.current = true
    player.add_child(camera)

    phone_flashlight = SpotLight3D.new()
    phone_flashlight.name = "PhoneFlashlight"
    phone_flashlight.position = Vector3(0, 0.45, -0.3)
    phone_flashlight.rotation_degrees = Vector3(-12, 0, 0)
    phone_flashlight.spot_range = 18.0
    phone_flashlight.spot_angle = 34.0
    phone_flashlight.light_energy = 2.2
    phone_flashlight.shadow_enabled = true
    phone_flashlight.visible = false
    player.add_child(phone_flashlight)
    add_child(player)

func _create_vehicle(pos: Vector3, kind: String, display_name: String) -> void:
    var vehicle := SanVeroVehicle.new()
    vehicle.vehicle_kind = kind
    vehicle.position = pos
    vehicle.max_speed = 17.0 if kind == "car" else 12.0
    vehicle.name = display_name

    var body_mesh := MeshInstance3D.new()
    var body := BoxMesh.new()
    body.size = Vector3(2.0, 0.8, 3.6) if kind == "car" else Vector3(2.8, 0.65, 4.8)
    body_mesh.mesh = body
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.75, 0.18, 0.12) if kind == "car" else Color(0.9, 0.82, 0.45)
    body_mesh.material_override = mat
    vehicle.add_child(body_mesh)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = body.size
    collision.shape = shape
    vehicle.add_child(collision)
    add_child(vehicle)

    var trigger := Area3D.new()
    var trigger_shape := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 3.5
    trigger_shape.shape = sphere
    trigger.add_child(trigger_shape)
    vehicle.add_child(trigger)
    trigger.body_entered.connect(func(body: Node3D):
        if body == player:
            player.set_nearby_vehicle(vehicle)
            _show_message("Рядом: " + display_name + ". Нажми E / «Сесть».")
    )
    trigger.body_exited.connect(func(body: Node3D):
        if body == player and player.active_vehicle != vehicle:
            player.set_nearby_vehicle(null)
    )

func _create_secret(pos: Vector3, title: String) -> void:
    var secret := SanVeroSecretArea.new()
    secret.secret_name = title
    secret.position = pos
    var collision := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 2.0
    collision.shape = sphere
    secret.add_child(collision)
    add_child(secret)

func _create_pickup(pos: Vector3, kind: String, display_name: String) -> void:
    var pickup := Area3D.new()
    pickup.position = pos
    pickup.name = display_name
    var collision := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 1.0
    collision.shape = sphere
    pickup.add_child(collision)

    var visual := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.35
    mesh.height = 0.7
    visual.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.9, 0.55, 0.12) if kind == "food" else Color(0.1, 0.65, 0.95)
    material.emission_enabled = true
    material.emission = material.albedo_color * 0.25
    visual.material_override = material
    pickup.add_child(visual)
    add_child(pickup)

    pickup.body_entered.connect(func(body: Node3D):
        if body != player:
            return
        if kind == "food":
            player.consume_food(35.0)
            _show_message("Ты перекусил. Голод уменьшился.")
        else:
            player.drink_water(40.0)
            _show_message("Ты выпил воду. Жажда уменьшилась.")
        pickup.queue_free()
    )

func _create_hud() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 5
    add_child(layer)

    var status_panel := PanelContainer.new()
    status_panel.position = Vector2(18, 18)
    status_panel.custom_minimum_size = Vector2(365, 142)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color(0.035, 0.055, 0.075, 0.84)
    panel_style.border_color = Color(0.24, 0.43, 0.48, 0.9)
    panel_style.set_border_width_all(1)
    panel_style.set_corner_radius_all(12)
    panel_style.content_margin_left = 14
    panel_style.content_margin_right = 14
    panel_style.content_margin_top = 10
    panel_style.content_margin_bottom = 10
    status_panel.add_theme_stylebox_override("panel", panel_style)
    layer.add_child(status_panel)

    var status_box := VBoxContainer.new()
    status_box.add_theme_constant_override("separation", 5)
    status_panel.add_child(status_box)

    var brand_label := Label.new()
    brand_label.text = "SAN VERO   /   ОСТРОВ"
    brand_label.add_theme_font_size_override("font_size", 12)
    brand_label.add_theme_color_override("font_color", Color(0.43, 0.78, 0.76))
    status_box.add_child(brand_label)

    hud_label = Label.new()
    hud_label.text = "Здоровье 100   •   Голод 100   •   Жажда 100"
    hud_label.add_theme_font_size_override("font_size", 14)
    hud_label.add_theme_color_override("font_color", Color(0.91, 0.94, 0.95))
    status_box.add_child(hud_label)

    day_label = Label.new()
    day_label.add_theme_font_size_override("font_size", 13)
    day_label.add_theme_color_override("font_color", Color(0.65, 0.78, 0.83))
    status_box.add_child(day_label)

    hero_label = Label.new()
    hero_label.add_theme_font_size_override("font_size", 12)
    hero_label.add_theme_color_override("font_color", Color(0.77, 0.82, 0.84))
    status_box.add_child(hero_label)

    music_label = Label.new()
    music_label.add_theme_font_size_override("font_size", 11)
    music_label.add_theme_color_override("font_color", Color(0.54, 0.72, 0.74))
    status_box.add_child(music_label)

    message_label = Label.new()
    message_label.position = Vector2(390, 28)
    message_label.size = Vector2(500, 58)
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    message_label.add_theme_font_size_override("font_size", 17)
    message_label.add_theme_color_override("font_color", Color(0.96, 0.91, 0.76))
    layer.add_child(message_label)

    _add_touch_button(layer, "↑", Vector2(-1200, -190), "move_forward")
    _add_touch_button(layer, "↓", Vector2(-1200, -95), "move_back")
    _add_touch_button(layer, "←", Vector2(-1272, -95), "move_left")
    _add_touch_button(layer, "→", Vector2(-1128, -95), "move_right")
    _add_touch_button(layer, "Прыжок", Vector2(-300, -110), "jump")
    _add_touch_button(layer, "Бег", Vector2(-390, -110), "sprint")
    _add_touch_button(layer, "Сесть / E", Vector2(-210, -110), "interact")

    _add_ui_button(layer, "Устройства", Vector2(-345, 18), Callable(self, "_open_devices"))
    _add_ui_button(layer, "☰  МЕНЮ", Vector2(-185, 18), Callable(self, "_open_game_menu"))
    _add_ui_button(layer, "♫ Музыка", Vector2(-185, 76), Callable(self, "_toggle_music"))
    _add_ui_button(layer, "Следующий трек", Vector2(-185, 134), Callable(self, "_next_track"))


func _add_touch_button(layer: CanvasLayer, caption: String, offset: Vector2, action: String) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(68, 58) if action != "interact" else Vector2(170, 58)
    button.anchor_left = 1.0
    button.anchor_right = 1.0
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.position = offset
    layer.add_child(button)
    button.button_down.connect(func(): Input.action_press(action))
    button.button_up.connect(func(): Input.action_release(action))

func _update_stats(hunger: float, thirst: float) -> void:
    if hud_label and is_instance_valid(player):
        hud_label.text = "HP %d   •   Голод %d%%   •   Жажда %d%%   •   Выносливость %d%%" % [roundi(player.health), roundi(hunger), roundi(thirst), roundi(player.stamina)]

func _on_secret_found(secret_name: String) -> void:
    _show_message("Найден секрет: " + secret_name)

func _show_message(message: String) -> void:
    if message_label:
        message_label.text = message
        _message_time = 4.0

func _add_ui_button(layer:CanvasLayer, caption:String, offset:Vector2, callback:Callable)->void:
    var button:=Button.new()
    button.text=caption
    button.custom_minimum_size=Vector2(145,48)
    button.anchor_left=1.0
    button.anchor_right=1.0
    button.anchor_top=0.0
    button.anchor_bottom=0.0
    button.position=offset
    layer.add_child(button)
    button.pressed.connect(callback)

func _open_devices()->void:
    if device_menu:
        device_menu.open_menu()

func _open_game_menu()->void:
    if game_menu:
        game_menu.open_menu()

func _toggle_music()->void:
    MusicPlayer.play_pause()
    if not MusicPlayer.has_tracks():
        _show_message("Добавь музыку в папку res://music (.ogg, .mp3 или .wav).")

func _next_track()->void:
    MusicPlayer.play_next()

func _previous_track()->void:
    MusicPlayer.play_previous()

func _update_music_label(track_name:String)->void:
    if music_label:
        music_label.text="Музыка: "+track_name

func _update_day_label(day:int)->void:
    if day_label:
        day_label.text="День "+str(day)

func _update_hero_label(hero_name:String)->void:
    if hero_label==null:return
    var s:=GameData.get_hero_stats(hero_name)
    hero_label.text="ГЕРОЙ: "+hero_name+"   •   СИЛ "+str(s["strength"])+" / СКР "+str(s["speed"])+" / НАБЛ "+str(s["observation"])

func _save_slot(slot:int)->void:
    var state={"hero":player.active_hero,"position":player.global_position,"hunger":player.hunger,"thirst":player.thirst,"stamina":player.stamina}
    if GameData.save_slot(slot,state):
        _show_message("Сохранение "+str(slot)+" записано. День "+str(GameData.current_day))
    else:
        _show_message("Не удалось сохранить слот "+str(slot))

func _load_slot(slot:int)->void:
    var state:=GameData.load_slot(slot)
    if state.is_empty():
        _show_message("Слот "+str(slot)+" пуст.")
        return
    player.active_hero=state["hero"]
    GameData.active_hero=player.active_hero
    player.global_position=state["position"]
    player.hunger=state["hunger"]
    player.thirst=state["thirst"]
    player.stamina=state["stamina"]
    player._apply_hero_appearance()
    _update_hero_label(player.active_hero)
    _update_day_label(GameData.current_day)
    _update_stats(player.hunger,player.thirst)
    _show_message("Загружено сохранение "+str(slot)+". День "+str(GameData.current_day))

func _set_phone_flashlight(enabled: bool) -> void:
    if is_instance_valid(phone_flashlight):
        phone_flashlight.visible = enabled
    _show_message("Фонарик смартфона включён." if enabled else "Фонарик смартфона выключен.")
