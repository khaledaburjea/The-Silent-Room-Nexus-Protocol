extends Node2D
## A single, scalable 1280 x 720 instrument plane, shared by mouse, touch and keys.
const A=preload("res://core/Atlas.gd")
const AR=preload("res://art/Arabic.ttf")
const TECH=preload("res://art/Tech.ttf")
const MONO=preload("res://art/Mono.ttf")
const AQUA=Color("59f9dc")
const BLUE=Color("61ceff")
const GOLD=Color("ffbf55")
const HOT=Color("ff5685")
const WHITE=Color("effbff")
const GREY=Color("b4cce2")
const NIGHT=Color("060d20")
const LINE=Color("2c4567")
const GLASS=Color("070e20ec")
const MID=Vector2(640,360)
const BOUNDS=Rect2(0,0,1280,720)
var archive=preload("res://ui/Archive.gd").new()
var game
var matte=ShaderMaterial.new()
var pointer=Vector2(-1,-1)
var keyboard=false
var focus=""
var zones={}
var rtl=false
var theme=AQUA
var flyouts=[]
var default_id=""

func _ready():
	matte.shader=preload("res://ui/Veil.gdshader")
	var shadow=Node2D.new()
	shadow.material=matte
	shadow.z_index=-1
	shadow.draw.connect(func(): shadow.draw_rect(BOUNDS,Color.WHITE))
	add_child(shadow)
	shadow.queue_redraw()
	z_index=20

func clear():
	zones.clear()
	focus=""
	keyboard=false
	default_id=""

func selected():
	if focus in zones:return focus
	if default_id in zones:return default_id
	return "" if zones.is_empty() else zones.keys()[0]

func navigate(direction):
	if zones.is_empty():return
	keyboard=true
	var keys=zones.keys()
	focus=keys[posmod(keys.find(selected())+direction,keys.size())]
	game.score.cue("tap")

func hit(p):
	var keys=zones.keys()
	keys.reverse()
	for k in keys:
		if zones[k].has_point(p):return k
	return ""

func box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func panel(r:Rect2,c:Color=GLASS,edge:Color=LINE,radius:float=10.):
	var a=r.position
	var b=r.end
	var path=PackedVector2Array([a+Vector2(radius,0),Vector2(b.x,a.y),b-Vector2(0,radius),b-Vector2(radius,0),Vector2(a.x,b.y),a+Vector2(0,radius),a+Vector2(radius,0)])
	draw_colored_polygon(path,c)
	draw_polyline(path,edge,1.25,true)

func type(f:Font,s:String,x:float,y:float,px:int,c:Color,align=0,limit=1260.):
	var w=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if w>limit:
		px=maxi(11,floori(px*limit/w))
		w=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var p=Vector2(x-w*(align+1)*.5,y+(f.get_ascent(px)-f.get_descent(px))*.5)
	draw_string(f,p.round(),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c,3,TextServer.DIRECTION_RTL if f==AR else TextServer.DIRECTION_LTR)

func txt(s,x,y,size,c=WHITE,align=0,limit=1150.):
	var f=TECH
	for i in str(s).length():
		if str(s).unicode_at(i)>=1536 and str(s).unicode_at(i)<1792:
			f=AR
			break
	type(f,str(s),x,y,size,c,align,limit)

func mono(s,x,y,size=18,c=GREY,align=0):
	type(MONO,str(s),x,y,size,c,align)

func bars(x,y,col):
	for i in 3:
		draw_line(Vector2(x+9*i,y+8),Vector2(x+7+9*i,y-8),col,5.,true)

func btn(id,s,x,y,w,h,accent=AQUA,primary=false):
	var r=Rect2(x,y,w,h)
	zones[id]=r
	var hover=focus==id if keyboard else r.has_point(pointer)
	var col=accent.lerp(WHITE,.23 if hover else 0.)
	var c=Color("102745f7") if hover else Color("08152bf2")
	panel(r,col if primary else c,col if hover or primary else Color("3d5979"),minf(9.,h*.2))
	if hover:
		box(x+4,y+8,3,h-16,NIGHT if primary else col)
		box(x+9,y+h-3,w-18,2,WHITE)
	txt(s,x+w*.5,y+h*.5,mini(23,int(h*.53)),NIGHT if primary else col,0,w-17.)

func t(en,ar):
	return game.t(en,ar)

func pair(v):
	return game.tr2(v)

func header(label,slug="NEXUS   /   317"):
	box(0,0,1280,720,Color("050d20ed"))
	box(44,94,1192,1,LINE)
	bars(51,49,theme)
	txt(label,100,48,32,WHITE,-1,510)
	mono(slug,1060,48,17,theme,1)
	btn("back",t("Back","رجوع"),1090,25,144,47,WHITE)

func title():
	var has=not game.run.is_empty()
	var end=has and game.run.phase=="end"
	bars(68,90,GOLD)
	mono("N E X U S    /    P R O T O C O L",116,90,20,WHITE,-1)
	draw_set_transform_matrix(Transform2D(Vector2(1.,0.),Vector2(-.125,1.),Vector2(73,121)))
	for shift in [6,0]:
		var ink=Color("03091c") if shift else WHITE
		type(TECH,"THE",shift,41+shift,58,ink,-1)
		type(TECH,"SILENT",126+shift,36+shift,92,ink,-1)
		type(TECH,"ROOM",shift,126+shift,116,Color("05172d") if shift else AQUA,-1)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	box(66,316,55,3,GOLD)
	txt(t("Tower 17    /    03:17","الغرفة الصامتة    /    بروتوكول نِكسس"),139,316,23,WHITE,-1,438)
	var first="revisit" if end else ("continue" if has else "start")
	default_id=first
	var label=t("Return to the switches","العودة إلى المفاتيح") if end else (t("Continue","متابعة") if has else t("Begin story","ابدأ القصة"))
	btn(first,label,65,360,315,57,AQUA,true)
	if has:
		btn("start",t("New game","لعبة جديدة"),65,428,153,48,WHITE)
		btn("open/chapters",t("Chapters","الفصول"),227,428,153,48,WHITE)
	else:
		btn("quick",t("Classroom route","المسار الدراسي"),65,428,315,48,WHITE)
	btn("open/modes",t("Simulation lab","مختبر المحاكاة"),65,487,315,49,GOLD)
	btn("open/archive",t("Archive","الأرشيف"),65,547,153,47,WHITE)
	btn("open/options",t("Settings","الإعدادات"),227,547,153,47,WHITE)
	btn("lang",t("العربية","English"),1088,36,141,43,WHITE)
	btn("open/about",t("Credits","الفريق"),65,621,153,41,GREY)
	if not OS.has_feature("web"):btn("quit",t("Exit","خروج"),227,621,153,41,GREY)
	if game.memory_available():btn("memory",t("03:17    /    Lost reel","شريط مفقود    /    03:17"),955,582,272,52,GOLD)
	mono("OS QUEST   /   2087",1218,666,17,WHITE,1)
	box(1234,658,4,16,HOT)

func modes():
	header(t("Simulation lab","مختبر المحاكاة"),"DIRECT ACCESS    /    28")
	for i in 4:
		var y=127+113*i
		var col=A.ACCENTS[i]
		mono("0"+str(i+1),80,y+40,23,col)
		btn("mode/"+A.MODES[i],pair(A.MODE_NAMES[i]),121,y+8,254,61,col)
		txt(pair(A.MODE_TIPS[i]),t(409,1200),y+39,21,WHITE,t(-1,1),794)
		box(59,y+94,1160,1,LINE)
	btn("quick",t("Classroom route   /   19 missions","المسار الدراسي   /   ١٩ مهمة"),121,594,410,55,AQUA,true)
	txt(t("Short story with all four chapters. Replaces your story save.","قصة مختصرة تضمّ الفصول الأربعة وتحلّ محلّ ملف القصة."),t(563,1216),621,20,GREY,t(-1,1),652)

func cases():
	var m=A.MODES.find(game.mode)
	header(pair(A.MODE_NAMES[m]),"LAB    /    "+game.mode.to_upper())
	for i in 4:btn("tab/"+str(i),"0"+str(i)+"    "+A.SUBJECTS[i],48+i*300,118,284,54,A.ACCENTS[i],game.selection==i)
	var ch=game.selection
	var accent=A.ACCENTS[ch]
	mono("CH   /   0"+str(ch),65,220,21,accent,-1)
	txt(pair(A.TITLES[ch]),65,265,37,WHITE,-1,486)
	txt(pair(A.HELP[ch]),65,325,21,GREY,-1,494)
	for i in A.MISSIONS[ch].size():
		var y=196+i*50
		var key="%s/%s/%s"%[game.mode,ch,i]
		mono("%02d"%(i+1),626,y+21,20,accent)
		btn("case/"+str(i),pair(A.MISSIONS[ch][i]),668,y,511,43,WHITE)
		if game.profile.records.has(key):mono("+" if game.profile.records[key] else "S",1210,y+21,21,AQUA)
	btn("open/archive",t("Concepts & archive","المفاهيم والأرشيف"),65,476,300,51,accent)
	txt(t("H   Hint       Z   Undo       R   Reset","تلميح    /    تراجع    /    إعادة"),65,566,21,GREY,-1)
	if game.mode=="showcase":txt(t("AUTOMATIC PLAYBACK","تشغيل آلي"),65,614,21,GOLD,-1)

func chapters():
	header(t("Chapters","الفصول"))
	for i in 4:
		var y=133+i*127
		var active=i<=game.profile.chapter_open
		var tint=A.ACCENTS[i] if active else LINE
		mono("0%d"%i,104,y+40,43,tint)
		box(152,y+10,3,61,tint)
		txt(pair(A.TITLES[i]),187,y+39,33,WHITE,-1,455)
		mono(A.SUBJECTS[i],863,y+40,24,tint,1)
		if active:btn("chapter/"+str(i),t("Start here","ابدأ من هنا"),929,y+13,269,55,tint)
		else:txt(t("Locked","مغلق"),1064,y+40,24,GREY)

func options():
	header(t("Settings","الإعدادات"),"LOCAL   /   317")
	var page=game.page
	var tabs=[t("Sound","الصوت"),t("Display & play","العرض واللعب"),t("Movement","الحركة")]
	for i in 3:btn("page/"+str(i),tabs[i],111+i*358,118,341,48,AQUA,i==page)
	var keys=[["master","music","effects","ambience","dialogue"],["size","sensitivity","quality","motion","flashes","relaxed"],A.KEYS][page]
	var labels=[[["Master","الرئيسي"],["Music","الموسيقى"],["Effects","المؤثّرات"],["Ambience","صوت البيئة"],["Dialogue","الحوار"]],[["Subtitle size","حجم الترجمة"],["Look sensitivity","حساسية النظر"],["3D resolution","دقّة المشاهد"],["Reduce motion","تقليل الحركة"],["Reduce flashes","تقليل الوميض"],["Slower demos","إبطاء العروض"]],A.KEY_NAMES][page]
	for i in keys.size():
		var y=198+i*64
		var k=keys[i]
		var value=game.opts[k]
		box(120,y+55,1037,1,LINE)
		txt(pair(labels[i]),t(144,531),y+22,23,WHITE,t(-1,1),370)
		if page==2:
			btn("key/"+k,t("Press a key","اضغط مفتاحاً") if game.binding==k else game.key_name(k),682,y,370,46,AQUA,game.binding==k)
		elif value is bool:
			btn("set/"+k,t("On","نعم") if value else t("Off","لا"),682,y,370,46,AQUA,value)
		else:
			btn("set/"+k+"/-1","−",600,y,69,46,WHITE)
			btn("set/"+k+"/1","+",1064,y,69,46,WHITE)
			if k=="quality":txt(["68%","88%","100%"][value],868,y+22,24,AQUA)
			else:
				var maximum={"sensitivity":200,"size":32}.get(k,100)
				box(704,y+20,231,5,LINE)
				box(704,y+20,231.*value/maximum,5,AQUA)
				mono(str(value),995,y+22,24,AQUA)
	btn("lang",t("العربية","English"),122,607,230,49,WHITE)
	if page==2:btn("defaults",t("Reset keys","استعادة المفاتيح"),688,607,364,49,GOLD)
	else:txt(t("P   Pause      M   Mute      F11   Fullscreen","إيقاف مؤقت     /     كتم الصوت     /     ملء الشاشة"),900,632,20,GREY)

func pause_menu():
	box(0,0,1280,720,Color("03091cdd"))
	panel(Rect2(322,40,636,641),GLASS,LINE,16)
	mono("N E X U S    /    0%d"%game.zone,640,89,20,theme)
	txt(t("Paused","متوقّف مؤقتاً"),640,138,40,WHITE)
	btn("resume",t("Resume","متابعة"),405,186,470,53,theme,true)
	btn("open/archive",t("Evidence   /   Calls   /   Glossary","الأدلة   /   الاتصالات   /   المصطلحات"),405,252,470,48,WHITE)
	btn("open/options",t("Settings","الإعدادات"),405,311,470,48,WHITE)
	if game.mode=="story":
		btn("restart",t("Restart chapter","إعادة الفصل"),405,370,470,48,GOLD)
	else:btn("retry",t("Restart mission","إعادة المهمة"),405,370,470,48,GOLD)
	btn("leave",t("Main menu","القائمة الرئيسية"),405,429,470,48,GREY)
	if game.stage=="digital":
		txt(pair(A.HELP[game.zone]),640,533,21,WHITE,0,570)
		mono("H  HINT     /     R  RETRY     /     Z  UNDO",640,591,18,theme)
	else:
		txt(t("Drag to look. Click any marker to walk and interact.","اسحب للنظر. اختر أيّ علامة للسير والتفاعل."),640,531,21,WHITE,0,574)
		mono("%s %s %s %s   /   %s INTERACT   /   %s AUTO   /   TAB FILES"%[game.key_name("forward"),game.key_name("left"),game.key_name("back"),game.key_name("right"),game.key_name("interact"),game.key_name("guide")],640,590,18,theme)
	mono("ESC    /    P",640,645,15,GREY)

func confirmation():
	var title_=t("Replace story progress?","استبدال تقدّم القصة؟")
	var msg=t("Settings, records and unlocked chapters will remain.","ستبقى الإعدادات والسجلات والفصول المفتوحة.")
	match game.ask:
		"decision":title_=pair(A.ACTIONS[game.choice]);msg=pair(A.OUTCOMES[game.choice])
		"leave","quit":
			title_=t("Leave this session?","مغادرة الجلسة؟")
			msg=t("Continue will resume at your latest story checkpoint.","يمكنك المتابعة من آخر نقطة حفظ في القصة.")
		"restart":title_=t("Restart this chapter?","إعادة الفصل من البداية؟")
	box(0,0,1280,720,Color("040b1ecf"))
	panel(Rect2(167,184,946,351),GLASS,theme,18)
	mono("N E X U S    /    3 1 7",640,233,18,theme)
	txt(title_,640,296,37,WHITE)
	txt(msg,640,366,22,GREY,0,864)
	btn("back",t("Cancel","إلغاء"),321,434,301,54,WHITE)
	btn("yes",t("Confirm","تأكيد"),658,434,301,54,theme,true)

func explore():
	var room=game.room
	var ch=game.zone
	var finish=ch==3 and game.run.phase=="restored"
	var objective=game.goal()
	var active=game.walker.goal
	var close=game.walker.near()
	btn("pause","II",32,27,58,50,WHITE)
	btn("open/archive",t("Archive","الأرشيف"),102,27,143,50,WHITE)
	if game.evidence_ch()==0 and game.memory_available():btn("memory",t("Lost reel","شريط مفقود"),257,27,167,50,GOLD)
	if not finish:
		panel(Rect2(763,23,485,81),GLASS,theme)
		zones.guide=Rect2(763,23,485,81)
		mono("0%d    /    "%ch+A.SUBJECTS[ch].to_upper(),792,46,17,theme,-1)
		txt(game.name_for(active if active!="" else objective),792,78,23,WHITE,-1,362)
		txt(game.key_name("guide"),1203,64,22,theme)
	else:
		txt(t("Choose a physical switch","اختر مفتاحاً في الغرفة"),996,53,25,WHITE)
	var occupied=[]
	for id in room.targets:
		if id in A.CHOICES or (id=="exit" and (ch==3 or game.run.phase=="explore")):continue
		if finish and id=="terminal":continue
		var pos=room.targets[id]
		var behind=game.cam.is_position_behind(pos)
		var p:Vector2=game.cam.unproject_position(pos)
		if behind or not Rect2(3,104,1274,492).has_point(p):
			if id in ["echo","clue"] and not game.found(id):
				var left=game.cam.to_local(pos).x<0
				var title_="<   "+game.name_for(id) if left else game.name_for(id)+"   >"
				btn("walk/"+id,title_,23 if left else 1053,176 if id=="clue" else 236,204,42,GOLD if id=="echo" else BLUE)
			continue
		var main=id==objective
		var c=theme if main else (GOLD if id=="echo" else BLUE)
		var found=id in ["clue","echo"] and game.found(id)
		var lead=38+4*sin(game.now*2.3) if main and not game.opts.motion else 39.
		var a=Vector2(clampf(p.x,118,1162),maxf(p.y-lead-10,144))
		var r=Rect2(a-Vector2(105,21),Vector2(210,42))
		for other in occupied:
			if r.intersects(other):r.position.y=other.end.y+8 if r.position.y>421 else other.position.y-49
		occupied.append(r)
		draw_line(p,r.get_center(),c,1.2,true)
		draw_circle(p,10.,NIGHT)
		draw_circle(p,7.,c,false,2.,true)
		if found:draw_circle(p,3.,c)
		var mark=(game.key_name("interact")+"   ") if id==close else ("+   " if found else "")
		btn("walk/"+id,mark+game.name_for(id),r.position.x,r.position.y,r.size.x,42,c,main)
		zones["walk/"+id]=zones["walk/"+id].merge(Rect2(p-Vector2(21,19),Vector2(42,38)))
	draw_circle(MID,3.,NIGHT)
	draw_circle(MID,2.,WHITE)
	if finish:
		for i in 4:
			var id=A.CHOICES[i]
			var ok=game.allowed(id)
			btn("walk/"+id,str(i+1)+"    "+game.name_for(id)+("" if ok else "   ×"),44+300*i,631,287,53,A.ACCENTS[i] if ok else GREY)
	elif game.radio.current=="":
		panel(Rect2(34,631,1212,58),GLASS,LINE)
		mono("%s %s %s %s"%[game.key_name("forward"),game.key_name("left"),game.key_name("back"),game.key_name("right")],62,660,20,theme,-1)
		txt(t("Move     /     Drag to look","الحركة    /    اسحب للنظر"),168,660,20,WHITE,-1,288)
		mono(game.key_name("interact"),494,660,21,theme)
		txt(t("Interact","تفاعل"),532,660,21,WHITE,-1)
		mono(game.key_name("guide"),704,660,21,theme)
		txt(t("Auto-walk","سير آلي"),741,660,21,WHITE,-1)
		txt(pair(A.PLACES[game.evidence_ch() if game.run.phase=="hub" else ch]),1213,660,20,GREY,1,280)

func subtitles():
	var r=game.radio
	if r.current=="":return
	var line=r.lines[r.current]
	var speaker=game.radio.cast.people[line.speaker][game.lang]
	var font=AR if rtl else TECH
	var n=game.opts.size
	var lines=[""]
	for word in line["subtitle_"+game.lang].split(" "):
		var s=(lines[-1]+" "+word).strip_edges()
		if font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>965.:lines.append(word)
		else:lines[-1]=s
	var h=58+lines.size()*(n+7)
	var bot=610 if game.stage=="physical" and game.zone==3 and game.run.phase=="restored" else 663
	var y=bot-h
	panel(Rect2(114,y,1052,h),Color("030816ef"),LINE)
	bars(139,y+22,theme)
	txt(speaker,640,y+22,19,theme)
	for i in lines.size():txt(lines[i],640,y+52+n*.23+(n+7)*i,n,WHITE,0,990)
	box(140,y+h-3,1000*clampf(1.-r.left/r.total,0.,1.),2,theme)

func cinema():
	var p=game.player
	box(0,0,1280,53,NIGHT)
	box(0,669,1280,51,NIGHT)
	mono("N X   /   0%d     +     03:17"%game.zone,47,26,17,theme,-1)
	for i in p.beats.size():
		box(480+41*i,694,34,3,theme if i<=p.index else LINE)
	if p.index==0 and p.scene!="open" and p.scene!="after":
		var label=pair(A.TITLES[game.zone])
		if p.scene=="reset":label=t("System restored","تمّت الاستعادة")
		if p.scene=="return":label=pair(A.PLACES[0])
		if p.scene in A.CHOICES:label=pair(A.ACTIONS[p.scene])
		panel(Rect2(44,486,501,103),GLASS,theme)
		mono("0%d    /    "%game.zone+A.SUBJECTS[game.zone].to_upper(),73,517,18,theme,-1)
		txt(label,73,557,32,WHITE,-1,430)
	if p.scene=="open" and p.index==0:
		txt("03:17",641,337,78,WHITE)
		mono("N E X U S    /    2 0 8 7",640,405,18,AQUA)
	if p.scene=="after" and p.index==2:mono("PID   317   /   IDENTITY   UNVERIFIED",640,117,23,HOT)
	box(0,0,1280,720,Color(0.,.009,.029,p.shade))
	subtitles()
	skip_control()

func skip_control():
	btn("skip",t("Skip","تخطّي"),1101,9,111,36,WHITE)
	btn("pause","II",1219,9,44,36,GREY)

func transfer():
	var ch=game.zone
	var p=game.transit if game.stage=="dive" else 1.-game.transit
	var a=smoothstep(.09,.63,p)
	box(0,0,1280,720,Color(NIGHT,a))
	if not game.opts.motion and a>.01:
		for i in 58:
			var angle=i*2.39996+ch*.2
			var v=Vector2.from_angle(angle)
			var f=fposmod(.9*p+i*.31831,1.)
			var dist=25.+f*f*742.
			var end=MID+v*dist
			var ink=Color(theme,a*(.2+.65*f))
			match ch:
				0:
					var corner=Vector2(end.x,MID.y+v.y*dist*.67)
					draw_polyline(PackedVector2Array([end,corner,MID+v*dist*.67]),ink,1.8,true)
					draw_circle(end,3.,ink)
				1:
					box(end.x,end.y,12+32*f,5,ink)
					box(1280-end.x,end.y,30*f,1,ink)
					if i%7==0:mono("0x%04X"%(317+i),end.x,end.y-14,19,ink)
				2:
					draw_line(MID+v*(dist-9.),end,ink,3.,true)
					draw_arc(MID,dist,angle,angle+1.,35,ink,1.1,true)
				3:
					var last=MID+Vector2.from_angle(angle-.48)*dist*.65
					draw_line(last,end,ink,1.7,true)
					draw_circle(last,5.,ink)
					draw_rect(Rect2(end-Vector2(6,6),Vector2(12,12)),ink,false,1.7)
	var ink=Color(WHITE,a)
	box(409,317,462,87,Color(NIGHT,a))
	txt(A.SUBJECTS[ch],640,349,35,ink)
	box(448,386,384*p,3,Color(theme,a))
	skip_control()

func results(story):
	box(0,0,1280,720,Color("060e20da"))
	var title_=pair(A.ACTIONS[game.run.ending]) if story else pair(A.MISSIONS[game.zone][game.mission])
	mono("T H E   S I L E N T   R O O M" if story else game.mode.to_upper()+"    /    "+A.SUBJECTS[game.zone].to_upper(),640,113,20,theme)
	txt(title_,640,188,49,WHITE)
	for i in 4:
		if not story and i!=game.zone:continue
		var s=game.run.results.get(str(i),{}) if story else game.stats
		var y=280+i*65 if story else 343
		box(252,y+31,776,1,LINE)
		mono("0%d     "%i+A.SUBJECTS[i],278,y,22,A.ACCENTS[i],-1)
		txt(t("Errors","الأخطاء")+"   "+str(s.get("mistakes",0)),702,y,21,WHITE)
		txt(t("Hints","تلميحات")+"   "+str(s.get("hints",0)),916,y,21,WHITE)
	if story:
		txt(t("Decisions are independent of puzzle results.","القرارات الأخلاقية لا تؤثّر في نتيجة الألغاز."),640,551,20,GREY)
		btn("menu",t("Main menu","القائمة الرئيسية"),399,603,482,58,AQUA,true)
	else:
		txt(pair(A.HELP[game.zone]),640,254,23,GREY,0,890)
		btn("cases",t("Other missions","مهام أخرى"),294,487,335,56,AQUA,true)
		btn("retry",t("Replay","إعادة"),651,487,335,56,WHITE)
		btn("menu",t("Main menu","القائمة الرئيسية"),470,565,340,53,GREY)

func about(ending=false):
	if ending:
		box(0,0,1280,720,Color("02091b65"))
		panel(Rect2(51,86,557,540),Color("050c20dd"),theme)
		skip_control()
	else:header(t("Credits","الفريق"),"NEXUS    /    PROTOCOL")
	var x=326 if ending else 640
	mono("O S    Q U E S T    /    2 0 8 7",x,166,18,GOLD)
	txt(game.radio.cast.title[game.lang],x,226,42,WHITE)
	txt("N E X U S    P R O T O C O L",x,280,21,AQUA)
	txt(game.radio.cast.creator[game.lang],x,345,23,WHITE)
	txt(t("Godot 4.7   /   GDScript   /   GL Compatibility","محرك غودوت   /   رسوم وموسيقى أصلية"),x,403,19,GREY,0,492)
	mono("Tajawal    +    Share Tech Mono    +    Chakra Petch",x,445,17,GREY)
	txt(t("AI-assisted development   /   See project credits","طُوّر بمساعدة الذكاء الاصطناعي   /   راجع ملف المشروع"),x,509,20,GREY,0,510)
	if ending:box(x-216,581,432.*minf(game.age/13.,1.),2,theme)

func _draw():
	if not game:return
	rtl=game.lang=="ar"
	theme=A.ACCENTS[game.zone]
	zones.clear()
	matte.set_shader_parameter("lobby",1. if game.stage=="menu" else 0.)
	matte.set_shader_parameter("shade",0.)
	if game.modal:
		match game.modal:
			"pause":pause_menu()
			"confirm":confirmation()
			"options":options()
			"modes":modes()
			"cases":cases()
			"chapters":chapters()
			"archive":header(t("Archive","الأرشيف"));archive.render(self)
			"about":about()
	else:
		match game.stage:
			"menu":title()
			"reel":game.reel.paint(self)
			"physical":explore();subtitles()
			"cinema":cinema()
			"credits":about(true)
			"summary":results(true)
			"result":results(false)
			"handover":box(0,0,1280,720,NIGHT)
			"dive","surface":transfer()
			"digital":
				if game.ribbon>.0:
					var y=94.-59.*(1.-smoothstep(.0,.23,minf(game.ribbon,1.15-game.ribbon)))
					var w=390
					panel(Rect2(640-w*.5,y,w,42),GLASS,theme)
					txt(t("Restored    /    ","تم الإصلاح    /    ")+pair(A.MISSIONS[game.zone][game.mission-1]),640,y+21,20,theme,0,w-20)
				if game.mode=="showcase":
					btn("pause","II",613,11,54,39,WHITE)
					box(499,0,98,18,NIGHT)
					mono("AUTO PLAY",548,9,15,GOLD)
		if game.cut>0.:box(0,0,1280,720,Color(NIGHT,clampf(game.cut*1.6,0.,1.)))
	if game.notice_life>0.:
		panel(Rect2(296,111,688,50),GLASS,GOLD)
		txt(game.notice,640,136,20,GOLD,0,664)
	if game.saved>0. and game.stage not in ["cinema","digital"]:
		box(1105,696,171,22,NIGHT)
		txt(t("Saved","تم الحفظ"),1191,706,16,AQUA)
