extends CharacterBody3D
class_name SanVeroVehicle

@export_enum("car", "boat") var vehicle_kind: String = "car"
@export var max_speed: float = 18.0
@export var acceleration: float = 12.0
@export var turn_speed: float = 1.8
@export var water_level: float = 0.25

var driver: SanVeroPlayer = null
var _speed: float = 0.0

func _ready() -> void:
    add_to_group("vehicles")

func set_driver(player: SanVeroPlayer) -> void:
    driver = player

func clear_driver() -> void:
    driver = null
    _speed = 0.0

func _physics_process(delta: float) -> void:
    if driver == null:
        velocity = Vector3.ZERO
        return

    var throttle := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
    var steering := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
    var driver_stats := GameData.get_hero_stats(driver.active_hero)
    var driving_factor := 0.75 + float(driver_stats["driving"]) * 0.05
    _speed = move_toward(_speed, throttle * max_speed * driving_factor, acceleration * driving_factor * delta)

    if absf(_speed) > 0.15:
        rotation.y -= steering * turn_speed * delta * signf(_speed)

    var forward := -global_basis.z
    velocity.x = forward.x * _speed
    velocity.z = forward.z * _speed

    if vehicle_kind == "boat":
        global_position.y = lerpf(global_position.y, water_level, minf(delta * 3.0, 1.0))
        velocity.y = 0.0
    else:
        if not is_on_floor():
            velocity.y -= 16.0 * delta
        else:
            velocity.y = 0.0

    move_and_slide()
