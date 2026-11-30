extends CanvasLayer
class_name SanVeroDeviceMenu

var root_panel: PanelContainer
var content_box: VBoxContainer
var status_label: Label
var active_device := "phone"

func _ready() -> void:
    layer = 20
    _build_ui()
    visible = false
    DeviceManager.device_changed.connect(_refresh)
    DeviceManager.notice.connect(_show_notice)

func open_menu() -> void:
    visible = true
    _refresh()

func close_menu() -> void:
    visible = false

func _build_ui() -> void:
    var shade := ColorRect.new()
    shade.color = Color(0.015, 0.025, 0.05, 0.94)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(shade)

    var panel := PanelContainer.new()
    panel.anchor_left = 0.04
    panel.anchor_top = 0.04
    panel.anchor_right = 0.96
    panel.anchor_bottom = 0.96
    add_child(panel)
    root_panel = panel

    var outer := VBoxContainer.new()
    outer.add_theme_constant_override("separation", 12)
    panel.add_child(outer)

    var header := HBoxContainer.new()
    outer.add_child(header)
    var heading := Label.new()
    heading.text = "SAN VERO  /  УСТРОЙСТВА"
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    heading.add_theme_font_size_override("font_size", 25)
    header.add_child(heading)
    var close := Button.new()
    close.text = "ЗАКРЫТЬ  ✕"
    close.custom_minimum_size = Vector2(150, 48)
    close.pressed.connect(close_menu)
    header.add_child(close)

    var tabs := TabContainer.new()
    tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
    outer.add_child(tabs)
    tabs.add_child(_make_device_tab("phone"))
    tabs.add_child(_make_device_tab("pc"))
    tabs.add_child(_make_parts_tab())
    tabs.add_child(_make_phone_shop_tab())
    tabs.add_child(_make_phone_style_tab())
    tabs.add_child(_make_repair_tab())

    status_label = Label.new()
    status_label.text = "Выбери приложение или комплектующую."
    status_label.custom_minimum_size.y = 28
    outer.add_child(status_label)

func _make_device_tab(device_id: String) -> Control:
    var page := VBoxContainer.new()
    page.name = "Смартфон" if device_id == "phone" else "Компьютер"
    page.set_meta("device_id", device_id)
    var summary := Label.new()
    summary.name = "Summary"
    page.add_child(summary)
    var actions := HBoxContainer.new()
    actions.name = "QuickActions"
    page.add_child(actions)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    page.add_child(scroll)
    var list := VBoxContainer.new()
    list.name = "AppList"
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(list)
    return page

func _make_parts_tab() -> Control:
    var page := VBoxContainer.new()
    page.name = "Комплектующие"
    var info := Label.new()
    info.text = "Выбери устройство и установи купленную деталь самостоятельно."
    page.add_child(info)
    var device_row := HBoxContainer.new()
    page.add_child(device_row)
    var phone_btn := Button.new()
    phone_btn.text = "Детали смартфона"
    phone_btn.pressed.connect(func(): active_device = "phone"; _refresh())
    device_row.add_child(phone_btn)
    var pc_btn := Button.new()
    pc_btn.text = "Детали компьютера"
    pc_btn.pressed.connect(func(): active_device = "pc"; _refresh())
    device_row.add_child(pc_btn)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    page.add_child(scroll)
    var list := VBoxContainer.new()
    list.name = "PartsList"
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(list)
    return page

func _make_phone_shop_tab() -> Control:
    var page := VBoxContainer.new()
    page.name = "Магазин телефонов"
    var note := Label.new()
    note.text = "Коллекция смартфонов San Vero. Купленные модели можно переключать без повторной оплаты."
    page.add_child(note)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    page.add_child(scroll)
    var list := VBoxContainer.new()
    list.name = "PhoneShopList"
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(list)
    return page

func _make_phone_style_tab() -> Control:
    var page := VBoxContainer.new()
    page.name = "Оформление телефона"
    var note := Label.new()
    note.text = "Покупай чехлы и обои, а затем устанавливай их на активный смартфон."
    page.add_child(note)
    var current := Label.new()
    current.name = "CurrentStyle"
    page.add_child(current)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    page.add_child(scroll)
    var list := VBoxContainer.new()
    list.name = "PhoneStyleList"
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(list)
    return page

func _make_repair_tab() -> Control:
    var page := VBoxContainer.new()
    page.name = "Ремонт"
    var note := Label.new()
    note.text = "Устройства изнашиваются. Можно обслужить их в мастерской."
    page.add_child(note)
    for device_id in ["phone", "pc"]:
        var row := HBoxContainer.new()
        row.name = "Repair_" + device_id
        page.add_child(row)
    return page

func _refresh(_device_id: String = "") -> void:
    if not is_inside_tree():
        return
    var tabs := root_panel.get_child(0).get_child(1) as TabContainer
    for page in tabs.get_children():
        if page.has_meta("device_id"):
            var device_id: String = page.get_meta("device_id")
            var device: Dictionary = DeviceManager.devices[device_id]
            var summary: Label = page.get_node("Summary")
            var storage_free := DeviceManager.get_free_storage(device_id)
            if device_id == "phone":
                summary.text = "%s     ПАМЯТЬ: %s / %s ГБ свободно     БАТАРЕЯ: %s%%     СОСТОЯНИЕ: %s%%" % [device.get("name", "Смартфон"), _gb(storage_free), _gb(int(device["storage_mb"])), roundi(100.0 * float(device["battery"]) / max(1.0, float(device.get("battery_capacity", 100)))), device["condition"]]
            else:
                summary.text = "SSD: %s / %s ГБ свободно     RAM: %s ГБ     CPU: %s     GPU: %s     СОСТОЯНИЕ: %s%%" % [_gb(storage_free), _gb(int(device["storage_mb"])), device["ram_gb"], _part_name(str(device["parts"]["cpu"])), _part_name(str(device["parts"]["gpu"])), device["condition"]]
            var actions: HBoxContainer = page.get_node("QuickActions")
            _clear(actions)
            if device_id == "phone":
                var charge := Button.new()
                charge.text = "ЗАРЯДИТЬ НА СТАНЦИИ — 15₡ (+25%)"
                charge.custom_minimum_size = Vector2(280, 44)
                charge.pressed.connect(_charge_phone)
                actions.add_child(charge)
            var list: VBoxContainer = page.get_node("AppList")
            _clear(list)
            for entry in DeviceManager.get_app_catalog(device_id):
                var app_id: String = entry["id"]
                var app: Dictionary = entry["data"]
                var row := HBoxContainer.new()
                list.add_child(row)
                var label := Label.new()
                label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
                var installed: bool = device["installed"].has(app_id)
                label.text = "%s  ·  %s  ·  %s" % [app["name"], _size_text(int(app["size_mb"])), "УСТАНОВЛЕНО" if installed else app["description"]]
                row.add_child(label)
                if installed:
                    var launch := Button.new()
                    launch.text = "ОТКРЫТЬ"
                    launch.custom_minimum_size.x = 115
                    launch.pressed.connect(_launch.bind(device_id, app_id))
                    row.add_child(launch)
                    var remove := Button.new()
                    remove.text = "УДАЛИТЬ"
                    remove.custom_minimum_size.x = 115
                    remove.pressed.connect(_uninstall.bind(device_id, app_id))
                    row.add_child(remove)
                else:
                    var install := Button.new()
                    install.text = "УСТАНОВИТЬ"
                    install.custom_minimum_size.x = 140
                    install.pressed.connect(_install.bind(device_id, app_id))
                    row.add_child(install)
        elif page.name == "Комплектующие":
            var list: VBoxContainer = page.get_node("ScrollContainer/PartsList")
            _clear(list)
            for part_id in DeviceManager.get_part_catalog(active_device):
                var part: Dictionary = DeviceManager.PARTS[part_id]
                var row := HBoxContainer.new()
                list.add_child(row)
                var label := Label.new()
                label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
                label.text = "%s  ·  %s₡" % [part["name"], part["price"]]
                row.add_child(label)
                var install := Button.new()
                install.text = "САМОМУ"
                install.custom_minimum_size.x = 110
                install.pressed.connect(_replace_part.bind(active_device, part_id))
                row.add_child(install)
                var technician := Button.new()
                technician.text = "МАСТЕР +100₡"
                technician.custom_minimum_size.x = 150
                technician.pressed.connect(_replace_by_master.bind(active_device, part_id))
                row.add_child(technician)
        elif page.name == "Магазин телефонов":
            var list: VBoxContainer = page.get_node("ScrollContainer/PhoneShopList")
            _clear(list)
            var phone: Dictionary = DeviceManager.devices["phone"]
            var owned: Array = phone.get("owned_models", ["vero_core"])
            var current_id := str(phone.get("model_id", "vero_core"))
            for entry in DeviceManager.get_phone_model_catalog():
                var model_id: String = entry["id"]
                var model: Dictionary = entry["data"]
                var row := HBoxContainer.new()
                list.add_child(row)
                var label := Label.new()
                label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
                label.text = "%s · %s · %d ГБ · камера %d МП · батарея %d · мощность %d · %d₡\n%s" % [model["name"], model["family"], int(model["storage_mb"]) / 1000, model["camera_mp"], model["battery"], model["performance"], model["price"], model["design"]]
                label.custom_minimum_size.y = 58
                row.add_child(label)
                var action := Button.new()
                action.custom_minimum_size = Vector2(160, 48)
                if current_id == model_id:
                    action.text = "ИСПОЛЬЗУЕТСЯ"
                    action.disabled = true
                elif owned.has(model_id):
                    action.text = "ИСПОЛЬЗОВАТЬ"
                    action.pressed.connect(_equip_phone.bind(model_id))
                else:
                    action.text = "КУПИТЬ"
                    action.pressed.connect(_buy_phone.bind(model_id))
                row.add_child(action)
        elif page.name == "Оформление телефона":
            var phone: Dictionary = DeviceManager.devices["phone"]
            page.get_node("CurrentStyle").text = "Чехол: %s    |    Обои: %s" % [DeviceManager.PHONE_STYLES.get(str(phone.get("active_case", "case_clear")), {}).get("name", "—"), DeviceManager.PHONE_STYLES.get(str(phone.get("active_wallpaper", "wallpaper_default")), {}).get("name", "—")]
            var list: VBoxContainer = page.get_node("ScrollContainer/PhoneStyleList")
            _clear(list)
            var owned: Array = phone.get("owned_styles", ["case_clear", "wallpaper_default"])
            for entry in DeviceManager.get_phone_style_catalog():
                var style_id: String = entry["id"]
                var style: Dictionary = entry["data"]
                var is_case: bool = style["kind"] == "case"
                var active_id := str(phone.get("active_case" if is_case else "active_wallpaper", ""))
                var row := HBoxContainer.new()
                list.add_child(row)
                var label := Label.new()
                label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
                label.text = "%s · %s · %d₡\\n%s" % [("Чехол" if is_case else "Обои"), style["name"], style["price"], style["description"]]
                row.add_child(label)
                var action := Button.new()
                action.custom_minimum_size = Vector2(150, 48)
                if active_id == style_id:
                    action.text = "УСТАНОВЛЕНО"
                    action.disabled = true
                elif owned.has(style_id):
                    action.text = "НАДЕТЬ" if is_case else "УСТАНОВИТЬ"
                    action.pressed.connect(_equip_phone_style.bind(style_id))
                else:
                    action.text = "КУПИТЬ"
                    action.pressed.connect(_buy_phone_style.bind(style_id))
                row.add_child(action)
        elif page.name == "Ремонт":
            for device_id in ["phone", "pc"]:
                var row: HBoxContainer = page.get_node("Repair_" + device_id)
                _clear(row)
                var condition := int(DeviceManager.devices[device_id]["condition"])
                var label := Label.new()
                label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
                label.text = ("Смартфон" if device_id == "phone" else "Компьютер") + " · состояние %d%%" % condition
                row.add_child(label)
                var self_fix := Button.new()
                self_fix.text = "ОБСЛУЖИТЬ САМОМУ — 60₡ (+15%)"
                self_fix.disabled = condition >= 100
                self_fix.pressed.connect(_self_diagnose.bind(device_id))
                row.add_child(self_fix)
                var repair := Button.new()
                repair.text = "МАСТЕРСКАЯ — 180₡ (100%)"
                repair.disabled = condition >= 100
                repair.pressed.connect(_repair.bind(device_id))
                row.add_child(repair)
    if status_label:
        status_label.text = "Баланс: %d₡   |   Выбрано: %s" % [GameData.money, "смартфон" if active_device == "phone" else "компьютер"]

func _install(device_id: String, app_id: String) -> void:
    if DeviceManager.install_app(device_id, app_id):
        _show_notice("Приложение установлено.")
    _refresh()

func _uninstall(device_id: String, app_id: String) -> void:
    DeviceManager.uninstall_app(device_id, app_id)
    _show_notice("Приложение удалено.")
    _refresh()

func _launch(device_id: String, app_id: String) -> void:
    var result: Dictionary = DeviceManager.launch_app(device_id, app_id)
    if not bool(result.get("ok", false)):
        _show_notice(str(result.get("message", "Не удалось запустить приложение.")))
        return
    var popup := AcceptDialog.new()
    popup.title = str(DeviceManager.APPS[app_id]["name"])
    popup.dialog_text = str(result.get("message", "Приложение запущено."))
    add_child(popup)
    popup.confirmed.connect(popup.queue_free)
    popup.popup_centered(Vector2i(540, 300))
    _refresh()

func _replace_part(device_id: String, part_id: String) -> void:
    DeviceManager.replace_part(device_id, part_id)
    _refresh()

func _replace_by_master(device_id: String, part_id: String) -> void:
    DeviceManager.replace_part_by_master(device_id, part_id)
    _refresh()

func _buy_phone(model_id: String) -> void:
    DeviceManager.buy_phone_model(model_id)
    _refresh()

func _equip_phone(model_id: String) -> void:
    DeviceManager.equip_phone_model(model_id)
    _refresh()

func _buy_phone_style(style_id: String) -> void:
    DeviceManager.buy_phone_style(style_id)
    _refresh()

func _equip_phone_style(style_id: String) -> void:
    DeviceManager.equip_phone_style(style_id)
    _refresh()

func _charge_phone() -> void:
    DeviceManager.charge_phone()
    _refresh()

func _self_diagnose(device_id: String) -> void:
    DeviceManager.self_diagnose(device_id)
    _refresh()

func _repair(device_id: String) -> void:
    DeviceManager.pay_for_repair(device_id)
    _refresh()

func _show_notice(message: String) -> void:
    if status_label:
        status_label.text = message + "   |   Баланс: " + str(GameData.money) + "₡"

func _clear(node: Node) -> void:
    for child in node.get_children():
        child.queue_free()

func _gb(mb: int) -> String:
    return "%.1f" % (float(mb) / 1000.0)

func _size_text(mb: int) -> String:
    if mb >= 1000:
        return "%.1f ГБ" % (float(mb) / 1000.0)
    return str(mb) + " МБ"

func _part_name(part_id: String) -> String:
    return str(DeviceManager.PARTS.get(part_id, {}).get("name", part_id))
