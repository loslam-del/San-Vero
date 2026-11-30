extends Node3D
class_name SanVeroEventDirector
signal event_message(message:String)
signal anomaly_discovered(anomaly_name:String)
var _timer:Timer
var _life_timer:Timer
var _active_area:Area3D
var _active_name:String=""
var _events:Array[String]=["Странный радиосигнал","Свет в пустом окне","Следы, которые обрываются","Неизвестный объект на берегу","Тень возле старого моста","Повторяющийся сигнал из-под земли","Непонятное свечение в лесу"]
func _ready()->void:
    randomize()
    _timer=Timer.new()
    _timer.one_shot=true
    add_child(_timer)
    _timer.timeout.connect(_start_random_event)
    _life_timer=Timer.new()
    _life_timer.one_shot=true
    add_child(_life_timer)
    _life_timer.timeout.connect(_remove_active_event)
    _schedule_next()
func _schedule_next()->void:
    _timer.wait_time=randf_range(75.0,145.0)
    _timer.start()
func _start_random_event()->void:
    if is_instance_valid(_active_area):
        _schedule_next()
        return
    _active_name=_events.pick_random()
    var player:=get_tree().get_first_node_in_group("player") as Node3D
    var center:=player.global_position if player!=null else Vector3.ZERO
    _active_area=Area3D.new()
    _active_area.name="UnexplainedAnomaly"
    _active_area.position=center+Vector3(randf_range(-24,24),0.8,randf_range(-24,24))
    var collision:=CollisionShape3D.new()
    var sphere:=SphereShape3D.new()
    var observation:=5.0
    if player is SanVeroPlayer:
        var hero_player:=player as SanVeroPlayer
        observation=float(GameData.get_hero_stats(hero_player.active_hero)["observation"])
    sphere.radius=2.8+observation*0.35
    collision.shape=sphere
    _active_area.add_child(collision)
    var orb:=MeshInstance3D.new()
    var orb_mesh:=SphereMesh.new()
    orb_mesh.radius=0.55
    orb_mesh.height=1.1
    orb.mesh=orb_mesh
    var material:=StandardMaterial3D.new()
    material.albedo_color=Color(0.35,0.85,1.0,0.75)
    material.emission_enabled=true
    material.emission=Color(0.15,0.65,1.0)
    material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    orb.material_override=material
    _active_area.add_child(orb)
    var light:=OmniLight3D.new()
    light.light_color=Color(0.2,0.7,1.0)
    light.light_energy=1.8
    light.omni_range=7.0
    _active_area.add_child(light)
    add_child(_active_area)
    _active_area.body_entered.connect(_on_anomaly_entered)
    event_message.emit("Аномальное событие: "+_active_name+". Проверь окрестности.")
    _life_timer.start(100.0)
    _schedule_next()
func _on_anomaly_entered(body:Node3D)->void:
    if not body.is_in_group("player") or _active_name=="":return
    var found:=_active_name
    anomaly_discovered.emit(found)
    event_message.emit("Аномалия исследована: "+found)
    GameData.add_secret(found)
    _remove_active_event()
func _remove_active_event()->void:
    _life_timer.stop()
    if is_instance_valid(_active_area):_active_area.queue_free()
    _active_area=null
    _active_name=""
