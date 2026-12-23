extends SceneTree
## Run with --headless --script res://tests/RadioTest.gd. Synthetic silence,
## unique filenames and an isolated source folder keep all real takes untouched.
const Radio=preload("res://narrative/Radio.gd")
var checks:=0
var failures:=0

func _initialize():
	run.call_deferred()

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("Radio failure • ",what)

func sample(path:String,sample_count:int):
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=16000
	wav.stereo=false
	var pcm=PackedByteArray()
	pcm.resize(sample_count*2)
	pcm.fill(0)
	wav.data=pcm
	check(wav.save_to_wav(path)==OK,"Write temporary PCM")

func run():
	var radio=Radio.new()
	var buses=AudioServer.bus_count
	root.add_child(radio)
	check(AudioServer.bus_count==buses+1,"Dialogue bus added")
	check(radio.lines.size()==54,"All 54 cues in dialogue script")
	var files={}
	for id in radio.lines:
		var line=radio.lines[id]
		check(line.id==id and line.file==id+".wav" and not files.has(line.file),"Unique WAV basename "+id)
		files[line.file]=true
		check(radio.cast.people.has(line.speaker) and line.seconds>0.05 and line.direction!="","Actor and timing "+id)
		check(line.subtitle_en!="" and line.subtitle_ar!="" and line.en!="" and line.ar!="","Bilingual fallback "+id)
		check(id in radio.ids(int(line.chapter),line.scene),"Scene membership "+id)
	var clean="radio-test-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	var base="user://"+clean+"/"
	check(DirAccess.make_dir_recursive_absolute(base+"ar")==OK,"Isolated temporary directory")
	radio.source=base
	var key="ENG_CH00_001"
	var fake=clean+".wav"
	# Override only the in-memory copy. Even an existing user voice pack cannot
	# shadow this fixture or have a file replaced by it.
	radio.lines[key].file=fake
	var expected=float(radio.lines[key].seconds)
	check(radio.resolve(key,"ar")==null,"No audio available")
	check(is_equal_approx(radio.play(key,"ar"),expected),"Missing WAV uses estimate")
	check(radio.current==key and not radio.has_audio,"Subtitles remain active without a WAV")
	radio.tick(expected-.1)
	check(radio.current==key and radio.left>0.,"Subtitle hold")
	radio.tick(.2)
	check(radio.current=="" and radio.left==0.,"Subtitle timeout")
	check(radio.play("UNKNOWN","en")==0. and radio.current=="","Invalid cue ignored")
	sample(base+fake,16000)
	sample(base+"ar/"+fake,8000)
	var ar=radio.resolve(key,"ar")
	var en=radio.resolve(key,"en")
	check(ar!=null and is_equal_approx(ar.get_length(),.5),"Language folder wins over shared file")
	check(en!=null and is_equal_approx(en.get_length(),1.),"Shared WAV when language missing")
	check(is_equal_approx(radio.play(key,"ar"),.75),"WAV duration plus tail")
	check(radio.has_audio and is_equal_approx(radio.left,.75),"Localized WAV active")
	# In ordinary headless runs Radio never starts a stream. Enable the dummy
	# player briefly to exercise actual pause routing and the audio filter.
	radio.test_silent=false
	radio.play(key,"en")
	check(radio.active==radio.speaker and AudioServer.is_bus_effect_enabled(radio.bus,0),"Filtered engineer")
	var hold=radio.left
	radio.pause(true)
	await process_frame
	await process_frame
	# As in Main._process, the dialogue clock is not ticked during pause.
	check(radio.active.stream_paused and radio.left==hold,"Pause held")
	radio.pause(false)
	check(not radio.active.stream_paused,"Resume")
	radio.lines[key].bus="memory"
	radio.play(key,"en",Vector3(2.,1.,3.))
	check(radio.active==radio.field and radio.field.global_position==Vector3(2.,1.,3.),"World source")
	check(not AudioServer.is_bus_effect_enabled(radio.bus,0),"Clean memory channel")
	radio.stop()
	radio.test_silent=true
	radio.play(key,"en")
	radio.tick(1.24)
	check(radio.current==key,"Hold through padded duration")
	radio.tick(.02)
	check(radio.current=="" and not radio.has_audio,"Automatic end of recorded cue")
	# Let the dummy mixer finish releasing its asynchronous playback handles.
	radio.speaker.stream=null
	radio.field.stream=null
	await create_timer(.25).timeout
	radio.free()
	check(AudioServer.bus_count==buses,"Dialogue bus removed")
	for f in [base+"ar/"+fake,base+fake,base+"ar",base.trim_suffix("/")]:
		check(DirAccess.remove_absolute(f)==OK,"Remove temporary fixture")
	print("Radio checks ",checks," / failures ",failures)
	quit(1 if failures else 0)
