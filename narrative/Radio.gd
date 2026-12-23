extends Node
## The WAV resolver works both in editor and next to a standalone executable.
const BASE="res://audio/voice/"
var lines:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://narrative/lines.json"))
var cast:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://narrative/cast.json"))
var current:String=""
var left:=0.
var total:=0.
var has_audio:=false
var speaker=AudioStreamPlayer.new()
var field=AudioStreamPlayer3D.new()
var active
var filter=AudioEffectBandPassFilter.new()
var source=BASE
var bus:=0
var test_silent:=DisplayServer.get_name()=="headless"

func _ready():
	AudioServer.add_bus()
	bus=AudioServer.bus_count-1
	AudioServer.set_bus_name(bus,"NexusDialogue")
	filter.cutoff_hz=1760.
	filter.resonance=.22
	AudioServer.add_bus_effect(bus,filter)
	add_child(speaker)
	add_child(field)
	speaker.bus="NexusDialogue"
	field.bus="NexusDialogue"
	field.unit_size=9.
	field.max_db=-.2
	field.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	field.panning_strength=.67
	active=speaker

func _exit_tree():
	if bus>0 and bus<AudioServer.bus_count:AudioServer.remove_bus(bus)

func ids(ch:int,scene:String)->Array:
	var keys=[]
	for key in lines:
		if lines[key].scene==scene and int(lines[key].chapter)==ch: keys.append(key)
	return keys

func resolve(id:String,language:String):
	var name_=lines[id].file
	var dirs=["user://voice/",source]
	if not OS.has_feature("web"):
		dirs.push_front(OS.get_executable_path().get_base_dir()+"/voice/")
	for folder in dirs:
		for name_path in [language+"/"+name_,name_]:
			var path=folder+name_path
			if FileAccess.file_exists(path):
				var bytes=FileAccess.get_file_as_bytes(path)
				if bytes.size()>44 and bytes.slice(0,4).get_string_from_ascii()=="RIFF":
					var clip=AudioStreamWAV.load_from_buffer(bytes)
					if clip and clip.get_length()>.05:
						clip.loop_mode=AudioStreamWAV.LOOP_DISABLED
						return clip
			if path.begins_with("res://") and ResourceLoader.exists(path):
				var stream=load(path)
				if stream is AudioStreamWAV and stream.get_length()>.05:return stream
	return null

func play(id:String,lang:String,location=Vector3.INF)->float:
	stop()
	if not lines.has(id):return 0.
	current=id
	var data=lines[id]
	var clip=resolve(id,lang)
	has_audio=clip!=null
	total=clip.get_length()+.25 if clip else float(data.seconds)
	left=total
	if has_audio and not test_silent:
		var spatial=location!=Vector3.INF and data.bus in ["memory","intercom","near"]
		active=field if spatial else speaker
		AudioServer.set_bus_effect_enabled(bus,0,data.bus in ["intercom","radio"])
		if spatial:field.global_position=location
		active.stream=clip
		active.play()
	return total

func pause(on:bool):
	if active:active.stream_paused=on

func tick(dt:float):
	if current=="":return
	left-=dt
	if has_audio and not test_silent and active.playing:
		left=maxf(left,total-active.get_playback_position())
	if left<=0:stop()

func stop():
	if active:
		active.stream_paused=false
		active.stop()
	current=""
	left=0.
	has_audio=false
