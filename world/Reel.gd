extends "res://world/Suite.gd"
## One reconstructed set, two historical exposures. No simulation or camera
## state leaks back to the live world. The silent cut is entirely optional.
const PICTURES=[preload("res://art/City.jpg"),preload("res://rail/Overpass.png"),preload("res://net/Sector2.png")]
const COLD=Color("66e9ff")
const SUN=Color("ffc15b")
const PAPER=Color("edf5ff")
const CAPTIONS=[
	["01     /     Who signed the release?","من وقّع وثيقة الإخلاء؟"],
	["02     /     Which destination replaced Research?","ما الطابق الذي حلّ محلّ مختبر الأبحاث؟"],
	["03     /     How much did the wall clock advance?","كم تقدّمت ساعة الجدار؟"]]
const ANSWERS=[
	[["Lina in person","لينا شخصياً"],["The copy","النسخة"],["No signature","بلا توقيع"]],
	[["00   /   Vault","الخزنة   00"],["17   /   Residence","السكن   17"],["02   /   Dispatch","التحكّم   02"]],
	[["9 years","تسع سنوات"],["1 minute","دقيقة واحدة"],["It never moved","لم تتحرّك"]]]
const CORRECT=[1,0,2]
const REVEAL=[
	["The signature belongs to the copy. Someone removed her visitor pass.","التوقيع للنسخة. أحدهم أزال بطاقة زيارتها."],
	["The lift was redirected to the vault after the release was recorded.","تغيّر مسار المصعد إلى الخزنة بعد تسجيل الإخلاء."],
	["Two records, nine years apart. Both rooms still remember the same minute.","تسع سنوات بين السجلّين. لا تزال الغرفتان تتذكّران الدقيقة نفسها."]]
const NOTES=[
	["The skyline is a painted panorama. Moving traffic and a rain shader give the window depth.","خلف النافذة لوحة للمدينة. حركة المركبات وتأثير المطر يضيفان عمقاً."],
	["One train owns the processor at a time. Its distance along the timeline is CPU time.","يمتلك قطار واحد المعالج في كل لحظة. مسافته على الخط الزمني تمثّل وقت التنفيذ."],
	["Each robot holds a lock. The glowing wait edges follow the current resource owners.","كل روبوت يحمل قفلاً. حوافّ الانتظار المضيئة تتبع مالكي الموارد الحاليين."]]
var page=0
var frame=0
var inspected=0
var solved=false
var miss=false
var pass_card=[]
var gallery=[]
var gallery_ix=-1
var host
var before:Transform3D
var lens=0.
var sound=""
var bed=""

func _ready():
	super._ready()
	restore()
	tick(7.)
	# A tangible visitor badge propped against the display, present in A only.
	start_batch()
	var at=LOG-X*.557+Y*.044+Z*.115
	box(at,Vector3(.244,.359,.023),IVORY)
	box(at+Z*.016,Vector3(.226,.337,.011),INK)
	box(at+Z*.028+Y*.097,Vector3(.214,.041,.008),SEA)
	for i in 19:
		box(at+Vector3((i-9)*.01,-.086,.027),Vector3(.003+(i%3)*.002,.063,.009),IVORY)
	pass_card.append(finish_batch("Pass"))
	pass_card.append(label("GUEST",at+Z*.041+Y*.099,.032,INK))
	pass_card.append(label("317",at+Z*.043+Y*.018,.064,FROST))
	# Adjacent exhibition bay beyond the physical set. Viewport retakes use
	# the same live camera with a bounded distance to each illuminated plate.
	start_batch()
	for i in 3:
		var center=Vector3(30.+i*6.,1.65,-2.7)
		box(center-Z*.16,Vector3(5.994,4.,.22),BASE)
		box(center,Vector3(4.15,2.33,.108),INK)
		for d in [-1.,1.]:
			box(center+X*2.166*d,Vector3(.026,2.616,.25),SEA)
			box(center+Y*1.226*d,Vector3(4.312,.019,.25),WARM)
			for j in 4:
				box(center+X*(2.37+j*.128)*d,Vector3(.064,3.22,.30),STEEL)
		panel(PICTURES[i],center+Z*.071,Vector2(4.,2.))
		label(["01    /    TOWER   17","02    /    SIGNALS","03    /    MUTEX"][i],center+Y*1.468,.204,FROST,Vector3.ZERO,true)
		gallery.append(center)
	box(Vector3(36.,-.2,0.),Vector3(18.,.16,6.),STEEL)
	finish_batch("Studio")

func open(g):
	host=g
	before=g.cam.transform
	lens=g.cam.fov
	sound=g.score._state
	bed=g.score._amb
	g.score.atmosphere("off")
	g.score.mode("off")
	g.radio.stop()
	g.walker.cancel()
	g.room.hide()
	g.change("reel")
	set_frame(0)

func close():
	host.cam.transform=before
	host.cam.fov=lens
	host.score.mode(sound)
	host.score.atmosphere(bed)
	host.room.show()
	host.change(host.reel_from)
	host.cut=.25
	host.reel=null
	queue_free()

func set_frame(n):
	frame=n
	inspected |= 1<<n
	for obj in pass_card:obj.visible=n==0
	cabin_sign.text="01" if n==0 else "00"
	set_text(["RELEASE   /   0317","UNSIGNED","VISITOR   317"] if n==0 else ["RELEASE   /   0317","COPY   317","SIGNATURE   ACCEPTED"],SEA if n==0 else AMBER)
	var pose=shots[4] if page==0 else ([Vector3(2.56,1.46,-4.49),ECHO,44.] if page==1 else shots[0])
	host.cam.position=pose[0]
	host.cam.look_at(pose[1])
	host.cam.fov=pose[2]
	host.cut=.12 if not host.opts.flashes else 0.

func studio(n):
	gallery_ix=posmod(n,3)
	var center:Vector3=gallery[gallery_ix]
	host.cam.position=center+Z*3.632
	host.cam.look_at(center+Y*.04)
	host.cam.fov=66.
	host.score.mode("dawn")
	host.cut=.25

func act(arg):
	match arg:
		"exit":close()
		"toggle":set_frame(1-frame)
		"a","b":set_frame(int(arg=="b"))
		"prev":studio(gallery_ix-1)
		"next":studio(gallery_ix+1)
		"studio":if host.run.evidence.get("mosaic",false):studio(0)
		"advance":
			if not solved:return
			if page==2:studio(0);return
			page+=1
			solved=false
			miss=false
			inspected=0
			set_frame(0)
		_:
			if inspected!=3 or solved or not arg.is_valid_int():return
			miss=int(arg)!=CORRECT[page]
			solved=not miss
			if solved and page==2:
				host.run.evidence.mosaic=true
				host.persist()
				host.score.cue("safe")
	host.ui.clear()

func paint(u):
	var tint=COLD if frame==0 else SUN
	u.box(0,0,1280,88,Color("040c20fa"))
	u.box(0,550,1280,170,Color("040c20fa"))
	u.btn("reel/exit",host.t("Exit","خروج"),1116,21,120,46,PAPER)
	if gallery_ix>=0:
		u.mono("STUDIO    /    0"+str(gallery_ix+1)+"    +    03",54,44,22,SUN,-1)
		u.txt(host.t("Behind the tower","خلف البرج"),640,44,28,PAPER)
		u.txt(host.tr2(NOTES[gallery_ix]),640,593,22,PAPER,0,1120)
		u.btn("reel/prev","<",57,639,99,49,COLD)
		u.btn("reel/next",">",1124,639,99,49,COLD)
		u.txt(host.t("Godot 4.7    /    Original art and audio    /    "+host.radio.cast.creator.en,"غودوت    /    رسوم وصوت أصليان    /    "+host.radio.cast.creator.ar),640,661,19,COLD)
		return
	u.txt(host.t("Memory reconstruction","إعادة بناء الذاكرة"),54,44,26,PAPER,-1,316)
	u.btn("reel/a","A    /    2078",404,21,214,47,COLD,frame==0)
	u.btn("reel/b","B    /    2087",643,21,214,47,SUN,frame==1)
	if host.run.evidence.get("mosaic",false):u.btn("reel/studio",host.t("Studio","الاستوديو"),911,21,170,46,SUN)
	u.box(0,88,1280,3,tint)
	u.box(0,546,1280,4,tint)
	for i in 3:u.box(55+i*58,521,50,4,COLD if i<page or i==page and solved else Color("61829d"))
	u.txt(host.tr2(REVEAL[page] if solved else CAPTIONS[page]),640,591,25,PAPER,0,1080)
	if inspected!=3:
		u.btn("reel/toggle",host.t("Compare the two years    /    Space","قارن بين السنتين"),365,626,550,52,SUN,true)
		u.default_id="reel/toggle"
	elif solved:
		u.btn("reel/advance",host.t("Enter the studio","ادخل الاستوديو") if page==2 else host.t("Inspect next record","افحص السجل التالي"),447,626,386,52,COLD,true)
		u.default_id="reel/advance"
	else:
		for i in 3:u.btn("reel/"+str(i),str(i+1)+"   "+host.tr2(ANSWERS[page][i]),105+i*362,621,347,53,PAPER)
		if miss:u.txt(host.t("Check both frames again.","راجع الصورتين مرة أخرى."),640,696,18,SUN)
