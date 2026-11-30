extends Node
## Device inventory, app installation, upgrades and repair economy for San Vero.

signal device_changed(device_id: String)
signal notice(message: String)
signal flashlight_changed(enabled: bool)

var flashlight_enabled := false

const SAVE_PATH := "user://devices.cfg"
const SERVICE_FEE := 180

var devices := {
    "phone": {
        "name": "Niko's smartphone",
        "storage_mb": 128000,
        "used_mb": 3600,
        "battery": 100,
        "notifications": 2,
        "model_id": "vero_core",
        "owned_models": ["vero_core"],
        "owned_styles": ["case_clear", "wallpaper_default"],
        "active_case": "case_clear",
        "active_wallpaper": "wallpaper_default",
        "battery_capacity": 100,
        "condition": 100,
        "parts": {"storage": "phone_128", "battery": "phone_battery"},
        "installed": ["phone_map", "phone_messages", "phone_camera", "phone_music", "phone_market", "phone_bank", "phone_contacts", "phone_calendar", "phone_notes"]
    },
    "pc": {
        "name": "Home computer",
        "storage_mb": 512000,
        "used_mb": 1400,
        "ram_gb": 8,
        "cpu": "cpu_basic",
        "gpu": "gpu_basic",
        "condition": 100,
        "parts": {"storage": "ssd_512", "ram": "ram_8", "cpu": "cpu_basic", "gpu": "gpu_basic"},
        "installed": ["pc_browser", "pc_files"]
    }
}

const PHONE_MODELS := {
    "vero_core": {"name": "Vero Core 5", "family": "Стартовый", "storage_mb": 128000, "battery": 100, "camera_mp": 48, "performance": 4, "price": 0, "design": "Универсальный Android-смартфон на каждый день."},
    "vero_nova": {"name": "Vero Nova S", "family": "Флагман", "storage_mb": 256000, "battery": 120, "camera_mp": 200, "performance": 9, "price": 1450, "design": "Большой яркий экран, мощная камера и гибкая система настроек."},
    "vero_nova_ultra": {"name": "Vero Nova Ultra", "family": "Ультрафлагман", "storage_mb": 512000, "battery": 125, "camera_mp": 200, "performance": 10, "price": 2300, "design": "Максимальный зум, стилус и топовая производительность."},
    "vero_pear": {"name": "Vero Pear 16", "family": "Премиум", "storage_mb": 256000, "battery": 105, "camera_mp": 48, "performance": 9, "price": 1650, "design": "Минималистичная закрытая экосистема и плавная работа."},
    "vero_pear_max": {"name": "Vero Pear 16 Max", "family": "Премиум", "storage_mb": 512000, "battery": 125, "camera_mp": 48, "performance": 10, "price": 2250, "design": "Крупный экран, улучшенная автономность и профессиональное видео."},
    "onda_rush": {"name": "Onda Rush 12", "family": "Камерафон", "storage_mb": 256000, "battery": 115, "camera_mp": 108, "performance": 8, "price": 1250, "design": "Портретная камера и быстрая зарядка."},
    "onda_rush_pro": {"name": "Onda Rush Pro", "family": "Камерафон", "storage_mb": 512000, "battery": 120, "camera_mp": 200, "performance": 9, "price": 1850, "design": "Продвинутые портреты, ночная съёмка и плавный экран."},
    "mira_flip": {"name": "Mira Flip 3", "family": "Складной", "storage_mb": 256000, "battery": 95, "camera_mp": 50, "performance": 8, "price": 1750, "design": "Компактная раскладушка с внешним экраном."},
    "mira_fold": {"name": "Mira Fold 3", "family": "Складной", "storage_mb": 512000, "battery": 115, "camera_mp": 50, "performance": 9, "price": 2650, "design": "Большой внутренний экран почти как у небольшого планшета."},
    "pulse_gt": {"name": "Pulse GT", "family": "Игровой", "storage_mb": 512000, "battery": 130, "camera_mp": 64, "performance": 10, "price": 2100, "design": "Акцент на охлаждении, высокой частоте экрана и играх."},
    "terra_x": {"name": "Terra X", "family": "Защищённый", "storage_mb": 256000, "battery": 150, "camera_mp": 50, "performance": 6, "price": 1150, "design": "Ударопрочный корпус, защита от воды и большая батарея."},
    "vero_lite": {"name": "Vero Lite 8", "family": "Бюджетный", "storage_mb": 128000, "battery": 110, "camera_mp": 50, "performance": 5, "price": 550, "design": "Недорогая модель с хорошей автономностью."},
    "vero_mini": {"name": "Vero Mini", "family": "Компактный", "storage_mb": 128000, "battery": 90, "camera_mp": 48, "performance": 7, "price": 850, "design": "Небольшой корпус, которым удобно пользоваться одной рукой."}
}

const PHONE_STYLES := {
    "case_clear": {"name": "Прозрачный чехол", "kind": "case", "price": 0, "description": "Показывает оригинальный цвет корпуса."},
    "case_midnight": {"name": "Midnight", "kind": "case", "price": 90, "description": "Матовый тёмный чехол."},
    "case_ocean": {"name": "Ocean Glass", "kind": "case", "price": 140, "description": "Сине-голубой перелив."},
    "case_pixel": {"name": "Pixel Pop", "kind": "case", "price": 160, "description": "Яркий геометрический рисунок."},
    "case_retro": {"name": "Retro 1476", "kind": "case", "price": 220, "description": "Старинная карта острова San Vero."},
    "wallpaper_default": {"name": "Стандартные обои", "kind": "wallpaper", "price": 0, "description": "Спокойный фирменный экран Vero."},
    "wallpaper_neon": {"name": "Neon Night", "kind": "wallpaper", "price": 100, "description": "Неоновые огни ночного города."},
    "wallpaper_coast": {"name": "Coastline", "kind": "wallpaper", "price": 120, "description": "Побережье San Vero на закате."},
    "wallpaper_forest": {"name": "Misty Forest", "kind": "wallpaper", "price": 150, "description": "Туманный лес и силуэты деревьев."},
    "wallpaper_archive": {"name": "Archive 1476", "kind": "wallpaper", "price": 240, "description": "Секретный архивный чертёж острова."}
}

const APPS := {
    "phone_map": {"name": "Island map", "device": "phone", "size_mb": 180, "description": "Map, landmarks and custom pins."},
    "phone_messages": {"name": "Messages", "device": "phone", "size_mb": 260, "description": "Chats, photos and invitations."},
    "phone_camera": {"name": "Camera & gallery", "device": "phone", "size_mb": 1400, "description": "Photographs and clue archive."},
    "phone_music": {"name": "Music", "device": "phone", "size_mb": 850, "description": "Local tracks and playlists."},
    "phone_market": {"name": "Marketplace", "device": "phone", "size_mb": 520, "description": "Goods, parts and services."},
    "phone_bank": {"name": "Bank", "device": "phone", "size_mb": 120, "description": "Balance and transactions."},
    "phone_social": {"name": "Vero social", "device": "phone", "size_mb": 2300, "description": "Local posts and community."},
    "phone_contacts": {"name": "Contacts", "device": "phone", "size_mb": 90, "description": "People you have met on the island."},
    "phone_calendar": {"name": "Calendar", "device": "phone", "size_mb": 70, "description": "Appointments, birthdays and island events."},
    "phone_notes": {"name": "Notes", "device": "phone", "size_mb": 110, "description": "Personal notes and clues."},
    "phone_weather": {"name": "Vero Weather", "device": "phone", "size_mb": 160, "description": "Local weather and sea conditions."},
    "phone_flashlight": {"name": "Vero Flashlight", "device": "phone", "size_mb": 35, "description": "Включает и выключает фонарик смартфона."},
    "phone_compass": {"name": "Island Compass", "device": "phone", "size_mb": 45, "description": "Компас и ориентирование по сторонам света."},
    "phone_recorder": {"name": "Voice Memo", "device": "phone", "size_mb": 180, "description": "Личные аудиозаметки и записи наблюдений."},
    "pc_files": {"name": "File Explorer", "device": "pc", "size_mb": 500, "description": "Browse documents, photos and discovered evidence."},
    "pc_mail": {"name": "Vero Mail", "device": "pc", "size_mb": 1200, "description": "Email from residents and local organizations."},
    "pc_security": {"name": "Vero Security", "device": "pc", "size_mb": 3000, "description": "Device diagnostics and protection."},
    "pc_browser": {"name": "Vero Browser", "device": "pc", "size_mb": 900, "description": "Research and web pages."},
    "pc_archive": {"name": "City Archive", "device": "pc", "size_mb": 6200, "description": "Search historical records. PC only."},
    "pc_video": {"name": "Video Studio", "device": "pc", "size_mb": 48000, "description": "Edit recordings. PC only."},
    "pc_game": {"name": "Island Simulator", "device": "pc", "size_mb": 76000, "description": "A demanding computer game. PC only."},
    "pc_forensics": {"name": "Evidence Lab", "device": "pc", "size_mb": 24000, "description": "Compare files and clues. PC only."},
    "pc_world_editor": {"name": "San Vero World Editor", "device": "pc", "size_mb": 640000, "description": "A huge advanced world-editing suite. Needs a 1 TB drive and high-end PC."}
}

const PARTS := {
    "phone_128": {"name": "Phone storage 128 GB", "slot": "storage", "capacity_mb": 128000, "price": 0, "device": "phone"},
    "phone_256": {"name": "Phone storage 256 GB", "slot": "storage", "capacity_mb": 256000, "price": 420, "device": "phone"},
    "phone_battery": {"name": "Phone battery 100%", "slot": "battery", "battery_capacity": 100, "price": 0, "device": "phone"},
    "phone_battery_plus": {"name": "High-capacity battery 150%", "slot": "battery", "battery_capacity": 150, "price": 260, "device": "phone"},
    "ssd_512": {"name": "SSD 512 GB", "slot": "storage", "capacity_mb": 512000, "price": 0, "device": "pc"},
    "ssd_1tb": {"name": "SSD 1 TB", "slot": "storage", "capacity_mb": 1024000, "price": 520, "device": "pc"},
    "ssd_2tb": {"name": "SSD 2 TB", "slot": "storage", "capacity_mb": 2048000, "price": 980, "device": "pc"},
    "ram_8": {"name": "RAM 8 GB", "slot": "ram", "ram_gb": 8, "price": 0, "device": "pc"},
    "ram_16": {"name": "RAM 16 GB", "slot": "ram", "ram_gb": 16, "price": 340, "device": "pc"},
    "ram_32": {"name": "RAM 32 GB", "slot": "ram", "ram_gb": 32, "price": 680, "device": "pc"},
    "cpu_basic": {"name": "Basic CPU", "slot": "cpu", "price": 0, "device": "pc"},
    "cpu_fast": {"name": "Fast CPU", "slot": "cpu", "price": 750, "device": "pc"},
    "gpu_basic": {"name": "Basic graphics card", "slot": "gpu", "price": 0, "device": "pc"},
    "gpu_mid": {"name": "Mid-range graphics card", "slot": "gpu", "price": 900, "device": "pc"},
    "gpu_pro": {"name": "Professional graphics card", "slot": "gpu", "price": 1750, "device": "pc"}
}

func _ready() -> void:
    load_devices()

func get_phone_model_catalog() -> Array:
    var result: Array = []
    for model_id in PHONE_MODELS:
        result.append({"id": model_id, "data": PHONE_MODELS[model_id]})
    return result

func buy_phone_model(model_id: String) -> bool:
    if not PHONE_MODELS.has(model_id):
        return false
    var phone: Dictionary = devices["phone"]
    if phone.get("owned_models", ["vero_core"]).has(model_id):
        notice.emit("Эта модель уже есть в коллекции.")
        return false
    var model: Dictionary = PHONE_MODELS[model_id]
    if int(GameData.money) < int(model["price"]):
        notice.emit("Не хватает денег на покупку смартфона.")
        return false
    GameData.money -= int(model["price"])
    phone["owned_models"].append(model_id)
    save_devices()
    device_changed.emit("phone")
    notice.emit("Куплен смартфон: " + str(model["name"]))
    return true

func equip_phone_model(model_id: String) -> bool:
    var phone: Dictionary = devices["phone"]
    if not PHONE_MODELS.has(model_id) or not phone.get("owned_models", ["vero_core"]).has(model_id):
        notice.emit("Сначала купи этот смартфон.")
        return false
    var model: Dictionary = PHONE_MODELS[model_id]
    var new_storage := int(model["storage_mb"])
    if int(phone["used_mb"]) > new_storage:
        notice.emit("На новом смартфоне не хватит памяти для установленных приложений.")
        return false
    var old_capacity: int = maxi(1, int(phone.get("battery_capacity", 100)))
    var battery_ratio := float(phone["battery"]) / float(old_capacity)
    phone["model_id"] = model_id
    phone["name"] = str(model["name"])
    phone["storage_mb"] = new_storage
    phone["battery_capacity"] = int(model["battery"])
    phone["battery"] = roundi(float(phone["battery_capacity"]) * battery_ratio)
    save_devices()
    device_changed.emit("phone")
    notice.emit("Активный смартфон: " + str(model["name"]))
    return true

func get_phone_style_catalog() -> Array:
    var result: Array = []
    for style_id in PHONE_STYLES:
        result.append({"id": style_id, "data": PHONE_STYLES[style_id]})
    return result

func buy_phone_style(style_id: String) -> bool:
    if not PHONE_STYLES.has(style_id):
        return false
    var phone: Dictionary = devices["phone"]
    if phone.get("owned_styles", ["case_clear", "wallpaper_default"]).has(style_id):
        notice.emit("Этот предмет оформления уже куплен.")
        return false
    var style: Dictionary = PHONE_STYLES[style_id]
    if int(GameData.money) < int(style["price"]):
        notice.emit("Не хватает денег на оформление.")
        return false
    GameData.money -= int(style["price"])
    phone["owned_styles"].append(style_id)
    save_devices()
    device_changed.emit("phone")
    notice.emit("Куплено: " + str(style["name"]))
    return true

func equip_phone_style(style_id: String) -> bool:
    var phone: Dictionary = devices["phone"]
    if not PHONE_STYLES.has(style_id) or not phone.get("owned_styles", ["case_clear", "wallpaper_default"]).has(style_id):
        notice.emit("Сначала купи этот предмет оформления.")
        return false
    var style: Dictionary = PHONE_STYLES[style_id]
    if style["kind"] == "case":
        phone["active_case"] = style_id
    else:
        phone["active_wallpaper"] = style_id
    save_devices()
    device_changed.emit("phone")
    notice.emit("Оформление смартфона обновлено.")
    return true

func get_part_catalog(device_id: String) -> Array:
    var result: Array = []
    for part_id in PARTS:
        if PARTS[part_id]["device"] == device_id and int(PARTS[part_id].get("price", 0)) > 0:
            result.append(part_id)
    return result

func launch_app(device_id: String, app_id: String) -> Dictionary:
    if not devices.has(device_id) or not APPS.has(app_id):
        return {"ok": false, "message": "Приложение не найдено."}
    if not devices[device_id]["installed"].has(app_id):
        return {"ok": false, "message": "Сначала установи приложение."}
    if int(devices[device_id]["condition"]) <= 0:
        return {"ok": false, "message": "Устройство сломано. Отнеси его в ремонт."}
    if device_id == "phone":
        if int(devices[device_id]["battery"]) <= 0:
            return {"ok": false, "message": "Телефон разряжен."}
        devices[device_id]["battery"] = max(0, int(devices[device_id]["battery"]) - 2)
        save_devices()
        var battery_percent := roundi(100.0 * float(devices[device_id]["battery"]) / max(1.0, float(devices[device_id].get("battery_capacity", 100))))
        var phone_message := str(APPS[app_id]["description"])
        if app_id == "phone_map":
            phone_message = "КАРТА SAN VERO\\nНайдено секретов: %d\\nВсе обнаруженные места отмечены в журнале." % GameData.discovered_secrets.size()
        elif app_id == "phone_bank":
            phone_message = "БАНК SAN VERO\\nТекущий баланс: %d₡" % GameData.money
        elif app_id == "phone_music":
            MusicPlayer.play_pause()
            phone_message = "МУЗЫКАЛЬНЫЙ ПЛЕЕР\\n" + MusicPlayer.current_track_name()
            if not MusicPlayer.has_tracks():
                phone_message += "\\nДобавь аудиофайлы в res://music."
        elif app_id == "phone_messages":
            phone_message = "СООБЩЕНИЯ\\nВходящие: 2\\nСанни: «Не забудь купить продукты!»\\nМику: «Я нашла кое-что странное в старом архиве.»"
        elif app_id == "phone_contacts":
            phone_message = "КОНТАКТЫ\\nНико\\nСанни\\nМику\\nМестная мастерская\\nПортовая администрация"
        elif app_id == "phone_calendar":
            phone_message = "КАЛЕНДАРЬ\\nСегодня: свободный день\\nСкоро: городской фестиваль (дата уточняется по сюжету)."
        elif app_id == "phone_notes":
            phone_message = "ЗАМЕТКИ\\nНайденные секреты: %d\\nНе забыть проверить старую шахту." % GameData.discovered_secrets.size()
        elif app_id == "phone_weather":
            phone_message = "ПОГОДА SAN VERO\\nПогода пока спокойная. Прогноз меняется по мере развития погодной системы."
        elif app_id == "phone_flashlight":
            flashlight_enabled = not flashlight_enabled
            flashlight_changed.emit(flashlight_enabled)
            phone_message = "ФОНАРИК ВКЛЮЧЁН" if flashlight_enabled else "ФОНАРИК ВЫКЛЮЧЕН"
        elif app_id == "phone_compass":
            phone_message = "ISLAND COMPASS\\nКомпас готов. Следи за направлением движения героя."
        elif app_id == "phone_recorder":
            phone_message = "VOICE MEMO\\nДиктофон San Vero готов. Здесь можно будет сохранять голосовые заметки и важные наблюдения."
        return {"ok": true, "message": phone_message + "\\nБатарея: " + str(battery_percent) + "%"}
    var requirements := {
        "pc_browser": {"ram": 4, "cpu": "cpu_basic", "gpu": "gpu_basic"},
        "pc_files": {"ram": 2, "cpu": "cpu_basic", "gpu": "gpu_basic"},
        "pc_mail": {"ram": 4, "cpu": "cpu_basic", "gpu": "gpu_basic"},
        "pc_security": {"ram": 8, "cpu": "cpu_basic", "gpu": "gpu_basic"},
        "pc_archive": {"ram": 8, "cpu": "cpu_basic", "gpu": "gpu_basic"},
        "pc_video": {"ram": 16, "cpu": "cpu_fast", "gpu": "gpu_mid"},
        "pc_game": {"ram": 16, "cpu": "cpu_fast", "gpu": "gpu_mid"},
        "pc_forensics": {"ram": 8, "cpu": "cpu_basic", "gpu": "gpu_basic"},
        "pc_world_editor": {"ram": 32, "cpu": "cpu_fast", "gpu": "gpu_pro"}
    }
    var req: Dictionary = requirements.get(app_id, {"ram": 4, "cpu": "cpu_basic", "gpu": "gpu_basic"})
    var pc: Dictionary = devices["pc"]
    if int(pc["ram_gb"]) < int(req["ram"]) or _tier(str(pc["parts"]["cpu"])) < _tier(str(req["cpu"])) or _tier(str(pc["parts"]["gpu"])) < _tier(str(req["gpu"])):
        return {"ok": false, "message": "Не хватает мощности. Требуется RAM %s ГБ, CPU %s, GPU %s." % [req["ram"], PARTS[req["cpu"]]["name"], PARTS[req["gpu"]]["name"]]}
    var pc_message := str(APPS[app_id]["description"])
    if app_id == "pc_archive":
        pc_message = "ГОРОДСКОЙ АРХИВ\\nОбнаружено записей и зацепок: %d" % GameData.discovered_secrets.size()
    elif app_id == "pc_files":
        pc_message = "ПРОВОДНИК ФАЙЛОВ\\nФайлы улик и найденные материалы: %d\\nПапки: Документы / Фото / Исследования." % GameData.discovered_secrets.size()
    elif app_id == "pc_mail":
        pc_message = "VERO MAIL\\nВходящие: 1\\nОт: Архив города\\nТема: Запрос по истории острова\\n«В старых записях есть упоминание 1476 года.»"
    elif app_id == "pc_security":
        pc_message = "VERO SECURITY\\nСостояние системы: %s%%\\nПроверка накопителя завершена." % pc["condition"]
    elif app_id == "pc_forensics":
        pc_message = "EVIDENCE LAB\\nДоступно материалов для сопоставления: %d" % GameData.discovered_secrets.size()
    return {"ok": true, "message": pc_message + "\\nСистемные требования выполнены."}

func _tier(part_id: String) -> int:
    if part_id in ["cpu_fast", "gpu_mid"]:
        return 2
    if part_id == "gpu_pro":
        return 3
    return 1

func get_app_catalog(device_id: String) -> Array:
    var result: Array = []
    for app_id in APPS:
        if APPS[app_id]["device"] == device_id:
            result.append({"id": app_id, "data": APPS[app_id]})
    return result

func get_free_storage(device_id: String) -> int:
    if not devices.has(device_id):
        return 0
    return int(devices[device_id]["storage_mb"]) - int(devices[device_id]["used_mb"])

func install_app(device_id: String, app_id: String) -> bool:
    if not devices.has(device_id) or not APPS.has(app_id):
        return false
    var app: Dictionary = APPS[app_id]
    if app["device"] != device_id:
        notice.emit("This application is only available on " + str(app["device"]) + ".")
        return false
    if devices[device_id]["installed"].has(app_id):
        return false
    var size := int(app["size_mb"])
    if size > get_free_storage(device_id):
        notice.emit("Not enough storage. Free space or upgrade the storage.")
        return false
    devices[device_id]["installed"].append(app_id)
    devices[device_id]["used_mb"] = int(devices[device_id]["used_mb"]) + size
    save_devices()
    device_changed.emit(device_id)
    return true

func uninstall_app(device_id: String, app_id: String) -> bool:
    if not devices.has(device_id) or not devices[device_id]["installed"].has(app_id):
        return false
    devices[device_id]["installed"].erase(app_id)
    devices[device_id]["used_mb"] = max(0, int(devices[device_id]["used_mb"]) - int(APPS[app_id]["size_mb"]))
    save_devices()
    device_changed.emit(device_id)
    return true

func replace_part(device_id: String, part_id: String) -> bool:
    if not devices.has(device_id) or not PARTS.has(part_id):
        return false
    var part: Dictionary = PARTS[part_id]
    if part["device"] != device_id:
        notice.emit("This component is incompatible with this device.")
        return false
    var slot: String = part["slot"]
    var old_part: String = str(devices[device_id]["parts"].get(slot, ""))
    if old_part == part_id:
        return false
    var price := int(part.get("price", 0))
    if int(GameData.money) < price:
        notice.emit("Not enough money for this component.")
        return false
    if slot == "storage":
        var new_capacity := int(part["capacity_mb"])
        if int(devices[device_id]["used_mb"]) > new_capacity:
            notice.emit("The new drive is too small for installed applications.")
            return false
        devices[device_id]["storage_mb"] = new_capacity
    elif slot == "ram":
        devices[device_id]["ram_gb"] = int(part["ram_gb"])
    elif slot == "cpu":
        devices[device_id]["cpu"] = part_id
    elif slot == "gpu":
        devices[device_id]["gpu"] = part_id
    elif slot == "battery":
        devices[device_id]["battery_capacity"] = int(part["battery_capacity"])
        devices[device_id]["battery"] = int(part["battery_capacity"])
    devices[device_id]["parts"][slot] = part_id
    GameData.money -= price
    save_devices()
    device_changed.emit(device_id)
    notice.emit("Component replaced: " + str(part["name"]))
    return true

func replace_part_by_master(device_id: String, part_id: String) -> bool:
    if not PARTS.has(part_id):
        return false
    var total_cost := int(PARTS[part_id].get("price", 0)) + 100
    if int(GameData.money) < total_cost:
        notice.emit("Не хватает денег на деталь и работу мастера.")
        return false
    if not replace_part(device_id, part_id):
        return false
    GameData.money -= 100
    save_devices()
    notice.emit("Мастер установил комплектующую. Работа: 100₡.")
    return true

func pay_for_repair(device_id: String) -> bool:
    if not devices.has(device_id) or int(devices[device_id]["condition"]) >= 100:
        return false
    if int(GameData.money) < SERVICE_FEE:
        notice.emit("Not enough money to pay the repair shop.")
        return false
    GameData.money -= SERVICE_FEE
    devices[device_id]["condition"] = 100
    save_devices()
    device_changed.emit(device_id)
    notice.emit("The technician repaired the device.")
    return true

func charge_phone() -> bool:
    var phone: Dictionary = devices["phone"]
    var capacity := int(phone.get("battery_capacity", 100))
    if int(phone["battery"]) >= capacity:
        notice.emit("Батарея уже полностью заряжена.")
        return false
    if int(GameData.money) < 15:
        notice.emit("Не хватает денег на зарядку от городской станции.")
        return false
    GameData.money -= 15
    phone["battery"] = min(capacity, int(phone["battery"]) + 25)
    save_devices()
    device_changed.emit("phone")
    notice.emit("Телефон заряжен на станции. Списано 15₡.")
    return true

func self_diagnose(device_id: String) -> bool:
    if not devices.has(device_id):
        return false
    var current := int(devices[device_id]["condition"])
    if current >= 100:
        notice.emit("Устройство исправно.")
        return false
    if int(GameData.money) < 60:
        notice.emit("Для самостоятельного обслуживания нужно 60₡ на расходники.")
        return false
    GameData.money -= 60
    devices[device_id]["condition"] = min(100, current + 15)
    save_devices()
    device_changed.emit(device_id)
    notice.emit("Самостоятельное обслуживание завершено: +15% состояния.")
    return true

func damage_device(device_id: String, amount: int) -> void:
    if devices.has(device_id):
        devices[device_id]["condition"] = max(0, int(devices[device_id]["condition"]) - amount)
        save_devices()
        device_changed.emit(device_id)

func save_devices() -> void:
    var cfg := ConfigFile.new()
    for device_id in devices:
        cfg.set_value("devices", device_id, devices[device_id])
    cfg.save(SAVE_PATH)

func load_devices() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(SAVE_PATH) != OK:
        return
    for device_id in devices:
        var stored: Variant = cfg.get_value("devices", device_id, null)
        if stored is Dictionary:
            devices[device_id] = stored
    var phone: Dictionary = devices["phone"]
    if not phone.has("model_id"):
        phone["model_id"] = "vero_core"
    if not phone.has("owned_models"):
        phone["owned_models"] = ["vero_core"]
    if not phone.has("owned_styles"):
        phone["owned_styles"] = ["case_clear", "wallpaper_default"]
    if not phone.has("active_case"):
        phone["active_case"] = "case_clear"
    if not phone.has("active_wallpaper"):
        phone["active_wallpaper"] = "wallpaper_default"
    if not phone["owned_models"].has(str(phone["model_id"])):
        phone["owned_models"].append(str(phone["model_id"]))
    if PHONE_MODELS.has(str(phone["model_id"])):
        phone["name"] = PHONE_MODELS[str(phone["model_id"])]["name"]
