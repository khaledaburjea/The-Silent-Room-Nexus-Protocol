extends "res://world/Loft.gd"
## Three extensions of Tower 17. Interactive stations line the perimeter so a
## straight route between any two approach points is always walkable.
const LIGHT_FIELD=preload("res://world/Facility.gdshader")
const GHOST=preload("res://world/Projection.gdshader")
const FACE=preload("res://world/panels/Ghost.png")
const CITY=preload("res://art/City.jpg")
const MARBLE=Color("#a8bec8")
const COBALT=Color("#2a5681")
const AMBER=Color("#c26829")
const STOP=Color("#ff4235",.2)
const VIOLET=Color("#a66bff",.2)
const WAVE=Color("#fff",.118)

var chapter:int=1
var reduced:=false
var machinery:=0.
var spawn:=Vector3(0,1.61,2.94)
var targets:Dictionary={}
var approaches:Dictionary={}
var shots:Array=[]
var accent:Color
var age:=0.
var portraits:Array=[]
var statuses:Array=[]
var lock_parts:Array=[]
var trains:Array=[]
var watches:Array=[]
var scanners:Array=[]
var faceplates:Array=[]

func _ready():
	rng.seed=317+chapter
	metal.shader=LIGHT_FIELD
	metal.set_shader_parameter("sector",chapter)
	metal.set_shader_parameter("skyline",CITY)
	rain.shader=RAIN
	accent=[SEA,SEA,WARM,STOP][chapter]
	start_batch()
	gallery()
	stations()
	match chapter:
		1: laboratory()
		2: dispatch()
		3: chamber()
	finish_batch("Structure")
	archive_trays()
	if chapter==2: trainsets()
	if chapter==3: core_stages()
	tick(0.)

func can_enter(pos:Vector3)->bool:
	return abs(pos.x)<=4.54 and abs(pos.z)<=3.47

func restore():
	repaired=true

func tick(dt:float):
	clock+=dt*(.09 if reduced else 1.)
	if repaired:
		age+=dt
		machinery+=dt*(.18 if reduced else 1.)
	update_actuators(dt)
	var lift_on=smoothstep(.15,2.45,age)
	rain.set_shader_parameter("clock",clock)
	metal.set_shader_parameter("time",clock)
	metal.set_shader_parameter("progress",lift_on)
	metal.set_shader_parameter("blackout",dim)
	for material in faceplates: material.set_shader_parameter("clock",clock)
	screen.visible=age<.77 or (action=="isolate" and age_action>7.59)
	for n in portraits.size():
		var amount=0.
		if chapter==1:
			amount=smoothstep(.37+n*.84,1.62+n*.84,age)
			if n>0: amount*=1.-smoothstep(9.46+n*.51,10.15+n*.51,age)
			var state="RUNNING" if n==0 else "READY"
			statuses[n].text=("PID  %d   /   "%(318+n))+(state if amount>.63 else "SLEEP")
			statuses[n].modulate=Color(SEA if amount>.63 else EDGE,1.)
		else:
			amount=smoothstep(2.05,4.63,age)
			if action=="isolate":amount*=1.-smoothstep(5.96,8.48,age_action)
		portraits[n].set_shader_parameter("brightness",amount)
	for i in scanners.size():
		scanners[i].position.y=.043*sin(clock*1.52+i)+(.13 if reduced else 1.)*(smoothstep(.3+i*.39,2.94+i*.39,age)-smoothstep(3.24+i*.39,5.62+i*.39,age))*2.845
	for i in trains.size():
		var line=i%2
		var t=maxf(machinery-line*.79,0.)
		var motion=(t-1.+exp(-t))*(6.84+float(line)*1.7)
		trains[i].position.x=(1 if line==0 else -1)*(fposmod(motion+(31. if i<2 else 0.),62.)-31.)
	for i in watches.size():
		if i==1 or age<1.7+i*.26: continue
		watches[i].text="03:%02d"%(18+int(age/60.)%42)
		watches[i].modulate=Color(SEA,1.)
	for i in lock_parts.size():
		if i<2:
			lock_parts[i].position.x=(1. if i==1 else -1.)*2.81*smoothstep(.34,3.45,age)*(1.-smoothstep(6.03,9.21,age_action) if action=="isolate" else 1.)
		else:
			lock_parts[i].rotation.z=(.11*(i-1)*maxf(0.,machinery-.5))*(1. if i%2 else -1.)

func location(id:String,p:Vector3,side:Vector3,stand:float):
	targets[id]=p
	approaches[id]=p*Vector3(1,0,1)+Y*1.61+side*stand

func plate(key:String,p:Vector3,w:float,yaw:float=0.)->MeshInstance3D:
	return panel(load("res://world/panels/"+key+".png"),p,Vector2(w,w*.625),yaw)

func field(p:Vector3,w:float,h:float,tank:bool=false,yaw:float=0.):
	var mat=ShaderMaterial.new()
	mat.shader=GHOST
	mat.set_shader_parameter("portrait",FACE)
	mat.set_shader_parameter("tank",tank)
	mat.set_shader_parameter("brightness",1. if tank else 0.)
	plane(p,Vector2(w,h),mat,Y*yaw)
	faceplates.append(mat)
	if not tank: portraits.append(mat)

func strip(p:Vector3,w:float,h:float,tone:Color):
	box(p,Vector3(w,h,.034),tone)

func slash(p:Vector3,qty:int,scale_:float,c:Color):
	for j in qty:
		box(p+X*scale_*(j-(qty-1)*.5),Vector3(scale_*.63,scale_*1.65,.028),c,Basis(Z,-.51))

func ring(p:Vector3,r:float,w:float,h:float,c:Color,count:int,vertical:bool=false,fill:float=.92):
	for i in count:
		var b=Basis(Z if vertical else Y,TAU*i/count)
		var size=Vector3(w,TAU*r/count*fill,h) if vertical else Vector3(w,h,TAU*r/count*fill)
		box(p+b.x*r,size,c,b)

func gallery():
	var indoor=chapter!=3
	var floor_col=[INK,Color("#588194"),Color("#283966"),Color("#3a3344")][chapter]
	box(Vector3(0,-.21,0),Vector3(14,.42,12),Color(floor_col,.5))
	box(Vector3(0,5.7,0),Vector3(14,.3,12),INK)
	box(Vector3(0,2.78,5.98),Vector3(14,5.57,.31),BASE)
	# Pressure lift at the rear is a separate entrance from the operations console.
	box(Vector3(0,1.76,5.7),Vector3(3.79,3.52,.25),STEEL)
	box(Vector3(0,1.51,5.49),Vector3(3.41,3.16,.19),INK)
	for k in [-1,1]:
		box(Vector3(.77*k,1.498,5.42),Vector3(1.53,2.989,.16),COBALT if chapter==1 else BASE)
		box(Vector3(.129*k,1.51,5.31),Vector3(.027,2.89,.06),WAVE)
		box(Vector3(.84*k,1.76,5.31),Vector3(1.07,.73,.06),INK)
		box(Vector3(.84*k,1.76,5.26),Vector3(1.01,.69,.06),STEEL)
		box(Vector3(1.633*k,1.53,5.36),Vector3(.251,3.12,.42),BASE)
		box(Vector3(1.636*k,1.53,5.139),Vector3(.039,2.84,.04),SIGNAL)
		for j in 11:
			box(Vector3((.27+.104*j)*k,.303,5.28),Vector3(.052,.161,.025),GOLD,Basis(Z,k*.458))
	box(Vector3(0,3.28,5.37),Vector3(3.67,.404,.46),INK)
	label("17    /    A P A R T M E N T",Vector3(0,3.26,5.121),.192,WARM,Y*PI,true)
	box(Vector3(0,1.51,5.238),Vector3(.39,.46,.174),INK)
	label("17",Vector3(0,1.527,5.128),.198,LIGHT,Y*PI)
	location("exit",Vector3(0,1.522,5.109),-Z,1.78)
	for side in [-1,1]:
		var k=float(side)
		if indoor: box(Vector3(6.878*k,2.625,0),Vector3(.3,5.55,12.),INK)
		for z in range(-5,6):
			if indoor:
				var body=MARBLE if chapter==1 else BASE
				box(Vector3(6.59*k,2.58,z),Vector3(.23,4.77,.955),body)
				box(Vector3(6.463*k,.55,z),Vector3(.055,.81,.871),STEEL)
				for i in 4:
					box(Vector3(6.427*k,3.95+i*.121,z),Vector3(.037,.053,.56),INK)
		box(Vector3(5.046*k,.169,0),Vector3(.166,.338,10.73),STEEL)
		box(Vector3(4.945*k,.272,0),Vector3(.056,.037,10.68),accent)
		for z in [-4.67,-3.16,1.65,4.67]:
			if z==1.65 and indoor:
				box(Vector3(5.63*k,4.763,z),Vector3(1.634,.241,.276),STEEL)
				continue
			box(Vector3(5.459*k,2.693,z),Vector3(.58,5.39,.294),STEEL)
			box(Vector3(5.182*k,2.741,z),Vector3(.102,4.1,.21),INK)
			box(Vector3(5.108*k,2.893,z),Vector3(.073,3.58,.071),accent)
			box(Vector3(0,5.212,z),Vector3(13.5,.364,.34),BASE)
			box(Vector3(4.95*k,4.83,z),Vector3(.395,1.47,.423),BASE,Basis(Z,k*.864))
		for x in [2.63,3.1,3.51,4.24]:
			box(Vector3(k*x,5.019,0),Vector3(.245,.196,11.65),INK)
			box(Vector3(k*x,4.905,0),Vector3(.151,.053,11.65),LIGHT if x<3. else (accent if x>4. else STEEL))
		for i in 3:
			var x=k*(5.66+i*.303)
			rod(Vector3(x,4.72,-5.8),Vector3(x,4.72,5.82),.119,GOLD if i==1 else EDGE,10)
			for z in [-4.03,0.,3.95]:
				rod(Vector3(x,4.72,z-.095),Vector3(x,4.72,z+.095),.16,BASE)
		for x in [1.82,4.37]:
			box(Vector3(k*x,.003,0),Vector3(.039,.005,11.77),accent if x<2. else GOLD)
		for z in range(-5,6):
			box(Vector3(4.212*k,.006,z),Vector3(.246,.009,.037),IVORY)
		for j in 4:
			box(Vector3(.178*k,.004,-2.84+j*.183),Vector3(.388,.006,.056),GOLD,Basis(Y,-.419*k))
		for i in 3:
			var x=(2.671+1.347*i)*k
			box(Vector3(x,2.73,5.749),Vector3(1.262,5.2,.24),COBALT if chapter==1 else STEEL)
			box(Vector3(x,2.34,5.601),Vector3(.972,3.95,.11),BASE)
			if chapter==1:
				box(Vector3(x,2.264,5.47),Vector3(.88,3.066,.239),MARBLE)
				box(Vector3(x,2.059,5.321),Vector3(.79,.056,.056),INK)
				for j in 5: box(Vector3(x,3.448-j*.068,5.321),Vector3(.56,.036,.083),STEEL)
				label("B   •   0%d"%(i+1),Vector3(x,2.887,5.333),.132,INK,Y*PI)
			elif chapter==2:
				plate("Map" if i<2 else "Manifest",Vector3(x,2.446,5.534),1.196,PI)
				for j in 5:
					box(Vector3(x,.783+j*.184,5.406),Vector3(1.04,.14,.33),INK)
					box(Vector3(x,.785+j*.184,5.225),Vector3(.486,.023,.042),WAVE)
			else:
				for j in 9:
					box(Vector3(x,.593+j*.412,5.41),Vector3(1.148,.32,.243),INK)
					box(Vector3(x,.634+j*.412,5.279),Vector3(.86,.1,.041),WAVE)
	# Wayfinding markings behind the entry.
	label(["","01   /   BIO ARCHIVE","02   /   TRANSIT","00   /   CONTAINMENT"][chapter],Vector3(0,.011,1.265),.158,Color("#dce5f8"),X*(-PI/2.),true)

func stations():
	# Main floor terminal directly faces the player. All console screens are readable at 1.25 m.
	var p=Vector3(0,1.46,-4.017)
	location("terminal",p,Z,1.59)
	box(Vector3(0,.132,-4.362),Vector3(2.3,.264,.955),INK)
	box(Vector3(0,.657,-4.407),Vector3(1.81,.969,.744),STEEL)
	strip(Vector3(0,.536,-4.015),1.512,.464,BASE)
	for i in 16: strip(Vector3(-.687+i*.091,.555,-3.99),.052,.35,INK)
	box(Vector3(0,.913,-4.18),Vector3(2.22,.178,.883),BASE)
	strip(Vector3(0,.932,-3.723),2.06,.037,SIGNAL)
	for j in 13:
		box(Vector3(-.815+j*.137,1.022,-3.901),Vector3(.116,.039,.18),accent if j==0 else (EDGE if j<11 else INK))
	box(p-Z*.114,Vector3(1.907,1.182,.201),INK)
	screen=plate(["","Bio","Rail","Lock"][chapter],p,1.73)
	plate("Live"+str(chapter),p-Z*.009,1.73)
	for k in [-1,1]:
		box(p+X*.976*k-Z*.085,Vector3(.137,1.22,.223),STEEL)
		strip(p+X*.98*k+Z*.043,.033,.886,SIGNAL)
		for h in [-.508,.508]: strip(p+X*.979*k+Y*h+Z*.054,.148,.136,GOLD)
		wire(p+X*k,p+X*1.967*k-Y*1.399-Z,Vector3(.392*k,-.54,.07),.031)
	glow(p+Z*.083,3.16,1.89,Color(accent,.35).darkened(.67))
	for k in [-1,1]:
		var id="clue" if k<0 else "echo"
		var tone=SEA if k<0 else VIOLET
		var rot=Basis(Y,-k*PI/2.)
		var pos=Vector3(k*5.104,1.535,-1.304)
		location(id,pos,rot.z,1.432)
		box(Vector3(k*5.751,.69,-1.304),Vector3(1.31,1.375,2.576),BASE)
		box(Vector3(k*5.62,.913,-1.304),Vector3(1.61,.147,2.792),STEEL)
		box(Vector3(k*4.79,.908,-1.304),Vector3(.051,.032,2.715),tone)
		box(pos-rot.z*.07,Vector3(.139,1.154,1.861),INK)
		var face=("Oath" if chapter==3 else "Echo") if k>0 else ["","Origin","Manifest","Recovery"][chapter]
		plate(face,pos+rot.z*.009,1.68,-k*PI/2.)
		for j in range(12):
			box(pos+rot.x*(j*.125-.72)-Y*.518+rot.z*.167,Vector3(.133,.052,.084),tone if j in [0,1,10] else BASE)
			if j%2==0:
				box(pos+rot.x*(j*.175-.86)-Y*.981+rot.z*.053,Vector3(.085,.44,.132),INK)
		box(pos+Y*.841,Vector3(.148,.414,2.486),INK)
		label("01   /   RECORDS" if k<0 else "02   /   E C H O",pos+Y*.839+rot.z*.085,.157,tone,Y*(-k*PI/2.))
		glow(pos+rot.z*.044,3.26,1.839,tone.darkened(.576),Y*(-k*PI/2.))

func laboratory():
	# Axial stacks around three fluid suspension cells.
	shots=[
		[Vector3(-2.98,2.38,3.222),Vector3(0,2.,-5.55),57.],
		[Vector3(-2.881,1.738,.17),targets.clue,49.],
		[Vector3(1.136,2.337,-4.371),Vector3(0,2.719,-6.418),61.],
		[Vector3(-1.77,2.713,-3.438),Vector3(0,2.31,-6.52),49.],
		[Vector3(.02,2.852,.088),Vector3(0,2.82,-6.49),56.],
		[Vector3(.008,2.798,-4.372),Vector3(0,2.815,-6.48),55.]
	]
	box(Vector3(0,-.126,-6.7),Vector3(13.9,.25,3.9),BASE)
	box(Vector3(0,5.612,-6.7),Vector3(13.9,.25,3.9),BASE)
	box(Vector3(0,2.764,-8.61),Vector3(14.,5.62,.4),INK)
	for k in [-1,1]:
		box(Vector3(k*6.66,2.84,-6.789),Vector3(.394,5.67,3.58),BASE)
		for arm in [-1,1]:
			var x=k*5.59
			var z=arm*2.88
			var a=Vector3(x,4.78,z)
			var b=a+Vector3(-k*.872,-1.032,arm*.432)
			var c=b+Vector3(k*.25,-.746,-arm*.763)
			rod(a,b,.204,MARBLE,12)
			rod(b,c,.159,EDGE,12)
			for p in [a,b,c]:
				rod(p-X*.236,p+X*.236,.248,INK,12)
				rod(p-X*k*.252,p-X*k*.265,.146,WARM,12)
			for s in [-1,1]:
				var d=c+Vector3(.0,-.442,s*.206)
				rod(c,d,.031,EDGE)
				rod(d,d+Vector3(0,-.228,-s*.104),.029,STEEL)
			wire(a,b,-Y*.536+Z*.137,.041)
		# Abandoned work bench with pull-out drawers, evidence packets, instruments.
		box(Vector3(k*5.808,.463,2.28),Vector3(1.255,.924,3.751),MARBLE)
		box(Vector3(k*5.603,.923,2.28),Vector3(1.523,.114,3.882),IVORY)
		for j in 6:
			for h in 3:
				var px=k*(5.19-(.266 if h==2 and j==2 else .018))
				var p=Vector3(px,.17+h*.261,.738+j*.592)
				box(p,Vector3(.531,.238,.568),STEEL)
				box(p-X*.275*k,Vector3(.038,.045,.347),INK)
		for j in 6:
			var p=Vector3(5.489*k,.98,2.+j*.151)
			rod(p,p+Y*.292,.057,COBALT,10)
			rod(p+Y*.286,p+Y*.336,.059,SEA if j==1 else GOLD)
		for j in 4:
			box(Vector3(k*5.353,.996+j*.03,1.163),Vector3(.477,.021,.425),IVORY if j>0 else AMBER,Basis(Y,.14*j))
		rod(Vector3(k*5.252,.973,3.66),Vector3(k*5.252,1.256,3.66),.097,BASE,12)
		if k<0:
			plate("Pulse",Vector3(k*6.38,2.31,1.555),1.56,-k*PI/2.)
		else:
			var monitor=Vector3(6.369,2.31,1.555)
			var mat=ShaderMaterial.new()
			mat.shader=GHOST
			mat.set_shader_parameter("portrait",FACE)
			mat.set_shader_parameter("archive",true)
			mat.set_shader_parameter("brightness",.94)
			plane(monitor,Vector2(1.54,.959),mat,-Y*PI/2.)
			faceplates.append(mat)
			label("CAM  04",monitor-Z*.466+Y*.303,.102,SEA,-Y*PI/2.,true)
			label("03:17",monitor-Z*.49+Y*.132,.086,LIGHT,-Y*PI/2.,true)
			label("DATA  LOSS",monitor-Z*.416-Y*.334,.105,PINK,-Y*PI/2.,true)
		box(Vector3(k*6.412,2.274,1.555),Vector3(.06,1.127,1.776),INK)
		# A mug and ID tag that were left behind.
		var mug=Vector3(5.193*k,.989,2.981)
		rod(mug,mug+Y*.166,.076,IVORY,12)
		rod(mug+Y*.166,mug+Y*.171,.064,INK,12)
		ring(mug+Y*.073+X*.075,.053,.016,.019,IVORY,12,true)
		var tag=Vector3(5.218*k,.987,3.228)
		box(tag,Vector3(.187,.012,.104),IVORY,Basis(Y,.329))
		box(tag+X*.048+Y*.011-Z*.018,Vector3(.066,.011,.082),COBALT,Basis(Y,.329))
	# Center light well with cyan expansion joints.
	for z in [-3.19,.0,3.19]:
		box(Vector3(0,5.119,z),Vector3(3.24,.176,2.28),STEEL)
		for i in 7: box(Vector3(0,4.996,z-.812+i*.276),Vector3(2.57,.084,.216),LIGHT)
	for j in [0,-1,1]:
		var p=Vector3(j*3.04,0,-6.553)
		box(p+Vector3(0,2.762,-1.653),Vector3(2.895,5.434,.213),COBALT)
		for h in 8:
			box(p+Vector3(0,.557+h*.577,-1.529),Vector3(2.56,.525,.08),BASE)
			strip(p+Vector3(0,.734+h*.577,-1.471),2.31,.019,COBALT)
		for s in [-1,1]:
			var foot=p+X*s*1.359+Z*.132
			box(foot+Y*2.76,Vector3(.199,5.52,.318),MARBLE)
			strip(foot+Y*2.76+Z*.173,.042,4.391,LIGHT)
			rod(foot-X*s*.404-Z*.34,foot-X*s*.404-Z*.34+Y*5.11,.123,STEEL,12)
			for i in 3:
				var stem=foot+Y*3.671+Z*(.3*i)
				wire(stem,stem+Vector3(-s*1.192,1.81,-.257),-Y*(.448+i*.13),.031,INK)
			for i in [0,1]:
				box(foot+Y*(.455+3.48*i),Vector3(.348,.922,.574),STEEL)
		for top in [0,1]:
			var y=top*5.102
			var up=Y*(1.-2.*top)
			rod(p+Y*y,p+Y*y+up*.54,1.32,MARBLE,24)
			rod(p+Y*y+up*.54,p+Y*y+up*.74,1.291,INK,24)
			rod(p+Y*y+up*.74,p+Y*y+up*.86,1.241,SEA,24)
			ring(p+Y*y+up*.31,1.311,.102,.29,STEEL,24)
			ring(p+Y*y+up*.656,1.306,.076,.058,WAVE,24)
		field(p+Y*2.56+Z*.953,2.38,3.46,true)
		field(p+Y*2.6,1.795,2.395)
		glow(p+Y*2.57+Z*1.093,3.965,5.842,Color("#062e55"))
		strip(p+Y*4.809+Z*1.338,2.51,.529,INK)
		var pid=label("",p+Y*4.807+Z*1.372,.18,SEA,Vector3.ZERO,true)
		statuses.append(pid)
		strip(p+Y*.299+Z*1.361,1.129,.315,BASE)
		label("B   /   0%d"%(j+2),p+Y*.296+Z*1.383,.174,IVORY)
	# The scan rings rise independently and can be inspected close up.
	finish_batch("WetLab")
	for j in [0,-1,1]:
		start_batch()
		ring(Vector3(j*3.04,1.021,-6.553),1.173,.083,.047,LIGHT,36)
		scanners.append(finish_batch("Scanner"))
	start_batch()
	box(Vector3(0,5.226,-5.143),Vector3(10.0,.037,.03),SEA)

func dispatch():
	shots=[
		[Vector3(2.55,1.74,2.94),Vector3(0,2.437,-5.25),57.],
		[Vector3(-2.522,1.761,-.38),targets.clue,46.],
		[Vector3(-2.146,2.27,-4.782),Vector3(.623,1.91,-10.),48.],
		[Vector3(.759,2.19,-4.827),Vector3(-.861,1.677,-10.),53.],
		[Vector3(-.82,2.37,-.516),Vector3(0,3.744,-5.12),51.],
		[Vector3(.093,3.2,-2.43),Vector3(0,3.892,-5.256),34.]
	]
	panel(CITY,Vector3(-.864,1.223,-27),Vector2(82,41))
	box(Vector3(0,.204,-5.622),Vector3(13.89,.43,.616),STEEL)
	plane(Vector3(0,2.572,-5.318),Vector2(13.68,4.85),rain)
	for i in range(-3,4):
		var x=i*2.024
		if abs(i)>1:
			box(Vector3(x,2.83,-5.554),Vector3(.151,5.55,.385),INK)
			box(Vector3(x,2.87,-5.35),Vector3(.032,4.731,.04),EDGE)
		if abs(i)<=1:
			var p=Vector3(x*1.321,3.741,-5.269)
			box(p,Vector3(2.552,1.134,.197),STEEL)
			strip(p+Z*.133,2.405,1.013,INK)
			for s in [-1,1]: rod(p+X*s*.82,p+X*s*.82+Y*1.819,.057,BASE)
			var stamp=["06:32","03:17","16:08"][i+1]
			watches.append(label(stamp,p+Z*.173+Y*.053,.592,WARM if i==0 else STOP))
			label(["TRANSIT","NEXUS   00","EAST   LINE"][i+1],p+Z*.167-Y*.339,.119,IVORY,Vector3.ZERO,true)
			slash(p-X*1.039+Y*.342+Z*.16,3,.047,SEA)
	for s in [-1,1]:
		var b=Basis(Y,-s*.283)
		var p=Vector3(s*2.941,.73,-4.391)
		box(p,Vector3(3.48,1.461,.893),BASE,b)
		box(p+Y*.62,Vector3(3.596,.114,1.154),STEEL,b)
		box(p+Y*.354+b.z*.459,Vector3(3.314,.064,.048),WARM,b)
		for j in range(3):
			var pos=p+Y*.681+b.x*(j-1)*1.081+b.z*.061
			var tilt=b*Basis(X,-.233)
			box(pos,Vector3(1.02,.621,.446),INK,tilt)
			var map=plate("Map" if j!=1 else "Manifest",pos+tilt.z*.227,.93)
			map.basis=tilt
			for i in range(7):
				box(pos+b.x*(i-3)*.112+b.z*.381-Y*.271,Vector3(.08,.064,.106),WARM if j==i else EDGE,b)
		# High level city map and emergency systems on the gallery sides.
		box(Vector3(5.755*s,2.67,1.743),Vector3(.212,2.573,3.721),INK)
		plate("Map",Vector3(5.639*s,2.67,1.743),3.52,-s*PI/2.)
		for i in 8:
			box(Vector3(5.677*s,.784,.614+i*.411),Vector3(.827,1.52,.388),STEEL)
			box(Vector3(5.249*s,.835,.614+i*.411),Vector3(.067,1.226,.312),INK)
			for j in range(7):
				box(Vector3(5.196*s,.371+j*.124,.614+i*.411),Vector3(.037,.039,.176),WAVE if (i+j)%2 else EDGE)
		box(Vector3(5.679*s,4.228,1.725),Vector3(.232,.161,3.62),WARM)
	for i in range(-2,3):
		box(Vector3(0,5.083,i*2.32),Vector3(4.363,.221,.51),STEEL)
		box(Vector3(0,4.956,i*2.32),Vector3(3.874,.061,.25),WARM)
	for j in 2:
		var org=Vector3(0,.323+j*1.857,-10.-j*5.)
		box(org,Vector3(84,.274,1.12),INK)
		box(org-Y*.241,Vector3(84,.342,.704),STEEL)
		box(org+Z*.581,Vector3(84,.05,.057),WAVE)
		for i in range(-8,9):
			var post=org+X*(i*6.68+2.77)
			box(post-Y*5.68,Vector3(.677,10.738,.785),BASE)
			for s in [-1,1]:
				box(post+X*.625*s-Y*1.026,Vector3(.283,2.066,.441),INK,Basis(Z,-s*.78))
			wire(post+Y*2.992,post+Y*2.992+X*6.68,-Y*.611,.018)
			rod(post-Z*.654,post+Y*3.092-Z*.654,.075,INK)
			box(post+Y*2.94-Z*.284,Vector3(.22,.142,1.253),STOP)
	# Place a few distant towers outside the window at a parallax distance.
	for s in [-1,1]:
		for i in 4:
			var p=Vector3((9.53+i*2.22)*s,0,-13.5-i)
			box(p,Vector3(1.776,27,1.8),INK)
			for j in range(-6,8):
				box(p+Y*j+Z*.919,Vector3(1.418,.536,.221),BASE)
				box(p+Y*(j+.367)+Z*.902,Vector3(1.507,.032,.111),PINK if s>0 else SEA)

func trainsets():
	for s in 2:
		start_batch()
		var dir=1 if s==0 else -1
		for i in range(4):
			var p=Vector3((5.74-i*3.83)*dir,1.277+s*1.857,-10.-s*5.)
			var paint=AMBER if s==0 else COBALT
			box(p,Vector3(3.56,1.327,1.198),IVORY)
			box(p+Y*.152,Vector3(3.578,.674,1.211),INK)
			box(p-Y*.344,Vector3(3.583,.237,1.229),paint)
			box(p-Y*.481,Vector3(3.584,.038,1.237),WARM if s==0 else SEA)
			box(p+Y*.707,Vector3(3.141,.098,1.),STEEL)
			for j in range(6):
				var x=-1.347+j*.544
				box(p+Vector3(x,.149,.627),Vector3(.451,.479,.077),COBALT if i+j==5 else (LIGHT if s==0 else WARM))
				box(p+Vector3(x,-.046,.668),Vector3(.449,.112,.024),STEEL)
			for j in [-1,1]:
				box(p+X*j*1.23-Y*.677,Vector3(.644,.222,1.138),INK)
				box(p+X*j*1.699+Z*.621-Y*.291,Vector3(.073,.174,.123),STOP)
			if i!=3: box(p-X*1.91*dir,Vector3(.401,.923,.952),BASE)
			if i==0:
				box(p+X*1.818*dir-Y*.06,Vector3(.349,1.029,1.06),STEEL,Basis(Z,.346*dir))
				box(p+X*2.03*dir-Y*.306,Vector3(.152,.129,.749),LIGHT)
		trains.append(finish_batch("Express"))
	for j in 2:
		var another=trains[j].duplicate()
		add_child(another)
		trains.append(another)

# Perimeter stations. The seal, archive drawers, rotor bearings and switch levers
# are separate moving mesh batches, with no navigation blockers at foot level.
const HEART = Vector3(0,2.782,-7.965)
const RULINGS = ["link", "isolate", "haven", "audit"]
const COLORS = [SEA, STOP, WARM, VIOLET]
var action:=""
var age_action:=0.
var trays:Dictionary={}
var handles:Dictionary={}
var lids:Dictionary={}
var copies:Array=[]
var seal_label:Label3D

func operate(id:String):
	if id in ["clue","echo"]:
		if id in trays:trays[id].open=true
	elif chapter==3 and id in RULINGS and repaired:
		action=id
		age_action=0.

func update_actuators(dt:float):
	for tray in trays.values():
		if tray.open:
			tray.time+=dt
			tray.model.position=tray.direction*.355*smoothstep(.02,.62,tray.time)
	if chapter!=3:return
	if not action.is_empty():age_action+=dt
	for key in handles:
		var lever=handles[key]
		lever.rotation.x=lerpf(-.58,.63,smoothstep(.035,.61,age_action) if key==action else 0.)
		lids[key].position.y=-.997*smoothstep(2.55,4.68,age)
	for m in copies:
		m.set_shader_parameter("brightness",smoothstep(5.99,8.62,age_action) if action=="link" else 0.)
	var selected=RULINGS.find(action)
	if is_instance_valid(seal_label):
		seal_label.text=(["NETWORK OPEN","ISOLATED","SANDBOX","ORDER  02"][selected] if selected>=0 else ("IDENTITY ONLINE" if age>2.5 else "CONTAINMENT"))
		seal_label.modulate=Color(COLORS[selected] if selected>=0 else (SEA if age>2.5 else STOP),1.)
	var end_tone=COLORS[selected] if selected>=0 else SEA
	metal.set_shader_parameter("ruling",Color(SEA.lerp(end_tone,smoothstep(.45,2.1,age_action)),1.))

func verdict_shots(id:String)->Array:
	var p:Vector3=targets[id]
	var side=signf(p.x)
	var first=[p+Vector3(-side*1.689,.389,-.209),p+Y*.304,54.]
	match id:
		"link":return [first,[Vector3(2.117,2.531,-3.159),HEART,46.],[Vector3(0,2.872,-2.159),HEART,55.]]
		"isolate":return [first,[Vector3(.267,2.59,-3.041),HEART,56.],[Vector3(-2.843,2.092,-.072),HEART,46.]]
		"haven":return [first,[Vector3(1.062,2.795,-4.182),HEART,49.],[Vector3(.01,2.992,-5.718),HEART+Y*.299,52.]]
		_:return [first,[Vector3(3.992,1.643,-.84),targets.echo,52.],[Vector3(-1.275,2.484,-4.342),HEART+Y*.369,49.]]

func archive_trays():
	for k in [-1,1]:
		var key="clue" if k<0 else "echo"
		var b=Basis(Y,-k*PI/2.)
		var p=targets[key]-Y*.838+b.z*.276
		start_batch()
		box(p,Vector3(1.266,.256,.46),INK,b)
		box(p+Y*.123,Vector3(1.22,.051,.416),STEEL,b)
		box(p+b.z*.235,Vector3(1.297,.261,.05),BASE,b)
		box(p+b.z*.266,Vector3(.612,.035,.023),SEA if k<0 else VIOLET,b)
		# A row of labelled memory cartridges, one taller than the others.
		for j in 7:
			var cell=p+b.x*((j-3)*.162)
			var h=.064 if j!=3 else .129
			box(cell+Y*(.152+h*.5),Vector3(.146,h,.236),IVORY,b)
			box(cell+Y*(.154+h)+b.z*.046,Vector3(.127,.011,.082),SEA if k<0 else VIOLET,b)
		trays[key]={"model":finish_batch("RecordTray"),"direction":b.z,"open":false,"time":0.}

func chamber():
	shots=[
		[Vector3(3.126,2.193,3.418),HEART,57.],
		[Vector3(-3.186,1.748,-2.491),targets.clue,52.],
		[Vector3(-1.364,2.471,-3.999),HEART,48.],
		[Vector3(.238,2.891,-2.947),HEART,56.],
		[Vector3(.112,2.712,-4.733),HEART+Y*.172,47.],
		[Vector3(-1.417,1.971,1.53),Vector3(-4.93,1.682,1.61),55.]
	]
	# A reinforced catwalk hangs over an inactive data mine, with two
	# peripheral banks of backup hardware and an old maintenance bypass.
	box(Vector3(0,-2.02,-1.833),Vector3(35,.48,20.),INK)
	box(Vector3(0,7.367,-1.833),Vector3(35,.423,20.),BASE)
	box(Vector3(0,2.6,-10.89),Vector3(35,10.38,.62),INK)
	box(Vector3(0,2.6,6.23),Vector3(35,10.38,.35),INK)
	for side in [-1,1]:
		var k=float(side)
		box(Vector3(k*15.05,2.57,-1.139),Vector3(.67,10.25,18.54),INK)
		for z in [-7.02,-4.36,-1.7,.96,3.62,5.49]:
			var p=Vector3(k*9.69,5.36,z)
			box(p,Vector3(9.39,.626,.48),STEEL)
			box(p-Y*.342,Vector3(7.61,.068,.118),WAVE)
			box(p+X*k*3.264-Y*3.53,Vector3(.55,7.03,.44),BASE)
			rod(p-X*k*3.41+Z*.41,p+X*k*3.77+Z*.41,.115,GOLD,10)
			wire(p-X*k*3.65,p+X*k*2.894,-Y*1.385,.058)
		for j in range(11):
			var p=Vector3(k*13.51,2.128,-8.702+j*1.363)
			server_stack(p,-k*PI/2.,6)
		for j in range(4):
			var p=Vector3(k*8.318,2.084,-4.392+2.536*j)
			server_stack(p,-k*PI/2.-.256,10)
		for j in 5:
			var p=Vector3(k*(3.53+j*1.502),2.7,-9.061)
			server_stack(p,0.,10)
		# High-voltage emergency generator with cable collectors and a deep
		# ribbed flywheel on either side of the pressure doors.
		var anchor=Vector3(k*4.884,2.268,-6.619)
		box(anchor,Vector3(2.078,5.01,1.04),BASE)
		strip(anchor+Z*.539,1.879,4.258,STEEL)
		for h in [-1.29,.0,1.29]:
			var motor=anchor+Y*h+Z*.516
			rod(motor,motor+Z*.71,.681,INK,16)
			rod(motor+Z*.724,motor+Z*.805,.522,STEEL,16)
			rod(motor+Z*.806,motor+Z*.864,.347,BASE,16)
			rod(motor+Z*.868,motor+Z*.921,.177,WAVE,12)
			ring(motor+Z*.772,.562,.067,.112,SIGNAL,12,true,.733)
		for h in 6:
			var j=k*(3.434+.177*h)
			var s=Vector3(j,5.41,-5.734)
			wire(s,s+Vector3(-k*.741,-2.174,.038),Vector3(k*.427,-.412,.016),.046,INK if h%2 else AMBER)
			var t=Vector3(j,5.,-4.51)
			wire(t,t+Vector3(2.99*k,-.538,-1.787),-Y*(.884-.053*h),.063,INK if h%2 else COBALT)
		# Rear maintenance ledges are visible through the gantry.
		box(Vector3(k*10.32,-.233,4.622),Vector3(7.077,.431,1.455),STEEL)
		rod(Vector3(k*6.935,1.174,4.031),Vector3(k*13.798,1.174,4.031),.057,GOLD)
		for j in 7:box(Vector3(k*(6.976+j*1.119),.592,4.031),Vector3(.079,1.169,.085),GOLD)
		# Front risers anchor the fixed part of the vault.
		var foot=Vector3(2.944*k,2.697,-6.12)
		box(foot,Vector3(.757,5.843,1.14),STEEL)
		box(foot+Z*.596,Vector3(.497,5.014,.116),BASE)
		for j in 18:
			strip(foot+Z*.684+Y*(2.27-.269*j),.27,.128,WAVE if j%3 else SIGNAL)
		for j in [0,1]:
			var y=j*4.213+.607
			box(Vector3(k*2.842,y,-5.372),Vector3(1.066,.498,.547),BASE,Basis(Z,.796*k*(1.-2.*j)))
	for i in range(-2,3):
		var p=Vector3(0,5.126,i*2.113)
		box(p,Vector3(4.637,.282,.552),BASE)
		for k in [-1,1]:
			box(p+X*1.721*k-Y*.177,Vector3(.946,.09,.286),WARM)
			for j in 4:
				box(p+X*(.185+j*.271)*k-Y*.138,Vector3(.135,.082,.326),STEEL)
	box(HEART-Y*2.795,Vector3(7.22,.412,5.361),STEEL)
	box(HEART-Z*2.175,Vector3(6.767,5.499,.622),INK)
	rod(HEART-Z*1.971,HEART-Z*1.727,2.52,BASE,48)
	rod(HEART-Z*1.724,HEART-Z*1.64,2.41,INK,48)
	for h in [-1,1]:
		var base=HEART+Y*2.44*h
		rod(base+Y*.25,base-Y*.25,1.152,STEEL,24)
		ring(base,1.153,.253,.125,SIGNAL,24)
		rod(base-Y*.35,base+Y*.35,.881,BASE,20)
		rod(base-Y*.391*h,base-Y*.426*h,.741,SEA,20)
	# Lina's identity and the two additional copies seen if the channel opens.
	field(HEART,2.249,2.997)
	for k in [-1,1]:
		field(HEART+X*1.874*k+Z*.112,1.285,1.713,false,-k*.488)
		copies.append(portraits.pop_back())
	glow(HEART+Z*.051,7.12,7.63,Color("#1760a0"))
	box(Vector3(0,5.047,-5.633),Vector3(5.876,.846,.995),BASE)
	strip(Vector3(0,5.021,-5.116),5.352,.597,INK)
	seal_label=label("",Vector3(0,5.021,-5.074),.328,STOP,Vector3.ZERO,true)
	for k in [-1,1]:slash(Vector3(k*2.246,5.038,-5.064),4,.087,SIGNAL)
	for i in RULINGS.size():
		var k=-1 if i<2 else 1
		var pos=Vector3(k*4.796,1.502,.586+2.089*(i%2))
		location(RULINGS[i],pos,-k*X,1.631)
		var b=Basis(Y,-k*PI/2.)
		var c=COLORS[i]
		var p=pos-b.z*.5
		box(p-Y*.521,Vector3(1.357,1.944,.591),STEEL,b)
		box(p-b.z*.174,Vector3(1.496,2.711,.538),BASE,b)
		box(p,Vector3(1.313,1.486,.606),INK,b)
		for s in [-1,1]:
			box(p+b.x*s*.544+b.z*.316,Vector3(.042,1.288,.029),c,b)
			for j in 4:
				box(p+b.x*s*.314+b.z*.328+Y*(j*.191-.294),Vector3(.138,.053,.058),EDGE,b)
		box(p+Y*.973,Vector3(1.449,.371,.584),INK,b)
		label(["01  /  LINK","02  /  ISOLATE","03  /  HAVEN","04  /  AUDIT"][i],p+b.z*.307+Y*.97,.121,c,Y*(-k*PI/2.),true)
		box(p-Y*1.073+b.z*.307,Vector3(1.359,.454,.051),BASE,b)
		for j in 9:
			box(p-Y*(.886+.043*j)+b.z*.344,Vector3(.914,.021,.048),INK,b)
		rod(p+b.z*.336-b.x*.197,p+b.z*.336+b.x*.197,.133,STEEL,12)
		glow(p+b.z*.49,2.631,2.162,Color(c,.46).darkened(.576),Y*(-k*PI/2.))

func server_stack(center:Vector3,yaw:float,rows:int):
	var b=Basis(Y,yaw)
	box(center,Vector3(1.324,5.529,1.235),STEEL,b)
	box(center+b.z*.627,Vector3(1.202,5.364,.104),BASE,b)
	for j in rows:
		var s=center+Y*((j-(rows-1)*.5)*5.07/rows)+b.z*.726
		box(s,Vector3(1.078,4.56/rows,.271),INK,b)
		box(s+Y*.085+b.z*.138,Vector3(.927,.043,.019),WAVE if j%4 else STOP,b)
		box(s-Y*.076-b.x*.294+b.z*.144,Vector3(.258,.078,.027),STEEL,b)
		box(s-Y*.077+b.x*.338+b.z*.144,Vector3(.107,.054,.023),WARM if j%2 else SIGNAL,b)

func core_stages():
	for k in [-1,1]:
		start_batch()
		var p=Vector3(1.372*k,2.761,-6.258)
		box(p,Vector3(2.743,5.532,.382),BASE)
		for i in 8:
			var z=p+Y*(i*.631-2.228)+Z*.215
			strip(z,2.572,.594,STEEL)
			strip(z+Z*.035,2.466,.447,BASE)
			strip(z+Z*.061,2.315,.061,INK)
		box(p-X*1.268*k+Z*.324,Vector3(.187,5.537,.146),INK)
		strip(p-X*1.267*k+Z*.42,.038,5.303,SIGNAL)
		var origin=Vector3(.014*k,2.761,-5.782)
		for j in range(-17,18):
			var axis=Basis(Z,j*.088)
			var v=axis.x*k
			box(origin+v*1.659,Vector3(.524,.151,.353),INK,axis)
			box(origin+v*1.681+Z*.196,Vector3(.288,.127,.063),STEEL,axis)
			box(origin+v*1.387+Z*.212,Vector3(.073,.114,.061),WAVE,axis)
			box(origin+v*1.938+Z*.207,Vector3(.053,.151,.059),SIGNAL,axis)
		for h in [-1,1]:
			var arm=p+Y*h*1.825+Z*.637-X*k*.614
			box(arm,Vector3(2.082,.321,.377),BASE,Basis(Z,-k*h*.615))
			box(arm+Z*.199,Vector3(1.834,.17,.093),AMBER,Basis(Z,-k*h*.615))
		box(origin+X*k*.57,Vector3(1.114,1.577,.446),INK)
		box(origin+X*k*.57+Z*.253,Vector3(.945,1.279,.046),BASE)
		for x in [.242,.422,.602,.782]:
			strip(origin+Vector3(k*x,0,.319),.063,.854,SIGNAL)
		slash(origin+X*k*.57+Y*.966+Z*.325,6,.147,WARM)
		lock_parts.append(finish_batch("Seal"))
	for i in 4:
		start_batch()
		var r=1.446+.292*i
		ring(Vector3.ZERO,r,.149,.178,STEEL if i%2 else BASE,44,true)
		ring(Z*.116,r,.062,.079,SIGNAL if i%2 else SEA,44,true,.748)
		for j in 8:
			var axis=Basis(Z,j*TAU/8.)
			box(axis.x*r,Vector3(.24,.267,.168),BASE,axis)
			box(axis.x*r+Z*.164,Vector3(.126,.267,.064),WARM,axis)
		var rotor=finish_batch("Bearing")
		rotor.position=HEART-Z*(.366+.271*i)
		lock_parts.append(rotor)
	for i in RULINGS.size():
		var id=RULINGS[i]
		var k=-1 if i<2 else 1
		var p=targets[id]
		var b=Basis(Y,-k*PI/2.)
		start_batch()
		rod(Vector3.ZERO,Z*.281,.045,EDGE,10)
		rod(Z*.284-X*.244,Z*.284+X*.244,.061,COLORS[i],12)
		var lever=finish_batch("Lever")
		var pivot=Node3D.new()
		add_child(pivot)
		pivot.position=p-b.z*.127
		pivot.basis=b
		lever.reparent(pivot,false)
		handles[id]=lever
		start_batch()
		box(p+b.z*.195,Vector3(.899,.832,.065),STEEL,b)
		box(p+b.z*.238,Vector3(.752,.69,.043),INK,b)
		for j in 6:
			box(p+b.z*.279+b.x*(j-2.5)*.106,Vector3(.072,.254,.034),GOLD,b*Basis(Z,-.433))
		lids[id]=finish_batch("Safety")
