extends CharacterBody3D
class_name SanVeroPlayer

signal stats_changed(hunger: float, thirst: float)
signal discovered_secret(secret_name: String)

@export var walk_speed: float = 5.5
@export var acceleration: float = 18.0
@export var gravity: float = 18.0
@export var hunger_loss_per_minute: float = 1.8
@export var thirst_loss_per_minute: float = 2.8

var hunger: float = 100.0
var thirst: float = 100.0
var active_vehicle: SanVeroVehicle = null
var _stats_clock: float = 0.0
var _nearby_vehicle: SanVeroVehicle = null
var _camera: Camera3D

func _ready() -> void:
    _camera = get_node_or_null("Camera3D")
    add_to_group("player")

func _physics_process(delta: float) -> void:
    if active_vehicle != null:
        global_position = active_vehicle.global_position + Vector3.UP * 1.2
        if Input.is_action_just_pressed("interact"):
            exit_vehicle()
        return

    var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var direction := Vector3(input_vector.x, 0.0, input_vector.y)
    if direction.length() > 1.0:
        direction = direction.normalized()

    var current_speed := walk_speed
    if hunger < 20.0 or thirst < 20.0:
        current_speed *= 0.65
    velocity.x = move_toward(velocity.x, direction.x * current_speed, acceleration * delta)
    velocity.z = move_toward(velocity.z, direction.z * current_speed, acceleration * delta)
    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = 0.0
    move_and_slide()

    _stats_clock += delta
    if _stats_clock >= 1.0:
        _stats_clock = 0.0
        hunger = maxf(0.0, hunger - hunger_loss_per_minute / 60.0)
        thirst = maxf(0.0, thirst - thirst_loss_per_minute / 60.0)
        stats_changed.emit(hunger, thirst)
        if hunger <= 0.0 or thirst <= 0.0:
            walk_speed = 3.2
        else:
            walk_speed = 5.5

    if Input.is_action_just_pressed("interact") and _nearby_vehicle != null:
        enter_vehicle(_nearby_vehicle)

func set_nearby_vehicle(vehicle: SanVeroVehicle) -> void:
    _nearby_vehicle = vehicle

func enter_vehicle(vehicle: SanVeroVehicle) -> void:
    if vehicle == null or not is_instance_valid(vehicle):
        return
    active_vehicle = vehicle
    vehicle.set_driver(self)
    visible = false

func exit_vehicle() -> void:
    if active_vehicle == null:
        return
    var old_vehicle := active_vehicle
    active_vehicle = null
    old_vehicle.clear_driver()
    global_position = old_vehicle.global_position + old_vehicle.global_basis.x * 2.0 + Vector3.UP
    visible = true

func consume_food(amount: float = 30.0) -> void:
    hunger = minf(100.0, hunger + amount)
    stats_changed.emit(hunger, thirst)

func drink_water(amount: float = 35.0) -> void:
    thirst = minf(100.0, thirst + amount)
    stats_changed.emit(hunger, thirst)

func discover_secret(secret_name: String) -> void:
    discovered_secret.emit(secret_name)
