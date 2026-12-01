extends CanvasLayer
class_name SanVeroDeviceMenu

var root_panel: PanelContainer
var content_box: VBoxContainer
var status_label: Label
var active_device := "phone"
var phone_shell: PanelContainer
var phone_screen: VBoxContainer
var phone_home: VBoxContainer
var phone_app_view: VBoxContainer
var phone_status: Label
signal request_map

func _ready() -> void:
    layer = 20
    _build_ui()
    visible = false
    DeviceManager.device_changed.connect(_refresh)
    DeviceManager.notice.connect(_show_notice)
    _update_phone_status()

func open_menu() -> void:
    visible = true
    _show_phone_home()

func close_menu() -> void:
    visible = false

func _build_ui() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    var shade := ColorRect.new()
    shade.color = Color(0.008,0.016,0.028,0.88)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(shade)

    phone_shell = PanelContainer.new()
    phone_shell.anchor_left = 0.5
    phone_shell.anchor_right = 0.5
    phone_shell.anchor_top = 0.5
    phone_shell.anchor_bottom = 0.5
    phone_shell.offset_left = -226
    phone_shell.offset_right = 226
    phone_shell.offset_top = -326
    phone_shell.offset_bottom = 326
    phone_shell.add_theme_stylebox_override("panel", _phone_panel_style())
    add_child(phone_shell)

    phone_screen = VBoxContainer.new()
    phone_screen.add_theme_constant_override("separation", 10)
    phone_shell.add_child(phone_screen)

    var status_row := HBoxContainer.new()
    phone_screen.add_child(status_row)
    phone_status = Label.new()
    phone_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    phone_status.add_theme_font_size_override("font_size", 12)
    phone_status.add_theme_color_override("font_color", Color(0.84,0.91,0.89))
    status_row.add_child(phone_status)
    var close := Button.new()
    close.text = "✕"
    close.custom_minimum_size = Vector2(42,36)
    close.pressed.connect(close_menu)
    status_row.add_child(close)

    var brand := Label.new()
    brand.text = "VERO  •  SAN VERO"
    brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    brand.add_theme_font_size_override("font_size", 22)
    brand.add_theme_color_override("font_color", Color(0.93,0.84,0.62))
    phone_screen.add_child(brand)

    phone_home = VBoxContainer.new()
    phone_home.size_flags_vertical = Control.SIZE_EXPAND_FILL
    phone_home.add_theme_constant_override("separation", 12)
    phone_screen.add_child(phone_home)
    _build_phone_home()

    phone_app_view = VBoxContainer.new()
    phone_app_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
    phone_app_view.visible = false
    phone_app_view.add_theme_constant_override("separation", 12)
    phone_screen.add_child(phone_app_view)

    # Device maintenance and shopping remain available from the phone's settings.
    root_panel = PanelContainer.new()
    root_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root_panel.add_theme_stylebox_override("panel", _phone_panel_style())
    add_child(root_panel)
    root_panel.visible = false
    var outer := VBoxContainer.new()
    outer.add_theme_constant_override("separation", 12)
    root_panel.add_child(outer)
    var header := HBoxContainer.new()
    outer.add_child(header)
    var heading := Label.new()
    heading.text = "НАСТРОЙКИ УСТРОЙСТВ"
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    heading.add_theme_font_size_override("font_size", 22)
    header.add_child(heading)
    var back := Button.new()
    back.text = "← К ТЕЛЕФОНУ"
    back.custom_minimum_size = Vector2(150,44)
    back.pressed.connect(_show_phone_home)
    header.add_child(back)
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
    status_label.text = "Настройки и обслуживание устройств."
    status_label.custom_minimum_size.y = 28
    outer.add_child(status_label)

func _phone_panel_style() -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.025,0.045,0.065,0.98)
    style.border_color = Color(0.24,0.43,0.48,0.95)
    style.set_border_width_all(3)
    style.set_corner_radius_all(28)
    style.content_margin_left = 18
    style.content_margin_right = 18
    style.content_margin_top = 16
    style.content_margin_bottom = 16
    return style

func _build_phone_home() -> void:
    for child in phone_home.get_children():
        child.queue_free()
    var date_line := Label.new()
    date_line.text = "ПОНЕДЕЛЬНИК  •  SAN VERO"
    date_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    date_line.add_theme_font_size_override("font_size", 12)
    date_line.add_theme_color_override("font_color", Color(0.66,0.78,0.78))
    phone_home.add_child(date_line)
    var clock := Label.new()
    clock.text = "08:00"
    clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    clock.add_theme_font_size_override("font_size", 40)
    clock.add_theme_color_override("font_color", Color(0.96,0.94,0.85))
    phone_home.add_child(clock)

    var app_scroll := ScrollContainer.new()
    app_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    phone_home.add_child(app_scroll)
    var grid := GridContainer.new()
    grid.columns = 3
    grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    grid.add_theme_constant_override("h_separation", 12)
    grid.add_theme_constant_override("v_separation", 12)
    app_scroll.add_child(grid)
    var icons := {
        "phone_map":"⌖","phone_messages":"✉","phone_camera":"▣",
        "phone_music":"♫","phone_market":"▤","phone_bank":"₡",
        "phone_contacts":"♙","phone_calendar":"▦","phone_notes":"✎",
        "phone_weather":"☼","phone_flashlight":"◉","phone_compass":"⌁",
        "phone_recorder":"●","phone_social":"◎"
    }
    for entry in DeviceManager.get_app_catalog("phone"):
        var app_id: String = entry["id"]
        var app: Dictionary = entry["data"]
        var installed: bool = DeviceManager.devices["phone"]["installed"].has(app_id)
        if not installed:
            continue
        var tile := Button.new()
        tile.custom_minimum_size = Vector2(116,92)
        tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        tile.text = str(icons.get(app_id,"◇")) + "\n" + str(app["name"])
        tile.add_theme_font_size_override("font_size", 13)
        tile.pressed.connect(_open_phone_app.bind(app_id))
        grid.add_child(tile)

    var bottom := HBoxContainer.new()
    phone_home.add_child(bottom)
    var settings := Button.new()
    settings.text = "⚙  НАСТРОЙКИ"
    settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    settings.custom_minimum_size.y = 44
    settings.pressed.connect(_show_device_settings)
    bottom.add_child(settings)
    var lock := Button.new()
    lock.text = "ЗАБЛОКИРОВАТЬ"
    lock.custom_minimum_size = Vector2(145,44)
    lock.pressed.connect(close_menu)
    bottom.add_child(lock)

func _show_phone_home() -> void:
    root_panel.visible = false
    phone_shell.visible = true
    phone_home.visible = true
    phone_app_view.visible = false
    _update_phone_status()

func _show_device_settings() -> void:
    phone_shell.visible = false
    root_panel.visible = true
    _refresh()

func _open_phone_app(app_id: String) -> void:
    var result: Dictionary = DeviceManager.launch_app("phone",app_id)
    if not bool(result.get("ok",false)):
        _show_notice(str(result.get("message","Не удалось открыть приложение.")))
        _update_phone_status()
        return
    phone_home.visible = false
    phone_app_view.visible = true
    for child in phone_app_view.get_children():
        child.queue_free()
    var app_name := str(DeviceManager.APPS.get(app_id,{}).get("name",app_id))
    var title := Label.new()
    title.text = app_name.to_upper()
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size",20)
    title.add_theme_color_override("font_color",Color(0.95,0.85,0.62))
    phone_app_view.add_child(title)
    var content := RichTextLabel.new()
    content.bbcode_enabled = true
    content.fit_content = true
    content.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.text = "[center][color=#d7e5df]" + str(result.get("message","")) + "[/color][/center]"
    phone_app_view.add_child(content)
    if app_id == "phone_map":
        var open_map := Button.new()
        open_map.text = "ОТКРЫТЬ КАРТУ ОСТРОВА"
        open_map.custom_minimum_size.y = 48
        open_map.pressed.connect(func(): request_map.emit())
        phone_app_view.add_child(open_map)
    var back := Button.new()
    back.text = "← НА ГЛАВНЫЙ ЭКРАН"
    back.custom_minimum_size.y = 48
    back.pressed.connect(_show_phone_home)
    phone_app_view.add_child(back)
    _update_phone_status()

func _update_phone_status() -> void:
    if not is_instance_valid(phone_status):
        return
    var phone: Dictionary = DeviceManager.devices["phone"]
    var capacity := maxf(1.0,float(phone.get("battery_capacity",100)))
    var percent := roundi(100.0*float(phone.get("battery",0))/capacity)
    phone_status.text = "08:00   •   %s   •   %d%%" % [str(phone.get("name","VERO")),percent]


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
