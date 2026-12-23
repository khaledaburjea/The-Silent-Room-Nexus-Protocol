extends Node
## Nexus's one authoritative story state. A checkpoint names the next playable
## task, never an unfinished camera tween or an input event to reproduce.
const A=preload("res://core/Atlas.gd")
const P=preload("res://core/Profile.gd")
const END=["link","isolate","haven","audit"]
var profile=P.new()
var run={}
var opts={}
var lang="ar"
var cam=Camera3D.new()
var score=preload("res://audio/Score.gd").new()
var radio=preload("res://narrative/Radio.gd").new()
var reel
var reel_from=""
var player=preload("res://narrative/Director.gd").new()
var walker
var ui
var room
var board
var stage=""
var modal=""
var previous=""
var mode="story"
var zone=0
var selection=0
var mission=0
var choice=""
var ask=""
var page=0
var binding=""
var stats={}
var now=0.
var age=0.
var saved=0.
var notice=""
var notice_life=0.
var dragging=false
var transit_start:Transform3D
var transit_fov:float
var transit=0.
var cut=0.
var restore_id=""
var ribbon=0.
var launching=false
var debug_story=false
var closing=false

func _ready():
	get_tree().auto_accept_quit=false
	debug_story="--tour" in OS.get_cmdline_user_args()
	if debug_story:profile.writes=false
	elif profile.writes:profile.read()
	opts=profile.options
	lang=opts.lang
	run=profile.run
	cam.near=.032
	cam.far=110
	add_child(cam)
	cam.make_current()
	add_child(score)
	add_child(radio)
	walker=load("res://core/Walker.gd").new()
	walker.step.connect(func():score.cue("walk"))
	ui=load("res://ui/Overlay.gd").new()
	ui.game=self
	add_child(ui)
	settings()
	menu()
	if profile.future:notify(t("A newer save is protected. This session cannot overwrite it.","ملف الحفظ من نسخة أحدث. لن تتم الكتابة فوقه."),8.)
	elif profile.fallback:notify(t("Previous save damaged. Loaded the last readable checkpoint.","تعذّر فتح الحفظ الأخير. تم تحميل آخر نقطة سليمة."))
	if debug_story:
		lang="en"
		new_game(0)
	elif OS.has_feature("web"):
		var launch=JavaScriptBridge.eval("new URLSearchParams(location.search).get('play')")
		if launch=="showcase":launch_case(2,3,"showcase")
		elif launch=="story":request_new(0)

func t(en,ar):
	return ar if lang=="ar" else en

func tr2(pair):
	return pair[1 if lang=="ar" else 0]

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():close_game()

func close_game():
	if closing:return
	closing=true
	set_process(false)
	set_process_input(false)
	if is_instance_valid(board):board.process_mode=Node.PROCESS_MODE_DISABLED
	radio.stop()
	score.finish()
	if DisplayServer.get_name()!="headless":
		await get_tree().create_timer(.30,true,false,true).timeout
	get_tree().quit()

func _exit_tree():
	if is_instance_valid(radio):radio.stop()
	player.g=null

func persist():
	profile.run=run
	if profile.save():saved=1.35
	elif profile.writes:notify(t("Storage unavailable. Keep this session open.","الحفظ غير متاح. أبقِ اللعبة مفتوحة."))

func settings():
	lang=opts.lang
	score.configure(opts)
	get_viewport().scaling_3d_scale=[.68,.88,1.][opts.quality]
	if is_instance_valid(room) and "reduced" in room:room.reduced=opts.motion or opts.flashes
	if is_instance_valid(board):
		board.lang=lang
		board.reduced=opts.motion or opts.flashes
		board.queue_redraw()

func notify(s,time=3.8):
	notice=s
	notice_life=time

func change(s):
	ribbon=0.
	stage=s
	age=0.
	dragging=false
	ui.clear()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func dispose(n):
	if is_instance_valid(n):
		n.process_mode=Node.PROCESS_MODE_DISABLED
		n.hide()
		n.queue_free()

func lobby_view():
	cam.position=Vector3(-2.45,1.78,-1.412)
	if not opts.motion:cam.position+=Vector3(.028*sin(now*.48),.018*sin(now*.64),0.)
	cam.look_at(Vector3(-2.49,1.99,-5.))
	cam.fov=58.

func menu():
	dispose(board)
	board=null
	player.active=false
	change("menu")
	modal=""
	choice=""
	mode="story"
	zone=0
	notice_life=0.
	restore_id=""
	radio.stop()
	construct(true,0)
	lobby_view()
	score.mode("city")
	score.atmosphere("off")
	cut=.55

func construct(home:bool,ch:int,ending=""):
	dispose(room)
	room=load("res://world/Suite.gd" if home else "res://world/Facility.gd").new()
	room.chapter=ch
	if "reduced" in room:room.reduced=opts.motion or opts.flashes
	if home:room.ending=ending
	add_child(room)
	move_child(ui,-1)
	walker.setup(room,cam,opts)

func soundscape():
	var hub=run.phase=="hub"
	var s=0 if hub else run.chapter
	var silent=s==3 and not run.evidence.has("c3")
	score.mode("off" if silent else A.MUSIC[s])
	score.atmosphere("off" if silent else A.BEDS[s])

func request_new(ch,quick=false,restart=false):
	selection=ch
	if run.is_empty():new_game(ch,quick)
	else:
		ask="restart" if restart else ("quick" if quick else "new")
		show_panel("confirm")

func new_game(ch=0,quick=false):
	restore_id=""
	var old=run
	run=profile.fresh(ch)
	run.quick=quick
	if old and ch>0:
		for k in old.evidence:
			if k=="mosaic" or (k=="rescue" and ch>2) or ((k.begins_with("e") or k.begins_with("c")) and k.right(1).to_int()<ch):run.evidence[k]=old.evidence[k]
		for id in old.radio:
			if radio.lines.has(id) and radio.lines[id].chapter<ch:learn(id)
		for c in ch:
			if old.results.has(str(c)):run.results[str(c)]=old.results[str(c)]
			if c in old.completed:run.completed.append(c)
	begin_location(true)

func begin_location(first=false):
	restore_id=""
	dispose(board)
	board=null
	modal=""
	choice=""
	notice_life=0.
	player.active=false
	mode="story"
	radio.stop()
	zone=run.chapter
	profile.chapter_open=maxi(zone,profile.chapter_open)
	var hub=run.phase=="hub"
	var home=zone==0 or hub
	construct(home,zone)
	soundscape()
	if run.phase in ["restored","hub","end"]:
		room.restore()
		room.tick(12.)
	if not home:
		for point in ["clue","echo"]:
			if found(point):room.operate(point)
	if run.phase=="board":
		launch_case(zone,run.mission,"story")
	elif run.phase=="end":
		conclusion(run.ending)
	elif first:
		cinematic("return" if hub else ("open" if zone==0 else "intro"))
	else:explore()
	persist()

func cinematic(id):
	change("cinema")
	cut=0.
	player.start(self,id)

func finish_scene(id):
	if id in END:
		construct(true,3,id)
		room.restore()
		room.tick(12.)
		score.atmosphere("rain")
		change("credits")
		cut=.65
	elif id=="after":
		change("summary")
		cut=.7
		score.mode("ending")
		lobby_view()
	else:
		if id=="reset":room.tick(12.)
		explore()

func explore():
	change("physical")
	walker.warp()
	cut=.65
	soundscape()

func learn(id):
	if id not in run.radio:run.radio.append(id)

func replay(id):
	if radio.current==id:radio.stop()
	else:radio.play(id,lang)

func evidence_ch():
	return 0 if run.phase=="hub" else zone

func found(id):
	return run.evidence.has(("c" if id=="clue" else "e")+str(evidence_ch()))

func allowed(id):
	if id=="audit":
		for i in 4:
			if not run.evidence.get("e"+str(i),false):return false
	if id=="haven":
		return run.evidence.has("e1") and run.results.get("3",{}).get("recovery","") in ["rollback","preempt"]
	return true

func goal():
	if run.phase=="explore":return "clue" if zone>0 and not found("clue") else "terminal"
	if zone==3:return "link"
	return "exit"

func name_for(id):
	if id=="clue":return tr2(A.CLUES[evidence_ch()])
	if id=="terminal" and run.phase!="explore":return t("Open archive","افتح الأرشيف")
	if id=="exit" and run.phase in ["restored","hub"] and zone<3:
		return tr2(A.PLACES[0 if zone>0 and run.phase=="restored" else zone+1])
	return tr2(A.ACTIONS.get(id,["?","؟"]))

func walk_to(id):
	if stage!="physical" or not room.targets.has(id):return
	if id in END and run.phase!="restored":return
	if id=="exit" and (run.phase=="explore" or zone==3):
		notify(t("Lift locked. Repair this floor first.","المصعد مقفل. أصلح الطابق أولاً."))
		return
	if id=="terminal" and goal()=="clue":id="clue"
	if not allowed(id):
		notify(t("Recover all four memory echoes.","اجمع أصداء الذاكرة الأربعة.") if id=="audit" else t("Requires the lab echo and non-destructive recovery.","تحتاج إلى صدى المختبر واستعادة بلا إنهاء."))
		return
	walker.go(id)
	score.cue("tap")

func interact(id):
	if stage!="physical":return
	if id in END and not allowed(id) or id=="exit" and (zone==3 or run.phase=="explore"):
		walk_to(id)
		return
	if id in ["echo","clue"]:
		if run.phase!="hub" and zone>0:room.operate(id)
		var c=evidence_ch()
		run.evidence[("c" if id=="clue" else "e")+str(c)]=true
		if c==2 and id=="clue":run.evidence.rescue=true
		var line=radio.ids(c,id)[0]
		learn(line)
		soundscape()
		score.cue("ping")
		radio.play(line,lang,room.targets[id])
		persist()
	elif id=="terminal":
		if goal()=="clue":walk_to("clue")
		elif run.phase=="explore":transition(true)
		else:show_panel("archive")
	elif id=="exit":
		if zone!=0 and run.phase=="restored":
			run.phase="hub"
		else:
			run.chapter+=1
			run.mission=0
			run.phase="explore"
		begin_location(true)
	elif id in END and run.phase=="restored" and allowed(id):
		choice=id
		ask="decision"
		show_panel("confirm")

func transition(into):
	radio.stop()
	change("dive" if into else "surface")
	transit_start=cam.transform
	transit_fov=cam.fov
	transit=0.
	score.cue(stage)
	score.atmosphere("off")
	if into:
		run.phase="board"
		persist()

func crossing(dt):
	transit=minf(1.,transit+dt/(.8 if opts.motion else 2.25))
	var p=transit if stage=="dive" else 1.-transit
	if not opts.motion:
		var target:Vector3=room.targets.terminal
		var pos=target+(transit_start.origin-target).normalized()*.48
		cam.transform=transit_start.interpolate_with(Transform3D(Basis.looking_at(target-pos),pos),smoothstep(.0,.8,p))
		cam.fov=lerpf(transit_fov,36.,smoothstep(.0,.76,p))
	if transit>=1.:finish_crossing()

func finish_crossing():
	if stage=="dive":
		launch_case(zone,run.mission,"story")
	elif stage=="surface":
		room.restore()
		soundscape()
		cinematic("reset")

func launch_case(ch:int,index:int,kind:String):
	dispose(board)
	board=null
	mode=kind
	modal=""
	notice_life=0.
	zone=ch
	mission=index
	radio.stop()
	room.hide()
	change("digital")
	cut=.47
	score.atmosphere("off")
	score.mode("kernel" if zone==0 else A.MUSIC[zone])
	board=load("res://"+A.WORLDS[zone]+"/Board.gd").new()
	board.lang=lang
	board.mode="training" if compact() else mode
	board.mission=mission
	board.evidence=run.evidence if mode=="story" else {"rescue":true}
	board.reduced=opts.motion or opts.flashes
	board.sound.connect(score.cue)
	board.checkpoint.connect(checkpoint)
	board.pause_requested.connect(pause_game)
	board.completed.connect(solved)
	launching=mode=="story"
	add_child(board)
	move_child(ui,-1)
	if mode=="story":
		if zone<3 and not compact() and run.get("ledger",{}).get("chapter",-1)==zone:
			var old=run.ledger
			for k in ["mistakes","hints","resets","moves","steps","switches","undos","services"]:
				if k in board.stats and old.has(k):board.stats[k]=int(str(old[k]))
		launching=false
		checkpoint(mission)

func compact():
	return mode=="story" and run.get("quick",false)

func checkpoint(index):
	if mode!="story" or launching:return
	if mission!=index:
		ribbon=1.15
		if zone<3 and not compact():
			run.ledger={"chapter":zone}
			for k in ["mistakes","hints","resets","moves","steps","switches","undos","services"]:
				if board.stats.has(k):run.ledger[k]=board.stats[k]
	run.mission=index
	mission=index
	persist()

func solved(data):
	if stage!="digital" or not is_instance_valid(board):return
	stats=data.duplicate(true)
	dispose(board)
	board=null
	if mode!="story":
		if mode in ["training","challenge"]:
			var key="%s/%s/%s"%[mode,zone,mission]
			var previous_score=profile.records.get(key,999999)
			var cost=int(stats.get("mistakes",0))*5+int(stats.get("hints",0))
			profile.records[key]=mini(int(str(previous_score)),cost)
			persist()
		change("result")
		return
	if compact():
		var previous_stats=run.results.get(str(zone),{})
		for k in ["mistakes","hints","resets","seconds"]:stats[k]=stats.get(k,0)+previous_stats.get(k,0)
		run.results[str(zone)]=stats
		var list=A.QUICK[zone]
		var next=list.find(mission)+1
		if next<list.size():
			change("handover")
			run.mission=list[next]
			persist()
			return
	run.results[str(zone)]=stats
	if zone not in run.completed:run.completed.append(zone)
	run.phase="restored"
	room.show()
	transition(false)
	persist()

func conclusion(id):
	modal=""
	run.ending=id
	run.phase="end"
	if not id in profile.endings:profile.endings.append(id)
	room.operate(id)
	score.mode("ending" if id=="isolate" else "dawn")
	cinematic(id)

func pause_game():
	if modal=="" and stage in ["physical","digital","cinema","dive","surface","credits"]:
		show_panel("pause")

func show_panel(id):
	if modal=="archive":radio.stop()
	previous=modal
	modal=id
	if id=="options":page=0
	if id=="archive" and previous=="cases":
		ui.archive.tab=2
		ui.archive.chapter=selection
		ui.archive.mission=0
	dragging=false
	binding=""
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	ui.clear()
	if is_instance_valid(board):board.process_mode=Node.PROCESS_MODE_DISABLED if id else Node.PROCESS_MODE_INHERIT
	radio.pause(id!="" and id!="archive")
	if id=="archive" and radio.current!="":
		restore_id=radio.current
		radio.stop()
	elif restore_id!="" and id=="":
		radio.play(restore_id,lang)
		restore_id=""

func memory_available():
	return run.get("evidence",{}).get("e0",false)

func memory():
	if not memory_available() or reel!=null or stage not in ["menu","physical"]:return
	reel_from=stage
	reel=load("res://world/Reel.gd").new()
	add_child(reel)
	reel.open(self)

func back():
	if stage=="reel":reel.close();return
	if binding!="":binding="";return
	if modal=="":
		if stage=="result":to_selector()
		elif stage=="summary":menu()
		else:pause_game()
	elif modal in ["pause","modes","chapters"]:show_panel("")
	elif modal=="confirm":show_panel(previous)
	elif modal=="cases":show_panel("modes")
	elif modal=="archive" and previous in ["cases",""]:
		show_panel(previous)
	else:show_panel("" if stage=="menu" else "pause")

func to_selector():
	var old_zone=zone
	var old_mode=mode
	menu()
	selection=old_zone
	mode=old_mode
	show_panel("cases")

func skip():
	if stage=="cinema":player.skip()
	elif stage in ["dive","surface"]:finish_crossing()
	elif stage=="credits":cinematic("after")

func action(id:String):
	if id=="":return
	score.cue("tap")
	var arg=id.get_slice("/",1)
	match id.get_slice("/",0):
		"arc":ui.archive.action(id,self)
		"memory":memory()
		"reel":if reel:reel.act(arg)
		"back":back()
		"menu":menu()
		"start":request_new(0)
		"quick":request_new(0,true)
		"continue":begin_location()
		"revisit":
			run.phase="restored"
			run.ending=""
			begin_location()
		"pause":pause_game()
		"resume":show_panel("")
		"skip":skip()
		"guide":walk_to(goal())
		"walk":walk_to(arg)
		"open":show_panel(arg)
		"restart":request_new(zone,compact(),true)
		"retry":launch_case(zone,mission,mode)
		"cases":to_selector()
		"mode":mode=arg;selection=0;show_panel("cases")
		"tab":selection=int(arg);ui.clear()
		"case":launch_case(selection,int(arg),mode)
		"chapter":request_new(int(arg))
		"lang":opts.lang=t("ar","en");settings();persist()
		"page":page=int(arg);ui.clear()
		"set":
			if opts[arg] is bool:opts[arg]=not opts[arg]
			else:
				var amount=int(id.get_slice("/",2))
				var limits={"size":[20,32,2],"sensitivity":[25,200,5],"quality":[0,2,1]}.get(arg,[0,100,5])
				opts[arg]=clampi(opts[arg]+amount*limits[2],limits[0],limits[1])
			settings()
			persist()
		"key":binding=arg
		"defaults":
			for key in A.KEYS:opts[key]=P.DEFAULTS[key]
			persist()
		"yes":
			match ask:
				"decision":conclusion(choice)
				"restart":new_game(zone,compact())
				"new","quick":new_game(selection,ask=="quick")
				"leave":menu()
				"quit":close_game()
		"leave","quit":ask=id;show_panel("confirm")

func key_name(k):
	return OS.get_keycode_string(opts[k])

func keypress(e):
	var k=e.keycode
	var code=e.physical_keycode if e.physical_keycode else k
	if binding!="":
		if k==KEY_ESCAPE:binding=""
		elif code not in [KEY_P,KEY_M,KEY_F11,KEY_ENTER,KEY_TAB,KEY_SPACE,KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT,KEY_1,KEY_2,KEY_3,KEY_4]:
			for b in A.KEYS:
				if opts[b]==code:opts[b]=opts[binding]
			opts[binding]=code
			binding=""
			persist()
		return
	if k==KEY_F11:
		var win=get_window()
		win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	if k==KEY_M:
		AudioServer.set_bus_mute(0,not AudioServer.is_bus_mute(0))
		return
	if k==KEY_ESCAPE or k==KEY_P:back();return
	if stage=="reel":
		if k==KEY_SPACE and reel.gallery_ix<0:reel.act("toggle");return
		if k>=KEY_1 and k<=KEY_3:reel.act(str(k-KEY_1));return
		if k in [KEY_LEFT,KEY_RIGHT] and reel.gallery_ix>=0:reel.act("prev" if k==KEY_LEFT else "next");return
	if modal or stage in ["menu","result","summary","reel"]:
		if k in [KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
			ui.navigate(-1 if e.shift_pressed or k in [KEY_UP,KEY_LEFT] else 1)
		elif k in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:action(ui.selected())
		return
	if stage=="digital":return
	if stage=="physical":
		if code==opts.guide:walk_to(goal())
		elif code==opts.interact or k==KEY_ENTER:
			var near=walker.near()
			if near!="":interact(near)
			else:walk_to(goal())
		elif k==KEY_TAB:show_panel("archive")
		elif zone==3 and run.phase=="restored" and k>=KEY_1 and k<=KEY_4:walk_to(END[k-KEY_1])
	elif k in [KEY_SPACE,KEY_ENTER]:skip()

func _input(e):
	if not ui:return
	if e is InputEventKey and e.pressed and not e.echo:
		keypress(e)
		return
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_RIGHT and stage=="physical" and not modal:
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if e.pressed else Input.MOUSE_MODE_VISIBLE
		if e.button_index==MOUSE_BUTTON_LEFT:
			dragging=false
			if e.pressed:
				var id=ui.hit(e.position)
				if id!="":action(id)
				elif stage=="physical" and not modal:dragging=true
	elif e is InputEventMouseMotion:
		ui.pointer=e.position
		ui.keyboard=false
		if stage=="physical" and not modal and (dragging or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED):walker.look(e.relative)

func _process(delta):
	if not ui:return
	var dt=minf(.15,delta)
	now+=dt
	notice_life-=dt
	saved-=dt
	ui.queue_redraw()
	if modal!="":
		if debug_story and modal=="confirm" and ask=="decision":action("yes");return
		if modal=="archive":radio.tick(dt)
		score.talk=radio.current!=""
		if stage=="menu":room.tick(dt)
		return
	age+=dt
	ribbon=maxf(0.,ribbon-dt)
	cut=maxf(0.,cut-dt)
	radio.tick(dt)
	score.talk=radio.current!=""
	if is_instance_valid(room) and room.visible:room.tick(dt)
	match stage:
		"menu":lobby_view()
		"reel":reel.tick(dt)
		"cinema":player.tick(dt)
		"physical":
			var id=walker.tick(dt)
			if id!="":interact(id)
		"credits":
			var a=room.shots[1]
			cam.position=a[0]+Vector3(.2*sin(age*.21) if not opts.motion else 0.,0.,0.)
			cam.look_at(a[1])
			cam.fov=a[2]
			if age>13.:skip()
		"dive","surface":crossing(dt)
		"digital":
			if mode=="showcase" or debug_story:board.demo_tick(dt*(.7 if opts.relaxed else 1.))
		"handover":launch_case(zone,run.mission,"story")
	if debug_story:tour(dt)

func tour(dt):
	if stage=="physical" and walker.goal=="" and age>.45:
		if not found("echo"):walk_to("echo")
		elif radio.current=="":walk_to("audit" if zone==3 and run.phase=="restored" else goal())
	elif stage=="summary" and age>4.:
		print("NEXUS TOUR COMPLETE ", run.completed, " ", run.ending)
		close_game()
