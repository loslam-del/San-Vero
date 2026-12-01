extends Node
signal track_changed(track_name:String)
signal playback_changed(is_playing:bool)
var _player:AudioStreamPlayer
var volume_linear:float=0.72
var _tracks:Array[AudioStream]=[]
var _names:Array[String]=[]
var _index:int=-1
func _ready()->void:
    _player=AudioStreamPlayer.new()
    add_child(_player)
    set_volume(volume_linear)
    _player.finished.connect(play_next)
    reload_library()
func reload_library()->void:
    _tracks.clear()
    _names.clear()
    var directory:=DirAccess.open("res://music")
    if directory==null:return
    for filename in directory.get_files():
        var lower:=filename.to_lower()
        if lower.ends_with(".ogg") or lower.ends_with(".mp3") or lower.ends_with(".wav"):
            var stream:=load("res://music/"+filename) as AudioStream
            if stream!=null:
                _tracks.append(stream)
                _names.append(filename.get_basename())
    if _index>=_tracks.size():_index=-1
func play_pause()->void:
    if _tracks.is_empty():
        playback_changed.emit(false)
        return
    if _player.playing:
        _player.stream_paused=true
        playback_changed.emit(false)
    elif _player.stream!=null and _player.stream_paused:
        _player.stream_paused=false
        playback_changed.emit(true)
    else:play_next()
func play_next()->void:
    if _tracks.is_empty():return
    _index=(_index+1)%_tracks.size()
    _player.stream=_tracks[_index]
    _player.stream_paused=false
    _player.play()
    track_changed.emit(current_track_name())
    playback_changed.emit(true)
func play_previous()->void:
    if _tracks.is_empty():return
    _index=(_index-1+_tracks.size())%_tracks.size()
    _player.stream=_tracks[_index]
    _player.stream_paused=false
    _player.play()
    track_changed.emit(current_track_name())
    playback_changed.emit(true)
func current_track_name()->String:
    if _index<0 or _index>=_names.size():return "Трек не выбран"
    return _names[_index]
func has_tracks()->bool:
    return not _tracks.is_empty()

func set_volume(value: float) -> void:
    volume_linear = clampf(value, 0.0, 1.0)
    if is_instance_valid(_player):
        _player.volume_db = -80.0 if volume_linear <= 0.001 else linear_to_db(volume_linear)
