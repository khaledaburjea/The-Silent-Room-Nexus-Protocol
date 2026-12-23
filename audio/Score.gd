extends Node
## Crossfading original score and one-shot effects for OS Quest.
## Audio is authored in stereo. The city and ending loops include the rain bed.

const MUSIC := {
	"dawn": preload("res://audio/dawn.ogg"),
	"layer": preload("res://audio/layer.ogg"),
	"signals": preload("res://audio/signals.ogg"),
	"depth": preload("res://audio/depth.ogg"),
	"air": preload("res://audio/air.ogg"),
	"servers": preload("res://audio/servers.ogg"),
	"rain": preload("res://audio/rain.ogg"),
	"platform": preload("res://audio/platform.ogg"),

	"city": preload("res://audio/city.ogg"),
	"kernel": preload("res://audio/kernel.ogg"),
	"ending": preload("res://audio/ending.ogg")
}
const FX := {
	"boot": preload("res://audio/boot.wav"),
	"gate": preload("res://audio/gate.wav"),
	"irq": preload("res://audio/irq.wav"),
	"fork": preload("res://audio/fork.wav"),
	"reap": preload("res://audio/reap.wav"),
	"switch": preload("res://audio/switch.wav"),
	"dispatch": preload("res://audio/dispatch.wav"),
	"quantum": preload("res://audio/quantum.wav"),
	"lock": preload("res://audio/lock.wav"),
	"unlock": preload("res://audio/unlock.wav"),
	"alarm": preload("res://audio/alarm.wav"),
	"safe": preload("res://audio/safe.wav"),
	"unsafe": preload("res://audio/unsafe.wav"),

	"tap": preload("res://audio/tap.wav"),
	"bad": preload("res://audio/bad.wav"),
	"ok": preload("res://audio/ok.wav"),
	"solve": preload("res://audio/solve.wav"),
	"step": preload("res://audio/step.wav"),
	"ping": preload("res://audio/ping.wav"),
	"walk": preload("res://audio/walk.wav"),
	"dive": preload("res://audio/dive.wav"),
	"surface": preload("res://audio/surface.wav"),
	"lift": preload("res://audio/lift.wav"),
	"voice": preload("res://audio/voice.wav")
}
const FOREGROUND := ["dive", "surface", "solve", "lift", "voice"]
const FADE_SECONDS := 1.18

# Skip real-time mixing in non-rendering test runs. Movie capture uses
# its own mixer alongside an active display driver.
var _silent_test := DisplayServer.get_name()=="headless"
const AMBIENT=["air","platform","rain","servers"]
var _amb:="off"
var talk:=false
var fx_gain:=0.
var music_gain:=0.
var env_gain:=0.
var _state := "off"
var _stems := {}
var _gains := {}
var _effects := {}
var _duck := 0.0
var _variation := RandomNumberGenerator.new()


func _ready() -> void:
	_variation.seed = 2087
	for id in MUSIC:
		var player := AudioStreamPlayer.new()
		var track: AudioStreamOggVorbis = MUSIC[id]
		track.loop = true
		player.stream = track
		player.volume_db = -80.0
		add_child(player)
		_stems[id] = player
		_gains[id] = 0.0
	for id in FX:
		var player := AudioStreamPlayer.new()
		player.stream = FX[id]
		player.max_polyphony = 1 if id in FOREGROUND else 2
		add_child(player)
		_effects[id] = player


func mode(id: String) -> void:
	if _silent_test or id == _state or (id != "off" and not MUSIC.has(id)):
		return
	_state = id
	if id != "off":
		var next: AudioStreamPlayer = _stems[id]
		if not next.playing:
			next.play()


func cue(id: String) -> void:
	if _silent_test or not _effects.has(id):
		return
	var sound: AudioStreamPlayer = _effects[id]
	if id == "walk" or id == "step":
		sound.pitch_scale = _variation.randf_range(0.89, 1.08)
		sound.volume_db = _variation.randf_range(-2.0, 0.0)
	sound.volume_db=fx_gain
	sound.play()


func _process(delta: float) -> void:
	var foreground := talk
	for id in FOREGROUND:
		if _effects[id].playing:
			foreground = true
			break
	# Briefly make space for transition cues. Return to full gain more slowly.
	_duck = move_toward(_duck, -8.5 if foreground else 0.0, delta * (58.0 if foreground else 7.5))
	for id in MUSIC:
		var player: AudioStreamPlayer = _stems[id]
		var blend := move_toward(_gains[id], 1.0 if id == _state or id == _amb else 0.0, delta / FADE_SECONDS)
		_gains[id] = blend
		if blend > 0.0:
			player.volume_db = linear_to_db(sin(blend * PI * 0.5)) + _duck + (env_gain if id in AMBIENT else music_gain)
		elif player.playing:
			player.volume_db = -80.0
			player.stop()

func atmosphere(key:String):
	if _silent_test or _amb==key:return
	_amb=key
	if _amb in AMBIENT and not _stems[_amb].playing:_stems[_amb].play()

func db(value):
	return -80. if value<=0 else linear_to_db(value*.01)

func configure(options:Dictionary):
	AudioServer.set_bus_volume_db(0,db(options.master))
	var chan=AudioServer.get_bus_index("NexusDialogue")
	if chan>0:AudioServer.set_bus_volume_db(chan,db(options.dialogue))
	fx_gain=db(options.effects)
	music_gain=db(options.music)
	env_gain=db(options.ambience)
	for id in _effects:_effects[id].volume_db=fx_gain

# A close request can arrive while a crossfade still owns two Ogg playbacks.
# Stop every bus before the tree leaves, then let the mixer drain in Main.
func finish():
	set_process(false)
	for player in _stems.values()+_effects.values():
		player.stop()
		player.stream=null
	_state="off"
	_amb="off"
