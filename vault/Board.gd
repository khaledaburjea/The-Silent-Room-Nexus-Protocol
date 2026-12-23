extends Node2D
## The Silent Floor. This view only issues actions to the simulated chambers.
signal completed(stats:Dictionary)
signal sound(id:String)
signal checkpoint(index:int)
signal pause_requested
var lang:String="en":
	set(value):
		lang=value
		if robot:robot.lang=value
		queue_redraw()
var mode:String="story"
var mission:int=0
var reduced:bool=false:
	set(value):
		reduced=value
		if robot:robot.reduced=value
var evidence:Dictionary={}
const R=preload("res://vault/Resources.gd")
const C=preload("res://vault/Chamber.gd")
const W=preload("res://vault/Words.gd")
const K=preload("res://net/Kernel.gd")
const Art=preload("res://net/Sprites.gd")
const BG=preload("res://net/Sector2.png")
const TECH=preload("res://art/Tech.ttf")
const MONO=preload("res://art/Mono.ttf")
const AR=preload("res://art/Arabic.ttf")
const MINT=Color("59f9dc")
const GOLD=Color("ffbf55")
const CYAN=Color("61ceff")
const PINK=Color("ff5685")
const PAPER=Color("ecf7ff")
const DIM=Color("a2bddb")
const LINE=Color("324e76")
const NAVY=Color("07122a")
const PANEL=Color("0d1c37ee")
const DARK=Color("060c1bed")
const HUES=[Color("ff79be"),CYAN,GOLD,MINT,Color("b495ff")]
const HINT=-1
const RETRY=-2
const BACK=-3
const PAUSE=-4
const NEXT=-5
const PROBE=-6
var trial={}
var elapsed=0.
var robot
var chamber=C.new()
var art=Art.new(HUES)
var stats={"mistakes":0,"hints":0,"resets":0}
var age=0.
var timer=0.
var delay=0.
var cursor=0
var buttons={}
var guide=0
var exhausted=false
var done=false
var mouse=Vector2(-1,-1)
var flash=0.
var last=-1

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var saved=evidence.get("vault_checkpoint",{})
	if mode=="story" and mission>0 and saved is Dictionary and saved.get("mission")==mission:
		var record=saved.get("stats")
		if record is Dictionary:
			for k in ["mistakes","hints","resets","seconds","victim","lost_ticks","rollbacks","blocked","cycles"]:
				if typeof(record.get(k)) in [TYPE_INT,TYPE_FLOAT]:stats[k]=maxi(0,int(record[k]))
			for k in ["safe_order","dead","requests"]:
				if record.get(k) is Array:stats[k]=record[k].duplicate()
			if record.get("recovery") in R.REPAIR:stats.recovery=record.recovery
			elapsed=stats.get("seconds",0)
	_enter_mission()

func _enter_mission():
	buttons.clear()
	trial.clear()
	guide=0
	exhausted=false
	cursor=0
	timer=0.
	flash=0.
	delay=1.35
	if mission==0:
		robot=K.new()
		robot.lang=lang
		robot.reduced=reduced
		robot.mode=mode
		robot.completed.connect(_robot_done)
		robot.sound.connect(sound.emit)
		robot.pause_requested.connect(pause_requested.emit)
		add_child(robot)
	else:chamber.setup(mission)
	queue_redraw()

func _robot_done(result:Dictionary):
	for key in result:stats[key]=result[key]
	stats.mistakes=result.blocked
	robot.queue_free()
	robot=null
	_continue()

func _continue():
	if mode=="story" and mission<7:
		mission+=1
		stats.seconds=roundi(elapsed)
		evidence.vault_checkpoint={"mission":mission,"stats":stats.duplicate(true)}
		_enter_mission()
		checkpoint.emit(mission)
	else:
		done=true
		if mode=="story":evidence.erase("vault_checkpoint")
		stats.seconds=roundi(elapsed)
		completed.emit(stats.duplicate(true))

func _process(dt:float):
	if done:return
	elapsed+=dt
	if mission==0:return
	if not reduced:age+=dt
	timer+=dt
	flash=maxf(flash-dt,0.)
	queue_redraw()

func demo_tick(dt:float):
	if done:return
	if robot:
		robot.demo_tick(dt)
		return
	delay-=dt
	if delay>0:return
	if chamber.state.done:_press(NEXT)
	else:
		_press(chamber.solution())
		delay=2.7 if chamber.state.done else 1.05

func _count()->int:
	if trial:return 5
	match mission:
		1,4:return 4
		3:return 5
		5:return 6
		7:return 4 if chamber.state.phase in [4,5] else 3
	return 3

func _input(event):
	if done or mission==0 or not is_visible_in_tree():return
	if event is InputEventMouseMotion:
		mouse=event.position
		return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		for key in buttons:
			if buttons[key].has_point(event.position):
				if mode!="showcase" or key==PAUSE:_press(key)
				break
	elif event is InputEventKey and event.pressed and not event.echo:
		if mode=="showcase":return
		var k=event.physical_keycode if event.physical_keycode!=0 else event.keycode
		match k:
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E:
				get_viewport().set_input_as_handled()
				_press(NEXT if chamber.state.done else cursor)
			KEY_H:_press(HINT)
			KEY_R:_press(RETRY)
			KEY_TAB:_press(PROBE)
			KEY_Z:_press(BACK)
			KEY_UP,KEY_LEFT,KEY_W,KEY_A:cursor=posmod(cursor-1,_count())
			KEY_DOWN,KEY_RIGHT,KEY_S,KEY_D:cursor=(cursor+1)%_count()
			_:
				if k>=KEY_1 and k<=KEY_6:_press(k-KEY_1)
				if k>=KEY_KP_1 and k<=KEY_KP_6:_press(k-KEY_KP_1)

func _press(i:int):
	if i==PAUSE:
		pause_requested.emit()
		return
	if _can_try() and i==PROBE:
		_preview()
		return
	if trial:
		_rehearse(i)
		return
	if i==NEXT:
		if chamber.state.done:
			sound.emit("ok")
			_continue()
		return
	if i==RETRY:
		stats.resets+=1
		sound.emit("tap")
		_enter_mission()
		return
	if chamber.state.done:return
	if i==BACK:
		chamber.undo()
		cursor=0
		guide=0
		flash=0.
		sound.emit("tap")
		return
	if i==HINT:
		if mode=="challenge" and stats.hints>=2:
			exhausted=true
			sound.emit("bad")
			return
		if guide<4:
			guide+=1
			stats.hints+=1
		sound.emit("ping")
		return
	if i<0 or i>=_count():return
	exhausted=false
	chamber.apply(i)
	flash=.65
	last=i
	if chamber.mistake:
		stats.mistakes+=1
		sound.emit("bad")
		return
	guide=0
	cursor=clampi(i,0,_count()-1)
	var s=chamber.state
	if s.done:
		if mission==6:
			stats.recovery=s.report
			stats.lost_ticks=s.cost
			stats.victim=s.victim
		if mission==3:stats.safe_order=s.order.duplicate()
		if mission==5:stats.dead=s.selection.duplicate()
		if mission==7:stats.protocol=true
		if mission==4:stats.requests=s.order.map(func(action):return action.to_lower())
		timer=0.
		sound.emit("solve")
	elif chamber.feedback in ["grant","released"]:sound.emit("safe")
	elif chamber.feedback=="unsafe":sound.emit("unsafe")
	elif chamber.feedback=="dispatch":sound.emit("dispatch")
	elif chamber.feedback=="woken":sound.emit("irq")
	elif mission==1:sound.emit("unlock")
	else:sound.emit("tap")

func pair(entry:Array)->String:return entry[int(lang=="ar")]
func t(key:String)->String:return pair(W.LABELS[key])
func serial(v:Array)->String:return "  ".join(v.map(func(i):return str(i)))
func pids(v:Array)->String:
	if v.is_empty():return "—"
	return "  >  ".join(v.map(func(i):return "P"+str(i)))

func txt(x:float,y:float,msg:String,size:int,color:Color=PAPER,width:float=450,font:Font=null):
	if not font:font=AR if lang=="ar" else TECH
	while size>12 and font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:size-=1
	var offset=Vector2(-font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5,(font.get_ascent(size)-font.get_descent(size))*.5)
	draw_string(font,(Vector2(x,y)+offset).round(),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color,3,TextServer.DIRECTION_RTL if font==AR else TextServer.DIRECTION_LTR)

func code(x:float,y:float,msg:String,size:int=18,color:Color=DIM,width:float=420):
	txt(x,y,msg,size,color,width,MONO)

func box(x:float,y:float,w:float,h:float,fill:Color,edge:Color=LINE,cut:float=8):
	var path=PackedVector2Array([Vector2(x+cut,y),Vector2(x+w,y),Vector2(x+w,y+h-cut),Vector2(x+w-cut,y+h),Vector2(x,y+h),Vector2(x,y+cut),Vector2(x+cut,y)])
	draw_colored_polygon(path,fill)
	draw_polyline(path,edge,1.8,true)

func glow(p:Vector2,r:float,c:Color,a:float=.28):
	draw_texture_rect(art.glow,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),false,Color(c,a))

func interact(id:int,r:Rect2,marked=false)->Color:
	buttons[id]=r
	if id>=0:
		if id==last and flash>0. and chamber.mistake:return PINK
		if not trial and (guide==4 or mode=="instructor") and id==chamber.solution():return GOLD
		if marked:return MINT
	if r.has_point(mouse) or (id>=0 and cursor==id):return CYAN
	return LINE

func keycap(x:float,y:float,s:String,c:Color):
	var width=maxi(27,s.length()*10+12)
	box(x-width*.5,y-13,width,26,NAVY,c,4)
	code(x,y,s,17,c)

func button(id:int,x:float,y:float,w:float,h:float,label:String,shortcut:String="",marked=false):
	var c=interact(id,Rect2(x,y,w,h),marked)
	box(x,y,w,h,Color("143960") if c!=LINE else PANEL,c)
	keycap(x+(40 if shortcut.length()>2 else 26),y+h*.5,shortcut if shortcut!="" else str(id+1),c if c!=LINE else DIM)
	txt(x+w*.5+19,y+h*.5,label,21,c if c!=LINE else PAPER,w-75)

func bot(i:int,p:Vector2,scale_:float=1.,lit=true):
	var c=HUES[i] if lit else LINE
	p.y+=sin(age*2.8+i)*scale_*3
	glow(p,72*scale_,c,.36)
	draw_set_transform(p.round(),0,Vector2.ONE*scale_)
	draw_rect(Rect2(-2,-45,4,20),NAVY)
	draw_rect(Rect2(-5,-47,10,7),c)
	draw_texture_rect(art.bots[i],Rect2(-36,-33,72,63),false,Color.WHITE if lit else Color("415173"))
	for j in [-1,1]:
		draw_texture_rect(art.mitts[i],Rect2(j*39-7.5,4+sin(age*5+j)*4,15,18),false,Color.WHITE if lit else Color("415173"))
		draw_rect(Rect2(j*10-3,-10,6,10 if lit else 3),c)
	for j in 4:
		var d=fposmod(.25*j+age*2.,1.)
		draw_rect(Rect2((j-1.5)*6,30+d*14,5,5),Color(c,.8-d*.75))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func rotor(p:Vector2,r:float,c:Color):
	glow(p,r*1.6,c,.17)
	draw_circle(p,r+8,DARK)
	for j in 2:
		draw_arc(p,r+j*6,0,TAU,90,LINE,2,true)
		for k in 5:
			var a=k*TAU/5+age*(.26-j*.65)
			draw_arc(p,r+j*6,a,a+.43,24,c,3,true)
	for j in 48:
		var d=Vector2.from_angle(j*TAU/48)
		draw_line(p+d*(r-7),p+d*(r-13 if j%4==0 else r-11),c if j%4==0 else LINE,2,true)

func _draw():
	if mission==0 or done:return
	var s=chamber.state
	buttons.clear()
	draw_texture_rect(BG,Rect2(0,0,1280,720),false)
	draw_rect(Rect2(0,0,1280,720),Color("040b20ad"))
	for i in 95:
		var p=Vector2(fmod(i*239,1280),fposmod(i*104-age*(19+i%21),720))
		draw_rect(Rect2(p,Vector2(2,3)),Color(CYAN,.5))
	draw_rect(Rect2(0,0,1280,108),DARK)
	code(285,27,"NEXUS  /  THE SILENT FLOOR        0%d  /  08"%(mission+1),17,MINT)
	txt(284,68,pair(W.TITLES[mission]),35,PAPER,530)
	txt(965,65,pair(W.TASK[mission]),22,PAPER,570)
	for j in 8:
		draw_rect(Rect2(732+j*59,26,53,4),MINT if j<=mission else LINE)
	draw_line(Vector2(0,107),Vector2(1280,107),LINE,2)
	var pause_color=interact(PAUSE,Rect2(613,10,54,49))
	box(617,12,46,42,PANEL,pause_color)
	for x in [632,643]:draw_rect(Rect2(x,24,5,18),PAPER)
	if s.done:
		_results()
		return
	box(818,129,429,474,DARK,LINE,15)
	match mission:
		1:_locks()
		2,6:_graph()
		3,4,5:_table()
		7:
			if s.phase<4:_rail()
			elif s.phase==4:_table()
			else:_graph()
	_footer()

func _hint_text(level:int)->String:
	var s=chamber.state
	if mission==7:
		var phase_keys=[
			["inspect","protected","pending","irq","propose","path","risk"],
			["eligible","trap","iostate","eligible","check","scanrule","twosteps"],
			["short","trapdoor","ioqueue","short","rehearse","rescan","saveonly"]]
		return t(phase_keys[level-1][s.phase])
	if level==1:return t(["","light","copies","work","propose","scan_zero","risk"][mission])
	if level==2:return t(["","anti","path","formula","check","scanrule","twosteps"][mission])
	match mission:
		1:return t(["first","second","third","fourth"][C.VALVES[s.phase]])
		2:return t("compare")
		3:return t("safety")
		4,5:return t("rehearse")
		6:return t("saveonly" if s.method<0 else ["cacheonly","saveonly","termall"][s.method])
	return ""

func _footer():
	var hint_title=t("ins") if mode=="instructor" else t("guide")
	var msg=t("keys")
	var tint=DIM
	if chamber.feedback!="":
		msg=t(chamber.feedback)
		tint=PINK if chamber.mistake else MINT
	if (guide>0 or mode=="instructor") and not (chamber.mistake and flash>.0):
		tint=GOLD
		match guide:
			1,2,3:msg=_hint_text(guide)
			_:msg=hint_title+"   [ "+str(chamber.solution()+1)+" ]"
	if exhausted:msg=t("limit")
	draw_rect(Rect2(0,620,1280,100),DARK)
	draw_line(Vector2(0,620),Vector2(1280,620),LINE,2)
	if trial:
		button(PROBE,34,644,252,50,t("restore"),"TAB")
		button(BACK,300,644,164,50,t("undo"),"Z")
		txt(873,670,t(trial.msg),21,PINK if trial.invalid else GOLD,748)
		return
	button(HINT,34,644,159,50,t("hint")+("  "+str(guide)+"/4" if guide>0 else ""),"H")
	button(BACK,205,644,137,50,t("undo"),"Z")
	button(RETRY,354,644,134,50,t("retry"),"R")
	if _can_try():
		button(PROBE,500,644,194,50,t("trial" if mission==5 else "tentative"),"TAB")
		txt(984,670,msg,21,tint,542)
	else:txt(886,670,msg,22,tint,717)

func _order(y):
	txt(1032,y,t("prev"),20,DIM,360)
	code(1032,y+36,pids(chamber.state.order),23,MINT,383)

func _locks():
	var s=chamber.state
	var target=C.VALVES[s.phase]
	var hub=Vector2(410,341)
	for i in 4:
		var p=Vector2(199+(i%2)*421,206+floori(i/2.)*276)
		var c=MINT if s.order.has(i) else (GOLD if i==target else LINE)
		draw_line(hub,p,NAVY,19,true)
		draw_line(hub,p,c,5,true)
		draw_circle(hub.lerp(p,fposmod(age*.9,1.)),6,c)
		box(p.x-145,p.y-49,290,99,DARK,c)
		txt(p.x,p.y+16,pair(W.CONDITIONS[i]),21,c if c!=LINE else DIM,269)
		code(p.x,p.y-18,"OPEN" if s.order.has(i) else ("LINKED" if i==target else "SEALED"),18,c if c!=LINE else DIM)
	rotor(hub,107,GOLD)
	bot(target,hub-Vector2(0,7),1.35)
	code(hub.x,hub.y+71,"S"+str(target+1),19,GOLD)
	box(144,551,533,49,PANEL,GOLD)
	txt(410,575,pair(W.DEVICES[target]),21,GOLD,490)
	code(1032,164,"RETROFIT   /   0%d  —  04"%(s.phase+1),19,CYAN)
	txt(1032,209,pair(W.CONDITIONS[target]),27,GOLD,370)
	txt(1032,252,t("apply"),19,DIM,378)
	for i in 4:button(i,852,293+i*75,362,58,t(["sort","share","reserve","reclaim"][i]))

# The two rack fixtures share a topology. An allocation leaves an instance
# dot. A request enters the type's border, never an arbitrary held instance.
func _edge(a:Vector2,b:Vector2,c:Color):
	var along=(b-a).normalized()
	var perp=along.orthogonal()
	draw_line(a,b,NAVY,8,true)
	draw_line(a,b-along*6,c,3,true)
	draw_colored_polygon(PackedVector2Array([b,b-along*17+perp*8,b-along*17-perp*8]),c)
	var spark=a.lerp(b-along*15,fposmod(age*.72,.999))
	glow(spark,17,c,.77)
	draw_circle(spark,3,PAPER)

func _legend(x:float,c:Color,label:String):
	_edge(Vector2(x,147),Vector2(x+44,147),c)
	txt(x+118,147,label,19,PAPER,130)

func _graph():
	var s=chamber.state
	var ledger=s.ledger
	var picking=mission==6 and s.phase==0
	var scanning=mission==7 and s.phase==5
	var jobs=[Vector2(116,350),Vector2(403,350),Vector2(676,350)]
	var bins=[Vector2(255,218),Vector2(255,495)]
	var dots=[Vector2(269,218),Vector2(287,495),Vector2(305,218)]
	_legend(344,MINT,t("granted"))
	_legend(579,GOLD,t("requested"))
	code(153,147,"RAG  /  A × 2    B × 1",21,CYAN,255)
	for j in 2:
		var p=bins[j]
		box(p.x-89,p.y-33,178,66,DARK,CYAN)
		code(p.x-47,p.y,"AB"[j],29,CYAN)
		draw_line(p+Vector2(-14,-23),p+Vector2(-14,23),LINE,2)
	for i in 3:
		var p=jobs[i]
		var k=1 if i==1 else 0
		var source:Vector2=dots[i]
		var held=ledger.allocation[i][k]>0
		if held:_edge(source,p+(source-p).normalized()*62,MINT)
		if ledger.request[i][1-k]>0:
			var target=bins[1-k]+[Vector2(-65,-33),Vector2(69,33),Vector2(89,18)][i]
			_edge(p+(target-p).normalized()*62,target,GOLD)
		draw_circle(source,10,MINT if held else LINE)
		draw_circle(source,5,DARK)
	for i in 3:
		var p=jobs[i]
		var finished=s.order.has(i) if mission==2 else false
		var c=HUES[i] if picking else interact(i,Rect2(p.x-62,p.y-70,124,150),s.selection.has(i))
		if finished:c=MINT
		rotor(p,55,c)
		bot(i,p-Vector2(0,4),.8,not finished)
		box(p.x-35,p.y+39,70,30,DARK,c,5)
		code(p.x,p.y+54,"P"+str(i),20,c if c!=LINE else PAPER)
	if mission==2:
		box(454,456,319,74,DARK,MINT)
		code(613,476,"AVAILABLE   /   A   B",17,CYAN)
		code(613,505,serial(ledger.available),24,MINT)
		code(1032,173,"TYPE  /  INSTANCE",21,CYAN)
		txt(1032,213,t("instance"),19,DIM,383)
		for i in 3:
			var label="P%d   •   "%i
			if s.order.has(i):label+=t("free")
			elif ledger.request[i].max()>0:label+=t("requested")+"  "+("A" if i==1 else "B")
			else:label+=t("no_req")
			button(i,852,257+i*72,362,55,label,"",s.order.has(i))
		_order(511)
		txt(415,571,t("rag"),21,PAPER,737)
		return
	code(1032,166,"RECOVERY  /  0%d"%(s.phase+1) if mission==6 else "CHANNEL    /    0%d   —   07"%(s.phase+1),19,CYAN)
	var label=t("method") if picking else (t("scan") if scanning else t("victim"))
	txt(1032,209,label,22,PAPER,380)
	if picking:
		for i in 3:
			button(i,852,245+i*112,362,56,t(R.REPAIR[i]))
			txt(1032,324+i*112,t(["cacheonly","saveonly","termall"][i]),19,DIM,375)
	else:
		for i in 3:
			var label_text="P"+str(i)
			if scanning:label_text+="   [ X ]" if s.selection.has(i) else "   [   ]"
			else:label_text=t(["cacheonly","nosave","saveonly"][i])
			button(i,852,251+i*71,362,55,label_text,"",s.selection.has(i))
		if scanning:
			button(3,852,506,362,59,t("analyse"))
		else:
			txt(1032,503,t(R.REPAIR[s.method] if mission==6 else "rollback"),23,GOLD,380)
			txt(1032,549,t("switch" if mission==6 else "choose"),19,DIM,377)
	box(492,461,230,75,DARK,LINE)
	code(607,483,"A   0 / 2     B   0 / 1",19,PINK)
	code(607,513,"CHANNEL   /   03:17",16,DIM)
	txt(415,571,t("locked" if mission==6 else "final_channel"),21,GOLD,745)

func _table():
	var s=chamber.state
	var data=trial.ledger if trial else s.ledger
	var detect=mission==5
	var safety=mission==3
	var request=not detect and not safety
	var cols=[336,614] if detect else [277,480,685]
	var labels=["ALLOCATION","REQUEST"] if detect else ["ALLOCATION","MAX","NEED"]
	var tints=[CYAN,GOLD] if detect else [CYAN,DIM,GOLD]
	var matrices=[data.allocation,data.request] if detect else [data.allocation,data.max,data.need]
	box(33,129,761,474,DARK,LINE,15)
	code(153,163,"TRIAL  /  WORK" if trial else ("WORK  /  AVAILABLE" if safety else "AVAILABLE"),20,MINT,214)
	code(356,163,"A %d     B %d     C %d"%data.available,24,MINT,201)
	for j in 3:
		for i in R.total(data)[j]:
			draw_rect(Rect2(505+i*25,144+j*14,18,10),MINT if i<data.available[j] else LINE)
	draw_line(Vector2(51,191),Vector2(776,191),LINE,2)
	code(109,227,"PID",20,DIM)
	for j in cols.size():
		code(cols[j],214,labels[j],18,tints[j])
		code(cols[j],239,"A  B  C",20,tints[j])
	for i in 5:
		var y=284+i*68
		var c=LINE
		var finished=trial.order.has(i) if trial else safety and s.order.has(i)
		var selected=s.selection.has(i) if detect and not trial else false
		if request and (not trial or trial.invalid):
			if i==chamber.job()[0]:c=GOLD
		else:c=interact(i,Rect2(51,y-30,725,60),selected or finished)
		box(51,y-30,725,60,Color("103650") if c!=LINE else PANEL,c,5)
		if not request or trial:keycap(75,y,str(i+1),DIM if c==LINE else c)
		bot(i,Vector2(111 if not request or trial else 92,y),.50,not finished)
		code(158 if not request or trial else 146,y,"P%d"%i,23,HUES[i])
		if finished:
			code(483,y,"RELEASED     /    + "+serial(trial.start.allocation[i] if trial else R.BANK.allocation[i]),20,MINT)
		else:
			for j in cols.size():
				code(cols[j],y,serial(matrices[j][i]),26,tints[j])
		if detect and not trial:
			draw_rect(Rect2(708,y-13,26,26),MINT if selected else LINE)
			if selected:code(721,y,"X",21,NAVY)
	if trial:
		_trial_panel()
	elif safety:
		code(1032,172,"BANKER  /  0%d   —   05"%(s.phase+1),19,CYAN)
		var center=Vector2(1032,300)
		rotor(center,79,MINT)
		bot(cursor,center,1.18)
		code(1032,358,"P"+str(cursor),19,HUES[cursor])
		txt(1032,415,t("formula"),23,GOLD,384)
		txt(1032,450,t("safety"),19,PAPER,384)
		txt(1032,480,t("proof"),19,PAPER,384)
		_order(530)
	elif detect:
		code(1032,174,"DETECTION  /  A  B  C",20,CYAN)
		txt(1032,224,t("scanrule"),20,PAPER,380)
		txt(1032,259,t("dead_wrong"),20,DIM,380)
		code(1032,322,"REQUEST <= WORK",23,GOLD)
		for i in 5:
			var p=Vector2(885+74*i,394)
			var held=s.selection.has(i)
			rotor(p,26,PINK if held else LINE)
			code(p.x,p.y,"P"+str(i),19,PINK if held else PAPER)
		txt(1032,463,t("marked")+"   "+str(s.selection.size())+" / 5",21,DIM,371)
		button(5,852,506,362,59,t("analyse"))
	else:
		var job=chamber.job()
		code(1032,166,"REQUEST   0%d  /  04"%(s.phase+1) if mission==4 else "DMA BUFFER   /   05   —   07",19,CYAN)
		box(852,195,362,80,NAVY,GOLD)
		bot(job[0],Vector2(911,235),.72)
		code(1066,235,"P%d   + [ %s ]"%[job[0],serial(job[1])],25,GOLD,253)
		txt(1032,304,t("check"),20,DIM,387)
		for i in 4:button(i,852,334+i*63,362,50,t(R.ACTIONS[i]+"_btn"))

func _rail():
	var s=chamber.state
	var jobs=s.phase in [0,3]
	var commands=["direct","sys","loop"] if s.phase==1 else ["run","readypr","waitpr"]
	var center=Vector2(411,255)
	for i in 3:
		var p=Vector2(145+266*i,454)
		var proc=s.pcb[i]
		var tint=MINT if proc.state=="RUN" else (PINK if proc.state=="WAIT" else CYAN)
		var feed=[center,Vector2(p.x,center.y),p]
		if i==1:feed.remove_at(1)
		draw_polyline(PackedVector2Array(feed),NAVY,18,true)
		draw_polyline(PackedVector2Array(feed),tint,3,true)
		for j in feed.size()-1:
			var spark=feed[j].lerp(feed[j+1],fposmod(age*.9,1.))
			glow(spark,30,tint,.6)
			draw_circle(spark,4,tint)
		var edge=interact(i,Rect2(p.x-90,p.y-87,180,174)) if jobs else tint
		rotor(p,71,edge)
		bot(i,p-Vector2(0,7),1.03,proc.state!="WAIT")
		code(p.x,p.y+47,"P"+str(i),22,HUES[i])
		box(p.x-101,p.y+88,202,47,DARK,tint)
		code(p.x,p.y+112,proc.state+"  /  "+str(proc.burst)+"t",22,tint)
	rotor(center,99,GOLD)
	code(411,232,"CPU",29,GOLD)
	code(411,273,s.privilege,21,PAPER)
	code(411,300,"03:17",17,DIM)
	code(1032,166,"NEXUS   /   0%d   —   07"%(s.phase+1),19,CYAN)
	for j in 7:
		draw_rect(Rect2(850+j*53,195,48,4),GOLD if j<=s.phase else LINE)
	txt(1032,245,t(["cpu","lock","io","next"][s.phase]),21,PAPER,381)
	txt(1032,284,t("eligible" if jobs else ("protected" if s.phase==1 else "pending")),19,DIM,375)
	for i in 3:
		var label="P%d     /    %d t"%[i,s.pcb[i].burst] if jobs else t(commands[i])
		button(i,852,329+i*77,362,58,label)
	txt(1032,567,t("burst" if jobs else "single"),18,DIM,365)

func _results():
	var s=chamber.state
	var hub=Vector2(263,382)
	var impact=1. if reduced else smoothstep(0.,.71,timer)
	for i in 5:
		var d=Vector2.from_angle(i*TAU/5+age*.24)
		draw_line(hub,hub+d*175,LINE,4,true)
		bot(i,hub+d*175*impact,.83)
	rotor(hub,110,MINT)
	if not reduced and timer<.85:draw_arc(hub,110+impact*160,0,TAU,100,Color(MINT,1.-impact),4)
	draw_polyline(PackedVector2Array([hub+Vector2(-40,-7),hub+Vector2(-12,21),hub+Vector2(41,-32)]),MINT,10,true)
	code(hub.x,hub.y+57,"RESTORED",17,MINT)
	box(522,150,718,430,DARK,MINT,17)
	code(881,185,"03:17   /   NEXUS    •    0%d"%(mission+1),18,CYAN)
	txt(881,236,t("result"),34,MINT,683)
	var result_key=s.report
	if mission==6:result_key=["released_cache","recover","lost"][s.method]
	txt(881,291,t(result_key),23,PAPER,666)
	draw_line(Vector2(556,330),Vector2(1206,330),LINE,2)
	match mission:
		1:
			for i in 4:
				txt(881,369+i*52,t("trade"+str(i)),20,PAPER,656)
		2,3:
			txt(881,373,t("order"),21,DIM)
			code(881,419,pids(s.order),30,GOLD,635)
			code(881,472,"AVAILABLE   [ "+serial(s.ledger.available)+" ]",23,CYAN)
			txt(881,527,t("correction" if mission==2 else "proof"),21,PAPER,657)
		4:
			for i in 4:
				var job=R.ORDERS[i]
				code(605,369+i*52,"P%d + [%s]"%[job[0],serial(job[1])],18,CYAN,149)
				txt(950,369+i*52,t(s.order[i].to_lower()),19,GOLD if i>0 else MINT,495)
		5:
			code(881,378,"RELEASED   /   "+pids(s.trace),24,MINT)
			code(881,445,"DEADLOCK   /   "+", ".join(s.selection.map(func(i):return "P"+str(i))),24,PINK)
			txt(881,519,t("scanrule"),22,PAPER,641)
		6:
			txt(881,377,t(s.report),24,GOLD)
			code(881,424,"P%d   /   %d t    •    AVAILABLE [ %s ]"%[s.victim,s.cost,serial(s.ledger.available)],23,CYAN,655)
			code(881,472,"DEADLOCK   /   NONE",21,MINT)
			txt(881,521,t("saved" if s.method!=2 else "termall"),21,PAPER,655)
		7:
			code(881,379,"SJF     P1 > SYSCALL > WAIT     IRQ > P2",22,CYAN,661)
			code(881,427,"SAFE   /   "+pids(s.order),23,MINT,661)
			code(881,472,"DEADLOCK   /   P0, P1, P2      CHECKPOINT   /   P2",20,GOLD,662)
			txt(881,527,t("signal"),22,PAPER,655)
	draw_rect(Rect2(0,620,1280,100),DARK)
	draw_line(Vector2(0,620),Vector2(1280,620),LINE,2)
	button(RETRY,44,644,151,50,t("retry"),"R")
	code(634,670,"KERNEL   /   0%d    •    08"%(mission+1),19,MINT)
	button(NEXT,982,641,254,56,t("done"),"ENTER")

# The scratch ledger is destroyed whenever the player leaves the preview.
# It cannot commit a transaction or change the selected deadlocked set.
func _can_try()->bool:
	return not chamber.state.done and (mission in [4,5] or (mission==7 and chamber.state.phase==4))

func _preview():
	if trial:
		trial.clear()
	else:
		var data=chamber.state.ledger
		var invalid=false
		if mission!=5:
			var job=chamber.job()
			var response=R.request(data,job[0],job[1])
			invalid=not response.has("trial")
			if not invalid:data=response.trial
		trial={"ledger":data.duplicate(true),"start":data.duplicate(true),"order":[],"invalid":invalid,"msg":"denied" if invalid else "trial_tip"}
	cursor=0
	sound.emit("tap")
	buttons.clear()

func _rehearse(i:int):
	if trial.invalid:return
	if i==BACK:
		if not trial.order.is_empty():
			trial.order.pop_back()
			trial.ledger=trial.start.duplicate(true)
			for j in trial.order:R.finish(trial.ledger,j)
		trial.msg="trial_tip"
		sound.emit("tap")
		return
	if i<0 or i>=5:return
	cursor=i
	if trial.order.has(i):
		trial.msg="finished"
		sound.emit("bad")
	elif R.finish(trial.ledger,i):
		trial.order.append(i)
		trial.msg="released"
		sound.emit("safe")
	else:
		trial.msg="hold" if mission==5 else "need"
		sound.emit("bad")

func _trial_panel():
	var data=trial.ledger
	code(1032,168,"WORK   /   PREVIEW",20,CYAN)
	txt(1032,210,t("trial_label"),22,GOLD,379)
	if mission!=5:
		var job=chamber.job()
		var need=chamber.state.ledger.need[job[0]]
		var pool=chamber.state.ledger.available
		code(1032,265,"P%d   + [ %s ]"%[job[0],serial(job[1])],22,GOLD)
		if trial.invalid:
			code(1032,346,"NEED       [ %s ]"%serial(need),22,MINT if R.fits(job[1],need) else PINK)
			code(1032,403,"AVAILABLE  [ %s ]"%serial(pool),22,MINT if R.fits(job[1],pool) else PINK)
		else:code(1032,308,"AVAIL   [ %s ] > [ %s ]"%[serial(pool),serial(trial.start.available)],18,CYAN,371)
	else:
		code(1032,277,"REQUEST <= WORK",24,GOLD)
	if not trial.invalid:
		txt(1032,362,t("order"),20,DIM,353)
		code(1032,400,pids(trial.order),21,MINT,376)
		var fits=false
		for i in 5:
			if trial.order.has(i):continue
			if R.fits(data.request[i] if mission==5 else data.need[i],data.available):fits=true
		if not fits:
			var complete=trial.order.size()==5
			txt(1032,464,t("trial_safe" if complete else "trial_blocked"),22,MINT if complete else PINK,379)
	txt(1032,544,t("end_trial"),20,PAPER,384)
