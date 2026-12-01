extends Node
signal day_changed(new_day: int)
var current_day:int=1
var elapsed_day_seconds:float=0.0
var day_length_seconds:float=600.0
var active_hero:String="Miku"
var money:int=100
var discovered_secrets:Array=[]
var completed_city_jobs:Array=[]
const HERO_STATS={
"Miku":{"strength":4,"speed":5,"endurance":5,"agility":6,"driving":7,"observation":10},
"Shibu":{"strength":8,"speed":5,"endurance":8,"agility":4,"driving":5,"observation":5},
"Vivi":{"strength":4,"speed":8,"endurance":5,"agility":9,"driving":5,"observation":6},
"Vita":{"strength":5,"speed":7,"endurance":6,"agility":7,"driving":6,"observation":8},
"Victoria":{"strength":6,"speed":6,"endurance":7,"agility":6,"driving":8,"observation":7}
}
func advance_time(delta:float)->void:
    elapsed_day_seconds+=delta
    while elapsed_day_seconds>=day_length_seconds:
        elapsed_day_seconds-=day_length_seconds
        current_day+=1
        day_changed.emit(current_day)
func get_game_hour() -> int:
    return int(floor((elapsed_day_seconds / maxf(1.0, day_length_seconds)) * 24.0)) % 24

func get_hero_stats(hero_name:String="")->Dictionary:
    var key:=hero_name if hero_name!="" else active_hero
    return HERO_STATS.get(key,HERO_STATS["Miku"]).duplicate(true)
func add_secret(secret_name:String)->void:
    if not discovered_secrets.has(secret_name):
        discovered_secrets.append(secret_name)
func complete_city_job(job_id: String, reward: int) -> bool:
    if completed_city_jobs.has(job_id):
        return false
    completed_city_jobs.append(job_id)
    money += reward
    return true
func save_slot(slot:int,state:Dictionary)->bool:
    if slot<1 or slot>3:return false
    var cfg:=ConfigFile.new()
    cfg.set_value("world","day",current_day)
    cfg.set_value("world","elapsed_day_seconds",elapsed_day_seconds)
    cfg.set_value("world","money",money)
    cfg.set_value("world","discovered_secrets",discovered_secrets)
    cfg.set_value("world","completed_city_jobs",completed_city_jobs)
    cfg.set_value("player","hero",str(state.get("hero",active_hero)))
    cfg.set_value("player","position",state.get("position",Vector3.ZERO))
    cfg.set_value("player","hunger",float(state.get("hunger",100.0)))
    cfg.set_value("player","thirst",float(state.get("thirst",100.0)))
    cfg.set_value("player","stamina",float(state.get("stamina",100.0)))
    return cfg.save("user://save_slot_%d.cfg"%slot)==OK
func load_slot(slot:int)->Dictionary:
    if slot<1 or slot>3:return {}
    var cfg:=ConfigFile.new()
    if cfg.load("user://save_slot_%d.cfg"%slot)!=OK:return {}
    current_day=int(cfg.get_value("world","day",1))
    elapsed_day_seconds=float(cfg.get_value("world","elapsed_day_seconds",0.0))
    money=int(cfg.get_value("world","money",100))
    discovered_secrets=cfg.get_value("world","discovered_secrets",[])
    completed_city_jobs=cfg.get_value("world","completed_city_jobs",[])
    active_hero=str(cfg.get_value("player","hero","Miku"))
    return {"hero":active_hero,"position":cfg.get_value("player","position",Vector3(0,1,8)),"hunger":float(cfg.get_value("player","hunger",100.0)),"thirst":float(cfg.get_value("player","thirst",100.0)),"stamina":float(cfg.get_value("player","stamina",100.0))}
func has_save(slot:int)->bool:
    return FileAccess.file_exists("user://save_slot_%d.cfg"%slot)
