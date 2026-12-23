extends Node2D
## The actuator deck in the replication plant. Every player, instructor and demo
## operation uses Plant.apply(). Actuator numbers are stable across locales.
signal completed(stats:Dictionary)
signal sound(id:String)
signal checkpoint(index:int)
signal pause_requested

const Plant=preload("res://life/Plant.gd")
const Words=preload("res://life/Text.gd")
const SpriteKit=preload("res://net/Sprites.gd")
const BACKGROUND=preload("res://life/Factory.png")
const MONO=preload("res://art/Mono.ttf")
const AR=preload("res://art/Arabic.ttf")
const TECH=preload("res://art/Tech.ttf")
const WHITE=Color("f1f8ff")
const MINT=Color("59f9dc")
const BLUE=Color("61ceff")
const HOT=Color("ff5685")
const GOLD=Color("ffbf55")
const LILAC=Color("c693ff")
const LOW=Color("b0c5de")
const NIGHT=Color("071127")
const PAL=[LILAC,BLUE,MINT,GOLD,HOT]
const PAUSE=Rect2(614,12,52,38)
const LOWER=["undo","reset","hint","info"]
const SHORTCUT=["Z","R","H","I"]
const DOCK=[132,386,640,894,1148]

var lang:String="en"
var mode:String="story"
var mission:int=0
var checkpoint_sent:=-1
var reduced:bool=false
var evidence:Dictionary={}
var model=Plant.new()
var art=SpriteKit.new(PAL)
var s:Dictionary
var age:=0.
var elapsed:=0.
var demo_age:=0.
var inspect:=false
var finished:=false
var hint_level:=0
var cursor:=Vector2(-100,-100)
var feedback:=""
var warning:=false
var active:=-1
var prior:Dictionary={}
var stats={"hints":0,"mistakes":0,"resets":0,"switches":0,"moves":0,"seconds":0}
var error_age:=20.
var route:Array[int]=[]

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	setup(mission)

func setup(id:int):
	mission=clampi(id,0,5)
	model.reset(mission)
	route.clear()
	s=model.s
	prior=s.duplicate(true)
	hint_level=0
	active=-1
	age=0.
	error_age=4.
	demo_age=0.
	inspect=false
	feedback=""
	warning=false
	if mode=="story" and checkpoint_sent!=mission:
		checkpoint_sent=mission
		checkpoint.emit(mission)
	queue_redraw()

func advance():
	if finished or not s.won:return
	stats.switches+=s.switches
	stats.moves+=s.moves
	if mode=="story" and mission<5:
		setup(mission+1)
		sound.emit("ping")
	else:
		finished=true
		stats.seconds=roundi(elapsed)
		stats.identity=mission==5
		completed.emit(stats.duplicate())

func act(i:int):
	if s.won or inspect or finished:return
	var prior_state=s.duplicate(true)
	var ok:=bool(model.apply(i))
	s=model.s
	feedback=""
	warning=not ok
	if not ok:
		feedback=model.error
		error_age=0.
		stats.mistakes+=1
		sound.emit("bad")
	else:
		prior=prior_state
		route.append(i+1)
		if route.size()>64:route.pop_front()
		age=0.
		active=i
		hint_level=0
		if s.won:
			sound.emit("solve")
		elif mission==1:
			if i==0:feedback="forked"
			elif i==1 and prior.run==317:feedback="record"
			elif i>2:feedback="restored"
			else:feedback="trace"
			sound.emit("fork" if i==0 else "switch")
		elif mission==3:
			if i%3==0:feedback="block" if i<3 else "free"
			elif i%3==1:feedback="resume"
			sound.emit("irq" if i%3==0 else "ok")
		elif mission==0:
			sound.emit("irq" if i==4 else "gate")
		else:sound.emit("switch" if s.run!=prior.run else "ok")
	queue_redraw()

func control(i:int):
	if i==3:
		inspect=not inspect
		sound.emit("tap")
		return
	if inspect:return
	if i==0 and model.undo():
		route.pop_back()
		s=model.s
		prior=s
		hint_level=0
		age=3.
		active=-1
		feedback=""
		warning=false
		sound.emit("tap")
	elif i==1:
		stats.resets+=1
		setup(mission)
		sound.emit("tap")
	elif i==2 and not s.won:
		warning=false
		if mode=="challenge" and stats.hints>=2:
			feedback="locked"
			sound.emit("bad")
		else:
			feedback=""
			stats.hints+=1
			hint_level=mini(4,hint_level+1)
			sound.emit("ping")

func demo_tick(dt:float):
	if finished or not is_visible_in_tree():return
	demo_age+=minf(dt,.12)
	var wait=3. if s.won else (2.2 if active<0 else 1.05)
	if demo_age<wait:return
	demo_age=0.
	if s.won:advance()
	else:act(model.guide())

func _process(dt):
	if finished or not is_visible_in_tree():return
	if not inspect:
		age+=dt
		error_age+=dt
		elapsed+=dt
	queue_redraw()

func zone(i:int)->Rect2:
	var total:int=Plant.ACTIONS[mission].size()
	var w=minf(278.,1200./total)
	return Rect2(640-(total*.5-i)*w+5,508,w-10,62)

func toolzone(i:int)->Rect2:
	return Rect2(35+i*177,654,165 if i<3 else 197,44)

func _input(event):
	if finished or not is_visible_in_tree() or mode=="showcase":return
	if event is InputEventMouseMotion:cursor=make_canvas_position_local(event.position)
	if event is InputEventKey and event.pressed and not event.echo:
		var key:int=event.physical_keycode if event.physical_keycode else event.keycode
		if key==KEY_I:control(3)
		elif inspect:
			if key in [KEY_ENTER,KEY_SPACE]:control(3)
		elif key==KEY_H:control(2)
		elif key==KEY_Z:control(0)
		elif key==KEY_R:control(1)
		elif key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER] and s.won:
			get_viewport().set_input_as_handled()
			advance()
		elif key>=KEY_1 and key<KEY_1+Plant.ACTIONS[mission].size():act(key-KEY_1)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		cursor=make_canvas_position_local(event.position)
		if PAUSE.has_point(cursor):
			get_viewport().set_input_as_handled()
			pause_requested.emit()
			return
		if inspect:
			control(3)
			return
		for i in 4:
			if toolzone(i).has_point(cursor):
				control(i)
				return
		if s.won:
			if Rect2(978,511,261,85).has_point(cursor):advance()
			elif cursor.y>=193 and cursor.y<=435:control(3)
			return
		for i in Plant.ACTIONS[mission].size():
			if zone(i).has_point(cursor):
				act(i)
				return
		if cursor.y>=193 and cursor.y<=435:control(3)

func local(pair:Array)->String:
	return pair[1 if lang=="ar" else 0]
func word(key:String)->String:
	return local(Words.STR[key])
func txt(t:String,x:float,y:float,size:int,c:Color=WHITE,anchor:int=0,font:Font=MONO,cap:float=1250):
	var extent=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	if extent>cap:
		size=maxi(13,floori(size*cap/extent))
		extent=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var pos=Vector2(x-(1-anchor)*.5*extent,y+.5*(font.get_ascent(size)-font.get_descent(size)))
	draw_string(font,pos.round(),t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c,3,TextServer.DIRECTION_RTL if font==AR else TextServer.DIRECTION_LTR)

func copy(t:String,x:float,y:float,size:int=21,c:Color=WHITE,cap:float=1210,anchor:int=0):
	txt(t,x,y,size+2 if lang=="ar" else size,c,anchor,AR if lang=="ar" else TECH,cap)
func rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)
func panel(r:Rect2,c:Color,stroke:Color=Color("244261"),cut=9.):
	var a=r.position
	var b=r.end
	var shape=PackedVector2Array([a+Vector2(cut,0),Vector2(b.x,a.y),b-Vector2(0,cut),b-Vector2(cut,0),Vector2(a.x,b.y),a+Vector2(0,cut),a+Vector2(cut,0)])
	draw_colored_polygon(shape,c)
	draw_polyline(shape,stroke,2,true)
func badge(t,x,y,w,c,size=19):
	panel(Rect2(x-w*.5,y-16,w,32),Color("080f25f5"),Color(c,.62),6.)
	txt(t,x,y,size,c,0,MONO,w-10)
func glow(x,y,w,h,c):
	draw_texture_rect(art.glow,Rect2(x-w*.5,y-h*.5,w,h),false,c)
func belt_text(a:Array)->String:
	return " ".join(a.map(func(v):return str(v))) if a.size() else "—"

func factory():
	draw_texture_rect(BACKGROUND,Rect2(0,0,1280,720),false)
	var a=0. if reduced else elapsed
	for j in range(3):
		var y=294.+j*5.
		glow(640,y,392,323,Color(.34,.25,.7,.27))
	var spin=a*(1.4 if s.run else .19)
	for i in range(4):
		draw_arc(Vector2(640,298),105.,i*PI/2+spin,i*PI/2+spin+1.2,25,Color(MINT if s.run else BLUE,.67),4)
	for j in 42:
		var x=fposmod(139.*j+cos(a+j)*7.,1280.)
		var y=420.-fposmod(111.*j+a*(9+j%6),290.)
		rect(x,y,2+j%2,2+j%2,Color(GOLD if j%4 else BLUE,.66))
	for i in 54:
		var x=i*24.
		var f=Vector2.from_angle(a*(3 if s.run else .35)) * 4.5
		rect(x+f.x-1,429+f.y-1,3,3,BLUE)
		rect(x+fmod(a*29.,24.),408,12,3,Color("72d5ef"))
	# Worker badge lightly pulses at the current gate.
	if not s.won:glow(640,417,600,33,Color(BLUE,.42))

func tile(x:float,w:float,c:Color,mark:String,lit:bool=false):
	var glow_color=c if lit else c.darkened(.22)
	var x0=x-w*.5
	var surf=PackedVector2Array([Vector2(x0,402),Vector2(x0+17,382),Vector2(x0+w-17,382),Vector2(x0+w,402),Vector2(x0+w-10,420),Vector2(x0+10,420)])
	draw_colored_polygon(surf,Color("081530"))
	draw_polyline(surf,glow_color,2)
	rect(x0+10,402,w-20,4,glow_color)
	for i in 4:
		for sign_ in [-1,1]:
			var px=x+sign_*(w*.5-i*9-12)
			draw_line(Vector2(px-3,391),Vector2(px+1,398),glow_color,3)
	if lit:glow(x,390,w*1.44,100,Color(c,.47))
	badge(mark,x,445 if mode=="instructor" else 451,w+12,c,20)

func bot(x:float,y:float,i:int,style:String="rest",k=1.,id:int=0):
	var t=0. if reduced else elapsed
	var asleep=style=="exit"
	var moving=style=="run"
	var dead=style=="blocked"
	var c:Color=PAL[i]
	var lift=17. if asleep else sin(t*3.2+i)*5.
	if moving:lift-=9.
	var pos=Vector2(x,y+lift*k).round()
	if not asleep:
		glow(x,pos.y,191*k,152*k,Color(c,.58 if moving else .34))
		glow(x,386,112*k,17*k,Color(c,.88))
	if id>0:badge("PID  %s"%id,x,y-76*k,121,c if not asleep else LOW,18)
	draw_set_transform(pos,0.,Vector2.ONE*k)
	var shade=Color("8495ac") if asleep else WHITE
	if not asleep:
		for h in [-1,1]:
			var b=fmod(t*2.+i*.1+.125*h+3.,1.)
			rect(h*8-4,23,8,10+b*12,c)
			rect(h*8-2,23,4,7+b*11,WHITE)
	draw_texture_rect(art.bots[i],Rect2(-48,-42,96,84),false,shade)
	for sign_ in [-1,1]:
		var dy=13 if asleep else 4+sin(t*4+sign_)*4
		draw_texture_rect(art.mitts[i],Rect2(-11+sign_*49,dy,21,21),false,shade)
		var ex=sign_*13
		if asleep:
			for d in [-1,1]:draw_line(Vector2(ex-5,-11-5*d),Vector2(ex+5,-11+5*d),HOT,4)
		elif dead or (not reduced and fposmod(t+i*2.,4.)<.12):
			rect(ex-6,-12,12,4,c)
		else:
			rect(ex-4,-18,8,15,c)
			rect(ex-2,-16,3,9,WHITE)
	if moving:
		rect(-8,-59,16,9,MINT)
		rect(-2,-51,4,12,WHITE)
		for j in 3:rect(-59+j*7,-32,4,10,MINT)
	draw_set_transform(Vector2.ZERO)

func plate(x:int,y:int,w:int,top:String,bottom:String,c:Color):
	panel(Rect2(x-w*.5,y-32,w,64),Color("08142bf2"),Color(c,.69))
	rect(x-w*.5+13,y-32,32,3,c)
	txt(top,x,y-11,20,c,0,MONO,w-13)
	txt(bottom,x,y+13,19,WHITE,0,MONO,w-13)

func render_line():
	var p:Dictionary=s.procs[317]
	var prev:int=prior.procs[317].state
	var i:int=p.state
	var u=1. if reduced else smoothstep(0.,.5,age)
	plate(186,161,276,"READY   /   WAIT","%s    /    %s"%[belt_text(s.ready),belt_text(s.waiting)],BLUE)
	plate(640,161,287,"CPU   /   PID 317",Plant.STATES[i],PAL[i])
	plate(1094,161,287,"READ   /   TIMER","%s      /      %s"%[("OK" if s.read else "--"),("OK" if s.preempted else "--")],GOLD)
	for j in 5:
		var x=DOCK[j]
		tile(x,189,PAL[j],Plant.STATES[j],i==j)
		if i!=j:
			panel(Rect2(x-31,282,62,55),Color("07132bde"),Color(PAL[j],.7))
			txt("0%d"%j,x,308,25,PAL[j])
	var x:float=lerpf(DOCK[prev],DOCK[i],u)
	bot(x,320-sin(u*PI)*57,i,"run" if i==2 else ("blocked" if i==3 else ("exit" if i==4 else "rest")),1.1,317)

func state(id:int)->String:
	var p:Dictionary=s.procs[id]
	return "ZOMBIE" if p.zombie else Plant.STATES[p.state]
func pc(id:int)->String:
	var p:Dictionary=s.cpu if s.run==id else s.procs[id]
	return "PC %03d  R0 %02d"%[p.pc,p.r0] if p.pc>=0 else "PC ???  R0 ??"

func render_pcb():
	var p:Dictionary=s.procs[317]
	plate(270,165,250,"317 / "+state(317),pc(317),BLUE)
	plate(640,165,230,"RECORDER   PC / R0","%d / %d"%s.snapshot if s.saved else "ARMED",GOLD)
	plate(1010,165,250,"318 / "+state(318) if s.procs.has(318) else "FORK SOCKET",pc(318) if s.procs.has(318) else "EMPTY",MINT)
	tile(270,210,BLUE,"PARENT",s.run==317)
	tile(1010,210,MINT,"CHILD",s.run==318)
	bot(270,319,1,"blocked" if p.corrupt else ("run" if s.run==317 else "rest"),1.18)
	if s.procs.has(318):
		var u=1. if reduced or active!=0 else smoothstep(0.,.58,age)
		bot(lerpf(270.,1010.,u),319-67*sin(u*PI),2,"run" if s.run==318 else "rest",1.18)
	badge("CPU   "+(str(s.run) if s.run else "IDLE"),640,281,166,MINT if s.run else LOW,23)
	badge("READY  "+belt_text(s.ready),640,328,179,BLUE)
	badge("SW %d   +%d t"%( [s.switches,s.ticks] ),640,445 if mode=="instructor" else 451,199,GOLD)
	if not reduced and active in [1,2] and age<.78:
		# Trace the real saved or dispatched register pair across the bus.
		var saving=active==1
		var pid=prior.run if saving else s.run
		var regs=prior.cpu if saving else s.cpu
		var x=270. if pid==317 else 1010.
		var a=Vector2(x,202)
		var b=Vector2(640,247)
		var tint=GOLD if saving else MINT
		var u=smoothstep(0.,.78,age)
		var pos=a.lerp(b,u if not saving else 1.-u)
		draw_line(a,b,Color(tint,.65),2.5)
		glow(pos.x,pos.y,222,68,Color(tint,.72))
		badge("%d / %d"%[regs.pc,regs.r0],pos.x,pos.y,100,tint,17)

func render_ledger():
	plate(225,162,292,"STATUS   /   318","0x00   REAPED" if s.won else "0x00   PENDING",HOT)
	plate(1055,162,292,"CPU   /   OWNER",str(s.run),BLUE)
	var xlist=[140,375,905,1140]
	var ids=[54,317,210,318]
	for j in 4:
		var pid=ids[j]
		var x=xlist[j]
		var color=PAL[[0,1,3,4][j]]
		tile(x,177,color,"PID "+str(pid),s.run==pid)
		if not s.procs.has(pid):continue
		bot(x,324,[0,1,3,4][j],"exit" if pid==318 else ("run" if s.run==pid else "rest"))
		badge(state(pid),x,242,141,color)
	badge("REAPED" if s.won else "waitpid",640,280,137,MINT if s.won else GOLD,25)
	badge("(318)",640,330,113,WHITE,23)
	if s.won and not reduced and age<1.2:
		var u=smoothstep(0.,1.2,age)
		var x=lerpf(1140.,375.,u)
		var y=305.-82.*sin(u*PI)
		glow(x,y,187,111,Color(MINT,.56))
		badge("EXIT  %d"%s.collected[318],x,y,102,MINT,17)

func render_clones():
	for i in 2:
		var p:Dictionary=s.clones[i]
		var center=290+i*700
		var c=BLUE if i==0 else MINT
		plate(center,154,456,"%s  /  PID %d   ·   %s"%["AB"[i],p.pid,"MANY TO ONE" if i==0 else "ONE TO ONE"],
			"SHARED   CODE %s   ·   DATA %d"%[p.code,p.data],c)
		for j in 2:
			var x=center-118+j*236
			var blocked:bool=p.blocked and (i==0 or j==0)
			var col=GOLD if blocked else c
			var th:Dictionary=p.threads[j]
			badge("T%d  PC %d   SP %s"%[j+1,th.pc,th.sp],x,216,217,col,17)
			bot(x,315,3 if blocked else i+1,"blocked" if blocked else ("run" if j==1 and p.second else "rest"),1.)
			var tag=("K%d"%([1,1+j][i]))+"   /   "
			tag+="BLOCK" if blocked else ("STEP +1" if j==1 and p.second else "OPEN")
			tile(x,180,col,tag,p.second if j else p.done)
	badge("K  /  OS",640,280,136,GOLD,24)
	badge("THREAD",640,327,121,LOW,23)

func render_mail():
	var final=mission==5
	var ids=[318,317,319] if final else [317,318]
	var xs=[188,640,1092] if final else [186,1094]
	for i in ids.size():
		var id:int=ids[i]
		var x:int=xs[i]
		var c:Color=PAL[[2,1,0][i]]
		var running=s.run==id
		var exists=s.procs.has(id)
		var seen=state(id) if exists else "REAPED"
		var detail=pc(id) if exists and seen!="ZOMBIE" else "NO CPU"
		if final and id!=317:detail=("LI" if id==318 else "NA")+"  /  "+ ("SENT" if id in s.sent else "LOCAL")
		plate(x,159,235,"PID %d  /  %s"%[id,seen],detail,c)
		tile(x,190,c,"PID  "+str(id),running)
		if exists:bot(x,317,[2,1,0][i],"exit" if seen=="ZOMBIE" else ("run" if running else "rest"),1.12)
	if final:
		for i in 2:
			var id=318+i
			var x=416+i*448
			var col=BLUE if i==0 else LILAC
			var p=188+i*904
			var place=x
			if s.fragments.has(id):place=561+158*i
			var data="LI" if i==0 else "NA"
			if id in s.sent:
				if active==3 and prior.run==id and not reduced:place=lerpf(p,x,smoothstep(.0,.45,age))
				if active==5 and not prior.fragments.has(id) and s.fragments.has(id) and not reduced:place=lerpf(x,place,smoothstep(.0,.41,age))
				badge(data,place,249,65,col,23)
			badge("RECEIVED" if s.fragments.has(id) else ("INBOX" if id in s.sent else "AWAIT"),x,331,158,col)
	else:
		plate(640,159,282,"NONBLOCKING FIFO   /   2",str(s.box.size())+" OCCUPIED",GOLD)
		badge("TX  "+" ".join(Plant.DATA.slice(s.sent.size())),365,225,236,BLUE)
		badge("RX  "+" ".join(s.got),906,225,239,MINT)
		for j in 2:
			var x=590+100*j
			panel(Rect2(x-43,262,86,86),Color("0a1329ee"),MINT if j<s.box.size() else LOW)
			txt(s.box[j] if j<s.box.size() else "--",x,307,35,WHITE)
		badge("HEAD     /     TAIL",640,392,219,GOLD)
		if active>=0 and not reduced and age<.48:
			var pos:float=smoothstep(0.,.48,age)
			var part:String=s.sent.back() if active==0 else s.got.back()
			var x=lerpf(249.,558.,pos) if active==0 else lerpf(700.,1031.,pos)
			badge(part,x,318-58*sin(pos*PI),64,WHITE)

func header():
	rect(0,0,1280,101,Color("060d20ee"))
	for i in 3:
		draw_line(Vector2(40+10*i,42),Vector2(49+10*i,25),GOLD,5,true)
	txt("NEXUS  /  PROCESS LIFE      0%d  /  06"%(mission+1),87,33,18,LOW,1)
	copy(local(Words.TITLES[mission]),42,73,30,WHITE,476,1)
	copy(local(Words.TASK[mission]),1237,34,22,WHITE,543,-1)
	copy(local(Words.PURPOSE[mission]),1237,74,19,MINT,557,-1)
	if mode!="showcase":
		panel(PAUSE,Color("0b1834"),Color("375577"),6)
		for q in [633,643]:rect(q,24,5,16,WHITE)
	for i in 6:
		rect(575+i*22,74,17,4,MINT if i<mission else (GOLD if i==mission else Color("304265")))

func caption():
	var message=local(Words.INTRO[mission])
	var c=WHITE
	if mission==2 and evidence.get("e1",false):message=word("opened")
	if feedback!="":
		message=word(feedback)
		c=HOT if warning else MINT
	elif hint_level:
		message=local(Words.HELP[mission]) if hint_level==1 else local(Words.SPECIFIC[mission])
		if hint_level==3:
			message=word("hint4")
		if hint_level==4:
			message=word("hint4")+"    [ %d ]"%(model.guide()+1)
		c=GOLD
	elif mode=="instructor":
		message=word("guided")+"    [ %d ]     "%(model.guide()+1)+local(Words.SPECIFIC[mission])
		c=GOLD
	if error_age<.19 and not reduced:
		rect(0,594,1280,39,Color(HOT,.08))
	copy(message,640,614,21,c,1176)
	if mode=="instructor":
		badge("KEY   /    "+Words.KEYS[mission],640,479,451,GOLD,16)

func controls():
	rect(0,497,1280,224,Color("071027fd"))
	rect(36,641,1208,1,Color("2e475e"))
	for i in 4:
		if mode=="showcase" or (s.won and i==2):continue
		var r=toolzone(i)
		var tint=GOLD if i==2 and hint_level else (MINT if r.has_point(cursor) else LOW)
		panel(Rect2(r.position+Vector2(0,4),Vector2(39,35)),Color("142642"),tint,6)
		txt(SHORTCUT[i],r.position.x+20,677,19,WHITE)
		var label=word(LOWER[i])
		if i==2:
			if mode=="challenge":label+="  %d/2"%(2-stats.hints)
			elif hint_level:label+="  %d"%hint_level
		copy(label,r.position.x+51,678,18,tint,r.size.x-57,1)
	var data="SW   %02d    +%d t      ERR   %02d"%[s.switches,s.ticks,stats.mistakes]
	txt(data,1242,677,19,LOW,-1)
	if s.won:
		glow(638,483,1002,222,Color(MINT,.22))
		if not reduced and age<1.58:
			for j in 60:
				var f=fposmod(j*.73,1.)
				var pos=Vector2(640+(j%2*2-1)*(93+460*f)*age,487-(100+f*546.)*age+236.*age*age)
				rect(pos.x,pos.y,4,7,Color(PAL[j%5],1.-age/1.58))
		copy(local(Words.RESULTS[mission]),640 if mode=="showcase" else 507,553,20,MINT,909)
		if mode!="showcase":
			panel(Rect2(989,522,241,60),MINT,MINT)
			copy(word("next"),1142,552,21,NIGHT,121)
			txt("ENTER",1040,552,19,NIGHT)
		txt("%02d   MOVES     /     %02d   HINTS     /     %d   CPU SWITCH TICKS"%[s.moves,stats.hints,s.ticks],640,611,19,LOW)
		if mode=="showcase":txt("TRACE    /    "+belt_text(route.slice(-30)),43,677,18,MINT,1,MONO,689)
		return
	var n=Plant.ACTIONS[mission].size()
	for j in n:
		var r=zone(j)
		var a=Plant.ACTIONS[mission][j]
		var col=BLUE if mission==3 and j<3 else MINT
		if a=="exit" or a=="run318":col=HOT
		var guided=(hint_level>=3 or mode=="instructor") and j==model.guide()
		if guided:col=GOLD
		var selected=(r.has_point(cursor) and mode!="showcase") or (age<.38 and j==active) or (guided and (hint_level==4 or mode=="instructor"))
		var edge=col if selected or guided else Color("395879")
		panel(r,col if selected else Color("11243f"),edge)
		var mid=r.get_center()
		var x0=r.position.x
		rect(x0+10,mid.y-14,30,28,NIGHT if selected else Color(col,.13))
		txt(str(j+1),x0+25,mid.y,20,col)
		var title=word(a)
		var ink=NIGHT if selected else WHITE
		if mission==1 and j>=3 or mission==2 and j<3:
			txt(title,mid.x+18,mid.y,21,ink,0,MONO,r.size.x-50)
		else:copy(title,mid.x+18,mid.y,20,ink,r.size.x-51)
		rect(x0+9,r.end.y-3,r.size.x-24,2,col)
	caption()

func inspector():
	rect(0,0,1280,720,Color("030917e6"))
	panel(Rect2(58,84,1164,550),NIGHT,BLUE,21.)
	copy(word("info_title"),640,126,29,WHITE)
	var ids:Array=s.procs.keys()
	ids.sort()
	var columns=["PID","PPID","STATE","PC","R0","R1","PRI","MEM","I/O","TID #","EXIT"]
	var xs=[147,237,372,501,580,660,738,840,951,1053,1141]
	for j in xs.size():txt(columns[j],xs[j],192,19,LOW)
	for i in ids.size():
		var id:int=ids[i]
		var p:Dictionary=s.procs[id]
		var reg:Dictionary=s.cpu if s.run==id else p
		var values=[id,p.parent,state(id),reg.pc,reg.r0,reg.r1,p.priority,p.memory,p.io,p.threads,p.status if p.status>=0 else "-"]
		if p.threads>1:
			# Thread-local contexts appear below instead of one misleading PC.
			for k in range(3,6):values[k]="-"
		if p.corrupt:values[3]="?";values[4]="?"
		if p.state==4:
			for k in range(3,9):values[k]="-"
		var y=239+i*48
		rect(97,y-23,1080,1,Color("284665"))
		for j in xs.size():txt(str(values[j]),xs[j],y,21,PAL[p.state] if j<=2 else WHITE)
	if mission==3:
		for i in 2:
			var pair=s.clones[i]
			for j in 2:
				var thread=pair.threads[j]
				var line="PID %d   T%d   PC %d   R0 %d   SP %s"%[pair.pid,j+1,thread.pc,thread.r0,thread.sp]
				badge(line,365+550*i,348+42*j,516,BLUE if i==0 else MINT,18)
	elif not route.is_empty():
		badge("TRACE   /    "+belt_text(route.slice(-34)),640,387,1020,MINT,18)
	badge("READY   "+belt_text(s.ready),326,450,405,BLUE)
	badge("WAIT   "+belt_text(s.waiting),766,450,380,GOLD)
	badge("CPU   %s"%s.run,1070,450,164,MINT)
	copy(word("swcost"),640,510,19,LOW)
	if mode=="instructor":
		copy(word("example")+"    "+Words.KEYS[mission],640,550,20,GOLD)
	panel(Rect2(515,578,250,38),BLUE,BLUE,6.)
	copy(word("close")+"    [I]",640,598,19,NIGHT)

func _draw():
	if not s:return
	factory()
	header()
	match mission:
		0:render_line()
		1:render_pcb()
		2:render_ledger()
		3:render_clones()
		4,5:render_mail()
	controls()
	if inspect:inspector()
