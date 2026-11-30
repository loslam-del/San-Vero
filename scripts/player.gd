extends CharacterBody3D
class_name SanVeroPlayer
signal stats_changed(hunger:float,thirst:float)
signal discovered_secret(secret_name:String)
signal hero_changed(hero_name:String)
signal interact_pressed
@export var acceleration:float=18.0
@export var gravity:float=18.0
@export var hunger_loss_per_minute:float=1.8
@export var thirst_loss_per_minute:float=2.8
var hunger:float=100.0
var thirst:float=100.0
var stamina:float=100.0
var health:float=100.0
var active_vehicle:SanVeroVehicle=null
var active_hero:String="Niko"
var _stats_clock:float=0.0
var _nearby_vehicle:SanVeroVehicle=null
var _jump_velocity:float=6.5
func _ready()->void:
    add_to_group("player")
    active_hero=GameData.active_hero
    _apply_hero_appearance()
func _physics_process(delta:float)->void:
    if active_vehicle!=null:
        if Input.is_action_just_pressed("interact"):exit_vehicle()
        return
    if Input.is_action_just_pressed("switch_character"):switch_hero()
    if Input.is_action_just_pressed("interact"):interact_pressed.emit()
    var input_vector:=Input.get_vector("move_left","move_right","move_forward","move_back")
    var direction:=Vector3(input_vector.x,0.0,input_vector.y)
    if direction.length()>1.0:direction=direction.normalized()
    var stats:=GameData.get_hero_stats(active_hero)
    var current_speed:=3.0+float(stats["speed"])*0.5
    if hunger<20.0 or thirst<20.0:current_speed*=0.65
    var sprinting:=Input.is_action_pressed("sprint") and stamina>0.0 and direction.length()>0.1
    if sprinting:
        current_speed*=1.65
        stamina=maxf(0.0,stamina-(18.0/maxf(1.0,float(stats["endurance"])/5.0))*delta)
    else:
        stamina=minf(100.0,stamina+(10.0+float(stats["endurance"]))*delta)
    velocity.x=move_toward(velocity.x,direction.x*current_speed,acceleration*delta)
    velocity.z=move_toward(velocity.z,direction.z*current_speed,acceleration*delta)
    if is_on_floor():
        velocity.y=0.0
        if Input.is_action_just_pressed("jump"):velocity.y=_jump_velocity+float(stats["agility"])*0.12
    else:velocity.y-=gravity*delta
    move_and_slide()
    _stats_clock+=delta
    if _stats_clock>=1.0:
        _stats_clock=0.0
        hunger=maxf(0.0,hunger-hunger_loss_per_minute/60.0)
        thirst=maxf(0.0,thirst-thirst_loss_per_minute/60.0)
        stats_changed.emit(hunger,thirst)
    if Input.is_action_just_pressed("interact") and _nearby_vehicle!=null:enter_vehicle(_nearby_vehicle)
func switch_hero()->void:
    var heroes:=["Niko","Sunny","Miku"]
    var index:=heroes.find(active_hero)
    active_hero=heroes[(index+1)%heroes.size()]
    GameData.active_hero=active_hero
    _apply_hero_appearance()
    hero_changed.emit(active_hero)
func _apply_hero_appearance()->void:
    var mesh:=get_node_or_null("MeshInstance3D") as MeshInstance3D
    if mesh==null:return
    var material:=StandardMaterial3D.new()
    match active_hero:
        "Sunny":material.albedo_color=Color(0.95,0.72,0.2)
        "Miku":material.albedo_color=Color(0.9,0.35,0.62)
        _:material.albedo_color=Color(0.22,0.55,0.85)
    mesh.material_override=material
func set_nearby_vehicle(vehicle:SanVeroVehicle)->void:_nearby_vehicle=vehicle
func enter_vehicle(vehicle:SanVeroVehicle)->void:
    if vehicle==null or not is_instance_valid(vehicle):return
    active_vehicle=vehicle
    vehicle.set_driver(self)
    visible=false
func exit_vehicle()->void:
    if active_vehicle==null:return
    var old_vehicle:=active_vehicle
    active_vehicle=null
    old_vehicle.clear_driver()
    global_position=old_vehicle.global_position+old_vehicle.global_basis.x*2.0+Vector3.UP
    visible=true
func consume_food(amount:float=30.0)->void:
    hunger=minf(100.0,hunger+amount)
    stats_changed.emit(hunger,thirst)
func drink_water(amount:float=35.0)->void:
    thirst=minf(100.0,thirst+amount)
    stats_changed.emit(hunger,thirst)
func take_damage(amount: float) -> void:
    if amount <= 0.0 or health <= 0.0:
        return
    health = maxf(0.0, health - amount)
    var world := get_parent()
    if world != null and world.has_method("spawn_blood_effect"):
        world.spawn_blood_effect(global_position + Vector3.UP * 0.05, clampf(amount / 25.0, 0.2, 1.0))

func heal(amount: float) -> void:
    health = minf(100.0, health + maxf(0.0, amount))

func discover_secret(secret_name:String)->void:
    discovered_secret.emit(secret_name)
    GameData.add_secret(secret_name)
