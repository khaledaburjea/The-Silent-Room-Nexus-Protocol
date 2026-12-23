extends Node2D
## Boot & Serve. Each instruction is entered through a physical relay on the
## motherboard. A packet or the power pulse travels only after a valid command.
signal completed(stats:Dictionary)
signal sound(id:String)
signal checkpoint(index:int)
signal pause_requested

const Machine=preload("res://boot/BootMachine.gd")
const Words=preload("res://boot/Lexicon.gd")
const SCENE=preload("res://boot/Backplane.png")
const PLATE=preload("res://boot/Switch.png")
const BOT=preload("res://boot/Relay.png")
const AR=preload("res://art/Arabic.ttf")
const TECH=preload("res://art/Tech.ttf")
const MONO=preload("res://art/Mono.ttf")
const INK=Color("040d21")
const DEEP=Color("081831")
const ICE=Color("61ceff")
const WHITE=Color("effbff")
const SOFT=Color("b7cfea")
const MINT=Color("59f9dc")
const AMBER=Color("ffbf55")
const PINK=Color("ff5685")
const VIOLET=Color("be98ff")
const PALETTE=[ICE,VIOLET,MINT,AMBER,PINK,Color("#7cc8ff"),MINT]
const ORIGIN=Vector2(640,334)
const POS=[Vector2(202,194),Vector2(202,342),Vector2(202,490),Vector2(1078,194),Vector2(1078,342),Vector2(1078,490),Vector2(640,490)]
const ICONS={
 "firmware":"ROM", "hardware":"POST","loader":"BOOT","kernel":"CORE","init":"PID 1","services":"DAEMON","session":"LOGIN",
 "proc":"TASK","file":"VFS","dev":"DRIVER","info":"INFO","comm":"IPC","protect":"ACL",
 "call":"TRAP","return":"RET","drive":"I/O","access":"ACL","direct":"MMIO","reject":"EACCES",
 "save":"SAVE","timer":"IRQ 0","device":"IRQ 6","ack":"ACK","dispatch":"SCHED","resume":"IRET"
}
const FOOT=[Vector2(135,670),Vector2(340,670),Vector2(545,670)]
const COLORFUL={"USER":AMBER,"ROM":VIOLET,"KERNEL":MINT}
var lang:String="en"
var mode:String="story"
var mission:int=0
var checkpoint_sent:=-1
var reduced:bool=false
var evidence:Dictionary={}
var board=Machine.new()
var stats={"mistakes":0,"hints":0,"resets":0,"steps":0,"seconds":0,"services":0}
var age:=0.
var clock:=0.
var elapsed:=0.
var anim:=1.
var feedback:=""
var lifetime:=0.
var current_color:=MINT
var chosen:=-1
var accepted:=false
var hint:=0
var used:=0
var focus:=-1
var done_age:=-1.
var mistakes:=0
var tick_time:=0.
var demo_time:=0.
var sent:=false
var tracking:=false
var drag_point:=ORIGIN
var trace:=[]
var answer_key:=""
var glow:Texture2D

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var source=Gradient.new()
	source.offsets=PackedFloat32Array([0.,.3,1.])
	source.colors=PackedColorArray([Color.WHITE,Color(1.,1.,1.,.4),Color(1.,1.,1.,0.)])
	var g=GradientTexture2D.new()
	g.gradient=source
	g.width=96
	g.height=96
	g.fill=GradientTexture2D.FILL_RADIAL
	g.fill_from=Vector2(.5,.5)
	g.fill_to=Vector2(1.,.5)
	glow=g
	_begin()

func _begin():
	mission=clampi(mission,0,4)
	board.setup(mission)
	if mode=="instructor":
		# Rehearse on a separate machine so instructor hints cannot advance play.
		var proof=Machine.new()
		proof.setup(mission)
		var path=PackedStringArray()
		for stage in 64:
			if proof.s.phase=="done":break
			if proof.s.phase=="running":
				proof.tick()
				continue
			var op=proof.suggested()
			path.append(str(proof.actions().find(op)+1))
			proof.apply(op)
		answer_key=" ".join(path)
	age=0.
	anim=1.
	feedback=""
	lifetime=0.
	chosen=-1
	hint=0
	focus=-1
	done_age=-1.
	tick_time=0.
	demo_time=0.
	tracking=false
	if mode=="story" and checkpoint_sent!=mission:
		checkpoint_sent=mission
		checkpoint.emit(mission)
	sound.emit("boot" if mission==0 else "ping")
	queue_redraw()

func _say(key:String,tint:Color,seconds:=2.25):
	feedback=key
	current_color=tint
	lifetime=seconds

func _process(delta):
	if sent: return
	var dt=minf(delta,.15)
	if not reduced: clock+=dt
	age+=dt
	anim+=dt
	lifetime-=dt
	if done_age>=0.:
		done_age+=dt
	else:
		elapsed+=dt
		if board.s.phase=="running":
			tick_time+=dt
			if tick_time>=.37:
				tick_time=0.
				board.tick()
				if board.s.phase=="save":
					sound.emit("irq")
					_say("notice_irq",AMBER)
				else: sound.emit("tap")
	queue_redraw()

func demo_tick(dt:float):
	if sent: return
	demo_time+=minf(dt,.15)
	if done_age>=0.:
		if done_age>3.25: _continue()
	elif age>1.1 and demo_time>.99 and board.s.phase!="running":
		demo_time=0.
		_perform(board.actions().find(board.suggested()))

func _continue():
	if done_age<.6 or sent: return
	stats.steps+=board.s.steps
	stats.services+=board.s.services
	trace.append(board.s.log.duplicate())
	if mission<4 and mode=="story":
		mission+=1
		mistakes=0
		used=0
		_begin()
	else:
		stats.seconds=roundi(elapsed)
		stats.trace=trace
		sent=true
		completed.emit(stats.duplicate(true))

func _hint():
	if mode=="challenge" and used>=2:
		_say("retry",AMBER)
		return
	hint=mini(4,hint+1)
	used+=1
	stats.hints+=1
	sound.emit("ping")
	_say("help",AMBER,5.0)

func _perform(i:int):
	if i<0 or i>=board.actions().size() or done_age>=0. or anim<.26 or board.s.phase=="running": return
	var a:String=board.actions()[i]
	var prev=board.s.bank
	var why=board.apply(a)
	accepted=why.is_empty()
	anim=0.
	chosen=i
	focus=-1
	if not accepted:
		stats.mistakes+=1
		mistakes+=1
		sound.emit("bad")
		_say(why,PINK,3.25)
		return
	hint=0
	if board.s.phase=="done":
		done_age=0.
		sound.emit("solve")
		_say("complete",MINT)
		return
	sound.emit("gate" if prev=="gate" else "switch" if a=="dispatch" else "ok")
	_say("name_"+a if prev=="calls" else a,MINT,1.55)

func _toolbar(idx:int):
	if done_age>=0. and idx==0:return
	match idx:
		0:
			if board.s.phase!="running": _hint()
		1:
			if board.undo():
				done_age=-1.
				hint=0
				chosen=-1
				tick_time=0.
				sound.emit("tap")
				_say("back",ICE)
			else: _say("nothing",AMBER)
		2:
			stats.resets+=1
			_begin()

func _relay_at(p:Vector2)->int:
	for i in board.actions().size():
		if Rect2(POS[i]-Vector2(159,63),Vector2(318,126)).has_point(p): return i
	return -1

func _input(e):
	if sent or not is_visible_in_tree() or mode=="showcase": return
	if e is InputEventMouseMotion:
		drag_point=make_canvas_position_local(e.position)
		focus=_relay_at(drag_point)
		if tracking and e.button_mask==0: tracking=false
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		var p=make_canvas_position_local(e.position)
		if not e.pressed:
			if tracking:
				tracking=false
				_perform(_relay_at(p))
			return
		if Rect2(604,7,72,55).has_point(p):
			get_viewport().set_input_as_handled()
			tracking=false
			pause_requested.emit()
			return
		for i in FOOT.size():
			if Rect2(FOOT[i]-Vector2(98,29),Vector2(196,58)).has_point(p):
				_toolbar(i)
				return
		if done_age>=0.:
			if Rect2(480,495,320,81).has_point(p): _continue()
			return
		if board.s.bank=="calls" and (p.distance_to(ORIGIN)<95 or Rect2(426,129,427,94).has_point(p)):
			tracking=true
			drag_point=p
			sound.emit("tap")
			return
		_perform(_relay_at(p))
	elif e is InputEventKey and e.pressed and not e.echo:
		var k=e.physical_keycode if e.physical_keycode else e.keycode
		var activate=k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_E]
		if k in [KEY_H,KEY_Z,KEY_R]:
			_toolbar([KEY_H,KEY_Z,KEY_R].find(k))
		elif done_age>=0.:
			if activate:
				get_viewport().set_input_as_handled()
				_continue()
		elif k>=KEY_1 and k<=KEY_7:
			_perform(k-KEY_1)
		elif activate:
			if focus<0: focus=0
			else: _perform(focus)
		elif k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_W,KEY_A,KEY_S,KEY_D]:
			var n=board.actions().size()
			if focus<0: focus=0
			elif k in [KEY_UP,KEY_W]: focus=posmod(focus-1,n)
			elif k in [KEY_DOWN,KEY_S]: focus=posmod(focus+1,n)
			elif focus==6: focus=5 if k in [KEY_RIGHT,KEY_D] else 2
			else: focus=(focus+3)%6
			sound.emit("tap")

# Text sizing and alignment keep RTL and Latin labels inside the same dies.
func t(code:String)->String:
	var line=Words.TEXT.get(code,[code,code])
	return line[1 if lang=="ar" else 0]

func _write(text:String,p:Vector2,size:int,c:Color=WHITE,limit:=500,anchor=0,f:Font=null):
	if f==null: f=AR if lang=="ar" else TECH
	while size>12 and f.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>limit: size-=1
	var w=f.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var origin=p+Vector2(-w*.5*(1-anchor),(f.get_ascent(size)-f.get_descent(size))*.5)
	draw_string(f,origin.round(),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c,3,TextServer.DIRECTION_RTL if f==AR else TextServer.DIRECTION_LTR)

func _mono(text:String,p:Vector2,size:int=18,c:Color=ICE,limit:=400,anchor=0):
	_write(text,p,size,c,limit,anchor,MONO)

func _box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func _halo(p:Vector2,width:float,height:float,col:Color,alpha:=.6):
	var d=Vector2(width,height)
	draw_texture_rect(glow,Rect2(p-d,d*2),false,Color(col,alpha))

func _panel(mid:Vector2,w:float,h:float,fill:Color,edge:Color,k:float=9.):
	var x=w*.5
	var y=h*.5
	var path=PackedVector2Array()
	for v in [Vector2(-x+k,-y),Vector2(x-k,-y),Vector2(x,-y+k),Vector2(x,y-k),Vector2(x-k,y),Vector2(-x+k,y),Vector2(-x,y-k),Vector2(-x,-y+k),Vector2(-x+k,-y)]:
		path.append(mid+v)
	draw_colored_polygon(path,fill)
	draw_polyline(path,edge,1.4,true)

func _network():
	draw_texture_rect(SCENE,Rect2(0,0,1280,720),false)
	for i in 76:
		var x=fmod(i*153.991,1280)
		var y=fposmod(i*135.2-clock*(14.+(i%11)),451)+110.
		var c=PALETTE[i%6]
		_box(x,y,2,2+i%3,Color(c,.35))
	for i in board.actions().size():
		var u:Vector2=POS[i]
		var left=1. if i<3 else -1.
		var d=u.y-ORIGIN.y
		var path=PackedVector2Array([ORIGIN,Vector2(740 if left<0 else 540,334),Vector2(u.x+left*207,u.y),u]) if i<6 else PackedVector2Array([ORIGIN,POS[6]])
		var on=board.actions()[i] in board.s.lit
		var c=AMBER if focus==i or _target()==i else MINT if on else ICE
		draw_polyline(path,Color(INK,.8),8.,true)
		draw_polyline(path,Color(c,.94 if on or focus==i else .45),2.,true)
		if not reduced:
			for j in 2 if on else 1:
				var f=fmod(clock*(1.38 if on else .54)+float(j)*.5+i*.21,1.)*(path.size()-1)
				var pos=path[int(f)].lerp(path[int(f)+1],fmod(f,1.0))
				_halo(pos,17.,14.,c)
				_box(pos.x-3,pos.y-2,6,4,WHITE)
	_halo(Vector2(640,349),238,195,ICE,.14)
	for j in range(3):
		var arc=PackedVector2Array()
		for step in 32:
			var theta=clock*1.3+TAU*j/3.+step*.043
			arc.append(Vector2(640+154*cos(theta),394+42*sin(theta)))
		draw_polyline(arc,Color(ICE,.72),3,true)
	for i in 22:
		var q=fmod(clock*1.31+i*.517,1.)
		_box(515+fmod(i*48.9,224),393-q*150,2,4+(i%4),Color(ICE,.52*(1.-q)))

func _drone():
	var p=ORIGIN+Vector2(0,-15+5*sin(clock*3.2))
	var c=COLORFUL[board.s.mode]
	var blink=not reduced and (fmod(clock,3.31)<.12 and clock>.25)
	for x in [-24,24]:
		_halo(p+Vector2(x,68),19,21,ICE,.55)
		_box(p.x+x-2,p.y+63,5,10+sin(clock*10.)*4,WHITE)
	draw_texture_rect(BOT,Rect2(p-Vector2(86,78),Vector2(172,156)),false)
	for sign_ in [-1,1]:
		var eye=p+Vector2(sign_*17,-16)
		var angry=anim<.48 and not accepted
		c=PINK if angry else MINT
		_halo(eye,25,26,c,.54)
		var h=3. if blink else 15.
		_panel(eye,10,h,c,c,1.)
		_box(eye.x-4,eye.y-h*.5,4,3,WHITE)
	if tracking:
		draw_dashed_line(p,drag_point,AMBER,2.,10.)
		_packet(drag_point,AMBER)
	if chosen>=0 and anim<.64:
		var f=sin(PI*anim/.64)
		var finish:Vector2=POS[chosen]
		var tint=MINT if accepted else PINK
		if not reduced:
			var q=p.lerp(finish,1.-pow(1.-f,1.6))-Vector2(0,sin(TAU*anim/.64)*56)
			draw_line(p,q,Color(tint,.6),2,true)
			_packet(q,tint)
		_halo(finish,199,93,tint,.22*f)

func _packet(p:Vector2,c:Color):
	_halo(p,55,53,c,.86)
	_panel(p,40,33,c,WHITE,5)
	draw_polyline(PackedVector2Array([p+Vector2(-15,-9),p+Vector2(0,2),p+Vector2(15,-9)]),INK,3,true)

func _target()->int:
	return board.actions().find(board.suggested()) if mode=="instructor" or hint>=4 else -1

func _icon(p:Vector2,code:String,c:Color):
	# Silhouettes representing each group of hardware.
	var lines=[]
	if code in ["access","protect","reject","direct"]:
		lines=[[-10,-3,-10,-11,-6,-16,6,-16,10,-11,10,-3],[-15,-3,15,-3,15,15,-15,15,-15,-3],[0,2,0,10]]
	elif code in ["session","device","dev","drive"]:
		lines=[[-17,10,-17,-13,17,-13,17,10,-17,10],[0,10,0,16],[-9,16,9,16],[-11,4,-5,4,1,-5,7,4,12,4]]
	elif code in ["info","timer","init"]:
		draw_arc(p,16,0,TAU,32,c,3,true)
		lines=[[0,-11,0,0,9,5]]
	elif code in ["file","loader","save"]:
		lines=[[-16,13,-16,-14,-3,-14,2,-8,16,-8,16,13,-16,13],[-16,-3,16,-3]]
	elif code in ["call","return","resume","dispatch","ack"]:
		var o=-1 if code in ["return","resume"] else 1
		lines=[[-15*o,0,16*o,0],[6*o,-10,16*o,0,6*o,10],[-15*o,-14,-15*o,14]]
	elif code in ["comm","proc","services"]:
		lines=[[0,-7,0,1,-12,1,-12,10],[0,1,12,1,12,10]]
		for v in [Vector2(0,-10),Vector2(-12,11),Vector2(12,11)]:
			draw_circle(p+v,5,c,true,-1,true)
	else:
		lines=[[-11,-11,11,-11,11,11,-11,11,-11,-11]]
		_box(p.x-5,p.y-5,10,10,c)
		for i in [-6,0,6]:
			for u in [-1,1]:
				lines.append([i,11*u,i,16*u])
				lines.append([11*u,i,16*u,i])
	for points in lines:
		var line=PackedVector2Array()
		for i in range(0,points.size(),2):
			line.append(p+Vector2(points[i],points[i+1]))
		draw_polyline(line,c,3,true)

func _module(i:int):
	var p:Vector2=POS[i]
	var action=board.actions()[i]
	var pulse=chosen==i and anim<.54
	var on=action in board.s.lit
	var focus_on=(focus==i or _target()==i)
	var tint=AMBER if focus_on else MINT if on else PALETTE[i]
	if pulse: tint=MINT if accepted else PINK
	if pulse and not reduced:
		p.y+=3.*sin(anim*6.)
		if not accepted:p.x+=5.*sin(anim*58)*(1.-anim/.54)
	if focus_on or pulse:
		_halo(p,221,98,tint,.28)
		_panel(p,316,119,INK,tint,15.)
	draw_texture_rect(PLATE,Rect2(p-Vector2(160,60),Vector2(320,136)),false)
	var rtl=1 if lang=="en" else -1
	var die=p-Vector2(107*rtl,0)
	_panel(die,49,51,Color(tint,.11),Color(tint,.72),7)
	_icon(die,action,tint)
	_panel(p+Vector2(113*rtl,-16),29,28,tint,tint,5.)
	_mono(str(i+1),p+Vector2(113*rtl,-16),19,INK)
	_mono(ICONS[action],p+Vector2(7*rtl,-17),16,tint,155)
	_write(t(action),p+Vector2(17*rtl,14),22,WHITE,181)
	_box(p.x-39,p.y+49,78,5,Color(tint,.93 if on or focus_on else .29))
	if _target()==i:
		var marker=p-Vector2(0,55+4*sin(clock*4.))
		draw_colored_polygon(PackedVector2Array([marker+Vector2(-12,-8),marker+Vector2(12,-8),marker+Vector2(0,5)]),AMBER)
	if on:
		draw_polyline(PackedVector2Array([p+Vector2(103*rtl,12),p+Vector2(110*rtl,19),p+Vector2(124*rtl,5)]),tint,3,true)

func _task():
	var s=board.s
	var phase=s.phase
	var action=board.suggested()
	var tag=""
	var detail=""
	var footer=s.mode+" MODE"
	if phase=="done":
		tag="100%   /   PASS"
		detail=t("complete")
	elif phase=="route":
		var op=board.request()[0]
		tag=op+"( )"
		detail=t("task_"+op)
		footer="SYS CALL    /    %02d"%(s.route+1)
	elif phase=="running":
		tag="PID %d   /   PC %d"%[s.active,s.pc]
		detail=t("running")
		footer="SLICE   "+str(s.ticks)
	elif phase=="boot":
		tag="PWR    /    %02d → %02d"%[s.steps,s.steps+1]
		detail=t("dir_"+action)
	elif s.bank=="gate":
		tag="PID %d   /   FANCTL"%s.active
		detail=t("dir_"+action)
	else:
		tag=("IRQ 6    FAN SENSOR" if s.irq=="device" else "IRQ 0    TIMER")
		detail=t("dir_"+action)
	var c=AMBER if s.bank=="irq" else ICE
	_panel(Vector2(640,163),402,92,Color("03112df8"),c,15.)
	_mono(tag,Vector2(640,145),21,c)
	_write(detail,Vector2(640,181),23,WHITE,369)
	_panel(Vector2(640,409),218,36,INK,COLORFUL[s.mode],8)
	_mono(footer,Vector2(640,409),20,COLORFUL[s.mode])
	if s.bank!="boot":
		var top=""
		var txt=""
		match s.bank:
			"irq":
				top="CPU    PID %02d   PC %03d   R0 %02d"%[s.active,s.pc,s.register]
				txt="RAM    PID %02d   PC %03d   R0 %02d"%[s.return_to,s.contexts[s.return_to][0],s.contexts[s.return_to][1]] if s.prologue else "IRQ    "+("PENDING" if s.pending else "CLEARED")
			"gate":
				top="ACCESS     "+(s.access.to_upper() if s.access else "UNKNOWN")
				txt="FAN      "+("ONLINE" if s.fan else "STANDBY")
			"calls":
				top="APP      /      "+("ENV MONITOR" if s.active==31 else "TOWER SERVICE")
				txt="ROUTED   /   %02d"%s.route
		_panel(Vector2(640,496),373,77,Color("05132aec"),Color("245479"))
		_mono(top,Vector2(640,481),18,SOFT)
		_mono(txt,Vector2(640,511),18,AMBER if s.pending else MINT)

func _feedback()->String:
	if done_age>=0.:
		return t("summary"+str(mission))
	if mode=="instructor" and board.suggested()!="" and not (lifetime>0. and current_color==PINK):
		return t("target")+"   /   "+t(board.suggested())+"     ·     "+t("why"+str(mission))
	if feedback=="help" and lifetime>0 and not board.suggested().is_empty():
		var options=[t("hint_"+board.s.bank),t("explain_"+board.s.bank),t("dir_"+board.suggested()) if board.s.bank!="calls" else t("name_"+board.suggested()),t("guide")+"   /   "+t(board.suggested())]
		return str(hint)+" / 4    "+options[clampi(hint-1,0,3)]
	if lifetime>0.:
		if current_color==MINT and feedback not in ["complete","back"]: return t("receipt" if feedback.begins_with("name_") else "event")+"   /   "+t(feedback)
		return t(feedback)
	return t("notice_"+board.s.bank)

func _hud():
	_box(0,0,1280,100,Color("030917f0"))
	_box(0,99,1280,2,Color("1a3b5f"))
	for j in range(3):
		draw_line(Vector2(44+j*9,37),Vector2(51+j*9,21),MINT,5,true)
	_mono("00   /   BOOT & SERVE     %02d / 05"%(mission+1),Vector2(86,29),18,SOFT,390,1)
	_write(t("boot"+str(mission)),Vector2(42,71),33,WHITE,491,1)
	_write(t("goal"+str(mission)),Vector2(1237,34),23,WHITE,526,-1)
	for i in board.total():
		var span=366./board.total()
		_box(870+span*i,69,span-4,6,MINT if i<board.s.steps else Color("294261"))
	_mono("%02d / %02d"%[board.s.steps,board.total()],Vector2(808,71),18,MINT)
	if mode!="showcase":
		_panel(Vector2(640,34),54,40,DEEP,Color("295578"),6.)
		for x in [632,644]: _box(x,26,5,15,WHITE)
	_box(0,563,1280,157,Color("040b1cf5"))
	_box(0,563,1280,2,Color("1d4560"))
	var tinted=SOFT if done_age>=0. else PINK if lifetime>0. and current_color==PINK else AMBER if mode=="instructor" else current_color if lifetime>0. else SOFT
	_write(_feedback(),Vector2(640,599),23,tinted,1180)
	_box(40,630,1200,1,Color("173451"))
	if mode=="showcase":
		_mono("TRACE    /    "+"    ".join(board.s.log).to_upper(),Vector2(640,670),20,MINT,1180)
		return
	for i in FOOT.size():
		if done_age>=0. and i==0:continue
		var v=FOOT[i]
		var has_hover=Rect2(v-Vector2(98,26),Vector2(196,52)).has_point(get_local_mouse_position())
		_panel(v,188,46,DEEP,ICE if has_hover else Color("275375"),7.)
		_mono(["H","Z","R"][i],v-Vector2(65,0),22,ICE)
		var note=t(["hint","undo","reset"][i])
		if i==0 and mode=="challenge":note+="   %d/2"%(2-used)
		_write(note,v+Vector2(12,1),20,SOFT,126)
	if mode=="instructor":
		_write(t("answer"),Vector2(790,670),19,AMBER,185)
		_mono(answer_key,Vector2(1062,670),20,WHITE,348)
		return
	if done_age>=0.:
		_write(t("result"),Vector2(880,670),19,SOFT,210)
		_mono("USER MODE",Vector2(1105,670),21,MINT)
		return
	_mono("W A S D",Vector2(786,670),19,ICE)
	_write(t("keys"),Vector2(914,670),19,SOFT,151)
	_mono("E",Vector2(1075,670),22,ICE)
	_write(t("xfer"),Vector2(1172,670),19,SOFT,126)

# A playback of the actual accepted relay sequence, not a second solution table.
# The same scales are shared across all five missions, including the 14-step run.
func _result():
	var blend=1. if reduced else smoothstep(.04,.38,done_age)
	_box(0,100,1280,463,Color(INK,blend*.68))
	if blend<=.01:return
	var y=334.+(1.-blend)*34.
	var p=Vector2(640,y)
	_panel(p,1042,405,Color("04122bf6"),MINT,18)
	_box(337,y-195,606,3,MINT)
	_mono("0%d   /   05       +       %02d   /   %02d"%[mission+1,board.s.steps,board.total()],p+Vector2(0,-168),17,MINT)
	_write(t("complete"),p+Vector2(0,-122),35,WHITE,899)
	_write(t("recap"+str(mission)),p+Vector2(0,-79),22,ICE,949)
	var n=board.s.log.size()
	var spacing=minf(115.,932./n)
	for i in n:
		var at=p+Vector2((i-(n-1)*.5)*spacing,-20.)
		var lit=reduced or done_age>.12+i*.1
		if i>0:draw_line(at-Vector2(spacing-25,0),at-Vector2(25,0),MINT if lit else SOFT,2.)
		if lit:_halo(at,59,45,MINT,.26)
		_panel(at,spacing*.88,41,DEEP,MINT if lit else Color("274263"),6.)
		_mono(ICONS[board.s.log[i]],at,18,MINT if lit else SOFT,int(spacing*.78))
	_write(t("why"+str(mission)),p+Vector2(0,34),22,WHITE,922)
	for i in 4:
		var label=["steps","mistakes","hints","seconds"][i]
		var number=[board.s.steps,mistakes,used,roundi(age-done_age)][i]
		var c=AMBER if number and i in [1,2] else SOFT
		var at=p+Vector2((i-1.5)*211,92)
		_mono(str(number),at+Vector2(-55,0),25,c)
		_write(t(label),at+Vector2(31,0),19,c,119)
	if mode!="showcase":
		var at=Vector2(640,525)
		var ready=done_age>.6
		var hot=Rect2(480,495,320,81).has_point(get_local_mouse_position())
		var tint=(WHITE if hot else MINT) if ready else SOFT
		_panel(at,308,57,tint,tint,9)
		_write(t("next"),at+Vector2(-33,0),23,INK,192)
		_mono("ENTER",at+Vector2(87,0),18,INK)

func _draw():
	_network()
	for i in board.actions().size(): _module(i)
	_task()
	_drone()
	_hud()
	if done_age>=0.:
		_result()
