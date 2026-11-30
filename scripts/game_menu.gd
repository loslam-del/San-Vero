extends CanvasLayer
class_name SanVeroGameMenu

signal save_slot_requested(slot: int)
signal load_slot_requested(slot: int)

var _shade: ColorRect
var _content: VBoxContainer
var _feedback: LineEdit
var _is_open: bool = false

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    layer = 40
    _build_shell()
    hide()

func _input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel") and not event.is_echo():
        toggle_menu()
        get_viewport().set_input_as_handled()

func toggle_menu() -> void:
    if _is_open:
        close_menu()
    else:
        open_menu()

func open_menu() -> void:
    _is_open = true
    show()
    _show_home()
    get_tree().paused = true

func close_menu() -> void:
    _is_open = false
    hide()
    get_tree().paused = false

func _build_shell() -> void:
    _shade = ColorRect.new()
    _shade.color = Color(0.025, 0.035, 0.055, 0.88)
    _shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(_shade)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _shade.add_child(center)

    var frame := PanelContainer.new()
    frame.custom_minimum_size = Vector2(900, 590)
    frame.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.075, 0.105, 0.98), Color(0.24, 0.38, 0.48, 0.9), 2, 18))
    center.add_child(frame)

    var outer := VBoxContainer.new()
    outer.add_theme_constant_override("separation", 14)
    outer.add_theme_constant_override("margin_left", 24)
    outer.add_theme_constant_override("margin_right", 24)
    outer.add_theme_constant_override("margin_top", 20)
    outer.add_theme_constant_override("margin_bottom", 20)
    frame.add_child(outer)

    var header := HBoxContainer.new()
    outer.add_child(header)
    var brand := VBoxContainer.new()
    header.add_child(brand)
    var title := Label.new()
    title.text = "SAN VERO"
    title.add_theme_font_size_override("font_size", 31)
    title.add_theme_color_override("font_color", Color(0.91, 0.95, 0.98))
    brand.add_child(title)
    var subtitle := Label.new()
    subtitle.text = "ПАУЗА  /  ОСТРОВ НЕИЗВЕСТЕН"
    subtitle.add_theme_font_size_override("font_size", 12)
    subtitle.add_theme_color_override("font_color", Color(0.43, 0.72, 0.79))
    brand.add_child(subtitle)
    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(spacer)
    var close := _button("ПРОДОЛЖИТЬ", true)
    close.pressed.connect(close_menu)
    header.add_child(close)

    var line := HSeparator.new()
    line.add_theme_color_override("separator", Color(0.22, 0.32, 0.4))
    outer.add_child(line)

    var body_row := HBoxContainer.new()
    body_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
    body_row.add_theme_constant_override("separation", 18)
    outer.add_child(body_row)

    var navigation := VBoxContainer.new()
    navigation.custom_minimum_size.x = 205
    navigation.add_theme_constant_override("separation", 9)
    body_row.add_child(navigation)
    var home_button := _button("Обзор", false)
    home_button.pressed.connect(_show_home)
    navigation.add_child(home_button)
    var save_button := _button("Сохранения", false)
    save_button.pressed.connect(_show_saves)
    navigation.add_child(save_button)
    var beta_button := _button("Бета-тест", false)
    beta_button.pressed.connect(_show_beta)
    navigation.add_child(beta_button)
    var settings_button := _button("Настройки", false)
    settings_button.pressed.connect(_show_settings)
    navigation.add_child(settings_button)

    var separator := VSeparator.new()
    body_row.add_child(separator)
    var scroll := ScrollContainer.new()
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    body_row.add_child(scroll)
    _content = VBoxContainer.new()
    _content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _content.add_theme_constant_override("separation", 10)
    scroll.add_child(_content)

    var footer := HBoxContainer.new()
    outer.add_child(footer)
    var footer_label := Label.new()
    footer_label.text = "SAN VERO  •  ANDROID BUILD  •  BETA"
    footer_label.add_theme_font_size_override("font_size", 11)
    footer_label.add_theme_color_override("font_color", Color(0.47, 0.57, 0.65))
    footer.add_child(footer_label)
    var fill := Control.new()
    fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer.add_child(fill)
    var version := Label.new()
    version.text = "TEST BUILD 0.1"
    version.add_theme_font_size_override("font_size", 11)
    version.add_theme_color_override("font_color", Color(0.35, 0.78, 0.67))
    footer.add_child(version)

func _clear_content() -> void:
    _feedback = null
    for child in _content.get_children():
        child.queue_free()

func _heading(title_text: String, description: String) -> void:
    var title := Label.new()
    title.text = title_text
    title.add_theme_font_size_override("font_size", 24)
    title.add_theme_color_override("font_color", Color(0.91, 0.95, 0.98))
    _content.add_child(title)
    var subtitle := Label.new()
    subtitle.text = description
    subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    subtitle.add_theme_font_size_override("font_size", 13)
    subtitle.add_theme_color_override("font_color", Color(0.62, 0.72, 0.78))
    _content.add_child(subtitle)

func _show_home() -> void:
    _clear_content()
    _heading("Игра приостановлена", "Ты можешь продолжить прогулку по Сан-Веро или перейти к нужному разделу.")
    var info := _card("ТЕКУЩАЯ СЕССИЯ", "Остров живёт по своему расписанию. Жители перемещаются по городу, а странные события могут появиться неожиданно.")
    _content.add_child(info)
    var continue_button := _button("Вернуться в игру", true)
    continue_button.pressed.connect(close_menu)
    _content.add_child(continue_button)
    var beta_hint := Label.new()
    beta_hint.text = "Нашёл ошибку? Открой «Бета-тест» и скопируй отчёт."
    beta_hint.add_theme_color_override("font_color", Color(0.55, 0.75, 0.78))
    beta_hint.add_theme_font_size_override("font_size", 13)
    _content.add_child(beta_hint)

func _show_saves() -> void:
    _clear_content()
    _heading("Сохранения", "Три локальных слота. Сохранение записывает состояние героя и его положение.")
    for slot in range(1, 4):
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 10)
        _content.add_child(row)
        var slot_label := Label.new()
        slot_label.text = "СЛОТ  %02d" % slot
        slot_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        slot_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        slot_label.add_theme_font_size_override("font_size", 16)
        slot_label.add_theme_color_override("font_color", Color(0.85, 0.9, 0.94))
        row.add_child(slot_label)
        var save_button := _button("Сохранить", true)
        save_button.pressed.connect(func(): save_slot_requested.emit(slot); _show_home())
        row.add_child(save_button)
        var load_button := _button("Загрузить", false)
        load_button.pressed.connect(func(): load_slot_requested.emit(slot); _show_home())
        row.add_child(load_button)

func _show_beta() -> void:
    _clear_content()
    _heading("Бета-тест", "Состояние функций текущего прототипа. Это не процент готовности всей игры.")
    _status_row("Открытый город и дороги", "ПРОТОТИП", true)
    _status_row("120 жителей и расписания", "В КОДЕ • НЕ ПРОФИЛИРОВАНО", true)
    _status_row("Машины и лодки", "БАЗОВАЯ ФИЗИКА", true)
    _status_row("Смена персонажей", "ПРОТОТИП", true)
    _status_row("Голод, жажда и время", "ПРОТОТИП", true)
    _status_row("Телефон и домашний ПК", "ЧАСТИЧНО", false)
    _status_row("Система крови", "ЭФФЕКТ • НЕТ ИСТОЧНИКА УРОНА", false)
    _status_row("Сюжет, задания и интерьеры", "В РАЗРАБОТКЕ", false)
    var note := Label.new()
    note.text = "Проверка APK на реальном устройстве ещё не выполнена. Статусы описывают код, а не подтверждённое качество сборки."
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    note.add_theme_font_size_override("font_size", 12)
    note.add_theme_color_override("font_color", Color(0.92, 0.73, 0.48))
    _content.add_child(note)
    _feedback = LineEdit.new()
    _feedback.placeholder_text = "Опиши ошибку или идею для теста..."
    _content.add_child(_feedback)
    var copy_button := _button("Скопировать отчёт для разработчика", true)
    copy_button.pressed.connect(_copy_beta_report)
    _content.add_child(copy_button)

func _show_settings() -> void:
    _clear_content()
    _heading("Настройки", "Базовые подсказки для текущего мобильного прототипа.")
    _content.add_child(_card("УПРАВЛЕНИЕ", "Левый блок — движение. Справа доступны прыжок, бег и взаимодействие. Кнопка «Устройства» открывает телефон и компьютер."))
    _content.add_child(_card("ЗВУК", "Музыка управляется кнопками в игровом интерфейсе. Свои треки можно положить в res://music."))
    _content.add_child(_card("ПРОИЗВОДИТЕЛЬНОСТЬ", "Плотность толпы и графику нужно проверить на конкретном Android-устройстве; автоматический профиль пока не реализован."))

func _status_row(label_text: String, status_text: String, ready: bool) -> void:
    var row := PanelContainer.new()
    row.add_theme_stylebox_override("panel", _panel_style(Color(0.09, 0.12, 0.16, 0.96), Color(0.18, 0.25, 0.31), 1, 8))
    _content.add_child(row)
    var inner := HBoxContainer.new()
    inner.add_theme_constant_override("separation", 10)
    row.add_child(inner)
    var label := Label.new()
    label.text = label_text
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", 13)
    inner.add_child(label)
    var status := Label.new()
    status.text = status_text
    status.add_theme_font_size_override("font_size", 10)
    status.add_theme_color_override("font_color", Color(0.35, 0.78, 0.65) if ready else Color(0.91, 0.67, 0.39))
    inner.add_child(status)

func _card(card_title: String, description: String) -> PanelContainer:
    var card := PanelContainer.new()
    card.add_theme_stylebox_override("panel", _panel_style(Color(0.09, 0.12, 0.16, 0.96), Color(0.18, 0.25, 0.31), 1, 10))
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 7)
    card.add_child(box)
    var title := Label.new()
    title.text = card_title
    title.add_theme_font_size_override("font_size", 12)
    title.add_theme_color_override("font_color", Color(0.38, 0.78, 0.76))
    box.add_child(title)
    var body := Label.new()
    body.text = description
    body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.add_theme_font_size_override("font_size", 15)
    body.add_theme_color_override("font_color", Color(0.86, 0.9, 0.92))
    box.add_child(body)
    return card

func _button(caption: String, primary: bool) -> Button:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(150, 44)
    var normal := _panel_style(Color(0.13, 0.23, 0.29) if primary else Color(0.09, 0.13, 0.18), Color(0.25, 0.48, 0.52) if primary else Color(0.22, 0.3, 0.37), 1, 8)
    var hover := _panel_style(Color(0.18, 0.32, 0.37), Color(0.38, 0.72, 0.7), 1, 8)
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", hover)
    button.add_theme_color_override("font_color", Color(0.9, 0.95, 0.96))
    button.add_theme_font_size_override("font_size", 13)
    return button

func _panel_style(fill: Color, border_color: Color, border_size: int, corner: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = border_color
    style.set_border_width_all(border_size)
    style.set_corner_radius_all(corner)
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 8
    style.content_margin_bottom = 8
    return style

func _copy_beta_report() -> void:
    var feedback := _feedback.text if _feedback != null else ""
    var report := "San Vero beta report\nBuild: 0.1\nDevice: " + OS.get_name() + "\nGodot: " + str(Engine.get_version_info().get("string", "unknown")) + "\nFeedback: " + feedback
    DisplayServer.clipboard_set(report)
