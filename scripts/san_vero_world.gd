extends Node3D
# Mobile-first pass: landscape layout, buffered jump and cleaner hero proportions.
## San Vero — rebuilt playable vertical slice. Procedural island, town grid,
## rural district, third-person controller, vehicles, pickups and touch HUD.

const MAP_HALF := 210.0
const ROAD_COLOR := Color(0.105, 0.115, 0.13)
const SIDEWALK_COLOR := Color(0.43, 0.43, 0.39)

class MobileStick extends Control:
    signal changed(value: Vector2)
    var finger := -1
    var axis := Vector2.ZERO
    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_STOP
    func _gui_input(event: InputEvent) -> void:
        if event is InputEventScreenTouch:
            if event.pressed and finger == -1:
                finger = event.index
                _update_axis(event.position)
            elif (not event.pressed or event.canceled) and event.index == finger:
                finger = -1
                axis = Vector2.ZERO
                changed.emit(axis)
                queue_redraw()
        elif event is InputEventScreenDrag and event.index == finger:
            _update_axis(event.position)
    func _update_axis(point: Vector2) -> void:
        var center := size * 0.5
        var radius := minf(size.x, size.y) * 0.36
        axis = ((point - center) / maxf(radius, 1.0)).limit_length(1.0)
        changed.emit(axis)
        queue_redraw()
    func _draw() -> void:
        var center := size * 0.5
        var radius := minf(size.x, size.y) * 0.36
        draw_circle(center, radius + 10.0, Color(0.025, 0.04, 0.055, 0.48))
        draw_arc(center, radius, 0.0, TAU, 48, Color(0.72, 0.82, 0.86, 0.55), 2.0)
        draw_circle(center + axis * radius, radius * 0.42, Color(0.3, 0.72, 0.78, 0.78))


class MiniMapDisplay extends Control:
    var world_position := Vector3.ZERO
    var heading := 0.0
    var large_map := false
    const HALF := 60.0
    const ROAD := Color(0.20, 0.25, 0.27)
    const MAIN_ROAD := Color(0.72, 0.62, 0.40)
    const LAND := Color(0.15, 0.25, 0.22)
    const WATER := Color(0.035, 0.105, 0.15)
    func _world_to_map(p: Vector2, area: Rect2) -> Vector2:
        return Vector2(area.position.x + (p.x + HALF) / (HALF * 2.0) * area.size.x,
            area.position.y + (p.y + HALF) / (HALF * 2.0) * area.size.y)
    func _draw() -> void:
        var bounds := Rect2(Vector2.ZERO, size)
        draw_rect(bounds, WATER)
        var inset := 8.0 if large_map else 4.0
        var area := Rect2(Vector2(inset, inset), size - Vector2(inset * 2.0, inset * 2.0))
        var top_left := _world_to_map(Vector2(-58.0, -52.0), area)
        var bottom_right := _world_to_map(Vector2(58.0, 52.0), area)
        draw_rect(Rect2(top_left, bottom_right - top_left), Color(0.28, 0.31, 0.31))
        draw_rect(Rect2(top_left, bottom_right - top_left), Color(0.78, 0.66, 0.43), false, 2.0)
        # One rectangle represents the QA platform; no old city roads or POIs.
        for x in [-36.0, -24.0, -12.0, 12.0, 24.0, 36.0]:
            draw_line(_world_to_map(Vector2(x, -35.0), area), _world_to_map(Vector2(x, -18.0), area), Color(0.88, 0.86, 0.74), 2.0 if large_map else 1.0)
        var npc_map_positions := [
            Vector2(-42.0, -30.0), Vector2(-21.0, -30.0), Vector2(0.0, -30.0),
            Vector2(21.0, -30.0), Vector2(42.0, -30.0),
            Vector2(-42.0, 25.0), Vector2(-21.0, 25.0), Vector2(0.0, 25.0),
            Vector2(21.0, 25.0), Vector2(42.0, 25.0)
        ]
        for npc_world_pos in npc_map_positions:
            var npc_pos := _world_to_map(npc_world_pos, area)
            draw_circle(npc_pos, 5.0 if large_map else 2.2, Color(0.92, 0.66, 0.78))
        for x in [-24.0, -12.0, 0.0, 12.0, 24.0]:
            var car_pos := _world_to_map(Vector2(x, -23.0), area)
            draw_rect(Rect2(car_pos - Vector2(4, 3), Vector2(8, 6)), Color(0.86, 0.73, 0.38))
        var player_pos := _world_to_map(Vector2(world_position.x, world_position.z), area)
        var direction := Vector2(sin(heading), -cos(heading))
        var tip := player_pos + direction * (18.0 if large_map else 9.0)
        var left := player_pos + direction.rotated(2.45) * (9.0 if large_map else 5.0)
        var right := player_pos + direction.rotated(-2.45) * (9.0 if large_map else 5.0)
        draw_colored_polygon(PackedVector2Array([tip, left, right]), Color(0.22, 0.96, 0.82))
        draw_circle(player_pos, 5.0 if large_map else 2.5, Color(0.95, 1.0, 0.94))
        if large_map:
            draw_rect(Rect2(Vector2(14, size.y - 72), Vector2(size.x - 28, 54)), Color(0.015, 0.035, 0.045, 0.94))
            draw_string(ThemeDB.fallback_font, Vector2(26, size.y - 39), "▲ ТЫ     ● NPC     ▰ МАШИНЫ", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.88, 0.92, 0.88))
            draw_string(ThemeDB.fallback_font, Vector2(18, 25), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.96, 0.94, 0.82))


class MenuBackdrop extends Control:
    func _draw() -> void:
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.78, 0.75, 0.68))
        draw_rect(Rect2(Vector2(0, size.y * 0.54), Vector2(size.x, size.y * 0.46)), Color(0.37, 0.38, 0.34))
        var horizon := size.y * 0.54
        draw_line(Vector2(0, horizon), Vector2(size.x, horizon), Color(0.91, 0.86, 0.75), 2.0)
        for i in range(13):
            var x := size.x * (0.08 + float(i) * 0.07)
            draw_line(Vector2(x, horizon + 4), Vector2(x - 18, size.y), Color(0.91, 0.87, 0.77, 0.38), 2.0)
        draw_rect(Rect2(Vector2(size.x * 0.08, size.y * 0.76), Vector2(size.x * 0.84, 3)), Color(0.67, 0.34, 0.24, 0.78))


class CharacterPreviewDriver extends Node:
    var character_root: Node3D
    var animation_callback: Callable
    var phase := 0.0
    func _process(delta: float) -> void:
        phase += delta
        if is_instance_valid(character_root) and animation_callback.is_valid():
            animation_callback.call(character_root, "idle", phase)


class BootBackdrop extends Control:
    func _draw() -> void:
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.43, 0.48, 0.49))
        draw_rect(Rect2(Vector2(0, size.y * 0.56), Vector2(size.x, size.y * 0.44)), Color(0.27, 0.30, 0.30))
        draw_line(Vector2(0, size.y * 0.56), Vector2(size.x, size.y * 0.56), Color(0.74, 0.67, 0.52), 3.0)
        for i in range(17):
            var x := float(i) * size.x / 16.0
            draw_line(Vector2(x, size.y * 0.60), Vector2(x - 28, size.y), Color(0.88, 0.84, 0.72, 0.52), 2.0)
        for i in range(5):
            var x := size.x * (0.18 + float(i) * 0.16)
            draw_rect(Rect2(Vector2(x, size.y * 0.47), Vector2(26, size.y * 0.08)), Color(0.16, 0.19, 0.20))
            draw_rect(Rect2(Vector2(x + 5, size.y * 0.49), Vector2(16, size.y * 0.025)), Color(0.52, 0.57, 0.58))


class HeroPortrait extends Control:
    var shirt := Color(0.16, 0.39, 0.64)
    var hair := Color(0.08, 0.06, 0.05)
    var skin := Color(0.78, 0.57, 0.43)
    func _draw() -> void:
        var w := size.x
        var h := size.y
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.055, 0.085, 0.105))
        draw_circle(Vector2(w * 0.5, h * 0.42), minf(w, h) * 0.40, shirt.darkened(0.25))
        draw_colored_polygon(PackedVector2Array([
            Vector2(w * 0.17, h * 1.04), Vector2(w * 0.22, h * 0.80),
            Vector2(w * 0.36, h * 0.70), Vector2(w * 0.64, h * 0.70),
            Vector2(w * 0.78, h * 0.80), Vector2(w * 0.83, h * 1.04)
        ]), shirt)
        draw_rect(Rect2(w * 0.42, h * 0.62, w * 0.16, h * 0.18), skin)
        draw_circle(Vector2(w * 0.5, h * 0.42), h * 0.27, skin)
        draw_colored_polygon(PackedVector2Array([
            Vector2(w * 0.23, h * 0.43), Vector2(w * 0.25, h * 0.20),
            Vector2(w * 0.39, h * 0.08), Vector2(w * 0.62, h * 0.08),
            Vector2(w * 0.77, h * 0.24), Vector2(w * 0.76, h * 0.43),
            Vector2(w * 0.64, h * 0.32), Vector2(w * 0.48, h * 0.30),
            Vector2(w * 0.35, h * 0.39)
        ]), hair)
        draw_circle(Vector2(w * 0.405, h * 0.45), h * 0.018, Color(0.07, 0.08, 0.09))
        draw_circle(Vector2(w * 0.595, h * 0.45), h * 0.018, Color(0.07, 0.08, 0.09))
        draw_arc(Vector2(w * 0.5, h * 0.51), h * 0.065, 0.12, PI - 0.12, 12, Color(0.38, 0.16, 0.15), 1.4)

class MobileActionButton extends Control:
    signal tapped
    signal held_changed(held: bool)
    var text_value := ""
    var tint := Color(0.48, 0.43, 0.34)
    var finger := -1
    var mouse_held := false
    var is_pressed := false

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_STOP
        focus_mode = Control.FOCUS_NONE

    func _gui_input(event: InputEvent) -> void:
        if event is InputEventScreenTouch:
            if event.pressed and finger == -1:
                finger = event.index
                is_pressed = true
                tapped.emit()
                held_changed.emit(true)
                accept_event()
                queue_redraw()
            elif (not event.pressed or event.canceled) and event.index == finger:
                finger = -1
                is_pressed = false
                held_changed.emit(false)
                accept_event()
                queue_redraw()
        elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
            if finger != -1:
                return
            if event.pressed and not mouse_held:
                mouse_held = true
                is_pressed = true
                tapped.emit()
                held_changed.emit(true)
                accept_event()
                queue_redraw()
            elif not event.pressed and mouse_held:
                mouse_held = false
                is_pressed = false
                held_changed.emit(false)
                accept_event()
                queue_redraw()

    func _draw() -> void:
        var radius := minf(size.x, size.y) * 0.46
        var center := size * 0.5
        draw_circle(center + Vector2(0, 3), radius + 1.0, Color(0.02, 0.025, 0.025, 0.42))
        draw_circle(center, radius, tint.darkened(0.48 if is_pressed else 0.62))
        draw_arc(center, radius, 0.0, TAU, 56, tint.lightened(0.12), 2.4)
        var font := ThemeDB.fallback_font
        if font == null:
            return
        var font_size := int(clampf(radius * 0.92, 22.0, 34.0))
        var text_width := font.get_string_size(text_value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
        var baseline := center.y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
        draw_string(font, Vector2(center.x - text_width * 0.5, baseline), text_value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(0.94, 0.91, 0.84))

var player: CharacterBody3D
var player_visual: Node3D
var camera_pivot: Node3D
var camera: Camera3D
var camera_ray: RayCast3D
var player_external_model: Node3D
var hud: CanvasLayer
var start_layer: CanvasLayer
var character_select_layer: CanvasLayer
var settings_layer: CanvasLayer
var hero_preview_model: Node3D
var selected_hero_label: Label
var pause_layer: CanvasLayer
var device_menu: SanVeroDeviceMenu
var stick: MobileStick
var vehicle_list: Array[CharacterBody3D] = []
var npcs: Array[CharacterBody3D] = []
var pickups: Array[RigidBody3D] = []
var carried: RigidBody3D
var active_vehicle: CharacterBody3D
var vehicle_speed := 0.0
var move_axis := Vector2.ZERO
var jump_requested := false
var jump_buffer_timer := 0.0
var coyote_timer := 0.0
var sprint_held := false
var sprint_stamina := 100.0
var stamina_bar: ProgressBar
var interact_requested := false
var camera_drag_index := -1
var last_drag := Vector2.ZERO
var camera_yaw := 0.0
var camera_pitch := -12.0
var camera_sensitivity := 0.0045
var game_started := false
var game_paused := false
var clock := 9.0
var money := 250
var hero_name := "Nico"
var shirt_material: StandardMaterial3D
var hair_material: StandardMaterial3D
var pants_material: StandardMaterial3D
var skin_material: StandardMaterial3D
var hero_hair_cap: MeshInstance3D
var hero_fringe: MeshInstance3D
var hero_hair_left: MeshInstance3D
var hero_hair_right: MeshInstance3D
var hero_bow: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var message_timer := 0.0
var walk_phase := 0.0
var idle_phase := 0.0
var menu_idle_time := 0.0
var message_label: Label
var status_label: Label
var rng := RandomNumberGenerator.new()
var _npc_clock := 0.0
var expansion: Node
var boot_layer: CanvasLayer
var boot_status: Label
var first_person_hands: Node3D
var slap_pivot: Node3D
var slap_busy := false
var first_person_prop: Node3D
var gear_overlay: CanvasLayer
var map_overlay: CanvasLayer
var map_widget: MiniMapDisplay
var gear_label: Label
var action_button: MobileActionButton
var action_prompt := ""
var gear_index := 0
var gear_names := ["РУКА"]

var boot_progress: ColorRect

func _ready() -> void:
    rng.seed = 1476
    _load_user_settings()
    _create_boot_screen()
    await get_tree().process_frame

    # Temporary QA sandbox: no city, districts or rural map are spawned.
    # A compact test lot keeps NPCs, vehicles and interactions easy to inspect.
    _set_boot_status("Подготавливаем тестовую площадку…", 0.12)
    _build_environment()
    _build_test_platform()
    _build_player()
    player.position = Vector3(0.0, 1.15, 13.0)
    camera_pivot.position = player.position + Vector3(0.0, 0.96, 0.0)
    await get_tree().process_frame

    _set_boot_status("Расставляем машины и анимированных NPC…", 0.48)
    _build_vehicles()
    _build_npcs()
    # The QA lot is intentionally kept clear: no random crates or loose props.
    await get_tree().process_frame

    _set_boot_status("Включаем тестовые взаимодействия…", 0.82)
    expansion = preload("res://scripts/san_vero_expansion.gd").new()
    add_child(expansion)
    expansion.setup(self)
    await get_tree().process_frame

    _set_boot_status("Почти готово…", 0.96)
    device_menu = SanVeroDeviceMenu.new()
    add_child(device_menu)
    device_menu.request_map.connect(func():
        device_menu.close_menu()
        _open_map_overlay()
    )
    _build_hud()
    _build_start_menu()
    _show_message("Добро пожаловать в San Vero. Исследуй остров.")
    if is_instance_valid(boot_layer):
        boot_layer.queue_free()


func _build_test_platform() -> void:
    # Wide, bounded concrete lot with clear test lanes and labeled zones.
    _mesh_box("TestLotFloor", Vector3(0.0, -0.18, 0.0), Vector3(116.0, 0.36, 104.0), Color(0.27, 0.30, 0.30), true)
    for x in [-58.0, 58.0]:
        _mesh_box("TestLotBoundary", Vector3(x, 1.0, 0.0), Vector3(0.7, 2.0, 104.0), Color(0.78, 0.57, 0.24), true)
    for z in [-52.0, 52.0]:
        _mesh_box("TestLotBoundary", Vector3(0.0, 1.0, z), Vector3(116.0, 2.0, 0.7), Color(0.78, 0.57, 0.24), true)
    # Painted parking bays and a central driving lane.
    for x in [-36.0, -24.0, -12.0, 12.0, 24.0, 36.0]:
        _mesh_box("ParkingLine", Vector3(x, 0.015, -27.0), Vector3(0.12, 0.025, 17.0), Color(0.88, 0.86, 0.74), false)
    _mesh_box("DriveLane", Vector3(0.0, 0.012, -5.0), Vector3(7.5, 0.025, 82.0), Color(0.19, 0.21, 0.21), false)
    for z in [-39.0, -27.0, -15.0, 9.0, 21.0, 33.0]:
        _mesh_box("LaneDash", Vector3(0.0, 0.035, z), Vector3(0.18, 0.025, 5.0), Color(0.91, 0.82, 0.57), false)
    # Keep the QA area open: no placeholder blocks, crates or off-map clutter.
    _world_label("NPC • ДИАЛОГИ", Vector3(0.0, 3.2, 39.0), 22)
    _world_label("МАШИНЫ • ВОЖДЕНИЕ", Vector3(0.0, 3.2, -34.0), 22)
    _world_label("ПАРКОВКА", Vector3(-30.0, 2.5, -17.0), 18)


func _create_boot_screen() -> void:
    boot_layer = CanvasLayer.new()
    boot_layer.layer = 100
    boot_layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(boot_layer)

    var background := BootBackdrop.new()
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    boot_layer.add_child(background)

    var shade := ColorRect.new()
    shade.color = Color(0.035, 0.043, 0.041, 0.72)
    shade.anchor_right = 0.56
    shade.anchor_bottom = 1.0
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    boot_layer.add_child(shade)

    var title := Label.new()
    title.text = "SAN VERO"
    title.position = Vector2(64, 82)
    title.add_theme_font_size_override("font_size", 52)
    title.add_theme_color_override("font_color", Color(0.94, 0.91, 0.84))
    boot_layer.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "ТЕСТОВАЯ ПЛОЩАДКА"
    subtitle.position = Vector2(68, 151)
    subtitle.add_theme_font_size_override("font_size", 16)
    subtitle.add_theme_color_override("font_color", Color(0.77, 0.72, 0.62))
    boot_layer.add_child(subtitle)

    boot_status = Label.new()
    boot_status.position = Vector2(68, 558)
    boot_status.add_theme_font_size_override("font_size", 16)
    boot_status.add_theme_color_override("font_color", Color(0.88, 0.84, 0.75))
    boot_layer.add_child(boot_status)

    var track := ColorRect.new()
    track.position = Vector2(68, 594)
    track.custom_minimum_size = Vector2(430, 8)
    track.size = Vector2(430, 8)
    track.color = Color(0.18, 0.19, 0.17, 0.95)
    boot_layer.add_child(track)

    boot_progress = ColorRect.new()
    boot_progress.color = Color(0.70, 0.59, 0.40)
    boot_progress.size = Vector2(8, 8)
    track.add_child(boot_progress)


func _set_boot_status(message: String, progress: float) -> void:
    if not is_instance_valid(boot_status) or not is_instance_valid(boot_progress):
        return
    boot_status.text = message
    var track := boot_progress.get_parent() as Control
    if track != null:
        boot_progress.size = Vector2(maxf(8.0, track.size.x * clampf(progress, 0.0, 1.0)), 8.0)

func _process(delta: float) -> void:
    if not game_started:
        # Subtle side-to-side sway, not a continuous orbit, keeps the menu backdrop calm.
        menu_idle_time += delta
        if not game_paused and is_instance_valid(camera_pivot):
            camera_pivot.rotation.y = camera_yaw + sin(menu_idle_time * 0.18) * deg_to_rad(1.6)
        if is_instance_valid(player_visual):
            player_visual.position.y = -1.1 + sin(menu_idle_time * 1.8) * 0.012
        return
    if game_paused:
        return
    # The real Miku arm stays on-screen like a first-person held item.
    # A tiny camera-relative idle sway runs only between slap tweens.
    menu_idle_time += delta
    if is_instance_valid(slap_pivot) and not slap_busy:
        slap_pivot.position = Vector3(
            0.30 + sin(menu_idle_time * 1.35) * 0.012,
            -0.42 + sin(menu_idle_time * 2.1) * 0.009,
            -0.62
        )
        slap_pivot.rotation = Vector3(
            sin(menu_idle_time * 1.35) * 0.012,
            0.0,
            -0.10 + sin(menu_idle_time * 1.7) * 0.018
        )
    clock = fposmod(clock + delta * 0.08, 24.0)
    if Input.is_action_just_pressed("music_toggle"):
        MusicPlayer.play_pause()
    _update_daylight()
    _npc_clock += delta
    if _npc_clock > 0.08:
        _npc_clock = 0.0
        _update_npcs(delta * 12.0)
    if message_timer > 0.0:
        message_timer -= delta
        if message_timer <= 0.0 and message_label:
            message_label.text = ""
    _update_camera_follow(delta)
    if carried and is_instance_valid(carried):
        var target := camera.global_position + (-camera.global_basis.z) * 2.0 + Vector3.DOWN * 0.25
        carried.global_position = carried.global_position.lerp(target, minf(delta * 12.0, 1.0))
        carried.global_rotation = Vector3.ZERO
    if status_label:
        status_label.text = "SAN VERO   •   %02d:%02d   •   ₡%d" % [int(clock), int(fposmod(clock * 60.0, 60.0)), money]
    _refresh_context_action()
    if is_instance_valid(map_widget) and is_instance_valid(player):
        map_widget.world_position=player.global_position
        map_widget.heading=player.rotation.y
        map_widget.queue_redraw()
    if is_instance_valid(map_overlay):
        for child in map_overlay.get_children():
            if child is ColorRect:
                for panel_child in child.get_children():
                    if panel_child is MiniMapDisplay:
                        panel_child.world_position=player.global_position
                        panel_child.heading=player.rotation.y
                        panel_child.queue_redraw()

func _physics_process(delta: float) -> void:
    if not game_started or game_paused:
        return
    if is_instance_valid(expansion) and expansion.is_shop_open():
        return
    if active_vehicle:
        _drive_vehicle(delta)
        _update_camera_follow(delta)
        return
    var keyboard := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var input_vec := move_axis if move_axis.length() > 0.08 else keyboard
    var forward := -camera.global_basis.z
    forward.y = 0.0
    forward = forward.normalized()
    var right := camera.global_basis.x
    right.y = 0.0
    right = right.normalized()
    var direction := (right * input_vec.x + forward * -input_vec.y).normalized()
    var hero_stats: Dictionary = GameData.get_hero_stats(hero_name)
    var sprint_requested := (sprint_held or Input.is_action_pressed("sprint")) and input_vec.length() > 0.12
    var sprinting := sprint_requested and sprint_stamina > 0.5
    if sprinting:
        sprint_stamina = maxf(0.0, sprint_stamina - 30.0 * delta)
    else:
        sprint_stamina = minf(100.0, sprint_stamina + 19.0 * delta)
    if is_instance_valid(stamina_bar):
        stamina_bar.value = sprint_stamina
    var base_speed := 4.6 + (float(hero_stats.get("speed", 5)) - 5.0) * 0.22
    var speed := base_speed * (1.6 if sprinting else 1.0)
    player.velocity.x = move_toward(player.velocity.x, direction.x * speed, 30.0 * delta)
    player.velocity.z = move_toward(player.velocity.z, direction.z * speed, 30.0 * delta)

    # Buffered jump + short coyote window make touch controls reliable on mobile.
    if jump_requested or Input.is_action_just_pressed("jump"):
        jump_buffer_timer = 0.18
    else:
        jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)
    if player.is_on_floor():
        coyote_timer = 0.14
    else:
        coyote_timer = maxf(0.0, coyote_timer - delta)
    if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
        var agility: float = float(hero_stats.get("agility", 5))
        player.velocity.y = 7.2 + (agility - 5.0) * 0.12
        jump_buffer_timer = 0.0
        coyote_timer = 0.0
    elif not player.is_on_floor():
        player.velocity.y -= 22.0 * delta
    else:
        player.velocity.y = -0.6
    jump_requested = false
    player.move_and_slide()
    _set_external_character_animation(player_external_model, direction.length() > 0.1, player.velocity.y, sprinting)
    var horizontal_speed := Vector2(player.velocity.x, player.velocity.z).length()
    if direction.length() > 0.1:
        player.rotation.y = lerp_angle(player.rotation.y, atan2(-direction.x, -direction.z), minf(delta * 11.0, 1.0))
        var gait_rate := 11.5 if sprinting else 7.6
        var gait_strength := 0.72 if sprinting else 0.43
        walk_phase += delta * gait_rate
        var gait := sin(walk_phase) * gait_strength * clampf(horizontal_speed / maxf(speed, 0.1), 0.0, 1.0)
        player_visual.position.y = -1.1 + absf(sin(walk_phase * 2.0)) * (0.035 if sprinting else 0.022)
        if is_instance_valid(left_arm) and is_instance_valid(right_arm) and is_instance_valid(left_leg) and is_instance_valid(right_leg):
            left_arm.rotation.x = gait
            right_arm.rotation.x = -gait
            left_leg.rotation.x = -gait * 0.9
            right_leg.rotation.x = gait * 0.9
    else:
        idle_phase += delta * 2.2
        player_visual.position.y = move_toward(player_visual.position.y, -1.1 + sin(idle_phase) * 0.012, delta * 0.25)
        if is_instance_valid(left_arm) and is_instance_valid(right_arm) and is_instance_valid(left_leg) and is_instance_valid(right_leg):
            left_arm.rotation.x = lerpf(left_arm.rotation.x, 0.0, delta * 7.0)
            right_arm.rotation.x = lerpf(right_arm.rotation.x, 0.0, delta * 7.0)
            left_leg.rotation.x = lerpf(left_leg.rotation.x, 0.0, delta * 7.0)
            right_leg.rotation.x = lerpf(right_leg.rotation.x, 0.0, delta * 7.0)
    if not player.is_on_floor() and is_instance_valid(left_arm) and is_instance_valid(right_arm) and is_instance_valid(left_leg) and is_instance_valid(right_leg):
        left_arm.rotation.x = lerpf(left_arm.rotation.x, -0.55, delta * 5.0)
        right_arm.rotation.x = lerpf(right_arm.rotation.x, -0.55, delta * 5.0)
        left_leg.rotation.x = lerpf(left_leg.rotation.x, 0.28, delta * 5.0)
        right_leg.rotation.x = lerpf(right_leg.rotation.x, -0.18, delta * 5.0)
    _update_camera_follow(delta)
    if interact_requested or Input.is_action_just_pressed("interact"):
        _interact()
    interact_requested = false

func _unhandled_input(event: InputEvent) -> void:
    var viewport_size := get_viewport().get_visible_rect().size
    if event is InputEventScreenTouch:
        if event.pressed and event.position.x > viewport_size.x * 0.46 and camera_drag_index == -1:
            camera_drag_index = event.index
            last_drag = event.position
        elif not event.pressed and event.index == camera_drag_index:
            camera_drag_index = -1
    elif event is InputEventScreenDrag and event.index == camera_drag_index:
        var delta_pos: Vector2 = event.position - last_drag
        last_drag = event.position
        _rotate_camera(delta_pos)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed and event.position.x > viewport_size.x * 0.35:
            camera_drag_index = 99
            last_drag = event.position
        elif not event.pressed:
            camera_drag_index = -1
    elif event is InputEventMouseMotion and camera_drag_index == 99 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        _rotate_camera(event.relative)
    if event.is_action_pressed("ui_cancel") and game_started:
        if is_instance_valid(settings_layer):
            _close_settings_menu()
        else:
            _toggle_pause()

func _rotate_camera(delta_pos: Vector2) -> void:
    if not is_instance_valid(camera_pivot):
        return
    camera_yaw = wrapf(camera_yaw - delta_pos.x * camera_sensitivity, -TAU, TAU)
    camera_pitch = clampf(camera_pitch - delta_pos.y * 0.075, -78.0, 82.0)
    camera_pivot.rotation = Vector3(deg_to_rad(camera_pitch), camera_yaw, 0.0)

func _update_camera_follow(delta: float) -> void:
    if not is_instance_valid(camera_pivot):
        return
    var target_position: Vector3
    if is_instance_valid(active_vehicle):
        target_position = active_vehicle.global_position + Vector3(0.0, 1.72, 0.0)
    elif is_instance_valid(player):
        target_position = player.global_position + Vector3(0.0, 0.96, 0.0)
    else:
        return

    # Exponential smoothing is frame-rate independent and prevents the camera
    # from appearing to orbit in place while the player moves.
    var follow_weight := 1.0 - exp(-delta * 13.0)
    camera_pivot.global_position = camera_pivot.global_position.lerp(target_position, follow_weight)

    if is_instance_valid(camera):
        camera.position = Vector3.ZERO

func _build_environment() -> void:
    # QA scene only: sky and lighting. No ocean, peninsula, bridge, city or old map terrain.
    var env_node := WorldEnvironment.new()
    env_node.name = "WorldEnvironment"
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.10, 0.28, 0.52)
    sky_mat.sky_horizon_color = Color(0.78, 0.83, 0.82)
    sky_mat.ground_bottom_color = Color(0.18, 0.24, 0.22)
    sky_mat.ground_horizon_color = Color(0.58, 0.66, 0.62)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.72, 0.78, 0.86)
    env.ambient_light_energy = 0.82
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.fog_enabled = true
    env.fog_light_color = Color(0.66, 0.75, 0.78)
    env.fog_density = 0.0018
    env_node.environment = env
    add_child(env_node)
    var sun := DirectionalLight3D.new()
    sun.name = "Sun"
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_color = Color(1.0, 0.91, 0.78)
    sun.light_energy = 1.35
    sun.shadow_enabled = true
    add_child(sun)

func _build_peninsula_ground() -> void:
    # One broad peninsula: sea on the west, east and south; a single bridge
    # crosses the northern inlet toward the closed Eurasian territory.
    var outline := PackedVector2Array([
        Vector2(-155, -205), Vector2(-190, -170), Vector2(-205, -120),
        Vector2(-205, 145), Vector2(-165, 205), Vector2(165, 205),
        Vector2(205, 145), Vector2(205, -120), Vector2(190, -170),
        Vector2(155, -205)
    ])
    var top_indices := Geometry2D.triangulate_polygon(outline)
    if top_indices.is_empty():
        push_error("San Vero peninsula outline could not be triangulated.")
        return

    var vertices := PackedVector3Array()
    for point in outline:
        vertices.append(Vector3(point.x, 0.0, point.y))
    for point in outline:
        vertices.append(Vector3(point.x, -5.0, point.y))

    var indices := PackedInt32Array()
    for index in top_indices:
        indices.append(index)
    var count := outline.size()
    for i in range(count):
        var next := (i + 1) % count
        indices.append(i)
        indices.append(next)
        indices.append(count + next)
        indices.append(i)
        indices.append(count + next)
        indices.append(count + i)

    var arrays: Array = []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_INDEX] = indices
    var terrain_mesh := ArrayMesh.new()
    terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

    var terrain_material := StandardMaterial3D.new()
    terrain_material.albedo_color = Color(0.31, 0.43, 0.27)
    terrain_material.roughness = 1.0
    terrain_material.cull_mode = BaseMaterial3D.CULL_DISABLED

    var terrain_visual := MeshInstance3D.new()
    terrain_visual.name = "SanVeroPeninsula"
    terrain_visual.mesh = terrain_mesh
    terrain_visual.material_override = terrain_material
    add_child(terrain_visual)

    var terrain_body := StaticBody3D.new()
    terrain_body.name = "PeninsulaCollision"
    var terrain_collision := CollisionShape3D.new()
    terrain_collision.shape = terrain_mesh.create_trimesh_shape()
    terrain_body.add_child(terrain_collision)
    add_child(terrain_body)

func _build_island_roads() -> void:
    # A connected street grid with a proper hierarchy: boulevard, avenues,
    # residential streets and service lanes on both sides of the canal.
    for x in [-168.0, -126.0, -84.0, -42.0, 42.0, 84.0, 126.0, 168.0]:
        _mesh_box("NorthSouthRoad", Vector3(x, 0.19, 0), Vector3(9.0, 0.16, 350), ROAD_COLOR, false)
        _mesh_box("Sidewalk", Vector3(x - 5.2, 0.28, 0), Vector3(1.4, 0.25, 350), SIDEWALK_COLOR, false)
        _mesh_box("Sidewalk", Vector3(x + 5.2, 0.28, 0), Vector3(1.4, 0.25, 350), SIDEWALK_COLOR, false)
        for z in range(-160, 161, 12):
            _mesh_box("LaneDash", Vector3(x, 0.29, float(z)), Vector3(0.16, 0.025, 4.2), Color(0.85, 0.79, 0.61), false)
    for z in [-168.0, -126.0, -84.0, -42.0, 42.0, 84.0, 126.0, 168.0]:
        _mesh_box("EastWestRoad", Vector3(0, 0.2, z), Vector3(350, 0.16, 9.0), ROAD_COLOR, false)
        _mesh_box("Sidewalk", Vector3(0, 0.28, z - 5.2), Vector3(350, 0.25, 1.4), SIDEWALK_COLOR, false)
        _mesh_box("Sidewalk", Vector3(0, 0.28, z + 5.2), Vector3(350, 0.25, 1.4), SIDEWALK_COLOR, false)
    # Smaller lanes make blocks feel like neighborhoods, not a chessboard.
    for x in [-147.0, -105.0, -63.0, 63.0, 105.0, 147.0]:
        for z in [-147.0, -63.0, 21.0, 105.0, 147.0]:
            _mesh_box("ServiceLane", Vector3(x, 0.18, z), Vector3(5.2, 0.13, 35), Color(0.19, 0.2, 0.19), false)

func _build_street_details() -> void:
    # Street furniture gives the road network believable scale and a lived-in
    # city silhouette; these are actual modeled props, not post-processing.
    for road_x in [-168.0, -126.0, -84.0, -42.0, 42.0, 84.0, 126.0, 168.0]:
        for z in range(-150, 151, 60):
            _street_lamp(Vector3(road_x - 5.9, 0.0, float(z)))
            _street_lamp(Vector3(road_x + 5.9, 0.0, float(z + 30)))
    for road_z in [-168.0, -126.0, -84.0, -42.0, 42.0, 84.0, 126.0, 168.0]:
        for x in range(-150, 151, 60):
            _street_lamp(Vector3(float(x), 0.0, road_z - 5.9))
    _street_bench(Vector3(-112.0, 0.0, -12.0), 0.0)
    _street_bench(Vector3(-98.0, 0.0, -12.0), 0.0)
    _street_bench(Vector3(-105.0, 0.0, -34.0), PI)
    _street_bin(Vector3(-119.0, 0.0, -21.0))
    _street_bin(Vector3(-91.0, 0.0, -21.0))
    _street_bench(Vector3(-63.0, 0.0, 114.0), 0.0)
    _street_bin(Vector3(-55.0, 0.0, 105.0))
    _street_bench(Vector3(63.0, 0.0, 114.0), 0.0)
    _street_bin(Vector3(71.0, 0.0, 105.0))


func _street_lamp(pos: Vector3) -> void:
    var metal := Color(0.105, 0.13, 0.15)
    _mesh_cylinder("StreetLampBase", pos + Vector3(0.0, 0.14, 0.0), 0.23, 0.28, metal, false)
    _mesh_cylinder("StreetLampPole", pos + Vector3(0.0, 2.62, 0.0), 0.085, 5.0, metal.lightened(0.12), false)
    _mesh_cylinder("StreetLampCollar", pos + Vector3(0.0, 4.85, 0.0), 0.13, 0.16, Color(0.22, 0.25, 0.25), false)
    _mesh_box("StreetLampArm", pos + Vector3(0.52, 4.92, 0.0), Vector3(1.05, 0.09, 0.09), metal, false)
    _mesh_box("StreetLampHousing", pos + Vector3(1.02, 4.82, 0.0), Vector3(0.58, 0.18, 0.34), Color(0.16, 0.19, 0.20), false)
    var bulb := MeshInstance3D.new()
    var bulb_mesh := BoxMesh.new()
    bulb_mesh.size = Vector3(0.43, 0.035, 0.23)
    bulb.mesh = bulb_mesh
    bulb.position = pos + Vector3(1.02, 4.715, 0.0)
    var bulb_mat := StandardMaterial3D.new()
    bulb_mat.albedo_color = Color(1.0, 0.78, 0.42)
    bulb_mat.emission_enabled = true
    bulb_mat.emission = Color(1.0, 0.62, 0.25)
    bulb_mat.emission_energy_multiplier = 1.8
    bulb.material_override = bulb_mat
    add_child(bulb)


func _street_bench(pos: Vector3, facing: float) -> void:
    var bench := Node3D.new()
    bench.name = "StreetBench"
    bench.position = pos
    bench.rotation.y = facing
    add_child(bench)
    var wood := Color(0.38, 0.22, 0.12)
    var frame := Color(0.12, 0.15, 0.16)
    for i in range(4):
        _add_box_visual(bench, Vector3(0.0, 0.56, -0.39 + float(i) * 0.26), Vector3(2.0, 0.10, 0.22), wood.lightened(float(i) * 0.025))
    for side in [-1.0, 1.0]:
        _add_box_visual(bench, Vector3(side * 0.78, 0.30, 0.0), Vector3(0.12, 0.58, 0.12), frame)
        _add_box_visual(bench, Vector3(side * 0.78, 0.91, 0.34), Vector3(0.12, 0.88, 0.12), frame)
    for i in range(3):
        _add_box_visual(bench, Vector3(0.0, 0.78 + float(i) * 0.22, 0.34), Vector3(2.0, 0.12, 0.10), wood)


func _street_bin(pos: Vector3) -> void:
    var body := Node3D.new()
    body.name = "StreetBin"
    body.position = pos
    add_child(body)
    _add_box_visual(body, Vector3(0.0, 0.52, 0.0), Vector3(0.68, 1.0, 0.62), Color(0.16, 0.25, 0.24))
    _add_box_visual(body, Vector3(0.0, 1.05, 0.0), Vector3(0.76, 0.12, 0.70), Color(0.09, 0.14, 0.14))
    _add_box_visual(body, Vector3(0.0, 0.78, -0.316), Vector3(0.38, 0.18, 0.025), Color(0.055, 0.075, 0.07))
    for side in [-1.0, 1.0]:
        _mesh_cylinder_child(body, Vector3(side * 0.27, 0.18, 0.0), 0.07, 0.08, Color(0.07, 0.08, 0.08))


func _build_city_districts() -> void:
    var districts := [
        {"name":"OLD TOWN", "x":-105.0, "z":-105.0, "color":Color(0.66,0.51,0.37), "height":11.0},
        {"name":"RESIDENTIAL", "x":-105.0, "z":63.0, "color":Color(0.72,0.66,0.54), "height":9.0},
        {"name":"CITY CENTER", "x":105.0, "z":-105.0, "color":Color(0.48,0.56,0.62), "height":19.0},
        {"name":"INDUSTRIAL", "x":105.0, "z":63.0, "color":Color(0.48,0.51,0.48), "height":12.0}
    ]
    for district in districts:
        _make_district(str(district["name"]), float(district["x"]), float(district["z"]), district["color"], float(district["height"]))
    _build_landmark(Vector3(-63, 0, -147), "SAN VERO • CITY HALL", Color(0.68, 0.58, 0.43), Vector3(22, 18, 18))
    _build_landmark(Vector3(63, 0, -147), "HOTEL AURELIA", Color(0.37, 0.48, 0.59), Vector3(18, 30, 18))
    _build_landmark(Vector3(63, 0, 147), "AUTO WORKS", Color(0.46, 0.49, 0.48), Vector3(24, 10, 18))
    _build_landmark(Vector3(-63, 0, 147), "FRIENDS' HOUSE", Color(0.72, 0.58, 0.42), Vector3(14, 8, 12))
    _build_plaza(Vector3(-105, 0, -21))
    _build_gas_station(Vector3(145, 0, -20))
    _build_shop(Vector3(-63, 0, 105), "MINI MARKET", Color(0.72, 0.55, 0.34))
    _build_shop(Vector3(63, 0, 105), "DINER", Color(0.68, 0.35, 0.27))

func _make_district(label: String, center_x: float, center_z: float, base_color: Color, max_height: float) -> void:
    var index := 0
    for bx in [-8.0, 8.0]:
        for bz in [-8.0, 8.0]:
            for n in range(3):
                var px: float = center_x + bx + rng.randf_range(-2.5, 2.5)
                var pz: float = center_z + bz + rng.randf_range(-2.5, 2.5)
                var width := rng.randf_range(9.0, 15.0)
                var depth := rng.randf_range(9.0, 15.0)
                var floors := rng.randi_range(1, 4)
                var height := minf(max_height, float(floors) * rng.randf_range(3.0, 4.0))
                var tint := base_color.lightened(rng.randf_range(-0.12, 0.16))
                _make_building(Vector3(px, 0, pz), Vector3(width, height, depth), tint, label, index)
                index += 1
    # trees, bins, benches and parked props on corners
    for i in range(8):
        var p := Vector3(center_x + rng.randf_range(-35, 35), 0, center_z + rng.randf_range(-35, 35))
        if absf(p.x) < 16.0:
            continue
        _tree(p, rng.randf_range(0.8, 1.25))

func _make_building(pos: Vector3, dims: Vector3, tint: Color, district: String, index: int) -> void:
    var body := StaticBody3D.new()
    body.name = "Building_%s_%02d" % [district.replace(" ", "_"), index]
    body.position = pos + Vector3(0.0, dims.y * 0.5 + 0.2, 0.0)
    add_child(body)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dims
    collision.shape = shape
    body.add_child(collision)

    var asset_paths: Array[String]
    if district.to_upper().contains("RESIDENTIAL") or district.to_upper().contains("HOUSE"):
        asset_paths = [
            "res://assets/buildings/suburban-a.glb",
            "res://assets/buildings/suburban-b.glb"
        ]
    else:
        asset_paths = [
            "res://assets/buildings/commercial-a.glb",
            "res://assets/buildings/commercial-b.glb",
            "res://assets/buildings/commercial-c.glb",
            "res://assets/buildings/commercial-d.glb"
        ]
    var asset_index: int = int(absf(pos.x * 0.17 + pos.z * 0.13 + float(index))) % asset_paths.size()
    var imported_building := _instantiate_asset(asset_paths[asset_index], body, dims, -dims.y * 0.5)
    if imported_building != null:
        # Match the building's collision footprint to the fitted model instead
        # of leaving an oversized invisible box around smaller source assets.
        var model_bounds := _get_model_bounds(imported_building)
        var fitted_size: Vector3 = model_bounds.size * imported_building.scale
        if fitted_size.x > 0.01 and fitted_size.y > 0.01 and fitted_size.z > 0.01:
            shape.size = fitted_size
            collision.position = Vector3(0.0, -dims.y * 0.5 + fitted_size.y * 0.5, 0.0)
        return

    # Main shell, stone foundation and layered roofline.
    _add_box_visual(body, Vector3.ZERO, dims, tint)
    _add_box_visual(body, Vector3(0.0, -dims.y * 0.5 + 0.18, 0.0), Vector3(dims.x + 0.28, 0.36, dims.z + 0.28), tint.darkened(0.24))
    _add_box_visual(body, Vector3(0.0, dims.y * 0.5 + 0.12, 0.0), Vector3(dims.x + 0.7, 0.24, dims.z + 0.7), tint.darkened(0.20))
    _add_box_visual(body, Vector3(0.0, dims.y * 0.5 + 0.27, 0.0), Vector3(dims.x + 0.35, 0.08, dims.z + 0.35), tint.lightened(0.12))

    # Corner pilasters give the facade depth and a readable silhouette.
    var pilaster_color := tint.darkened(0.18)
    for x_side in [-1.0, 1.0]:
        for z_side in [-1.0, 1.0]:
            _add_box_visual(body, Vector3(x_side * (dims.x * 0.5 - 0.18), 0.0, z_side * (dims.z * 0.5 + 0.045)), Vector3(0.22, dims.y, 0.12), pilaster_color)
    _add_box_visual(body, Vector3(0.0, -dims.y * 0.5 + 0.48, -dims.z * 0.5 - 0.07), Vector3(dims.x - 0.5, 0.12, 0.14), tint.lightened(0.18))

    # Recessed-looking front windows with frames, mullions and sills.
    var floors: int = maxi(1, int(dims.y / 3.2))
    var cols: int = maxi(1, int(dims.x / 3.8))
    var window_width: float = minf(1.28, dims.x / float(cols + 1) * 0.58)
    var frame_color := tint.darkened(0.30)
    for floor_index in range(floors):
        var wy: float = -dims.y * 0.5 + 1.85 + float(floor_index) * 3.05
        if wy > dims.y * 0.5 - 0.55:
            continue
        for col in range(cols):
            var wx: float = -dims.x * 0.5 + dims.x * float(col + 1) / float(cols + 1)
            var glass_color := Color(0.07, 0.16, 0.20) if rng.randf() > 0.18 else Color(0.72, 0.62, 0.40)
            var front_z: float = -dims.z * 0.5 - 0.055
            _add_box_visual(body, Vector3(wx, wy, front_z), Vector3(window_width + 0.18, 1.48, 0.11), frame_color)
            _add_box_visual(body, Vector3(wx, wy, front_z - 0.07), Vector3(window_width, 1.28, 0.055), glass_color)
            _add_box_visual(body, Vector3(wx, wy, front_z - 0.105), Vector3(0.045, 1.25, 0.025), tint.lightened(0.22))
            _add_box_visual(body, Vector3(wx, wy, front_z - 0.11), Vector3(window_width, 0.045, 0.025), tint.lightened(0.22))
            _add_box_visual(body, Vector3(wx, wy - 0.76, front_z - 0.08), Vector3(window_width + 0.22, 0.12, 0.20), tint.lightened(0.12))
            if floor_index > 0 and index % 4 == 0 and col == 0:
                _add_box_visual(body, Vector3(wx, wy - 0.88, front_z - 0.28), Vector3(window_width + 0.24, 0.10, 0.55), frame_color)
                _add_box_visual(body, Vector3(wx, wy - 0.58, front_z - 0.52), Vector3(window_width + 0.20, 0.055, 0.055), Color(0.32, 0.37, 0.39))
                for rail_x in [-window_width * 0.5, window_width * 0.5]:
                    _add_box_visual(body, Vector3(wx + rail_x, wy - 0.73, front_z - 0.52), Vector3(0.045, 0.30, 0.045), Color(0.32, 0.37, 0.39))

    # Side facade windows make buildings look finished from the street.
    for floor_index in range(floors):
        var side_y: float = -dims.y * 0.5 + 1.85 + float(floor_index) * 3.05
        if side_y > dims.y * 0.5 - 0.55:
            continue
        for side in [-1.0, 1.0]:
            var side_x: float = side * (dims.x * 0.5 + 0.055)
            for side_z in [-1.0, 1.0]:
                var side_glass := Color(0.08, 0.17, 0.20) if rng.randf() > 0.2 else Color(0.72, 0.63, 0.43)
                _add_box_visual(body, Vector3(side_x, side_y, side_z * dims.z * 0.22), Vector3(0.10, 1.30, 1.05), frame_color)
                _add_box_visual(body, Vector3(side_x + side * 0.065, side_y, side_z * dims.z * 0.22), Vector3(0.045, 1.12, 0.87), side_glass)

    # Entrance: recessed door, glass panel, handle, transom and entry step.
    var door_z: float = -dims.z * 0.5 - 0.12
    _add_box_visual(body, Vector3(0.0, -dims.y * 0.5 + 1.12, door_z), Vector3(1.58, 2.25, 0.16), frame_color)
    _add_box_visual(body, Vector3(0.0, -dims.y * 0.5 + 1.10, door_z - 0.10), Vector3(1.30, 2.02, 0.07), Color(0.16, 0.22, 0.25))
    _add_box_visual(body, Vector3(0.0, -dims.y * 0.5 + 2.18, door_z - 0.15), Vector3(1.28, 0.28, 0.06), Color(0.48, 0.66, 0.69))
    _add_box_visual(body, Vector3(0.48, -dims.y * 0.5 + 1.08, door_z - 0.16), Vector3(0.045, 0.15, 0.04), Color(0.82, 0.68, 0.38))
    _add_box_visual(body, Vector3(0.0, -dims.y * 0.5 - 0.02, door_z - 0.20), Vector3(2.0, 0.18, 0.65), tint.darkened(0.12))

    # Storefront awnings and rooftop equipment vary the otherwise repetitive blocks.
    if dims.y < 9.0 or index % 5 == 0:
        var awning_colors: Array[Color] = [Color(0.72, 0.28, 0.20), Color(0.20, 0.43, 0.52), Color(0.78, 0.65, 0.38)]
        var awning_color: Color = awning_colors[index % awning_colors.size()]
        _add_box_visual(body, Vector3(0.0, -dims.y * 0.5 + 2.65, -dims.z * 0.5 - 0.58), Vector3(dims.x * 0.72, 0.14, 0.95), awning_color)
        for awning_side in [-1.0, 1.0]:
            _add_box_visual(body, Vector3(awning_side * dims.x * 0.34, -dims.y * 0.5 + 2.25, -dims.z * 0.5 - 0.84), Vector3(0.08, 0.85, 0.08), frame_color)
    if dims.y > 12.0:
        for unit_index in range(2):
            _add_box_visual(body, Vector3(-dims.x * 0.22 + float(unit_index) * dims.x * 0.42, dims.y * 0.5 + 0.48, 0.12), Vector3(1.25, 0.62, 0.95), Color(0.40, 0.44, 0.45))
            _add_box_visual(body, Vector3(-dims.x * 0.22 + float(unit_index) * dims.x * 0.42, dims.y * 0.5 + 0.81, 0.12), Vector3(0.85, 0.08, 0.60), Color(0.27, 0.30, 0.31))

func _build_landmark(pos: Vector3, sign_text: String, tint: Color, dims: Vector3) -> void:
    _make_building(pos, dims, tint, sign_text, 0)
    _world_label(sign_text, pos + Vector3(0, dims.y + 2.0, -dims.z * 0.5 - 1.0), 22)

func _build_plaza(pos: Vector3) -> void:
    _mesh_box("TownSquare", pos + Vector3(0, 0.18, 0), Vector3(34, 0.25, 30), Color(0.57, 0.53, 0.45), false)
    _mesh_box("FountainRim", pos + Vector3(0, 0.65, 0), Vector3(6, 0.7, 6), Color(0.48, 0.52, 0.53), true)
    _mesh_box("FountainWater", pos + Vector3(0, 1.03, 0), Vector3(4.8, 0.08, 4.8), Color(0.12, 0.48, 0.61), false)
    for i in range(6):
        _tree(pos + Vector3(-13 + float(i) * 5.0, 0, 13), 0.9)

func _build_shop(pos: Vector3, sign_text: String, tint: Color) -> void:
    _make_building(pos, Vector3(13, 7, 12), tint, sign_text, 1)
    _world_label(sign_text, pos + Vector3(0, 8.3, -7), 20)

func _build_gas_station(pos: Vector3) -> void:
    _mesh_box("GasCanopy", pos + Vector3(0, 4.1, 0), Vector3(19, 0.6, 13), Color(0.78, 0.75, 0.64), true)
    for x in [-7.0, 7.0]:
        _mesh_box("GasPillar", pos + Vector3(x, 2.0, 0), Vector3(0.65, 4.0, 0.65), Color(0.78, 0.78, 0.7), true)
    for x in [-4.5, 4.5]:
        _mesh_box("FuelPump", pos + Vector3(x, 1.1, -2.0), Vector3(1.0, 2.0, 0.8), Color(0.82, 0.23, 0.16), true)
    _world_label("GAS • 24H", pos + Vector3(0, 5.2, -7), 22)

func _build_rural_district() -> void:
    # The east/south outskirts open into a proper village and patchwork farmland.
    _mesh_box("CountryRoad", Vector3(178, 0.22, 0), Vector3(12, 0.18, 330), Color(0.29, 0.27, 0.22), false)
    for i in range(14):
        var z := -145.0 + float(i) * 22.0
        var x := 145.0 + rng.randf_range(18.0, 47.0)
        _make_building(Vector3(x, 0, z), Vector3(rng.randf_range(8, 13), rng.randf_range(4.5, 7.5), rng.randf_range(8, 13)), Color(0.61, 0.49, 0.36).lightened(rng.randf_range(-0.08, 0.12)), "VILLAGE", i)
        _tree(Vector3(x + rng.randf_range(8, 13), 0, z + 5), 1.0)
        _mesh_box("FarmFence", Vector3(x - 9, 0.8, z), Vector3(0.18, 1.5, 18), Color(0.35, 0.24, 0.14), true)
    for field_index in range(9):
        var fx := 150.0 + float(field_index % 3) * 19.0
        var fz := -120.0 + float(field_index / 3) * 72.0
        _mesh_box("CropField", Vector3(fx, 0.17, fz), Vector3(15, 0.12, 42), Color(0.37, 0.43, 0.22), false)
        for row in range(8):
            _mesh_box("CropRow", Vector3(fx - 6.0 + float(row) * 1.7, 0.32, fz), Vector3(0.16, 0.18, 37), Color(0.49, 0.54, 0.25), false)
    _make_building(Vector3(182, 0, 142), Vector3(18, 8, 15), Color(0.48, 0.38, 0.28), "FARM", 1)
    _world_label("СЕЛЬСКИЙ РАЙОН", Vector3(177, 8, -165), 26)

func _build_coast_and_landmarks() -> void:
    for i in range(42):
        var angle := TAU * float(i) / 42.0
        var p := Vector3(cos(angle) * 193.0, 0, sin(angle) * 193.0)
        _tree(p, rng.randf_range(0.7, 1.35))
    _mesh_box("HarborPier", Vector3(-174, 0.45, 152), Vector3(34, 0.55, 8), Color(0.38, 0.29, 0.2), true)
    for i in range(5):
        _mesh_box("PierPost", Vector3(-188 + float(i) * 7, 1.0, 152), Vector3(0.7, 2.0, 0.7), Color(0.24, 0.19, 0.14), true)
    _world_label("PORT SAN VERO", Vector3(-170, 5, 140), 24)
    _make_building(Vector3(-150, 0, -150), Vector3(20, 13, 17), Color(0.42, 0.45, 0.48), "MINE STATION", 1)
    _world_label("СТАРАЯ ШАХТА • ВХОД ЗАКРЫТ", Vector3(-150, 15, -160), 18)

func _tree(pos: Vector3, scale_value: float) -> void:
    var trunk_color := Color(0.25, 0.15, 0.09).lightened(rng.randf_range(0.0, 0.12))
    _mesh_cylinder("TreeTrunk", pos + Vector3(0, 1.0 * scale_value, 0), 0.28 * scale_value, 2.0 * scale_value, trunk_color, true)

    # Layered foliage replaces the old two-sphere lollipop silhouette.
    # Overlapping crowns create a fuller canopy with a varied natural outline.
    var leaf_base := Color(0.13, 0.30, 0.15).lightened(rng.randf_range(0.0, 0.16))
    var leaf_high := leaf_base.lightened(0.16)
    _mesh_sphere("TreeCrown", pos + Vector3(0, 2.65 * scale_value, 0), 1.32 * scale_value, leaf_base, false)
    _mesh_sphere("TreeCrownTop", pos + Vector3(0.12 * scale_value, 3.45 * scale_value, 0.04), 0.92 * scale_value, leaf_high, false)
    _mesh_sphere("TreeCrownLeft", pos + Vector3(-0.78 * scale_value, 2.75 * scale_value, 0.08), 0.82 * scale_value, leaf_base.darkened(0.06), false)
    _mesh_sphere("TreeCrownRight", pos + Vector3(0.76 * scale_value, 2.72 * scale_value, -0.06), 0.86 * scale_value, leaf_high.darkened(0.08), false)
    _mesh_sphere("TreeCrownBack", pos + Vector3(0.0, 2.55 * scale_value, 0.62 * scale_value), 0.78 * scale_value, leaf_base, false)

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    # Start on the open boulevard intersection, not inside the residential block.
    player.position = Vector3(0.0, 1.15, 13.0)
    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.36
    capsule.height = 2.2
    collision.shape = capsule
    player.add_child(collision)
    player.floor_snap_length = 0.28
    player.floor_max_angle = deg_to_rad(48.0)
    player.safe_margin = 0.035
    player_visual = Node3D.new()
    player_visual.name = "HeroVisual"
    player_visual.position.y = -1.1
    player.add_child(player_visual)
    shirt_material = StandardMaterial3D.new()
    shirt_material.albedo_color = Color(0.17, 0.38, 0.65)
    shirt_material.roughness = 0.72
    var limbs := _build_humanoid_model(
        player_visual,
        shirt_material.albedo_color,
        Color(0.78, 0.57, 0.43),
        Color(0.075, 0.055, 0.045),
        Color(0.10, 0.13, 0.19),
        true,
        shirt_material,
        "res://assets/characters/male-a.glb"
    )
    player_external_model = player_visual.get_meta("external_character", null) as Node3D
    left_arm = limbs[0]
    right_arm = limbs[1]
    left_leg = limbs[2]
    right_leg = limbs[3]
    add_child(player)
    camera_pivot = Node3D.new()
    camera_pivot.position = player.position + Vector3(0.0, 0.96, 0.0)
    add_child(camera_pivot)
    camera = Camera3D.new()
    camera.position = Vector3.ZERO
    camera.fov = 78.0
    camera.near = 0.05
    camera.current = true
    camera_pivot.add_child(camera)
    camera_ray = null
    camera_pivot.rotation_degrees.x = camera_pitch
    _build_first_person_hands()
    _replace_player_character_asset(hero_name)

func _build_humanoid_model(
    parent: Node3D,
    shirt_color: Color,
    skin_color: Color,
    hair_color: Color,
    pants_color: Color,
    add_backpack: bool = false,
    shared_shirt_material: StandardMaterial3D = null,
    character_asset_path: String = "",
    style_variant: int = 0
) -> Array[Node3D]:
    # Clean stylized proportions: a readable torso, separate limbs and a
    # compact head silhouette. Every joint is a pivot for the walk cycle.
    var root := Node3D.new()
    root.name = "StylizedHero"
    parent.add_child(root)

    # Original Nico/Sunny preview rigs are explicitly opted in by the roster.
    # Other non-player previews must use their real imported character assets.
    if parent != player_visual and not parent.has_meta("build_original_preview"):
        var preview_asset := character_asset_path
        if preview_asset.is_empty():
            preview_asset = "res://assets/characters/anime_npcs/miku_nakano.glb"
        var imported_character := _instantiate_character_asset(preview_asset, root, 2.2)
        if is_instance_valid(imported_character):
            imported_character.name = "ImportedAnimeCharacter"
            parent.set_meta("external_character", imported_character)
            return [root, root, root, root]
        push_error("Required anime preview model could not be loaded: " + preview_asset)
        return [root, root, root, root]

    var shirt_mat := shared_shirt_material
    if shirt_mat == null:
        shirt_mat = StandardMaterial3D.new()
        shirt_mat.albedo_color = shirt_color
    shirt_mat.roughness = 0.82
    var local_skin_material := StandardMaterial3D.new()
    local_skin_material.albedo_color = skin_color
    local_skin_material.roughness = 0.9
    var local_pants_material := StandardMaterial3D.new()
    local_pants_material.albedo_color = pants_color
    local_pants_material.roughness = 0.92
    var local_hair_material := StandardMaterial3D.new()
    local_hair_material.albedo_color = hair_color
    local_hair_material.roughness = 0.95
    if parent == player_visual:
        skin_material = local_skin_material
        pants_material = local_pants_material
        hair_material = local_hair_material
    var skin_mat := local_skin_material
    var pants_mat := local_pants_material
    var hair_mat := local_hair_material

    # Jacket / hoodie torso with a small collar and front seam.
    var torso := _capsule_visual(root, Vector3(0.0, 1.34, 0.0), 0.315, 0.94, shirt_color)
    torso.scale = Vector3(1.0, 1.0, 0.86)
    torso.material_override = shirt_mat
    var waist := _capsule_visual(root, Vector3(0.0, 0.91, 0.0), 0.235, 0.36, pants_color)
    waist.material_override = pants_mat
    var neck := _capsule_visual(root, Vector3(0.0, 1.82, 0.0), 0.105, 0.22, skin_color)
    neck.material_override = skin_mat
    var collar := _capsule_visual(root, Vector3(0.0, 1.73, -0.015), 0.14, 0.18, shirt_color.darkened(0.18))
    collar.scale = Vector3(1.0, 0.52, 0.92)
    _add_box_visual(root, Vector3(0.0, 1.30, -0.274), Vector3(0.035, 0.48, 0.025), shirt_color.darkened(0.22))
    _add_box_visual(root, Vector3(0.0, 0.94, -0.22), Vector3(0.43, 0.055, 0.035), Color(0.08, 0.09, 0.10))
    # Layered school/casual outfit details, kept rounded rather than box-body shapes.
    var lapel_left := _capsule_visual(root, Vector3(-0.105, 1.60, -0.235), 0.045, 0.32, Color(0.92, 0.91, 0.84))
    var lapel_right := _capsule_visual(root, Vector3(0.105, 1.60, -0.235), 0.045, 0.32, Color(0.92, 0.91, 0.84))
    lapel_left.rotation.z = -0.28
    lapel_right.rotation.z = 0.28
    var tie_colors: Array[Color] = [Color(0.78,0.20,0.28), Color(0.16,0.40,0.72), Color(0.88,0.66,0.18), Color(0.35,0.62,0.48)]
    var tie_color: Color = tie_colors[posmod(style_variant, 4)]
    var tie := _capsule_visual(root, Vector3(0.0, 1.43, -0.285), 0.035, 0.36, tie_color)
    tie.scale = Vector3(0.72, 1.0, 0.58)
    for button_y in [1.48, 1.34, 1.20]:
        _mesh_sphere_child(root, Vector3(0.0, button_y, -0.292), 0.018, Color(0.92,0.84,0.62))

    # Anime face: oversized eyes with irises, highlights and separate lashes.
    var head := _mesh_sphere_node(root, Vector3(0.0, 2.04, 0.0), 0.255, skin_color)
    head.scale = Vector3(0.94, 1.08, 0.86)
    var hair_cap := _mesh_sphere_node(root, Vector3(0.0, 2.205, 0.025), 0.265, hair_color)
    hair_cap.name = "HairCap"
    hair_cap.scale = Vector3(1.04, 0.68, 1.02)
    hair_cap.material_override = hair_mat
    var fringe := _mesh_sphere_node(root, Vector3(0.0, 2.115, -0.185), 0.155, hair_color)
    fringe.name = "HairFringe"
    fringe.scale = Vector3(1.22, 0.46, 0.58)
    fringe.material_override = hair_mat
    if parent == player_visual:
        hero_hair_cap = hair_cap
        hero_fringe = fringe
    # Three tapered-looking locks create a recognisable anime fringe silhouette.
    for lock_i in range(3):
        var strand_x := (float(lock_i) - 1.0) * 0.105
        var strand := _mesh_sphere_node(root, Vector3(strand_x, 2.105 + (0.025 if lock_i == 1 else 0.0), -0.235), 0.078, hair_color)
        strand.scale = Vector3(0.54, 1.55, 0.48)
        strand.rotation.z = -strand_x * 1.7
        strand.material_override = hair_mat
    for side in [-1.0, 1.0]:
        var lock := _mesh_sphere_node(root, Vector3(side * 0.19, 2.045, -0.025), 0.092, hair_color)
        lock.name = "HairLockLeft" if side < 0.0 else "HairLockRight"
        lock.scale = Vector3(0.72, 1.42, 0.82)
        lock.material_override = hair_mat
        if parent == player_visual:
            if side < 0.0:
                hero_hair_left = lock
            else:
                hero_hair_right = lock
    # Distinct back-hair silhouettes: twin tails, ponytail, bob and long hair.
    var tail_a := _mesh_sphere_node(root, Vector3(-0.19, 1.91, 0.17), 0.115, hair_color)
    var tail_b := _mesh_sphere_node(root, Vector3(0.19, 1.91, 0.17), 0.115, hair_color)
    tail_a.scale = Vector3(0.72, 1.85, 0.72)
    tail_b.scale = Vector3(0.72, 1.85, 0.72)
    if style_variant % 4 == 1:
        tail_a.position = Vector3(0.0, 1.78, 0.25)
        tail_a.scale = Vector3(0.95, 2.1, 0.9)
        tail_b.visible = false
    elif style_variant % 4 == 2:
        tail_a.position.x = -0.29
        tail_b.position.x = 0.29
        tail_a.scale = Vector3(0.68, 2.25, 0.68)
        tail_b.scale = Vector3(0.68, 2.25, 0.68)
    elif style_variant % 4 == 3:
        tail_a.scale = Vector3(0.75, 1.05, 0.72)
        tail_b.scale = Vector3(0.75, 1.05, 0.72)
    var eye_colors := [Color(0.16,0.42,0.82), Color(0.28,0.68,0.56), Color(0.62,0.30,0.72), Color(0.18,0.62,0.76), Color(0.76,0.39,0.27), Color(0.32,0.35,0.68)]
    var iris_color: Color = eye_colors[posmod(style_variant, eye_colors.size())]
    for eye_x in [-0.09, 0.09]:
        _mesh_sphere_child(root, Vector3(eye_x, 2.045, -0.213), 0.046, Color(0.98, 0.97, 0.91))
        _mesh_sphere_child(root, Vector3(eye_x, 2.044, -0.248), 0.031, iris_color)
        _mesh_sphere_child(root, Vector3(eye_x, 2.043, -0.271), 0.016, Color(0.035, 0.045, 0.075))
        _mesh_sphere_child(root, Vector3(eye_x - 0.009, 2.058, -0.284), 0.009, Color(1.0, 1.0, 1.0))
        var lash := _capsule_visual(root, Vector3(eye_x, 2.094, -0.222), 0.012, 0.10, hair_color)
        lash.rotation.z = -signf(eye_x) * 0.10
    _mesh_sphere_child(root, Vector3(0.0, 1.995, -0.236), 0.018, skin_color.darkened(0.06))
    _add_box_visual(root, Vector3(0.0, 1.955, -0.232), Vector3(0.055, 0.012, 0.014), Color(0.48, 0.20, 0.25))

    if add_backpack:
        _add_box_visual(root, Vector3(0.0, 1.30, 0.30), Vector3(0.46, 0.62, 0.24), Color(0.075, 0.12, 0.16))
        _add_box_visual(root, Vector3(0.0, 1.30, 0.435), Vector3(0.30, 0.26, 0.035), Color(0.13, 0.21, 0.24))

    # Shoulder pivots and two-part arms.
    var arm_pivots: Array[Node3D] = []
    for side in [-1.0, 1.0]:
        var shoulder := Node3D.new()
        shoulder.position = Vector3(side * 0.37, 1.59, 0.0)
        root.add_child(shoulder)
        var upper := _capsule_visual(shoulder, Vector3(0.0, -0.17, 0.0), 0.12, 0.47, shirt_color)
        upper.material_override = shirt_mat
        var elbow := Node3D.new()
        elbow.position = Vector3(0.0, -0.37, 0.0)
        shoulder.add_child(elbow)
        var forearm := _capsule_visual(elbow, Vector3(0.0, -0.15, 0.0), 0.087, 0.35, skin_color)
        forearm.material_override = skin_mat
        _mesh_sphere_child(elbow, Vector3(0.0, -0.335, -0.012), 0.075, skin_color)
        # Small articulated fingers make the hands readable at normal gameplay distance.
        for finger_i in range(3):
            var finger := _capsule_visual(elbow, Vector3((float(finger_i) - 1.0) * 0.038, -0.405, -0.055), 0.018, 0.105, skin_color)
            finger.rotation.x = 0.18
        arm_pivots.append(shoulder)

    # Legs have independent hip pivots and grounded shoes.
    var leg_pivots: Array[Node3D] = []
    for side in [-1.0, 1.0]:
        var hip := Node3D.new()
        hip.position = Vector3(side * 0.155, 0.91, 0.0)
        root.add_child(hip)
        var thigh := _capsule_visual(hip, Vector3(0.0, -0.17, 0.0), 0.132, 0.48, pants_color)
        thigh.material_override = pants_mat
        var knee := Node3D.new()
        knee.position = Vector3(0.0, -0.36, 0.0)
        hip.add_child(knee)
        var shin := _capsule_visual(knee, Vector3(0.0, -0.16, 0.0), 0.102, 0.43, pants_color)
        shin.material_override = pants_mat
        _add_box_visual(knee, Vector3(0.0, -0.405, -0.09), Vector3(0.29, 0.16, 0.42), Color(0.075, 0.09, 0.11))
        _add_box_visual(knee, Vector3(0.0, -0.315, -0.105), Vector3(0.27, 0.035, 0.28), Color(0.82, 0.82, 0.76))
        leg_pivots.append(hip)

    parent.set_meta("external_character", null)
    return [arm_pivots[0], arm_pivots[1], leg_pivots[0], leg_pivots[1]]


func _get_model_bounds(root: Node3D) -> AABB:
    var result := AABB()
    var has_bounds := false
    var mesh_nodes := root.find_children("*", "MeshInstance3D", true, false)
    for child in mesh_nodes:
        var mesh_node := child as MeshInstance3D
        if mesh_node == null or mesh_node.mesh == null:
            continue
        # Compose local transforms from the mesh back to root. This also works
        # while a preview/NPC is being assembled outside the active scene tree.
        var relative_transform := Transform3D.IDENTITY
        var cursor: Node3D = mesh_node
        while cursor != root:
            relative_transform = cursor.transform * relative_transform
            var next_node := cursor.get_parent() as Node3D
            if next_node == null:
                break
            cursor = next_node
        var local_bounds: AABB = mesh_node.get_aabb()
        var mesh_bounds := AABB()
        var first_corner := true
        for corner_index in range(8):
            var corner := local_bounds.position
            if (corner_index & 1) != 0:
                corner.x += local_bounds.size.x
            if (corner_index & 2) != 0:
                corner.y += local_bounds.size.y
            if (corner_index & 4) != 0:
                corner.z += local_bounds.size.z
            var transformed_corner: Vector3 = relative_transform * corner
            if first_corner:
                mesh_bounds = AABB(transformed_corner, Vector3.ZERO)
                first_corner = false
            else:
                mesh_bounds = mesh_bounds.expand(transformed_corner)
        if first_corner:
            continue
        if has_bounds:
            result = result.merge(mesh_bounds)
        else:
            result = mesh_bounds
            has_bounds = true
    return result

func _instantiate_asset(path: String, parent: Node3D, target_size: Vector3, bottom_y: float) -> Node3D:
    if not ResourceLoader.exists(path):
        return null
    var packed := load(path) as PackedScene
    if packed == null:
        return null
    var instance := packed.instantiate() as Node3D
    if instance == null:
        return null
    parent.add_child(instance)
    instance.position = Vector3.ZERO
    instance.scale = Vector3.ONE
    var bounds := _get_model_bounds(instance)
    if bounds.size.x <= 0.001 or bounds.size.y <= 0.001 or bounds.size.z <= 0.001:
        instance.queue_free()
        return null

    # Keep imported proportions intact. Independent X/Y/Z scaling made cars
    # look squashed and buildings look stretched when their random plot sizes
    # differed from the source model's proportions.
    var fit_x: float = target_size.x / bounds.size.x
    var fit_y: float = target_size.y / bounds.size.y
    var fit_z: float = target_size.z / bounds.size.z
    var uniform_scale: float = minf(fit_x, minf(fit_y, fit_z))
    instance.scale = Vector3.ONE * uniform_scale

    # Center the actual model footprint and align its lowest point to bottom_y.
    instance.position = Vector3(
        -(bounds.position.x + bounds.size.x * 0.5) * uniform_scale,
        bottom_y - bounds.position.y * uniform_scale,
        -(bounds.position.z + bounds.size.z * 0.5) * uniform_scale
    )
    return instance

func _instantiate_character_asset(path: String, parent: Node3D, target_height: float) -> Node3D:
    if not ResourceLoader.exists(path):
        return null
    var packed := load(path) as PackedScene
    if packed == null:
        return null
    var instance := packed.instantiate() as Node3D
    if instance == null:
        return null
    parent.add_child(instance)
    instance.position = Vector3.ZERO
    instance.scale = Vector3.ONE
    var bounds := _get_model_bounds(instance)
    if bounds.size.y <= 0.001:
        instance.queue_free()
        return null
    var factor: float = target_height / bounds.size.y
    instance.scale = Vector3.ONE * factor
    instance.position = Vector3(
        -bounds.position.x * factor,
        -bounds.position.y * factor,
        -bounds.position.z * factor
    )
    return instance

func _get_external_animation_players(root: Node3D) -> Array:
    if root.has_meta("cached_animation_players"):
        return root.get_meta("cached_animation_players")
    var players: Array = root.find_children("*", "AnimationPlayer", true, false)
    root.set_meta("cached_animation_players", players)
    return players


func _play_external_character_clip(root: Node3D, keywords: Array[String]) -> bool:
    if not is_instance_valid(root):
        return false
    var played := false
    for child in _get_external_animation_players(root):
        if not is_instance_valid(child):
            continue
        var animation_player := child as AnimationPlayer
        if animation_player == null:
            continue
        var chosen := ""
        var best_score := 0
        for animation_name in animation_player.get_animation_list():
            var lowered := String(animation_name).to_lower()
            var score := 0
            for keyword in keywords:
                if lowered.contains(keyword):
                    score += 1
            if score > best_score:
                best_score = score
                chosen = String(animation_name)
        if not chosen.is_empty():
            if animation_player.current_animation != chosen or not animation_player.is_playing():
                animation_player.play(chosen)
            played = true
    return played


func _set_external_character_animation(root: Node3D, walking: bool, vertical_speed: float = 0.0, sprinting: bool = false) -> void:
    if not is_instance_valid(root):
        return
    var keywords: Array[String] = ["idle", "stand"]
    if vertical_speed > 1.0:
        keywords = ["jump", "takeoff", "take_off"]
    elif vertical_speed < -1.0:
        keywords = ["fall", "air"]
    elif sprinting:
        keywords = ["sprint", "run"]
    elif walking:
        keywords = ["walk", "jog"]
    if not _play_external_character_clip(root, keywords):
        var state := "walk" if walking else "idle"
        if sprinting:
            state = "run"
        elif vertical_speed > 1.0:
            state = "jump"
        elif vertical_speed < -1.0:
            state = "fall"
        _apply_procedural_character_pose(root, state, float(Time.get_ticks_msec()) / 1000.0)


func _animate_external_character_state(root: Node3D, state: String, phase: float) -> void:
    if not is_instance_valid(root):
        return
    var keyword_sets := {
        "idle": ["idle", "stand"],
        "walk": ["walk", "jog"],
        "run": ["run", "sprint"],
        "wave": ["wave", "greet", "hello"],
        "talk": ["talk", "chat", "gesture"],
        "phone": ["phone", "call", "look"],
        "stretch": ["stretch", "yawn"],
        "cheer": ["cheer", "celebrate", "victory"],
        "dance": ["dance", "groove"],
        "sit": ["sit", "sitting"],
        "look": ["look", "turn"],
        "read": ["read", "book"],
        "shrug": ["shrug"],
        "clap": ["clap", "applause"],
        "yawn": ["yawn"],
        "point": ["point", "indicate"]
    }
    var keywords: Array[String] = []
    var selected_keywords: Array = keyword_sets.get(state, ["idle", "stand"])
    for keyword in selected_keywords:
        keywords.append(String(keyword))
    if _play_external_character_clip(root, keywords):
        return
    _apply_procedural_character_pose(root, state, phase)


func _align_rig_bone_segment(skeleton: Skeleton3D, bone_index: int, target_direction: Vector3) -> bool:
    var child_index := -1
    for candidate in range(skeleton.get_bone_count()):
        if skeleton.get_bone_parent(candidate) == bone_index:
            child_index = candidate
            break
    if child_index < 0:
        return false
    var bone_rest: Transform3D = skeleton.get_bone_global_rest(bone_index)
    var child_rest: Transform3D = skeleton.get_bone_global_rest(child_index)
    var rest_direction: Vector3 = bone_rest.affine_inverse() * child_rest.origin
    var desired_local: Vector3 = bone_rest.basis.inverse() * target_direction
    if rest_direction.length_squared() < 0.0001 or desired_local.length_squared() < 0.0001:
        return false
    skeleton.set_bone_pose_rotation(bone_index, Quaternion(rest_direction.normalized(), desired_local.normalized()))
    return true


func _apply_procedural_character_pose(root: Node3D, state: String, phase: float) -> void:
    var skeletons: Array = []
    if root.has_meta("cached_skeletons"):
        skeletons = root.get_meta("cached_skeletons")
    else:
        skeletons = root.find_children("*", "Skeleton3D", true, false)
        root.set_meta("cached_skeletons", skeletons)
    if skeletons.is_empty():
        if not root.has_meta("animation_base_position"):
            root.set_meta("animation_base_position", root.position)
            root.set_meta("animation_base_rotation", root.rotation)
        var base_position: Vector3 = root.get_meta("animation_base_position")
        var base_rotation: Vector3 = root.get_meta("animation_base_rotation")
        root.position = base_position
        root.rotation = base_rotation
        if state == "walk" or state == "run":
            root.position.y += absf(sin(phase * (2.0 if state == "run" else 1.4))) * 0.035
        elif state == "dance":
            root.rotation.z += sin(phase * 2.0) * 0.08
            root.rotation.y += sin(phase) * 0.10
        elif state == "wave" or state == "talk" or state == "cheer":
            root.rotation.z += sin(phase * 2.5) * 0.045
        else:
            root.position.y += sin(phase * 1.6) * 0.008
    if not root.has_meta("procedural_pose_logged"):
        root.set_meta("procedural_pose_logged", true)
        var rig_summary := PackedStringArray()
        for rig in skeletons:
            if is_instance_valid(rig):
                var rig_skeleton := rig as Skeleton3D
                if rig_skeleton != null:
                    var bone_names := PackedStringArray()
                    for bone_index in range(rig_skeleton.get_bone_count()):
                        bone_names.append(rig_skeleton.get_bone_name(bone_index))
                    rig_summary.append("%s: %s" % [rig_skeleton.name, ", ".join(bone_names)])
        print("[ANIME_POSE] Procedural rig pose active for ", root.name, " (", " | ".join(rig_summary), ").")
    for skeleton_node in skeletons:
        if not is_instance_valid(skeleton_node):
            continue
        var skeleton := skeleton_node as Skeleton3D
        if skeleton == null:
            continue
        skeleton.reset_bone_poses()
        for bone_index in range(skeleton.get_bone_count()):
            var bone_name := skeleton.get_bone_name(bone_index).to_lower()
            var is_left := bone_name.contains("left") or bone_name.contains("_l_") or bone_name.ends_with("_l") or bone_name.ends_with(".l")
            var side := 1.0 if is_left else -1.0
            var angle := 0.0
            var axis := Vector3.RIGHT
            if bone_name.contains("head") or bone_name.contains("neck"):
                axis = Vector3.UP
                if state == "phone" or state == "read":
                    axis = Vector3.RIGHT
                    angle = 0.22
                elif state == "wave" or state == "talk" or state == "look":
                    angle = sin(phase * 0.7) * 0.12
                else:
                    angle = sin(phase * 0.45) * 0.10
            elif bone_name.contains("spine") or bone_name.contains("chest"):
                axis = Vector3.FORWARD
                if state == "dance":
                    angle = sin(phase * 2.0) * 0.20
                elif state == "sit":
                    angle = -0.18
                else:
                    angle = sin(phase * 1.4) * 0.035
            elif bone_name.contains("upperarm"):
                if state == "idle" or state == "look":
                    var target_arm := Vector3(-0.28 if is_left else 0.28, -0.94, -0.03)
                    target_arm.x += sin(phase * 0.8 + side) * 0.025
                    if _align_rig_bone_segment(skeleton, bone_index, target_arm):
                        continue
                axis = Vector3.FORWARD
                var down_angle := -0.92 if is_left else 0.92

                if state == "wave" and is_left:
                    angle = down_angle - 1.05 + sin(phase * 5.0) * 0.24
                elif state == "cheer":
                    angle = down_angle * 0.15 - 1.65
                elif state == "stretch" or state == "yawn":
                    angle = down_angle * 0.15 - 1.25
                elif state == "shrug":
                    angle = down_angle * 0.55 - 0.35
                elif state == "clap":
                    angle = down_angle * 0.55 - 0.45 + sin(phase * 7.0) * 0.12
                elif state == "read":
                    angle = down_angle * 0.65 - 0.25
                elif state == "point" and is_left:
                    angle = -1.05
                elif state == "dance":
                    angle = down_angle * 0.55 + sin(phase * 2.0 + side) * 0.55
                elif state == "talk":
                    angle = down_angle * 0.75 + sin(phase * 3.0 + side) * 0.22
                elif state == "phone" and not is_left:
                    angle = 0.25
                elif state == "walk" or state == "run":
                    angle = down_angle + sin(phase * (1.7 if state == "run" else 1.0) + side * PI) * (0.30 if state == "run" else 0.18)
                else:
                    angle = down_angle + sin(phase * 1.2 + side) * 0.035
            elif bone_name.contains("lowerarm") or bone_name.contains("forearm"):
                if state == "idle" or state == "look":
                    var target_forearm := Vector3(-0.12 if is_left else 0.12, -0.72, -0.16)
                    if _align_rig_bone_segment(skeleton, bone_index, target_forearm):
                        continue
                axis = Vector3.FORWARD
                angle = 0.12 if is_left else -0.12
                if state == "wave" and is_left:
                    angle = -0.32 + sin(phase * 5.0) * 0.16
                elif state == "phone" and not is_left:
                    angle = -0.85
                elif state == "clap" or state == "talk":
                    angle = -0.28
            elif bone_name.contains("arm"):
                axis = Vector3.FORWARD
                angle = -0.12 if is_left else 0.12
            elif bone_name.contains("leg") or bone_name.contains("thigh") or bone_name.contains("calf"):
                axis = Vector3.RIGHT
                if state == "sit":
                    angle = -1.0 if bone_name.contains("thigh") else 1.1
                elif state == "walk" or state == "run":
                    angle = sin(phase * (1.7 if state == "run" else 1.0) + side * PI) * (0.78 if state == "run" else 0.48)
                elif state == "dance":
                    angle = sin(phase * 2.0 + side) * 0.22
            if absf(angle) > 0.001:
                skeleton.set_bone_pose_rotation(bone_index, Quaternion(axis, angle))

func _mesh_sphere_node(parent: Node3D, pos: Vector3, radius: float, tint: Color) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    mesh.radial_segments = 16
    mesh.rings = 10
    node.mesh = mesh
    node.position = pos
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = 0.88
    node.material_override = material
    parent.add_child(node)
    return node

func _build_vehicles() -> void:
    # Vehicles are lined up separately from the NPCs for easy inspection.
    var specs := [
        [Vector3(-24, 0.0, -23), Color(0.72, 0.15, 0.12), "Sedan", "sedan"],
        [Vector3(-12, 0.0, -23), Color(0.12, 0.35, 0.65), "Hatchback", "hatchback"],
        [Vector3(0, 0.0, -23), Color(0.75, 0.62, 0.18), "Pickup", "truck"],
        [Vector3(12, 0.0, -23), Color(0.22, 0.42, 0.25), "Jeep", "suv"],
        [Vector3(24, 0.0, -23), Color(0.68, 0.68, 0.65), "Van", "van"]
    ]
    for spec in specs:
        var paint: Color = spec[1]
        var vehicle := CharacterBody3D.new()
        vehicle.name = str(spec[2])
        vehicle.position = spec[0]
        var body_shape := CollisionShape3D.new()
        var box_shape := BoxShape3D.new()
        box_shape.size = Vector3(2.05, 1.12, 4.25)
        body_shape.shape = box_shape
        body_shape.position.y = 0.56
        vehicle.add_child(body_shape)
        var vehicle_asset_path: String = "res://assets/vehicles/%s.glb" % str(spec[3])
        var imported_vehicle := _instantiate_asset(vehicle_asset_path, vehicle, Vector3(2.12, 1.55, 4.38), 0.0)

        if imported_vehicle == null:
            # Fallback model is retained for local runs without downloaded assets.
            # Main body, hood, rear deck and a distinct raised passenger cabin.
            _add_box_visual(vehicle, Vector3(0.0, 0.54, 0.0), Vector3(1.98, 0.62, 4.22), paint)
            _add_box_visual(vehicle, Vector3(0.0, 0.84, -1.43), Vector3(1.90, 0.20, 1.20), paint.lightened(0.035))
            _add_box_visual(vehicle, Vector3(0.0, 0.83, 1.52), Vector3(1.88, 0.22, 0.78), paint.darkened(0.025))
            _add_box_visual(vehicle, Vector3(0.0, 1.18, -0.15), Vector3(1.60, 0.66, 2.12), paint.darkened(0.06))
            _add_box_visual(vehicle, Vector3(0.0, 1.53, -0.12), Vector3(1.48, 0.12, 1.42), paint.lightened(0.045))
    
            # Glass surfaces, divided side windows and windshield trim.
            var glass := Color(0.055, 0.13, 0.17)
            _add_box_visual(vehicle, Vector3(0.0, 1.20, -1.245), Vector3(1.34, 0.43, 0.055), glass)
            _add_box_visual(vehicle, Vector3(0.0, 1.20, 0.945), Vector3(1.32, 0.42, 0.055), glass)
            for side in [-1.0, 1.0]:
                _add_box_visual(vehicle, Vector3(side * 0.815, 1.20, -0.62), Vector3(0.045, 0.42, 0.78), glass)
                _add_box_visual(vehicle, Vector3(side * 0.815, 1.20, 0.35), Vector3(0.045, 0.42, 0.72), glass)
                _add_box_visual(vehicle, Vector3(side * 0.84, 0.86, -0.05), Vector3(0.035, 0.42, 1.42), paint.darkened(0.20))
                _add_box_visual(vehicle, Vector3(side * 0.92, 1.12, -0.72), Vector3(0.20, 0.10, 0.25), paint.darkened(0.12))
    
            # Four detailed wheels with rubber, hubs and small metallic centres.
            for side in [-1.0, 1.0]:
                for z in [-1.30, 1.28]:
                    var wheel := MeshInstance3D.new()
                    var wheel_mesh := CylinderMesh.new()
                    wheel_mesh.top_radius = 0.37
                    wheel_mesh.bottom_radius = 0.37
                    wheel_mesh.height = 0.24
                    wheel_mesh.radial_segments = 20
                    wheel.mesh = wheel_mesh
                    wheel.position = Vector3(side * 0.99, 0.37, z)
                    wheel.rotation_degrees.z = 90.0
                    var wheel_mat := StandardMaterial3D.new()
                    wheel_mat.albedo_color = Color(0.025, 0.03, 0.035)
                    wheel_mat.roughness = 0.98
                    wheel.material_override = wheel_mat
                    vehicle.add_child(wheel)
                    var hub := MeshInstance3D.new()
                    var hub_mesh := CylinderMesh.new()
                    hub_mesh.top_radius = 0.19
                    hub_mesh.bottom_radius = 0.19
                    hub_mesh.height = 0.035
                    hub_mesh.radial_segments = 16
                    hub.mesh = hub_mesh
                    hub.position = Vector3(side * 1.125, 0.37, z)
                    hub.rotation_degrees.z = 90.0
                    var hub_mat := StandardMaterial3D.new()
                    hub_mat.albedo_color = Color(0.48, 0.51, 0.53)
                    hub_mat.metallic = 0.72
                    hub_mat.roughness = 0.36
                    hub.material_override = hub_mat
                    vehicle.add_child(hub)
    
            # Front and rear identity details.
            _add_box_visual(vehicle, Vector3(0.0, 0.40, -2.13), Vector3(1.82, 0.18, 0.16), Color(0.16, 0.18, 0.19))
            _add_box_visual(vehicle, Vector3(0.0, 0.40, 2.13), Vector3(1.82, 0.18, 0.16), Color(0.16, 0.18, 0.19))
            _add_box_visual(vehicle, Vector3(0.0, 0.59, -2.13), Vector3(0.58, 0.20, 0.035), Color(0.08, 0.09, 0.10))
            for side in [-1.0, 1.0]:
                _add_box_visual(vehicle, Vector3(side * 0.67, 0.72, -2.14), Vector3(0.38, 0.18, 0.05), Color(0.96, 0.82, 0.54))
                _add_box_visual(vehicle, Vector3(side * 0.67, 0.72, 2.14), Vector3(0.38, 0.18, 0.05), Color(0.68, 0.055, 0.035))
                _add_box_visual(vehicle, Vector3(side * 0.48, 0.48, -2.145), Vector3(0.16, 0.055, 0.035), Color(0.7, 0.72, 0.72))
            add_child(vehicle)
        vehicle_list.append(vehicle)

func _build_npcs() -> void:
    # Five distinct real anime models are mandatory: Miku plus four verified CC0 VRoid samples.
    var character_names := {
        "miku_nakano.glb": "Miku",
        "darkness_shibu.glb": "Shibu",
        "vivi.glb": "Vivi",
        "vita.glb": "Vita",
        "victoria_rubin.glb": "Victoria"
    }
    var character_paths: Array[String] = []
    var character_dir := DirAccess.open("res://assets/characters/anime_npcs")
    if character_dir != null:
        for file_name in character_dir.get_files():
            var normalized_name := file_name.to_lower()
            if character_names.has(normalized_name):
                character_paths.append("res://assets/characters/anime_npcs/" + file_name)
    character_paths.sort()

    var guaranteed_miku := "res://assets/characters/anime_npcs/miku_nakano.glb"
    if not ResourceLoader.exists(guaranteed_miku):
        push_error("Required anime NPC model is missing: " + guaranteed_miku)
        return
    if not character_paths.has(guaranteed_miku):
        character_paths.append(guaranteed_miku)

    # Keep background characters in separate districts, not in a test crowd.
    # These are deliberately far apart and use different approach directions.
    var spawn_positions: Array[Vector3] = [
        Vector3(-48.0, 1.0, -42.0),
        Vector3(-34.0, 1.0, 43.0),
        Vector3(0.0, 1.0, -49.0),
        Vector3(35.0, 1.0, 41.0),
        Vector3(49.0, 1.0, -34.0)
    ]
    # One NPC per distinct bundled model. Never fill missing slots with recolors or clones.
    assert(character_paths.size() == spawn_positions.size(), "Expected five distinct bundled anime models; found %d" % character_paths.size())
    var target_count := spawn_positions.size()
    for i in range(target_count):
        var character_path := character_paths[i]
        var file_name := character_path.get_file().to_lower()
        var npc := CharacterBody3D.new()
        npc.name = String(character_names.get(file_name, "Anime NPC %02d" % (i + 1)))
        npc.position = spawn_positions[i]

        var shape_node := CollisionShape3D.new()
        var shape := CapsuleShape3D.new()
        shape.radius = 0.32
        shape.height = 1.7
        shape_node.shape = shape
        npc.add_child(shape_node)

        var external_character := _instantiate_character_asset(character_path, npc, 2.2)
        if not is_instance_valid(external_character):
            npc.queue_free()
            push_error("Failed to instantiate required anime NPC model: " + character_path)
            continue

        external_character.name = "AnimeNPCModel"
        npc.set_meta("limbs", [])
        npc.set_meta("external_character", external_character)
        npc.set_meta("walk_phase", float(i) * 0.71)
        npc.set_meta("anim_phase", rng.randf_range(0.0, TAU))
        npc.set_meta("anim_state", "idle")
        npc.set_meta("anim_timer", rng.randf_range(1.0, 4.0))
        npc.set_meta("walk_target", npc.position)
        npc.rotation.y = rng.randf_range(-PI, PI)
        add_child(npc)
        npcs.append(npc)

    assert(npcs.size() == target_count, "Not all required anime models instantiated: %d/%d" % [npcs.size(), target_count])
    print("[ANIME_NPCS] Spawned ", npcs.size(), " unique anime-model NPCs from bundled, hash-verified assets.")


func _apply_anime_variant_tint(root: Node3D, variant_index: int) -> void:
    var palette: Array[Color] = [
        Color(1.0, 0.92, 0.96), Color(0.90, 0.96, 1.0),
        Color(1.0, 0.96, 0.86), Color(0.93, 1.0, 0.91),
        Color(0.96, 0.91, 1.0), Color(1.0, 0.90, 0.90),
        Color(0.90, 1.0, 0.98), Color(1.0, 0.98, 0.88),
        Color(0.94, 0.94, 1.0)
    ]
    var tint := palette[(variant_index - 1) % palette.size()]
    var meshes := root.find_children("*", "MeshInstance3D", true, false)
    for mesh_node in meshes:
        var mesh_instance := mesh_node as MeshInstance3D
        if mesh_instance == null or mesh_instance.mesh == null:
            continue
        for surface_index in range(mesh_instance.mesh.get_surface_count()):
            var source_material := mesh_instance.get_active_material(surface_index)
            if source_material is StandardMaterial3D:
                var material := (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
                material.albedo_color = material.albedo_color * tint
                mesh_instance.set_surface_override_material(surface_index, material)

func _update_npcs(delta: float) -> void:
    # Keep the test lineup in place; only idle/talking gestures animate.
    for npc in npcs:
        var anim_phase := float(npc.get_meta("anim_phase")) + delta
        npc.set_meta("anim_phase", anim_phase)
        var anim_timer := float(npc.get_meta("anim_timer")) - delta
        var anim_state := String(npc.get_meta("anim_state"))
        if anim_timer <= 0.0:
            var idle_actions := ["idle", "idle", "wave", "talk", "phone", "look", "shrug", "point"]
            anim_state = idle_actions[rng.randi_range(0, idle_actions.size() - 1)]
            anim_timer = rng.randf_range(2.5, 5.5)
        npc.set_meta("anim_state", anim_state)
        npc.set_meta("anim_timer", anim_timer)
        npc.velocity = Vector3.ZERO
        var external_character = npc.get_meta("external_character", null) as Node3D
        if is_instance_valid(external_character):
            _animate_external_character_state(external_character, anim_state, anim_phase)
        else:
            npc.queue_free()
            npcs.erase(npc)

func _animate_procedural_npc(limbs: Array, state: String, phase: float) -> void:
    if limbs.size() < 4:
        return
    var left_arm := limbs[0] as Node3D
    var right_arm := limbs[1] as Node3D
    var left_leg := limbs[2] as Node3D
    var right_leg := limbs[3] as Node3D
    if not is_instance_valid(left_arm) or not is_instance_valid(right_arm) or not is_instance_valid(left_leg) or not is_instance_valid(right_leg):
        return
    var gait := sin(phase * 2.0) * 0.24
    left_arm.rotation.x = 0.0
    right_arm.rotation.x = 0.0
    left_leg.rotation.x = 0.0
    right_leg.rotation.x = 0.0
    if state == "wave":
        left_arm.rotation.x = -1.05 + sin(phase * 5.0) * 0.18
    elif state == "talk" or state == "point":
        right_arm.rotation.x = -0.55 + sin(phase * 3.0) * 0.18
    elif state == "phone":
        right_arm.rotation.x = -0.85
    elif state == "shrug":
        left_arm.rotation.x = -0.65
        right_arm.rotation.x = -0.65
    elif state == "walk" or state == "run":
        left_arm.rotation.x = gait
        right_arm.rotation.x = -gait
        left_leg.rotation.x = -gait
        right_leg.rotation.x = gait

func _refresh_context_action() -> void:
    if not is_instance_valid(action_button) or not game_started or game_paused:
        return
    var prompt := ""
    if carried and is_instance_valid(carried):
        prompt = "БРОСИТЬ"
    else:
        var closest_npc := 999.0
        for npc in npcs:
            if is_instance_valid(npc):
                closest_npc = minf(closest_npc, player.global_position.distance_to(npc.global_position))
        var closest_vehicle := 999.0
        for vehicle in vehicle_list:
            if is_instance_valid(vehicle):
                closest_vehicle = minf(closest_vehicle, player.global_position.distance_to(vehicle.global_position))
        if closest_vehicle < 4.8:
            prompt = "СЕСТЬ"
        elif closest_npc < 3.2:
            prompt = "ОБЩАТЬСЯ"
        else:
            var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position + (-camera.global_basis.z) * 3.2)
            query.exclude = [player.get_rid()]
            var hit := get_world_3d().direct_space_state.intersect_ray(query)
            if not hit.is_empty() and hit.collider is RigidBody3D:
                prompt = "ВЗЯТЬ"
    action_button.visible = not prompt.is_empty()
    if prompt != action_prompt:
        action_prompt = prompt
        match prompt:
            "БРОСИТЬ":
                action_button.text_value = "↘"
            "СЕСТЬ":
                action_button.text_value = "↗"
            "ОБЩАТЬСЯ":
                action_button.text_value = "…"
            "ВЗЯТЬ":
                action_button.text_value = "↓"
            _:
                action_button.text_value = "•"
        action_button.queue_redraw()


func _interact() -> void:
    if carried and is_instance_valid(carried):
        carried.freeze = false
        carried.apply_central_impulse(-camera.global_basis.z * 5.0 + Vector3.UP * 2.0)
        carried = null
        _show_message("Предмет брошен.")
        return
    if is_instance_valid(expansion) and expansion.try_interact():
        return
    var nearest_vehicle: CharacterBody3D
    var best_distance := 5.0
    for vehicle in vehicle_list:
        var distance := player.global_position.distance_to(vehicle.global_position)
        if distance < best_distance:
            nearest_vehicle = vehicle
            best_distance = distance
    if nearest_vehicle:
        active_vehicle = nearest_vehicle
        player.visible = false
        vehicle_speed = 0.0
        _show_message("Ты сел в %s. Нажми взаимодействие, чтобы выйти." % nearest_vehicle.name)
        return
    for npc in npcs:
        if player.global_position.distance_to(npc.global_position) < 3.2:
            if is_instance_valid(expansion) and expansion.handle_npc_interaction(npc):
                return
            var dialogue := [
                "Привет! В центре сегодня довольно оживлённо.",
                "Если поедешь на восток, увидишь сельские дома и поля.",
                "Говорят, старые тоннели под островом ещё не все исследованы.",
                "У заправки можно встретить водителей со всего острова."
            ]
            _show_message("%s: %s" % [npc.name, dialogue[rng.randi_range(0, dialogue.size() - 1)]])
            return
    var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position + (-camera.global_basis.z) * 4.5)
    query.exclude = [player.get_rid()]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty() and hit.collider is RigidBody3D:
        carried = hit.collider as RigidBody3D
        carried.freeze = true
        _show_message("Предмет поднят. Нажми взаимодействие ещё раз, чтобы бросить.")
    else:
        _show_message("Поблизости нет предметов для взаимодействия.")

func _drive_vehicle(delta: float) -> void:
    if is_instance_valid(expansion):
        expansion.drive_vehicle(delta)

func _update_daylight() -> void:
    var sun := get_node_or_null("Sun") as DirectionalLight3D
    if sun:
        sun.rotation_degrees.x = -20.0 - clock / 24.0 * 360.0
        sun.light_energy = 0.2 if clock < 5.5 or clock > 20.0 else 1.1
    var sky_env := get_node_or_null("WorldEnvironment") as WorldEnvironment
    if sky_env and sky_env.environment:
        sky_env.environment.ambient_light_energy = 0.35 if clock < 5.5 or clock > 20.0 else 0.8

func _build_hud() -> void:
    hud = CanvasLayer.new()
    hud.layer = 5
    add_child(hud)

    # Dude Theft Wars-inspired composition: map and player stats at upper-left,
    # held-item selector at upper-right, movement left and actions right.
    var map_panel := _make_hud_panel()
    map_panel.position = Vector2(18, 18)
    map_panel.custom_minimum_size = Vector2(174, 148)
    map_panel.size = Vector2(174, 148)
    hud.add_child(map_panel)

    map_widget = MiniMapDisplay.new()
    map_widget.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_widget.offset_left = 6
    map_widget.offset_top = 6
    map_widget.offset_right = -6
    map_widget.offset_bottom = -6
    map_panel.add_child(map_widget)

    var stats_panel := _make_hud_panel()
    stats_panel.position = Vector2(18, 174)
    stats_panel.custom_minimum_size = Vector2(174, 68)
    stats_panel.size = Vector2(174, 68)
    hud.add_child(stats_panel)
    var stats_col := VBoxContainer.new()
    stats_col.add_theme_constant_override("separation", 2)
    stats_panel.add_child(stats_col)

    status_label = Label.new()
    status_label.add_theme_font_size_override("font_size", 16)
    status_label.add_theme_color_override("font_color", Color(0.91, 0.79, 0.56))
    status_label.text = "₡ %d   •   08:00" % money
    stats_col.add_child(status_label)

    var stamina_row := HBoxContainer.new()
    stamina_row.add_theme_constant_override("separation", 6)
    stats_col.add_child(stamina_row)
    var stamina_caption := Label.new()
    stamina_caption.text = "ВЫНОСЛИВОСТЬ"
    stamina_caption.add_theme_font_size_override("font_size", 9)
    stamina_caption.add_theme_color_override("font_color", Color(0.84, 0.88, 0.86))
    stamina_row.add_child(stamina_caption)
    stamina_bar = ProgressBar.new()
    stamina_bar.show_percentage = false
    stamina_bar.min_value = 0.0
    stamina_bar.max_value = 100.0
    stamina_bar.value = sprint_stamina
    stamina_bar.custom_minimum_size = Vector2(94, 10)
    stamina_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var stamina_fill := StyleBoxFlat.new()
    stamina_fill.bg_color = Color(0.55, 0.61, 0.42)
    stamina_fill.set_corner_radius_all(4)
    stamina_bar.add_theme_stylebox_override("fill", stamina_fill)
    var stamina_bg := StyleBoxFlat.new()
    stamina_bg.bg_color = Color(0.04, 0.07, 0.08, 0.9)
    stamina_bg.set_corner_radius_all(4)
    stamina_bar.add_theme_stylebox_override("background", stamina_bg)
    stamina_row.add_child(stamina_bar)

    var phone_btn := _make_button("▣", Vector2.ZERO, Vector2(54, 48))
    phone_btn.position = Vector2(20, 254)
    phone_btn.pressed.connect(func(): device_menu.open_menu())
    hud.add_child(phone_btn)

    var map_btn := _make_button("⌖", Vector2.ZERO, Vector2(54, 48))
    map_btn.position = Vector2(82, 254)
    map_btn.pressed.connect(_open_map_overlay)
    hud.add_child(map_btn)

    # Top-right equipment selector, visually separated from the world.
    var item_panel := _make_hud_panel()
    item_panel.anchor_left = 1.0
    item_panel.anchor_right = 1.0
    item_panel.offset_left = -228
    item_panel.offset_right = -18
    item_panel.offset_top = 18
    item_panel.offset_bottom = 104
    hud.add_child(item_panel)
    var item_col := VBoxContainer.new()
    item_col.add_theme_constant_override("separation", 4)
    item_panel.add_child(item_col)
    var item_title := Label.new()
    item_title.text = "В РУКАХ"
    item_title.add_theme_font_size_override("font_size", 10)
    item_title.add_theme_color_override("font_color", Color(0.76, 0.70, 0.58))
    item_col.add_child(item_title)
    var item_row := HBoxContainer.new()
    item_row.add_theme_constant_override("separation", 5)
    item_col.add_child(item_row)
    var prev_item := _make_button("‹", Vector2.ZERO, Vector2(38, 38))
    prev_item.pressed.connect(func(): _select_gear(posmod(gear_index - 1, gear_names.size())))
    item_row.add_child(prev_item)
    gear_label = Label.new()
    gear_label.text = gear_names[gear_index]
    gear_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    gear_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    gear_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    gear_label.add_theme_font_size_override("font_size", 10)
    gear_label.add_theme_color_override("font_color", Color(0.91, 0.86, 0.74))
    item_row.add_child(gear_label)
    var next_item := _make_button("›", Vector2.ZERO, Vector2(38, 38))
    next_item.pressed.connect(func(): _select_gear(posmod(gear_index + 1, gear_names.size())))
    item_row.add_child(next_item)

    var pause_btn := _make_button("Ⅱ", Vector2.ZERO, Vector2(48, 44))
    pause_btn.anchor_left = 1.0
    pause_btn.anchor_right = 1.0
    pause_btn.offset_left = -70
    pause_btn.offset_right = -18
    pause_btn.offset_top = 116
    pause_btn.offset_bottom = 162
    pause_btn.pressed.connect(_toggle_pause)
    hud.add_child(pause_btn)

    # Small centre reticle; keep the view unobstructed.
    var reticle := Control.new()
    reticle.name = "AimReticle"
    reticle.anchor_left = 0.5
    reticle.anchor_right = 0.5
    reticle.anchor_top = 0.5
    reticle.anchor_bottom = 0.5
    reticle.offset_left = -8
    reticle.offset_right = 8
    reticle.offset_top = -8
    reticle.offset_bottom = 8
    reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(reticle)
    for spec in [
        [Vector2(-1, -8), Vector2(2, 5)],
        [Vector2(-1, 3), Vector2(2, 5)],
        [Vector2(-8, -1), Vector2(5, 2)],
        [Vector2(3, -1), Vector2(5, 2)]
    ]:
        var tick := ColorRect.new()
        tick.position = spec[0]
        tick.size = spec[1]
        tick.color = Color(0.98, 0.96, 0.86, 0.92)
        reticle.add_child(tick)

    # Left thumb movement zone.
    stick = MobileStick.new()
    stick.anchor_left = 0.025
    stick.anchor_top = 1.0
    stick.anchor_bottom = 1.0
    stick.offset_left = 0
    stick.offset_top = -214
    stick.offset_right = 184
    stick.offset_bottom = -30
    stick.custom_minimum_size = Vector2(184, 184)
    stick.size = Vector2(184, 184)
    stick.changed.connect(func(value: Vector2): move_axis = value)
    hud.add_child(stick)

    # Right thumb action cluster, like the reference game's floating controls.
    _add_touch_button("↑", Vector2(-96, -210), func(): jump_requested = true)
    _add_hold_button("»", Vector2(-184, -134), func(value: bool): sprint_held = value)
    action_button = _add_touch_button("•", Vector2(-184, -64), func(): interact_requested = true)
    action_button.visible = false
    _add_touch_button("✋", Vector2(-106, -120), _slap)


func _make_hud_panel() -> PanelContainer:
    var panel := PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.035, 0.038, 0.034, 0.88)
    style.border_color = Color(0.76, 0.68, 0.53, 0.24)
    style.set_border_width_all(1)
    style.set_corner_radius_all(9)
    style.content_margin_left = 10
    style.content_margin_right = 10
    style.content_margin_top = 7
    style.content_margin_bottom = 7
    panel.add_theme_stylebox_override("panel", style)
    return panel


func _build_first_person_hands() -> void:
    first_person_hands = Node3D.new()
    first_person_hands.name = "FirstPersonViewModel"
    camera.add_child(first_person_hands)
    slap_pivot = Node3D.new()
    slap_pivot.name = "MikuArmSwingPivot"
    slap_pivot.position = Vector3(0.30, -0.42, -0.62)
    slap_pivot.rotation = Vector3(0.0, 0.0, -0.10)
    first_person_hands.add_child(slap_pivot)

    var miku_path := "res://assets/characters/anime_npcs/miku_nakano.glb"
    if not ResourceLoader.exists(miku_path):
        push_error("Miku first-person arm asset is missing: " + miku_path)
        return
    var miku := _instantiate_character_asset(miku_path, slap_pivot, 1.65)
    if not is_instance_valid(miku):
        push_error("Miku first-person arm model failed to instantiate.")
        return
    miku.name = "MikuArmSource"
    miku.scale *= 0.48
    miku.position = Vector3(-0.06, -0.24, -0.10)
    miku.rotation = Vector3(0.0, PI, 0.0)

    var skeletons := miku.find_children("*", "Skeleton3D", true, false)
    var meshes := miku.find_children("*", "MeshInstance3D", true, false)
    if skeletons.is_empty() or meshes.is_empty():
        miku.queue_free()
        push_warning("Miku GLB is a static model without a skinned arm rig; no low-poly substitute will be displayed.")
        return

    var skeleton := skeletons[0] as Skeleton3D
    # GLB/VRM exporters use several naming conventions (J_Bip_L_UpperArm,
    # mixamorig:LeftForeArm, upper_arm.L, etc.). Find the left arm roots first,
    # then include every descendant bone so fingers and twist bones are retained.
    var arm_roots: Array[int] = []
    var arm_bones: Array[int] = []
    var bone_names: Array[String] = []
    for bone_index in range(skeleton.get_bone_count()):
        var bone_name := skeleton.get_bone_name(bone_index).to_lower()
        var normalized := bone_name.replace("j_bip_", "").replace("mixamorig:", "").replace(" ", "_")
        var is_left_bone := normalized.contains("left") or normalized.contains("_l_") or normalized.begins_with("l_") or normalized.ends_with("_l") or normalized.ends_with(".l") or normalized.begins_with("lupper") or normalized.begins_with("llower") or normalized.begins_with("lfore") or normalized.begins_with("lhand") or normalized.begins_with("lshoulder")
        var is_arm_bone := normalized.contains("upperarm") or normalized.contains("upper_arm") or normalized.contains("lowerarm") or normalized.contains("lower_arm") or normalized.contains("forearm") or normalized.contains("shoulder") or normalized.contains("hand") or normalized.contains("wrist")
        if is_left_bone and is_arm_bone:
            arm_roots.append(bone_index)
    for bone_index in range(skeleton.get_bone_count()):
        var ancestor := bone_index
        while ancestor >= 0:
            if arm_roots.has(ancestor):
                arm_bones.append(bone_index)
                bone_names.append(skeleton.get_bone_name(bone_index))
                break
            ancestor = skeleton.get_bone_parent(ancestor)
    if arm_bones.is_empty():
        miku.queue_free()
        push_error("Miku GLB left-arm bones were not found. The original model is not replaced with a fake hand.")
        return

    var extracted_triangles := 0
    for mesh_node in meshes:
        var source_mesh := mesh_node as MeshInstance3D
        if source_mesh == null or source_mesh.mesh == null:
            continue
        var source_array_mesh := source_mesh.mesh as ArrayMesh
        if source_array_mesh == null:
            continue
        var source_skin := source_mesh.skin
        if source_skin == null:
            continue
        for surface_index in range(source_array_mesh.get_surface_count()):
            var arrays := source_array_mesh.surface_get_arrays(surface_index)
            if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null or arrays[Mesh.ARRAY_BONES] == null or arrays[Mesh.ARRAY_WEIGHTS] == null:
                continue
            var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
            var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
            var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
            var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
            if indices.is_empty():
                indices = PackedInt32Array()
                for vertex_index in range(vertices.size()):
                    indices.append(vertex_index)
            var filtered_indices := PackedInt32Array()
            # Godot imports may store either four or eight skin influences per vertex.
            # The previous fixed-four loop silently skipped arm weights in 8-weight GLBs.
            var influences_per_vertex := maxi(1, int(bones.size() / maxi(1, vertices.size())))
            for tri in range(0, indices.size() - 2, 3):
                var arm_score := 0.0
                for corner in range(3):
                    var vertex_index := indices[tri + corner]
                    for influence in range(influences_per_vertex):
                        var influence_index := vertex_index * influences_per_vertex + influence
                        if influence_index < bones.size() and influence_index < weights.size():
                            # ARRAY_BONES stores Skin bind slots, not Skeleton3D bone IDs.
                            # Resolve the bind slot before comparing it with the arm skeleton bones.
                            var bind_slot := bones[influence_index]
                            if bind_slot >= 0 and bind_slot < source_skin.get_bind_count():
                                var skeleton_bone := source_skin.get_bind_bone(bind_slot)
                                if arm_bones.has(skeleton_bone):
                                    arm_score += weights[influence_index]
                # Score is summed over all three vertices; a modest threshold keeps
                # shoulder/upper-arm edge triangles connected to the forearm and hand.
                if arm_score >= 0.30:
                    filtered_indices.append(indices[tri])
                    filtered_indices.append(indices[tri + 1])
                    filtered_indices.append(indices[tri + 2])
            if filtered_indices.is_empty():
                continue
            var filtered_arrays := arrays.duplicate()
            filtered_arrays[Mesh.ARRAY_INDEX] = filtered_indices
            var arm_mesh := ArrayMesh.new()
            arm_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, filtered_arrays)
            if arm_mesh.get_surface_count() == 0:
                continue
            var arm_instance := MeshInstance3D.new()
            arm_instance.name = "MikuLeftArmSurface"
            arm_instance.mesh = arm_mesh
            arm_instance.skin = source_skin
            source_mesh.get_parent().add_child(arm_instance)
            arm_instance.transform = source_mesh.transform
            arm_instance.skeleton = arm_instance.get_path_to(skeleton)
            arm_instance.material_override = source_mesh.get_active_material(surface_index)
            extracted_triangles += filtered_indices.size() / 3

    # Do not hide the imported body until a real skinned arm mesh exists.
    # This prevents a failed extraction from leaving an invisible hand rig.
    if extracted_triangles <= 0:
        miku.queue_free()
        push_error("Miku arm extraction failed after resolving Skin bind slots; inspect imported GLB skeleton and weights.")
        return
    for mesh_node in meshes:
        (mesh_node as MeshInstance3D).visible = false
    miku.name = "MikuArmRig"
    miku.visible = true
    slap_pivot.visible = true
    first_person_hands.visible = true
    print("[MIKU_ARM] Extracted ", extracted_triangles, " real Miku arm triangles; bones=", ", ".join(bone_names))
    _rebuild_first_person_prop()


func _build_miku_arm_fallback(_parent: Node3D) -> void:
    # Deliberately disabled: the first-person hand must come from Miku's skinned GLB.
    push_error("Procedural low-poly hand fallback is disabled.")



func _slap() -> void:
    if slap_busy or not game_started or game_paused or not is_instance_valid(slap_pivot):
        return
    slap_busy = true
    if is_instance_valid(first_person_prop):
        first_person_prop.visible = false
    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(slap_pivot, "position", Vector3(0.02, -0.30, -1.05), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tween.tween_property(slap_pivot, "rotation", Vector3(-0.22, 0.0, -0.32), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    # A tiny contact pause makes the slap read clearly before the arm retracts.
    tween.chain().tween_interval(0.045)
    tween.chain().set_parallel(true)
    tween.tween_property(slap_pivot, "position", Vector3(0.30, -0.42, -0.62), 0.19).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tween.tween_property(slap_pivot, "rotation", Vector3(0.0, 0.0, -0.10), 0.19).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tween.chain().tween_callback(func():
        slap_busy = false
        if is_instance_valid(first_person_prop):
            first_person_prop.visible = true
    )
    # The hand can now strike NPCs, movable props and static building shells.
    # Static scenery gets a small contact puff so the hit is visibly registered.
    var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position + (-camera.global_basis.z) * 2.8)
    query.exclude = [player.get_rid()]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty():
        var target = hit.get("collider")
        var hit_position: Vector3 = hit.get("position", camera.global_position + (-camera.global_basis.z) * 1.5)
        var hit_normal: Vector3 = hit.get("normal", Vector3.UP)
        if target is CharacterBody3D and target != player:
            target.velocity += (-camera.global_basis.z * 2.4) + Vector3.UP * 0.45
        elif target is RigidBody3D:
            target.apply_central_impulse(-camera.global_basis.z * 1.8 + Vector3.UP * 0.25)
        elif target is StaticBody3D:
            _spawn_hand_impact(hit_position, hit_normal)
            if str(target.name).begins_with("Building_"):
                _show_message("ТУК!")
            else:
                _show_message("УДАР!")


func _spawn_hand_impact(at: Vector3, normal: Vector3) -> void:
    var puff := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.055
    mesh.height = 0.11
    puff.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.73, 0.64, 0.49, 0.62)
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    puff.material_override = material
    puff.global_position = at + normal * 0.035
    add_child(puff)
    var puff_tween := create_tween()
    puff_tween.tween_property(puff, "scale", Vector3(2.2, 2.2, 2.2), 0.16)
    puff_tween.tween_callback(puff.queue_free)


func _add_view_capsule(parent: Node3D,at: Vector3,radius: float,height: float,material: Material,rot: Vector3) -> MeshInstance3D:
    var node:=MeshInstance3D.new()
    var mesh:=CapsuleMesh.new()
    mesh.radius=radius
    mesh.height=height
    node.mesh=mesh
    node.position=at
    node.rotation=rot
    node.material_override=material
    parent.add_child(node)
    return node


func _add_view_sphere(parent: Node3D,at: Vector3,dimensions: Vector3,material: Material) -> MeshInstance3D:
    var node:=MeshInstance3D.new()
    var mesh:=SphereMesh.new()
    node.mesh=mesh
    node.position=at
    node.scale=dimensions*2.0
    node.material_override=material
    parent.add_child(node)
    return node


func _add_prop_mesh(parent: Node3D,mesh: Mesh,at: Vector3,material: Material) -> MeshInstance3D:
    var node:=MeshInstance3D.new()
    node.mesh=mesh
    node.position=at
    node.material_override=material
    parent.add_child(node)
    return node


func _rebuild_first_person_prop() -> void:
    # Current prototype is deliberately hand-only: no placeholder guns or props.
    if is_instance_valid(first_person_prop):
        first_person_prop.queue_free()
    first_person_prop = null



func _open_gear_menu() -> void:
    if is_instance_valid(gear_overlay): gear_overlay.queue_free()
    gear_overlay=CanvasLayer.new()
    gear_overlay.layer=24
    gear_overlay.process_mode=Node.PROCESS_MODE_ALWAYS
    add_child(gear_overlay)
    var panel:=PanelContainer.new()
    panel.anchor_left=1.0
    panel.anchor_right=1.0
    panel.anchor_top=1.0
    panel.anchor_bottom=1.0
    panel.offset_left=-430
    panel.offset_right=-18
    panel.offset_top=-310
    panel.offset_bottom=-18
    var style:=StyleBoxFlat.new()
    style.bg_color=Color(0.025,0.055,0.07,0.98)
    style.border_color=Color(0.28,0.69,0.69)
    style.set_border_width_all(2)
    style.set_corner_radius_all(14)
    style.content_margin_left=16
    style.content_margin_right=16
    style.content_margin_top=14
    style.content_margin_bottom=14
    panel.add_theme_stylebox_override("panel",style)
    gear_overlay.add_child(panel)
    var col:=VBoxContainer.new()
    col.add_theme_constant_override("separation",10)
    panel.add_child(col)
    var heading:=Label.new()
    heading.text="СНАРЯЖЕНИЕ"
    heading.add_theme_font_size_override("font_size",22)
    col.add_child(heading)
    var note:=Label.new()
    note.text="Выбери предмет для рук персонажа"
    note.add_theme_font_size_override("font_size",12)
    note.add_theme_color_override("font_color",Color(0.64,0.78,0.78))
    col.add_child(note)
    for i in range(gear_names.size()):
        var item_btn:=_make_button("%d   %s%s" % [i+1,gear_names[i],"   ✓" if gear_index==i else ""],Vector2.ZERO,Vector2(0,48))
        item_btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        item_btn.pressed.connect(_select_gear.bind(i))
        col.add_child(item_btn)
    var close:=_make_button("ЗАКРЫТЬ",Vector2.ZERO,Vector2(0,44))
    close.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    close.pressed.connect(func(): gear_overlay.queue_free(); gear_overlay=null)
    col.add_child(close)


func _select_gear(index: int) -> void:
    gear_index=clampi(index,0,gear_names.size()-1)
    if is_instance_valid(gear_label): gear_label.text=gear_names[gear_index]
    _rebuild_first_person_prop()
    if is_instance_valid(gear_overlay):
        gear_overlay.queue_free()
        gear_overlay=null
    _show_message("Выбрано: "+gear_names[gear_index])


func _open_map_overlay() -> void:
    if is_instance_valid(map_overlay):
        map_overlay.queue_free()
    map_overlay = CanvasLayer.new()
    map_overlay.layer = 45
    map_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(map_overlay)
    var background := ColorRect.new()
    background.color = Color(0.012,0.03,0.04,0.98)
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_overlay.add_child(background)
    var title := Label.new()
    title.text = "SAN VERO  /  КАРТА ОСТРОВА"
    title.position = Vector2(32,18)
    title.add_theme_font_size_override("font_size",26)
    title.add_theme_color_override("font_color",Color(0.9,0.96,0.93))
    background.add_child(title)
    var map := MiniMapDisplay.new()
    map.large_map = true
    map.world_position = player.global_position if is_instance_valid(player) else Vector3.ZERO
    map.heading = player.rotation.y if is_instance_valid(player) else 0.0
    map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map.offset_left = 24
    map.offset_top = 62
    map.offset_right = -24
    map.offset_bottom = -24
    background.add_child(map)
    var close := _make_button("НАЗАД  ✕",Vector2.ZERO,Vector2(138,46))
    close.anchor_left = 1.0
    close.anchor_right = 1.0
    close.offset_left = -166
    close.offset_right = -24
    close.offset_top = 14
    close.offset_bottom = 60
    close.pressed.connect(func():
        map_overlay.queue_free()
        map_overlay = null
    )
    background.add_child(close)
    map.set_meta("tracks_player",true)

func _add_touch_button(text_value: String, offset: Vector2, callback: Callable) -> MobileActionButton:
    var diameter := 84.0 if text_value == "✋" else (72.0 if text_value == "↑" else 64.0)
    var button := MobileActionButton.new()
    button.text_value = text_value
    button.tint = Color(0.72, 0.59, 0.39) if text_value == "✋" else Color(0.59, 0.56, 0.48)
    button.custom_minimum_size = Vector2(diameter, diameter)
    button.size = Vector2(diameter, diameter)
    button.anchor_left = 1.0
    button.anchor_right = 1.0
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.offset_left = offset.x
    button.offset_right = offset.x + diameter
    button.offset_top = offset.y
    button.offset_bottom = offset.y + diameter
    button.tapped.connect(callback)
    hud.add_child(button)
    return button


func _add_hold_button(text_value: String, offset: Vector2, callback: Callable) -> void:
    var button := MobileActionButton.new()
    button.text_value = text_value
    button.tint = Color(0.54, 0.53, 0.47)
    button.custom_minimum_size = Vector2(60, 60)
    button.size = Vector2(60, 60)
    button.anchor_left = 1.0
    button.anchor_right = 1.0
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.offset_left = offset.x
    button.offset_right = offset.x + 60
    button.offset_top = offset.y
    button.offset_bottom = offset.y + 60
    button.held_changed.connect(callback)
    hud.add_child(button)


func _build_start_menu() -> void:
    start_layer = CanvasLayer.new()
    start_layer.layer = 30
    add_child(start_layer)

    var background := ColorRect.new()
    background.color = Color(0.16, 0.17, 0.15, 1.0)
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    start_layer.add_child(background)

    var backdrop := MenuBackdrop.new()
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
    start_layer.add_child(backdrop)

    var left := ColorRect.new()
    left.color = Color(0.18, 0.18, 0.16, 0.97)
    left.anchor_right = 0.37
    left.anchor_bottom = 1.0
    backdrop.add_child(left)

    var eyebrow := Label.new()
    eyebrow.text = "ОТКРЫТЫЙ МИР  /  3D SANDBOX"
    eyebrow.position = Vector2(62, 58)
    eyebrow.add_theme_font_size_override("font_size", 13)
    eyebrow.add_theme_color_override("font_color", Color(0.83, 0.68, 0.49))
    backdrop.add_child(eyebrow)

    var title := Label.new()
    title.text = "SAN VERO"
    title.position = Vector2(58, 88)
    title.add_theme_font_size_override("font_size", 58)
    title.add_theme_color_override("font_color", Color(0.96, 0.93, 0.86))
    backdrop.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "ГОРОД, КОТОРЫЙ ЖИВЁТ ПО СВОИМ ПРАВИЛАМ"
    subtitle.position = Vector2(64, 164)
    subtitle.add_theme_font_size_override("font_size", 12)
    subtitle.add_theme_color_override("font_color", Color(0.78, 0.77, 0.69))
    backdrop.add_child(subtitle)

    var divider := ColorRect.new()
    divider.position = Vector2(64, 195)
    divider.size = Vector2(282, 2)
    divider.color = Color(0.69, 0.39, 0.28)
    backdrop.add_child(divider)

    var start := _make_button("НАЧАТЬ ИГРУ     →", Vector2(64, 258), Vector2(310, 66))
    start.add_theme_font_size_override("font_size", 19)
    start.pressed.connect(_open_character_select)
    backdrop.add_child(start)

    var settings := _make_button("НАСТРОЙКИ", Vector2(64, 340), Vector2(310, 54))
    settings.pressed.connect(_open_settings_menu)
    backdrop.add_child(settings)

    var exit_btn := _make_button("ВЫХОД", Vector2(64, 410), Vector2(310, 50))
    exit_btn.pressed.connect(func(): get_tree().quit())
    backdrop.add_child(exit_btn)

    var tagline := Label.new()
    tagline.text = "ИССЛЕДУЙ  •  ЗНАКОМЬСЯ  •  СОЗДАВАЙ СВОЮ ИСТОРИЮ"
    tagline.position = Vector2(64, 510)
    tagline.add_theme_font_size_override("font_size", 10)
    tagline.add_theme_color_override("font_color", Color(0.75, 0.73, 0.66))
    backdrop.add_child(tagline)

    var footer := Label.new()
    footer.text = "SAN VERO  /  ANDROID EDITION"
    footer.position = Vector2(64, 650)
    footer.add_theme_font_size_override("font_size", 11)
    footer.add_theme_color_override("font_color", Color(0.79, 0.70, 0.57))
    backdrop.add_child(footer)

    var preview_frame := Panel.new()
    preview_frame.position = Vector2(470, 48)
    preview_frame.size = Vector2(730, 620)
    var preview_style := StyleBoxFlat.new()
    preview_style.bg_color = Color(0.79, 0.76, 0.68, 0.96)
    preview_style.border_color = Color(0.91, 0.86, 0.75, 0.95)
    preview_style.set_border_width_all(2)
    preview_style.set_corner_radius_all(18)
    preview_frame.add_theme_stylebox_override("panel", preview_style)
    backdrop.add_child(preview_frame)

    var preview_title := Label.new()
    preview_title.text = "ТВОЯ КОМАНДА"
    preview_title.position = Vector2(505, 68)
    preview_title.add_theme_font_size_override("font_size", 16)
    preview_title.add_theme_color_override("font_color", Color(0.24, 0.24, 0.21))
    backdrop.add_child(preview_title)

    var preview_hint := Label.new()
    preview_hint.text = "ТРИ ПЕРСОНАЖА • ТРИ РАЗНЫХ ОБРАЗА"
    preview_hint.position = Vector2(505, 96)
    preview_hint.add_theme_font_size_override("font_size", 10)
    preview_hint.add_theme_color_override("font_color", Color(0.39, 0.38, 0.33))
    backdrop.add_child(preview_hint)

    var preview_container := SubViewportContainer.new()
    preview_container.position = Vector2(490, 125)
    preview_container.size = Vector2(690, 510)
    preview_container.stretch = true
    preview_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
    backdrop.add_child(preview_container)

    var menu_viewport := SubViewport.new()
    menu_viewport.size = Vector2i(900, 660)
    menu_viewport.transparent_bg = true
    menu_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    preview_container.add_child(menu_viewport)

    var menu_world := Node3D.new()
    menu_viewport.add_child(menu_world)
    var menu_environment := WorldEnvironment.new()
    var menu_env := Environment.new()
    menu_env.background_mode = Environment.BG_COLOR
    menu_env.background_color = Color(0.79, 0.76, 0.68, 0.0)
    menu_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    menu_env.ambient_light_color = Color(0.95, 0.91, 0.82)
    menu_env.ambient_light_energy = 0.9
    menu_environment.environment = menu_env
    menu_world.add_child(menu_environment)

    var floor := MeshInstance3D.new()
    var floor_mesh := CylinderMesh.new()
    floor_mesh.top_radius = 3.35
    floor_mesh.bottom_radius = 3.35
    floor_mesh.height = 0.08
    floor_mesh.radial_segments = 64
    floor.mesh = floor_mesh
    floor.position.y = -0.05
    var floor_material := StandardMaterial3D.new()
    floor_material.albedo_color = Color(0.57, 0.53, 0.45)
    floor_material.roughness = 0.92
    floor.material_override = floor_material
    menu_world.add_child(floor)

    var menu_camera := Camera3D.new()
    menu_camera.position = Vector3(0.0, 2.15, 11.6)
    menu_camera.fov = 38.0
    menu_camera.look_at_from_position(menu_camera.position, Vector3(0.0, 1.05, 0.0), Vector3.UP)
    menu_world.add_child(menu_camera)
    menu_camera.current = true

    var menu_light := DirectionalLight3D.new()
    menu_light.rotation_degrees = Vector3(-32.0, -22.0, 0.0)
    menu_light.light_energy = 1.45
    menu_world.add_child(menu_light)

    var fill_light := OmniLight3D.new()
    fill_light.position = Vector3(0.0, 3.2, 3.2)
    fill_light.light_color = Color(1.0, 0.88, 0.73)
    fill_light.light_energy = 0.7
    fill_light.omni_range = 9.0
    menu_world.add_child(fill_light)

    var menu_models := [
        {"id": "Nico", "path": "original://Nico", "x": -3.0},
        {"id": "Miku", "path": "res://assets/characters/anime_npcs/miku_nakano.glb", "x": 0.0},
        {"id": "Sunny", "path": "original://Sunny", "x": 3.0}
    ]
    assert(menu_models.size() == 3, "The main cast must contain exactly Nico, Miku and Sunny.")
    var menu_ids: Dictionary = {}
    for model_data in menu_models:
        var model_id := str(model_data["id"])
        assert(not menu_ids.has(model_id), "Duplicate main hero: " + model_id)
        menu_ids[model_id] = true
    print("[MENU_CAST] Main cast fixed: Nico, Miku Nakano, Sunny.")
    for model_data in menu_models:
        var model_holder := Node3D.new()
        model_holder.position = Vector3(float(model_data["x"]), 0.0, 0.0)
        menu_world.add_child(model_holder)
        var model_path := str(model_data["path"])
        var model: Node3D
        if model_path.begins_with("original://"):
            model = _build_original_hero_preview(model_holder, str(model_data["id"]))
        else:
            model = _instantiate_character_asset(model_path, model_holder, 2.18)
            if is_instance_valid(model):
                _attach_character_preview_driver(menu_world, model)
        if is_instance_valid(model):
            model.rotation.y = deg_to_rad(-8.0)
        else:
            push_error("Main cast preview could not be created: " + str(model_data["id"]))

    _build_character_select_menu()


func _open_settings_menu() -> void:
    if is_instance_valid(settings_layer):
        settings_layer.queue_free()
    settings_layer = CanvasLayer.new()
    settings_layer.layer = 35
    settings_layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(settings_layer)
    var shade := ColorRect.new()
    shade.color = Color(0.012, 0.025, 0.04, 0.90)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    settings_layer.add_child(shade)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(560, 0)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color(0.045, 0.075, 0.095, 0.99)
    panel_style.border_color = Color(0.20, 0.55, 0.58)
    panel_style.set_border_width_all(1)
    panel_style.set_corner_radius_all(18)
    panel_style.content_margin_left = 28
    panel_style.content_margin_right = 28
    panel_style.content_margin_top = 24
    panel_style.content_margin_bottom = 24
    panel.add_theme_stylebox_override("panel", panel_style)
    center.add_child(panel)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 14)
    panel.add_child(col)
    var title := Label.new()
    title.text = "НАСТРОЙКИ"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 30)
    col.add_child(title)

    var camera_label := Label.new()
    camera_label.text = "ЧУВСТВИТЕЛЬНОСТЬ КАМЕРЫ"
    camera_label.add_theme_font_size_override("font_size", 13)
    camera_label.add_theme_color_override("font_color", Color(0.68, 0.82, 0.83))
    col.add_child(camera_label)
    var camera_slider := HSlider.new()
    camera_slider.min_value = 0.0015
    camera_slider.max_value = 0.010
    camera_slider.step = 0.0005
    camera_slider.value = camera_sensitivity
    camera_slider.custom_minimum_size.y = 28
    camera_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    camera_slider.value_changed.connect(func(value: float): camera_sensitivity = value)
    col.add_child(camera_slider)

    var volume_label := Label.new()
    volume_label.text = "ГРОМКОСТЬ МУЗЫКИ"
    volume_label.add_theme_font_size_override("font_size", 13)
    volume_label.add_theme_color_override("font_color", Color(0.68, 0.82, 0.83))
    col.add_child(volume_label)
    var volume_slider := HSlider.new()
    volume_slider.min_value = 0.0
    volume_slider.max_value = 1.0
    volume_slider.step = 0.01
    volume_slider.value = MusicPlayer.volume_linear
    volume_slider.custom_minimum_size.y = 28
    volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    volume_slider.value_changed.connect(MusicPlayer.set_volume)
    col.add_child(volume_slider)

    var close := _make_button("ГОТОВО", Vector2.ZERO, Vector2(0, 52))
    close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    close.pressed.connect(_close_settings_menu)
    col.add_child(close)


func _load_user_settings() -> void:
    var cfg := ConfigFile.new()
    if cfg.load("user://san_vero_settings.cfg") != OK:
        return
    camera_sensitivity = clampf(float(cfg.get_value("controls", "camera_sensitivity", camera_sensitivity)), 0.0015, 0.010)
    MusicPlayer.set_volume(clampf(float(cfg.get_value("audio", "music_volume", MusicPlayer.volume_linear)), 0.0, 1.0))


func _save_user_settings() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("controls", "camera_sensitivity", camera_sensitivity)
    cfg.set_value("audio", "music_volume", MusicPlayer.volume_linear)
    cfg.save("user://san_vero_settings.cfg")


func _close_settings_menu() -> void:
    _save_user_settings()
    if is_instance_valid(settings_layer):
        settings_layer.queue_free()
    settings_layer = null


func _attach_character_preview_driver(parent: Node, model: Node3D) -> void:
    var rig_skeletons: Array = model.find_children("*", "Skeleton3D", true, false)
    # Some imported character assets are static meshes without a Skeleton3D.
    # The preview driver still applies subtle root-level idle motion to those.
    var driver := CharacterPreviewDriver.new()
    driver.character_root = model
    driver.animation_callback = Callable(self, "_animate_external_character_state")
    parent.add_child(driver)
    print("[ANIME_PREVIEW] Live procedural animation driver attached: ", model.name, " (skeleton rigs: ", rig_skeletons.size(), ", root-motion fallback enabled)")


func _build_original_hero_preview(parent: Node3D, hero: String) -> Node3D:
    parent.set_meta("build_original_preview", true)
    var shirt := Color(0.13, 0.20, 0.32)
    var hair := Color(0.035, 0.028, 0.026)
    var pants := Color(0.10, 0.12, 0.17)
    var skin := Color(0.78, 0.57, 0.43)
    var style := 0
    if hero == "Sunny":
        shirt = Color(0.72, 0.61, 0.39)
        hair = Color(0.20, 0.12, 0.075)
        pants = Color(0.24, 0.27, 0.25)
        skin = Color(0.84, 0.65, 0.49)
        style = 1
    _build_humanoid_model(parent, shirt, skin, hair, pants, false, null, "", style)
    var model := parent.get_node_or_null("StylizedHero") as Node3D
    if is_instance_valid(model):
        model.name = hero + "OriginalPreview"
    return model


func _add_small_anime_preview(parent: Control, model_path: String, preview_size: Vector2) -> void:
    var preview_container := SubViewportContainer.new()
    preview_container.custom_minimum_size = preview_size
    preview_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    preview_container.stretch = true
    preview_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(preview_container)

    var viewport := SubViewport.new()
    viewport.size = Vector2i(maxi(160, int(preview_size.x * 2.0)), maxi(160, int(preview_size.y * 2.0)))
    viewport.transparent_bg = true
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    preview_container.add_child(viewport)

    var stage := Node3D.new()
    viewport.add_child(stage)
    var environment_node := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.82, 0.79, 0.72, 0.0)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.97, 0.93, 0.84)
    environment.ambient_light_energy = 0.85
    environment_node.environment = environment
    stage.add_child(environment_node)

    var camera_node := Camera3D.new()
    camera_node.position = Vector3(0.0, 1.28, 4.85)
    camera_node.fov = 34.0
    stage.add_child(camera_node)
    camera_node.look_at_from_position(camera_node.position, Vector3(0.0, 1.08, 0.0), Vector3.UP)
    camera_node.current = true

    var key_light := DirectionalLight3D.new()
    key_light.rotation_degrees = Vector3(-28.0, -22.0, 0.0)
    key_light.light_energy = 1.25
    key_light.shadow_enabled = false
    stage.add_child(key_light)

    var model: Node3D
    if model_path.begins_with("original://"):
        model = _build_original_hero_preview(stage, model_path.trim_prefix("original://"))
    else:
        model = _instantiate_character_asset(model_path, stage, 2.05)
        if is_instance_valid(model):
            _attach_character_preview_driver(stage, model)
    if is_instance_valid(model):
        model.rotation.y = deg_to_rad(-8.0)
        # The card viewport contains only this hero, centered as a full-body portrait.
    else:
        push_error("Character selection preview model missing: " + model_path)


func _build_character_select_menu() -> void:
    character_select_layer = CanvasLayer.new()
    character_select_layer.layer = 31
    add_child(character_select_layer)

    var shade := ColorRect.new()
    shade.color = Color(0.12, 0.13, 0.12, 0.97)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    character_select_layer.add_child(shade)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.add_child(center)

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(1080, 0)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color(0.79, 0.76, 0.69, 1.0)
    panel_style.border_color = Color(0.94, 0.89, 0.79, 1.0)
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(18)
    panel_style.content_margin_left = 24
    panel_style.content_margin_right = 24
    panel_style.content_margin_top = 18
    panel_style.content_margin_bottom = 18
    panel.add_theme_stylebox_override("panel", panel_style)
    center.add_child(panel)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 10)
    panel.add_child(col)

    var heading := Label.new()
    heading.text = "ВЫБЕРИ ПЕРСОНАЖА"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 28)
    heading.add_theme_color_override("font_color", Color(0.20, 0.20, 0.18))
    col.add_child(heading)

    var note := Label.new()
    note.text = "Все варианты — настоящие 3D-модели, которые используются в мире San Vero."
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    note.add_theme_font_size_override("font_size", 12)
    note.add_theme_color_override("font_color", Color(0.38, 0.37, 0.33))
    col.add_child(note)

    var preview_frame := PanelContainer.new()
    var preview_style := StyleBoxFlat.new()
    preview_style.bg_color = Color(0.68, 0.66, 0.60, 1.0)
    preview_style.border_color = Color(0.86, 0.81, 0.71, 1.0)
    preview_style.set_border_width_all(1)
    preview_style.set_corner_radius_all(12)
    preview_frame.add_theme_stylebox_override("panel", preview_style)
    preview_frame.custom_minimum_size = Vector2(0, 48)
    col.add_child(preview_frame)

    var preview_caption := Label.new()
    preview_caption.text = "КАЖДЫЙ ПЕРСОНАЖ ПОКАЗАН ОДИН РАЗ"
    preview_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    preview_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    preview_caption.add_theme_font_size_override("font_size", 12)
    preview_caption.add_theme_color_override("font_color", Color(0.35, 0.34, 0.30))
    preview_frame.add_child(preview_caption)



    var heroes := [
        {"name": "Nico", "title": "NICO", "role": "ГЛАВНЫЙ ГЕРОЙ", "path": "original://Nico", "detail": "Чёрные волосы с чёлкой, спокойный характер."},
        {"name": "Miku", "title": "MIKU NAKANO", "role": "ГЛАВНАЯ ГЕРОИНЯ", "path": "res://assets/characters/anime_npcs/miku_nakano.glb", "detail": "Настоящая модель Мику Накано."},
        {"name": "Sunny", "title": "SUNNY", "role": "ГЛАВНЫЙ ГЕРОЙ", "path": "original://Sunny", "detail": "Более открытый и жизнерадостный образ."}
    ]
    assert(heroes.size() == 3, "Playable roster must contain exactly Nico, Miku and Sunny.")
    var unique_hero_ids: Dictionary = {}
    for hero_data in heroes:
        var hero_id := str(hero_data["name"])
        assert(not unique_hero_ids.has(hero_id), "Duplicate playable hero: " + hero_id)
        unique_hero_ids[hero_id] = true
    print("[CHARACTER_SELECT] Exactly three playable heroes: Nico, Miku Nakano, Sunny.")

    var card_scroller := ScrollContainer.new()
    card_scroller.custom_minimum_size = Vector2(0, 370)
    card_scroller.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    card_scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    card_scroller.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    col.add_child(card_scroller)

    var cards := HBoxContainer.new()
    cards.add_theme_constant_override("separation", 20)
    cards.custom_minimum_size = Vector2(920, 0)
    cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    card_scroller.add_child(cards)

    for data in heroes:
        var card := PanelContainer.new()
        card.custom_minimum_size = Vector2(300, 0)
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var card_style := StyleBoxFlat.new()
        card_style.bg_color = Color(0.88, 0.85, 0.78, 1.0)
        card_style.border_color = Color(0.70, 0.65, 0.55, 1.0)
        card_style.set_border_width_all(1)
        card_style.set_corner_radius_all(10)
        card_style.content_margin_left = 8
        card_style.content_margin_right = 8
        card_style.content_margin_top = 8
        card_style.content_margin_bottom = 8
        card.add_theme_stylebox_override("panel", card_style)
        cards.add_child(card)

        var card_col := VBoxContainer.new()
        card_col.add_theme_constant_override("separation", 5)
        card.add_child(card_col)

        _add_small_anime_preview(card_col, str(data["path"]), Vector2(280, 220))

        var hero_title := Label.new()
        hero_title.text = str(data["title"])
        hero_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        hero_title.add_theme_font_size_override("font_size", 16)
        hero_title.add_theme_color_override("font_color", Color(0.20, 0.20, 0.18))
        card_col.add_child(hero_title)

        var role := Label.new()
        role.text = str(data["role"])
        role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        role.add_theme_font_size_override("font_size", 11)
        role.add_theme_color_override("font_color", Color(0.52, 0.31, 0.23))
        card_col.add_child(role)

        var detail := Label.new()
        detail.text = str(data["detail"])
        detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        detail.add_theme_font_size_override("font_size", 10)
        detail.add_theme_color_override("font_color", Color(0.38, 0.37, 0.33))
        card_col.add_child(detail)

        var stats := GameData.get_hero_stats(str(data["name"]))
        var stats_label := Label.new()
        stats_label.text = "СКОР. %d  •  ЛОВК. %d" % [int(stats.get("speed", 5)), int(stats.get("agility", 5))]
        stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        stats_label.add_theme_font_size_override("font_size", 9)
        stats_label.add_theme_color_override("font_color", Color(0.42, 0.41, 0.36))
        card_col.add_child(stats_label)

        var choose := _make_button("ВЫБРАТЬ", Vector2.ZERO, Vector2(0, 38))
        choose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        choose.pressed.connect(_select_hero.bind(str(data["name"])))
        card_col.add_child(choose)

    selected_hero_label = Label.new()
    selected_hero_label.text = "ВЫБРАН: " + hero_name.to_upper()
    selected_hero_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    selected_hero_label.add_theme_font_size_override("font_size", 14)
    selected_hero_label.add_theme_color_override("font_color", Color(0.25, 0.26, 0.22))
    col.add_child(selected_hero_label)

    var footer_row := HBoxContainer.new()
    footer_row.add_theme_constant_override("separation", 12)
    col.add_child(footer_row)

    var back := _make_button("НАЗАД", Vector2.ZERO, Vector2(0, 48))
    back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    back.pressed.connect(func(): character_select_layer.hide(); start_layer.show())
    footer_row.add_child(back)

    var enter := _make_button("НАЧАТЬ ИГРУ  →", Vector2.ZERO, Vector2(0, 48))
    enter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    enter.pressed.connect(_start_game)
    footer_row.add_child(enter)

    _update_hero_preview(hero_name)
    character_select_layer.hide()


func _open_character_select() -> void:
    start_layer.hide()
    character_select_layer.show()


func _update_hero_preview(hero: String) -> void:
    if is_instance_valid(selected_hero_label):
        selected_hero_label.text = "ВЫБРАН: " + hero.to_upper()


func _build_pause_menu() -> void:
    pause_layer = CanvasLayer.new()
    pause_layer.layer = 40
    pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(pause_layer)
    var shade := ColorRect.new()
    shade.color = Color(0.02, 0.03, 0.045, 0.88)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    pause_layer.add_child(shade)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(470, 430)
    center.add_child(panel)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 14)
    panel.add_child(col)
    var title := Label.new()
    title.text = "ПАУЗА"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 34)
    col.add_child(title)
    var resume := _make_button("ПРОДОЛЖИТЬ", Vector2.ZERO, Vector2(0, 54))
    resume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    resume.pressed.connect(_toggle_pause)
    col.add_child(resume)
    var settings := _make_button("НАСТРОЙКИ", Vector2.ZERO, Vector2(0, 46))
    settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    settings.pressed.connect(_open_settings_menu)
    col.add_child(settings)
    for slot in range(1, 4):
        var slot_row := HBoxContainer.new()
        slot_row.add_theme_constant_override("separation", 8)
        col.add_child(slot_row)
        var slot_label := Label.new()
        slot_label.text = "СЛОТ %d" % slot
        slot_label.custom_minimum_size.x = 82
        slot_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        slot_row.add_child(slot_label)
        var save := _make_button("СОХРАНИТЬ", Vector2.ZERO, Vector2(0, 44))
        save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        save.pressed.connect(_save_game.bind(slot))
        slot_row.add_child(save)
        var load := _make_button("ЗАГРУЗИТЬ", Vector2.ZERO, Vector2(0, 44))
        load.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        load.pressed.connect(_load_game.bind(slot))
        slot_row.add_child(load)
    var exit := _make_button("В ГЛАВНОЕ МЕНЮ", Vector2.ZERO, Vector2(0, 54))
    exit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    exit.pressed.connect(_return_to_menu)
    col.add_child(exit)
    pause_layer.visible = false

func _hero_model_path(hero: String) -> String:
    match hero:
        "Nico", "Sunny":
            return ""
        "Miku":
            return "res://assets/characters/anime_npcs/miku_nakano.glb"
        _:
            return ""


func _select_hero(hero: String) -> void:
    if not ["Nico", "Miku", "Sunny"].has(hero):
        push_error("Unknown playable hero: " + hero)
        return
    hero_name = hero
    GameData.active_hero = hero
    _update_hero_preview(hero)
    _replace_player_character_asset(hero)
    if is_instance_valid(selected_hero_label):
        selected_hero_label.text = "ВЫБРАН: " + hero.to_upper()
    _show_message("Выбран персонаж: " + hero)


func _replace_player_character_asset(hero: String) -> void:
    var placeholder := player_visual.get_node_or_null("StylizedHero") as Node3D
    if is_instance_valid(player_external_model):
        player_external_model.queue_free()
    player_external_model = null

    var path := _hero_model_path(hero)
    if path.is_empty():
        # Nico and Sunny use the game's articulated original character rig;
        # never substitute an unrelated VRoid model for either of them.
        if is_instance_valid(placeholder):
            placeholder.visible = true
        _apply_original_hero_appearance(hero)
        return

    if not ResourceLoader.exists(path):
        push_error("Required playable anime model is unavailable: " + path)
        if is_instance_valid(placeholder):
            placeholder.visible = true
        return
    if is_instance_valid(placeholder):
        placeholder.visible = false
    player_external_model = _instantiate_character_asset(path, player_visual, 2.2)
    if not is_instance_valid(player_external_model):
        push_error("Failed to instantiate playable anime character: " + path)
        if is_instance_valid(placeholder):
            placeholder.visible = true
        return
    player_external_model.name = "SelectedPlayableAnimeCharacter"
    _set_external_character_animation(player_external_model, false)


func _apply_original_hero_appearance(hero: String) -> void:
    if hero == "Nico":
        if is_instance_valid(shirt_material):
            shirt_material.albedo_color = Color(0.13, 0.20, 0.32)
        if is_instance_valid(hair_material):
            hair_material.albedo_color = Color(0.035, 0.028, 0.026)
        if is_instance_valid(pants_material):
            pants_material.albedo_color = Color(0.10, 0.12, 0.17)
    elif hero == "Sunny":
        if is_instance_valid(shirt_material):
            shirt_material.albedo_color = Color(0.72, 0.61, 0.39)
        if is_instance_valid(hair_material):
            hair_material.albedo_color = Color(0.20, 0.12, 0.075)
        if is_instance_valid(pants_material):
            pants_material.albedo_color = Color(0.24, 0.27, 0.25)



func _start_game() -> void:
    game_started = true
    # Gameplay is first-person: hide the third-person avatar to prevent the
    # camera from clipping through the head and shoulders.
    if is_instance_valid(player_visual):
        player_visual.visible = false
    if is_instance_valid(first_person_hands):
        first_person_hands.visible = true
        _rebuild_first_person_prop()
    camera_pivot.position = player.position + Vector3(0.0, 0.96, 0.0)
    camera.position = Vector3.ZERO
    start_layer.visible = false
    if is_instance_valid(character_select_layer):
        character_select_layer.hide()
    get_tree().paused = false
    _show_message("San Vero • Исследуй город и сельский район.")

func _toggle_pause() -> void:
    if not game_started:
        return
    game_paused = not game_paused
    if game_paused:
        if pause_layer == null:
            _build_pause_menu()
        pause_layer.visible = true
        get_tree().paused = true
    else:
        pause_layer.visible = false
        get_tree().paused = false

func _return_to_menu() -> void:
    game_paused = false
    game_started = false
    get_tree().paused = false
    pause_layer.visible = false
    start_layer.visible = true
    if is_instance_valid(character_select_layer):
        character_select_layer.hide()
    player.global_position = Vector3(0.0, 1.15, 13.0)
    player.visible = true
    if is_instance_valid(player_visual):
        player_visual.visible = true
    if is_instance_valid(first_person_hands):
        first_person_hands.visible = false
    camera_pivot.position = player.position + Vector3(0.0, 1.35, 0.0)
    camera.position = Vector3(0.0, 0.0, 5.8)
    active_vehicle = null

func _save_game(slot: int) -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("player", "position", player.global_position)
    cfg.set_value("player", "hero", hero_name)
    cfg.set_value("world", "clock", clock)
    cfg.set_value("world", "money", money)
    var result := cfg.save("user://san_vero_save_%d.cfg" % slot)
    _show_message("Сохранение в слот %d готово." % slot if result == OK else "Не удалось сохранить игру.")
    _toggle_pause()

func _load_game(slot: int) -> void:
    var cfg := ConfigFile.new()
    var result := cfg.load("user://san_vero_save_%d.cfg" % slot)
    if result != OK:
        _show_message("Слот %d пока пуст." % slot)
        return
    player.global_position = cfg.get_value("player", "position", Vector3(0.0, 1.15, 13.0))
    clock = float(cfg.get_value("world", "clock", 9.0))
    money = int(cfg.get_value("world", "money", 250))
    _show_message("Загружен слот %d." % slot)
    _toggle_pause()

func _show_message(text_value: String) -> void:
    if message_label:
        message_label.text = text_value
        message_timer = 4.0

func _make_button(text_value: String, at: Vector2, minimum: Vector2) -> Button:
    var button := Button.new()
    button.text = text_value
    button.position = at
    button.custom_minimum_size = minimum
    button.add_theme_font_size_override("font_size", 15)
    button.add_theme_color_override("font_color", Color(0.93, 0.97, 0.97))
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.20, 0.21, 0.19, 0.97)
    normal.border_color = Color(0.58, 0.52, 0.41)
    normal.set_border_width_all(1)
    normal.set_corner_radius_all(9)
    normal.content_margin_left = 14
    normal.content_margin_right = 14
    normal.content_margin_top = 10
    normal.content_margin_bottom = 10
    button.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color(0.31, 0.29, 0.24, 1.0)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", hover)
    return button

func _mesh_box(node_name: String, pos: Vector3, dims: Vector3, tint: Color, solid: bool) -> void:
    var parent: Node3D = self
    if solid:
        var body := StaticBody3D.new()
        body.name = node_name
        body.position = pos
        add_child(body)
        _add_box_visual(body, Vector3.ZERO, dims, tint)
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = dims
        collision.shape = shape
        body.add_child(collision)
    else:
        var mesh_node := MeshInstance3D.new()
        mesh_node.name = node_name
        var mesh := BoxMesh.new()
        mesh.size = dims
        mesh_node.mesh = mesh
        mesh_node.position = pos
        var mat := StandardMaterial3D.new()
        mat.albedo_color = tint
        mesh_node.material_override = mat
        add_child(mesh_node)

func _add_box_visual(parent: Node3D, pos: Vector3, dims: Vector3, tint: Color) -> void:
    var mesh_node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = dims
    mesh_node.mesh = mesh
    mesh_node.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    mat.roughness = 0.86
    mesh_node.material_override = mat
    parent.add_child(mesh_node)

func _mesh_cylinder(node_name: String, pos: Vector3, radius: float, height: float, tint: Color, solid: bool) -> void:
    var parent: Node3D = self
    if solid:
        var body := StaticBody3D.new()
        body.name = node_name
        body.position = pos
        add_child(body)
        _mesh_cylinder_child(body, Vector3.ZERO, radius, height, tint)
        var collision := CollisionShape3D.new()
        var shape := CylinderShape3D.new()
        shape.radius = radius
        shape.height = height
        collision.shape = shape
        body.add_child(collision)
    else:
        var mesh_node := MeshInstance3D.new()
        var mesh := CylinderMesh.new()
        mesh.top_radius = radius
        mesh.bottom_radius = radius
        mesh.height = height
        mesh_node.mesh = mesh
        mesh_node.position = pos
        var mat := StandardMaterial3D.new()
        mat.albedo_color = tint
        mesh_node.material_override = mat
        add_child(mesh_node)

func _mesh_cylinder_child(parent: Node3D, pos: Vector3, radius: float, height: float, tint: Color) -> void:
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
    parent.add_child(node)

func _mesh_sphere(node_name: String, pos: Vector3, radius: float, tint: Color, solid: bool) -> void:
    var node := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    node.mesh = mesh
    node.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    node.material_override = mat
    add_child(node)

func _capsule_visual(parent: Node3D, pos: Vector3, radius: float, height: float, tint: Color) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    node.mesh = mesh
    node.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    node.material_override = mat
    parent.add_child(node)
    return node

func _mesh_sphere_child(parent: Node3D, pos: Vector3, radius: float, tint: Color) -> void:
    var node := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    node.mesh = mesh
    node.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    node.material_override = mat
    parent.add_child(node)

func _world_label(text_value: String, pos: Vector3, font_size: int) -> void:
    var label := Label3D.new()
    label.text = text_value
    label.position = pos
    label.font_size = font_size
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.modulate = Color(0.96, 0.89, 0.68)
    add_child(label)
