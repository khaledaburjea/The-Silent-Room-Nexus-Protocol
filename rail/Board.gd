extends Node2D
## Meridian Interchange. Each departure delegates to Timetable. The board
## animates the committed slice and discards it only on a simulation rewind.
signal completed(stats:Dictionary)
signal sound(id:String)
signal checkpoint(index:int)
signal pause_requested

var lang:String="en"
var mode:String="story"
var mission:int=0
var checkpoint_sent:=-1
var reduced:bool=false
var evidence:Dictionary={}

const Model=preload("res://rail/Timetable.gd")
const DictionaryText=preload("res://rail/Signs.gd")
const SKY=preload("res://rail/Overpass.png")
const TECH=preload("res://art/Tech.ttf")
const AR=preload("res://art/Arabic.ttf")
const MONO=preload("res://art/Mono.ttf")
const COLOR=[Color("55d7fa"),Color("ff81bb"),Color("ffbf58"),Color("ac95ff"),Color("61f3ad")]
const MINT=Color("59f9dc")
const COLD=Color("88cdf7")
const INK=Color("060c21")
const BASE=Color("0b1934")
const ASH=Color("acc2df")
const FOG=Color("527296")
const HOT=Color("ff607e")
const GOLD=Color("ffbf55")
const SNOW=Color("f3faff")
const CPU=Vector2(1064,318)
const ANIM_SECS=.67

var sim=Model.new()
var total=0.
var clock=0.
var sent=false
var stats={"hints":0,"mistakes":0,"undos":0,"resets":0,"seconds":0,"runs":[]}
var current=-1
var progress=0.
var reversing=false
var inspecting_history=false
var segments=[]
var old_tick=0
var help_level=0
var calls=0
var played=0.
var code=""
var extra=""
var tone=SNOW
var duration=0.
var expand=0.
var answers=[]
var view=0
var result=false
var autoplay=0.
var glow:ImageTexture
var buttons={}
var pointer=Vector2.ZERO

func _ready():
	texture_filter=TEXTURE_FILTER_NEAREST
	var image:=Image.create(90,90,false,Image.FORMAT_RGBA8)
	for i in 90:
		for j in 90:
			var w=1.-clampf(Vector2(i-45,j-45).length()/45.,0.,1.)
			image.set_pixel(i,j,Color(1,1,1,w*w))
	glow=ImageTexture.create_from_image(image)
	_start(mission)

func _start(i:int, alternative:String="", quantum:int=0):
	mission=i
	if mode=="instructor" and i==7 and quantum==0:quantum=4
	sim.setup(mission,alternative,quantum)
	current=-1
	progress=0.
	reversing=false
	inspecting_history=false
	help_level=0
	result=false
	expand=0.
	played=0.
	answers=[]
	view=0
	duration=0.
	segments=[]
	autoplay=0.
	_previews()
	if mode=="story" and checkpoint_sent!=mission:
		checkpoint_sent=mission
		checkpoint.emit(mission)
	queue_redraw()

func _previews():
	var candidate=Model.new()
	answers=[]
	var policies=["FCFS","SJF","Priority","RR"]
	if mission in [4,5]:policies.append("Aging")
	if mission==8:policies.append("EDF")
	for alg in policies:
		var all_q=[sim.q]
		if alg=="RR":
			for q in ([1,2,4,10] if mission==7 else [1,4,8]):
				if not q in all_q:all_q.append(q)
		for slice in all_q:
			candidate.setup(mission,alg,slice)
			var report=candidate.solve()
			if sim.policy==alg and slice==sim.q:answers.push_front(report)
			else:answers.append(report)

func _prefix(t:String)->String:
	return DictionaryText.TIPS[t][int(lang=="ar")]

func _hint():
	if mode=="challenge" and calls>=2:
		_signal("limit",HOT)
		return
	calls+=1
	stats.hints+=1
	help_level=mini(4,help_level+1)
	sound.emit("ping")
	if sim.missed()>=0:
		_signal("late",HOT)
	elif help_level>=3 and mission==7 and sim.q!=4:
		_signal("lab",MINT)
	elif help_level>=4:
		_signal("i4",MINT,"  P%d"%(sim.recommended()+1))
	elif help_level==3 and mission==8:
		_signal("rescue",GOLD)
	elif help_level==3:
		_signal("focus_"+sim.policy,GOLD)
	elif help_level==2:
		_signal("concept_"+sim.policy,GOLD)
	else:
		_signal("i1",GOLD)

func _signal(message:String,fg:Color=SNOW,detail:String=""):
	code=message
	extra=detail
	duration=3.3
	tone=fg

func _go(i:int):
	if progress>0 or result or sent or i<0 or i>=sim.jobs.size():return
	if mission==8 and mode=="story" and not evidence.get("rescue",false):
		_signal("stale",HOT)
		return
	if sim.missed()>=0 and mission==8 and sim.policy=="EDF":
		_signal("late",HOT)
		return
	var reason=sim.issue(i)
	if reason!="":
		stats.mistakes+=1
		sound.emit("bad")
		_signal(reason,HOT)
		return
	old_tick=sim.t
	sim.dispatch(i)
	current=i
	progress=1.0
	reversing=false
	inspecting_history=false
	help_level=0
	duration=0.
	played=0.
	sound.emit("dispatch")
	queue_redraw()

func _undo():
	if sim.history.is_empty():
		_signal("first",ASH)
		return
	segments=sim.gantt.duplicate(true)
	old_tick=sim.t
	current=sim.last
	sim.undo()
	stats.undos+=1
	result=false
	view=0
	progress=1.
	played=0.
	help_level=0
	reversing=true
	inspecting_history=true
	_signal("rewind",COLD)
	sound.emit("switch")
	queue_redraw()

func _completed_slice():
	if reversing:
		reversing=false
		return
	if sim.missed()>=0 and sim.policy=="EDF":
		_signal("late",HOT)
		stats.mistakes+=1
		sound.emit("alarm")
		return
	if sim.done():
		result=true
		answers[0]=sim.report()
		expand=0.
		if _won():sound.emit("solve")
		else:sound.emit("bad")
	elif sim.jobs[current].remaining>0:sound.emit("quantum")
	else:sound.emit("ok")

func _won()->bool:
	if not sim.done():return false
	if mission==7 and sim.policy=="RR":return sim.meets_budget()
	if mission==8 and sim.policy=="EDF":return sim.missed()<0
	return true

func _advance():
	if sent or not result or expand<.38 or not _won():return
	stats.runs.append({"mission":mission,"waiting":sim.report().waiting,"q":sim.q,"switches":sim.switches})
	if mode=="story" and mission<8:
		_start(mission+1)
		sound.emit("ping")
	else:
		sent=true
		stats.seconds=roundi(total)
		completed.emit(stats.duplicate(true))

func _change_q(delta:int):
	if sim.policy!="RR":return
	var q=clampi(sim.q+delta,1,24)
	if q==sim.q:return
	_start(mission,sim.policy,q)
	sound.emit("quantum")
	_signal("cost" if mission==7 else "q",GOLD)

func _action(id:String):
	if id=="pause":
		get_viewport().set_input_as_handled()
		pause_requested.emit()
		return
	if sent or progress>0.:return
	if id.begins_with("train"):
		_go(int(id.substr(5)))
		return
	match id:
		"reset":
			stats.resets+=1
			_start(mission)
			sound.emit("tap")
			_signal("reset")
		"undo":_undo()
		"hint":
			if not result:_hint()
		"plus":_change_q(1)
		"minus":_change_q(-1)
		"compare":
			if result:
				view=(view+1)%answers.size()
				sound.emit("tap")
		"previous":
			if result:
				view=posmod(view-1,answers.size())
				sound.emit("tap")
		"home":
			view=0
			sound.emit("tap")
		"try":
			if result and mode=="training" and view!=0 and mission<8:
				_start(mission,answers[view].policy,answers[view].q)
				sound.emit("tap")
		"continue":
			if result:_advance()

func _input(event):
	if sent or mode=="showcase" or not is_visible_in_tree():return
	if event is InputEventKey and event.pressed and not event.echo:
		var k=event.physical_keycode if event.physical_keycode else event.keycode
		if k>=KEY_1 and k<=KEY_5:
			_action("train%d"%(k-KEY_1))
			return
		match k:
			KEY_H:_action("hint")
			KEY_R:_action("reset")
			KEY_Z:_action("undo")
			KEY_BRACKETLEFT, KEY_MINUS, KEY_KP_SUBTRACT:_action("minus")
			KEY_BRACKETRIGHT, KEY_EQUAL, KEY_KP_ADD:_action("plus")
			KEY_TAB, KEY_RIGHT:_action("compare")
			KEY_LEFT:_action("previous")
			KEY_BACKSPACE:_action("home")
			KEY_Y:_action("try")
			KEY_ENTER, KEY_SPACE, KEY_KP_ENTER:
				get_viewport().set_input_as_handled()
				_action("continue")
	if event is InputEventMouseMotion:pointer=make_canvas_position_local(event.position)
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		var p=make_canvas_position_local(event.position)
		for id in buttons:
			if buttons[id].has_point(p):
				_action(id)
				return

func demo_tick(dt:float):
	if sent or progress>0.:return
	autoplay+=dt
	if result:
		if expand>2.1:
			if _won():_advance()
			else:_change_q(4-sim.q)
	elif autoplay>1.0:
		autoplay=0.
		if mission==7 and sim.q==2 and sim.t==0 and mode!="showcase":_change_q(2)
		else:_go(sim.recommended())

func _process(delta:float):
	if sent:return
	var dt=minf(delta,.14)
	clock+=dt if not reduced else 0.
	total+=dt
	duration-=dt
	played+=dt
	if progress>0.:
		progress=maxf(0.,progress-dt/(.19 if reduced else ANIM_SECS))
		if progress<=0.:_completed_slice()
	elif result:expand+=dt
	# A lone remaining task rotates back to its own CPU after each slice.
	elif sim.policy=="RR" and mode!="showcase" and not inspecting_history and played>1.04 and sim.queue.size()==1:
		if sim.jobs.filter(func(p):return p.remaining>0).size()==1:_go(sim.recommended())
	queue_redraw()

func _rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func _stroke(points,c,w=2.):
	draw_polyline(PackedVector2Array(points),c,w,true)

func _lamp(at:Vector2,size:Vector2,c:Color,strength:float):
	draw_texture_rect(glow,Rect2(at-size*.5,size),false,Color(c,strength))

func _panel(box:Rect2,fill:Color,border:Color,cut:float=7.):
	var p=box.position
	var q=box.end
	var line=PackedVector2Array([p+Vector2(cut,0),Vector2(q.x,p.y),q-Vector2(0,cut),q-Vector2(cut,0),Vector2(p.x,q.y),p+Vector2(0,cut),p+Vector2(cut,0)])
	draw_colored_polygon(line,fill)
	draw_polyline(line,border,1.5,true)

func _label(txt:String,x:float,y:float,size:int,c:Color=SNOW,f:Font=MONO,align:int=0,width:float=1200.):
	while size>12 and f.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:size-=1
	var w=f.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var origin=Vector2(x-w*(align+1)/2.,y+(f.get_ascent(size)-f.get_descent(size))*.5)
	draw_string(f,origin.round(),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c,3,TextServer.DIRECTION_RTL if f==AR else TextServer.DIRECTION_LTR)

func _text(tx:String,x,y,size,c=SNOW,align=0,width=1200):
	_label(tx,x,y,size,c,AR if lang=="ar" else TECH,align,width)

func _button(key:String,x:float,y:float,w:float,h:float,hot:String="",label:String="",accent:Color=COLD,primary:bool=false):
	var box=Rect2(x,y,w,h)
	buttons[key]=box
	var hover=box.has_point(pointer) and mode!="showcase"
	var text_c=INK if primary else SNOW
	var fill=accent if primary else (Color("20405d") if hover else BASE)
	_panel(box,fill,accent if hover or primary else FOG,6.)
	var mid=box.get_center()
	if hot!="" and label!="":
		var lead=39.+8.*maxi(hot.length()-1,0)
		_label(hot,x+lead*.5,mid.y,17,INK if primary else accent,MONO)
		_rect(x+lead,mid.y-10,1,20,Color(text_c,.36))
		_text(label,mid.x+lead*.5,mid.y,18,text_c,0,w-lead-8)
	elif hot!="":_label(hot,mid.x,mid.y,21,text_c,TECH)
	else:_text(label,mid.x,mid.y,19,text_c,0,w-8)

func _header():
	var ar=int(lang=="ar")
	for i in 3:_stroke([Vector2(43+i*10,39),Vector2(51+i*10,22)],MINT,5)
	_label("NEXUS   /   MERIDIAN     02.0%d   /   09"%(mission+1),91,31,17,ASH,MONO,-1)
	var policy=sim.policy
	if mission==8:policy="RESCUE"
	_label(policy.to_upper(),42,77,33,GOLD if mission==8 else MINT,TECH,-1)
	var lead=66+TECH.get_string_size(policy.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,33).x
	_rect(lead,64,2,27,FOG)
	_text(DictionaryText.TITLES[mission][ar],lead+19,78,25,SNOW,-1,537-lead)
	if mode!="showcase":
		_button("pause",613,12,54,39)
		for i in 2:_rect(633+i*10,24,4,16,SNOW)
	var line1=DictionaryText.RULE[sim.policy][ar]
	var line2=_prefix("units" if mode=="showcase" else "dispatch")
	if sim.policy=="RR": line2=_prefix("cost" if mission==7 else "q")
	if mission==7 and sim.policy=="RR":line1=_prefix("q_intro")
	if mission==8:line2=_prefix("rescue")
	if mission==7 and mode=="instructor" and sim.q!=4:line2=_prefix("lab")
	if result:
		line1=_prefix("clear" if _won() else "budget")
		line2=DictionaryText.LESSON[mission][ar] if sim.policy==Model.POLICIES[mission] else _prefix("cpu")
		if view!=0:
			line1=_prefix("compare")
			line2=_prefix("replay") if mission<8 and mode=="training" else DictionaryText.RULE[answers[view].policy][ar]
	_text(line1,1238,32,23,SNOW,1,555)
	_text(line2,1238,76,20,ASH,1,646)

func _lane(i:int)->float:
	return 178.+300.*(i+.5)/float(sim.jobs.size())

func _track(i:int):
	var y=_lane(i)
	var c:Color=COLOR[i]
	var line=[Vector2(310,y),Vector2(690,y),Vector2(913,330),Vector2(1047,330)]
	var running=i==current and progress>0.
	for x in [421,624]:
		_rect(x,y+6,14,490-y,Color("0c142d"))
		_rect(x+3,y+10,5,470-y,Color("142447"))
		_stroke([Vector2(x+6,y+48),Vector2(x+37,y+6)],Color("142441"),7)
	_stroke(line,INK,23)
	_stroke(line,c if running else FOG,15)
	_stroke(line,Color("121a32"),11)
	for j in range(20):
		_rect(391+j*15,y-6,5,12,Color("3a547a"))
	_stroke(line,Color(c,.35 if not running else 1.),2)
	if not running and sim.queue.has(i):
		var frac=fposmod(clock*.56+i*.301,1.)
		var dot=Vector2(690,y).lerp(Vector2(913,330),frac)
		_lamp(dot,Vector2(40,28),c,.91)
		_rect(dot.x-4,dot.y-2,8,4,c)

func _train(x:float,y:float,i:int,c:Color,travel:float):
	# Twin cars and a sloped insulated windshield on a magnetic guide.
	var v=Vector2(round(x),round(y))
	var scale_factor=1.-.54*smoothstep(.79,1.,travel)
	if travel>0. and not reduced:
		for j in 8:
			var u=v+Vector2(-45.-j*16.,-11+fmod(i*18+j*4,23))
			_rect(u.x,u.y,56.,2,Color(c,(8-j)*.079))
	draw_set_transform(v,0,Vector2.ONE*scale_factor)
	_lamp(Vector2(0,5),Vector2(314,67),c,.5)
	for j in 2:
		var p=-122+99*j
		_rect(p,-19,96,28,INK)
		_rect(p+3,-17,92,19,c)
		_rect(p+5,-14,90,15,Color("1c3658"))
		_rect(p+3,1,93,4,c)
		_rect(p+2,-20,92,2,SNOW)
		_rect(p+16,-25,37,5,INK)
		_rect(p+20,-25,28,2,c)
		for k in 5:
			_rect(p+8+16*k,-12,12,10,INK)
			_rect(p+9+16*k,-12,10,7,c.lightened(.36))
			_rect(p+9+16*k,-12,4,7,c)
		for k in 3:_rect(p+9+k*29,8,18,4,c)
	draw_colored_polygon(PackedVector2Array([Vector2(69,-20),Vector2(95,-20),Vector2(129,2),Vector2(123,8),Vector2(68,8)]),INK)
	draw_colored_polygon(PackedVector2Array([Vector2(70,-18),Vector2(94,-18),Vector2(124,1),Vector2(121,5),Vector2(70,5)]),c)
	draw_colored_polygon(PackedVector2Array([Vector2(76,-15),Vector2(93,-15),Vector2(110,-5),Vector2(76,-5)]),Color("15274d"))
	_rect(73,0,21,2,INK)
	_rect(111,1,12,3,SNOW)
	_lamp(Vector2(121,1),Vector2(68,27),SNOW,.8)
	_rect(-124,-6,5,8,HOT)
	_panel(Rect2(-49,-21,45,30),INK,c,6)
	_label("P%d"%(i+1),-26,-6,18,c,TECH)
	draw_set_transform(Vector2.ZERO)

func _signal_light(p:Vector2,c:Color,on:bool):
	_rect(p.x-2,p.y,4,16,FOG)
	draw_circle(p,11,INK)
	draw_circle(p,7,c)
	if on:
		_lamp(p,Vector2(42,42),c,.72)
		draw_circle(p,3,SNOW)
	else:_rect(p.x-5,p.y-1,10,2,INK)

func _gateway():
	var p=CPU
	var color:Color=COLOR[current] if progress>0. else MINT
	if sim.missed()>=0:color=HOT
	_rect(974,366,180,120,INK)
	for j in 9:
		_rect(985,377+j*12,157,6,Color("1d345d"))
		_rect(986,378+j*12,45,2,Color("#36567f"))
	for side in [-1,1]:
		var x=p.x+side*108
		_panel(Rect2(x-18,p.y-76,36,163),INK,Color("48799c"),9)
		_rect(x-5,p.y-60,10,126,BASE)
		for j in 11:
			_rect(x-4,p.y-54+j*11,8,7,color if j>=int(8.*progress) else FOG)
		_lamp(Vector2(x,p.y),Vector2(82,193),color,.36)
	draw_circle(p,114,INK)
	draw_arc(p,108,0,TAU,64,Color("23416d"),7)
	draw_arc(p,103,0,TAU,64,color,1.7)
	_lamp(p,Vector2(302,302),color,.29)
	for i in 6:
		var a=i*TAU/6.+clock*.31
		draw_arc(p,94,a,a+.8,12,color,4.)
		draw_arc(p,86,-a,-a+.67,12,FOG,3.)
	for i in 40:
		var u=Vector2.RIGHT.rotated(TAU*i/40.)
		_stroke([p+u*74,p+u*(81 if i%5==0 else 77)],color if i%5==0 else FOG,2.)
	draw_circle(p,68,INK)
	if sim.missed()>=0 and sim.policy=="EDF":_label("STOP",p.x,p.y,30,HOT,TECH)
	else:
		var time=sim.t
		if progress>0.:time=roundi(lerpf(sim.t,old_tick,progress))
		_label("CPU",p.x,p.y-32,16,color)
		_label("%02d"%time,p.x,p.y+3,40,SNOW,TECH)
		_text(_prefix("tick"),p.x,p.y+38,15,ASH)
	if sim.policy=="RR":
		_button("minus",965,439,44,42,"-")
		_panel(Rect2(1014,439,100,42),BASE,GOLD,6)
		_label("Q %d"%sim.q,1064,460,21,GOLD)
		_button("plus",1119,439,44,42,"+")
	else:
		_panel(Rect2(975,439,178,42),BASE,FOG,6)
		_label("CS   %02d"%sim.switches,1064,460,20,MINT)

func _yard():
	# Signs identify eligibility by symbols as well as hue. The track row is
	# also an interaction target, including during the blocked state.
	var jobcol=mission in [2,8]
	var values=[187,240,302,360]
	var captions=["arrival","burst","left","rank" if mission!=8 else "due"]
	_panel(Rect2(28,135,362,41),Color("081128ee"),FOG)
	_label("PID",57,155,15,ASH)
	for j in 4:_text(_prefix(captions[j]),values[j],156,15,ASH,0,48)
	for i in sim.jobs.size():_track(i)
	_gateway()
	var queue=[]
	for j in sim.queue:queue.append("P%d"%(j+1))
	_panel(Rect2(863,137,366,47),Color("071633ed"),FOG)
	_text(_prefix("queue"),879,161,16,ASH,-1)
	_label(" > ".join(queue),1209,161,19,SNOW,MONO,1,242)
	for i in sim.jobs.size():
		var train=sim.jobs[i]
		var y=_lane(i)
		var ready=i in sim.queue
		var done=train.remaining==0
		var running=i==current and progress>0.
		var c:Color=COLOR[i]
		var style=c if ready else FOG
		if done:style=MINT
		var area=Rect2(27,y-36,668,55)
		var hover=area.has_point(pointer) and mode!="showcase"
		buttons["train%d"%i]=area
		var guided=sim.recommended()==i and (help_level>=4 or mode=="instructor")
		if guided:_lamp(Vector2(432,y-12),Vector2(682,134),GOLD,.9)
		var lit=guided or hover or running
		_panel(Rect2(28,y-34,362,51),Color("183459") if lit else Color("071227f7"),GOLD if guided else (SNOW if lit else style))
		_rect(38,y-25,4,33,style)
		_label(train.pid,68,y-8,22,style,TECH)
		if jobcol and not done:
			var title=DictionaryText.RESCUE[i] if mission==8 else DictionaryText.SERVICE[i]
			_text(title[int(lang=="ar")],120,y-8,16,SNOW,0,64)
		else:
			var state="OK" if done else ("--" if not ready else _prefix("ready"))
			_text(state,120,y-7,15,style,0,60)
		var cells=[train.arrival,train.burst,train.remaining,sim.rank_at(i) if mission!=8 else train.deadline]
		for j in 4:
			var bright=(j==1 and sim.policy=="SJF") or (j==3 and sim.policy in ["Priority","Aging","EDF"]) or (j==0 and sim.policy=="FCFS") or (j==2 and sim.policy=="RR")
			_label(str(cells[j]),values[j],y-8,21,style if bright else ASH)
		_signal_light(Vector2(668,y-23),MINT if ready else (FOG if done else HOT),ready)
		if not running and not done:_train(528,y-13,i,style,0.)
		if done and not running:
			_panel(Rect2(435,y-37,180,32),Color("081128e6"),style,5)
			_label("OK   /   CT %02d"%train.completion,525,y-21,17,style)
	if progress>0. and not reduced:
		var f=smoothstep(0.,1.,progress if reversing else 1.-progress)
		var start=Vector2(528,_lane(current)-13)
		var v=start.lerp(CPU,f)
		v.y=lerpf(start.y,CPU.y,smoothstep(.26,.76,f))
		_train(v.x,v.y,current,COLOR[current],f)
		for i in 8:
			var jet=Vector2(-1 if not reversing else 1,sin(i+clock)*.25)*fmod(clock*243.+i*48.,137.)
			_rect(v.x+jet.x,v.y+jet.y,8,2,COLOR[current])
	# Hanging solution board reserved for the instructor.
	if mode=="instructor":
		var sequence=PackedStringArray()
		# Keep a long Q=1 key readable by grouping adjacent slices of one PID.
		var owner=""
		var count=0
		for seg in answers[0].gantt:
			if seg.pid==owner:
				count+=1
				continue
			if owner.begins_with("P"):
				sequence.append(owner.substr(1)+("x%d"%count if count>1 else ""))
			owner=seg.pid
			count=1
		if owner.begins_with("P"):
			sequence.append(owner.substr(1)+("x%d"%count if count>1 else ""))
		_panel(Rect2(408,134,437,43),Color("071328fa"),GOLD)
		_text(_prefix("key"),421,156,16,GOLD,-1,90)
		_label(" ".join(sequence),831,156,17,SNOW,MONO,1,304)

func _report():
	var d=answers[view]
	var ar=lang=="ar"
	var color=GOLD if view!=0 else (MINT if _won() else HOT)
	_rect(0,121,1280,377,Color("03081676"))
	_panel(Rect2(42,141,1196,334),Color("081127f8"),color,16)
	_label(d.policy.to_upper()+("   Q%d"%d.q if d.policy=="RR" else ""),79,178,25,color,TECH,-1)
	_label("%d / %d"%[view+1,answers.size()],684,178,17,ASH,MONO,1)
	_rect(733,159,1,292,Color("244467"))
	var xs=[93,192,293,408,533,655]
	var titles=["PID","BURST","FINISH","TURNAROUND","WAIT","RESPONSE"] if not ar else ["PID","المدّة","الإنهاء","الدوران","الانتظار","الاستجابة"]
	for j in 6:_text(titles[j],xs[j],222,16,ASH)
	for i in d.jobs.size():
		var p=d.jobs[i]
		var y=260+33*i
		var values=[p.pid,p.burst,p.completion,p.turnaround,p.waiting,p.response]
		_rect(72,y+16,616,1,Color("203856"))
		for j in 6:
			var c:Color=COLOR[i] if j==0 else SNOW
			if p.deadline>0 and p.completion>p.deadline and j==2:c=HOT
			_label(str(values[j]),xs[j],y,21,c)
	_text("المتوسط" if ar else "MEAN",86,440,18,MINT,-1)
	for i in 3:
		_label("%.2f"%d[["turnaround","waiting","response"][i]],xs[3+i],440,21,MINT)
	var keys=["CPU utilization","Throughput / tick","Context switches","Switch cost / ticks","Elapsed / ticks","Mean wait change"] if not ar else ["استخدام المعالج","الإنتاجية لكل وحدة","عدد تبديلات السياق","كلفة التبديلة","الزمن الكلّي","تغيّر متوسط الانتظار"]
	var values=["%.1f%%"%d.utilization,"%.3f"%d.throughput,str(d.switches),str(d.cost),str(d.elapsed),"%+.2f"%(d.waiting-answers[0].waiting)]
	for i in 6:
		var h=189+46*i
		_text(keys[i],1194 if ar else 775,h,19,ASH,1 if ar else -1,270)
		_label(values[i],778 if ar else 1193,h,22,color,MONO,-1 if ar else 1)
		_rect(776,h+22,418,1,Color("203856"))
	if view==0 and not reduced and _won() and expand<1.23:
		for i in 56:
			var v=Vector2.RIGHT.rotated(i*23.87)
			var r=Vector2(596,166)*v+Vector2(640,309)+v*expand*116.
			_rect(r.x,r.y,4,3,Color(COLOR[i%5],1.-expand/1.23))

func _intervals(data:Dictionary)->Array:
	# The reference Gantt chart groups consecutive quanta with one owner.
	# Preserve raw segments in the simulation and mark expirations with ticks.
	if data.policy!="RR":return data.gantt
	var grouped=[]
	for segment in data.gantt:
		if not grouped.is_empty() and grouped.back().pid==segment.pid:
			grouped.back().end=segment.end
		else:grouped.append(segment.duplicate())
	return grouped

func _timeline():
	var data=answers[view] if result else answers[0]
	var live=_intervals(data) if result else (segments if reversing else sim.gantt)
	var end=data.elapsed if result else maxi(data.elapsed,maxi(sim.t,old_tick if reversing else 0))
	var scale_x=1180./maxf(end,1.)
	var partial=lerpf(sim.t,old_tick,progress) if progress>0. and not reduced else float(sim.t)
	if result:partial=float(data.elapsed)
	_label("GANTT    /    t",48,517,17,ASH,MONO,-1)
	if mission==7:
		_label("CS   %d   x   %d"%[sim.switches if not result else data.switches,sim.cost],1230,518,17,GOLD,MONO,1)
	if mission==8:
		_label("P1 > P3    /    P2 + P3 > P4",1230,518,17,GOLD,MONO,1)
	_rect(48,540,1184,36,BASE)
	var last_x=-99.
	for i in range(end+1):
		var x=50+i*scale_x
		_rect(x,537,1,42,Color("203253"))
	for seg in live:
		if seg.start>=partial:break
		var color:Color=FOG if seg.pid=="IDLE" else INK
		if seg.pid.begins_with("P"):color=COLOR[int(seg.pid.substr(1))-1]
		var x=50.+seg.start*scale_x
		var w=(minf(seg.end,partial)-seg.start)*scale_x
		_rect(x,542,maxf(1,w-2),32,color)
		if seg.pid=="CS":
			for j in int(w/7.):_stroke([Vector2(x+j*7+1,571),Vector2(x+j*7+6,545)],GOLD,2)
		elif w>27:_label(seg.pid,x+w*.5,558,18,INK,TECH,0,w-3)
		elif w>=14:_label(seg.pid.substr(1),x+w*.5,558,14,INK)
		if x-last_x>28 and x<1209:
			_label(str(seg.start),x,591,16,ASH)
			last_x=x
	if result and data.policy=="RR":
		for i in range(1,data.gantt.size()):
			var seg=data.gantt[i]
			if seg.pid==data.gantt[i-1].pid:
				_rect(49+seg.start*scale_x,567,2,7,INK)
	var tip=50.+partial*scale_x
	_rect(tip,535,2,44,MINT)
	if tip-last_x>=26:_label(str(roundi(partial)),tip,591,17,MINT)
	_rect(44,612,1192,1,Color("254262"))

func _footer():
	var warning=sim.policy=="EDF" and sim.missed()>=0
	var y=645.
	if mode=="showcase":
		if result:
			_text(_prefix("clear" if _won() else "lab"),640,667,22,MINT if _won() else GOLD,0,1175)
		else:
			_text(_prefix("units") if sim.policy!="RR" else DictionaryText.RULE.RR[int(lang=="ar")],640,667,22,ASH,0,1175)
		return
	if result:
		_button("compare",43,y,182,46,"TAB",_prefix("compare_btn"))
		_button("home",237,y,159,46,"BS",_prefix("back"))
		_button("undo",408,y,144,46,"Z",_prefix("undo"))
		_button("reset",564,y,139,46,"R",_prefix("retry"))
		if mission<8 and mode=="training" and view!=0:_button("try",715,y,127,46,"Y",_prefix("try"))
		if _won():_button("continue",991,y,245,46,"ENTER",_prefix("continue"),MINT,true)
		else:
			_button("minus",952,y,61,46,"-")
			_label("Q %d"%sim.q,1094,668,21,GOLD)
			_button("plus",1175,y,61,46,"+")
			if view==0:
				_text("Q = 4" if mode=="instructor" else _prefix("tune"),886,668,17,GOLD,0,124)
		return
	var hint_label=_prefix("hint")
	if mode=="challenge":hint_label+="  %d/2"%(2-calls)
	elif help_level:hint_label+="  %d"%help_level
	_button("hint",42,y,139,46,"H",hint_label,GOLD)
	_button("undo",192,y,146,46,"Z",_prefix("undo"),COLD,warning)
	_button("reset",349,y,140,46,"R",_prefix("retry"))
	var note=_prefix("units")
	var fg=ASH
	if sim.policy=="RR":note=DictionaryText.RULE.RR[int(lang=="ar")]
	elif mission==8:note=_prefix("manual")
	elif mission in [4,5]:note="P1   /   WAIT    %d     ·     RANK    %d"%[sim.t if sim.jobs[0].first<0 else sim.jobs[0].first,sim.rank_at(0)]
	if duration>0.:
		note=DictionaryText.ERR[code][int(lang=="ar")] if DictionaryText.ERR.has(code) else _prefix(code)
		note+=extra
		fg=tone
	if warning:
		note=_prefix("late")+"    P%d"%(sim.missed()+1)
		fg=HOT
	_text(note,1233,669,21,fg,1,712)

func _draw():
	if sim.jobs.is_empty():return
	buttons.clear()
	_rect(0,0,1280,720,INK)
	draw_texture_rect_region(SKY,Rect2(0,114,1280,384),Rect2(0,57,640,192))
	_header()
	if result:_report()
	else:_yard()
	_timeline()
	_footer()
