extends "res://world/Loft.gd"
## The apartment is the same physical set throughout. Small props and the
## transit line outside record the last completed chapter, including on reload.

const WATCH=Vector3(-4.407,2.409,-3.826)
const ROTOR=Vector3(-4.918,2.053,.69)
const AMBER=Color("#ff972a",.2)
const FROST=Color("#d3fafd",.2)
const ALERT=Color("#ff476f",.2)
const VIOLET=Color("#c287ff",.2)
const HOURS=[63,79,6,7] # seven-segment 03:17
const END_STATE={
	"link":["CITY RELAY","LINA  /  TX","ALL DISTRICTS"],
	"isolate":["GATE CLOSED","ISOLATED","0 OUTBOUND"],
	"haven":["SANDBOX","CONSENT KEY","PRIVATE CHANNEL"],
	"audit":["ARCHIVE","INSTANCE 02","RECORD SEALED"]
}
var chapter:int=0
var ending:String=""
var spawn:=Vector3(-.57,1.61,2.08)
var targets={"terminal":KIOSK,"echo":LOG,"clue":WATCH,"exit":ECHO}
var approaches={
	"terminal":Vector3(.23,1.61,-2.15),
	"echo":Vector3(-2.13,1.61,-2.16),
	"clue":Vector3(-4.134,1.61,-2.224),
	"exit":Vector3(2.56,1.61,-5.04)
}
var shots=[
	[Vector3(-3.813,2.287,-2.439),WATCH,39.],
	[Vector3(-2.57,2.193,-2.079),Vector3(-2.165,2.426,-6.3),49.],
	[Vector3(-.526,1.724,-1.497),Vector3(.52,1.472,-3.5),46.],
	[Vector3(-2.789,1.626,-.228),ROTOR+Z*.441,43.],
	[Vector3(-2.072,1.352,-2.294),LOG,48.],
	[Vector3(.855,1.216,-.357),Vector3(2.48,1.683,-4.808),58.],
	[Vector3(-2.45,1.78,-1.412),Vector3(-2.49,1.99,-5.),58.],
	[Vector3(-1.36,2.368,2.813),Vector3(-.52,1.4,-3.462),56.],
	[Vector3(-.743,2.39,-10.721),Vector3(-.39,1.943,-4.51),48.]
]

var blade:MeshInstance3D
var bearing:MeshInstance3D
var commuter:MeshInstance3D
var age:=0.
var pc:MeshInstance3D
var headers:Array[Label3D]=[]
var panel_title:Label3D
var panel_caption:Label3D
var panel_codes:Array[Label3D]=[]
var wave:MeshInstance3D
var prompt:MeshInstance3D
var dots:MeshInstance3D
var progress:MeshInstance3D
var post:=false
var post_time:=0.
var sections:=0
var section_labels:Array[Label3D]=[]

func _ready():
	super._ready()
	# Keep the player out of gaps behind furniture and inside the cabinets.
	obstacle(5.163,3.249,.648,2.288)
	obstacle(5.383,1.42,.254,1.832)
	obstacle(-5.325,-1.72,.452,2.434)
	obstacle(-5.226,1.44,.517,3.1)
	obstacle(-.596,-3.846,.7,.563)
	obstacle(.98,-4.04,.485,.436)
	obstacle(4.7,-4.145,1.406,.46)
	obstacle(.12,4.171,.447,.326)
	obstacle(-1.985,4.038,1.5,.079)
	obstacle(-3.08,-2.77,.69,.294)
	obstacle(-4.761,-3.371,.322,.47)
	cabin_sign.text=["01","02","00","17"][chapter]
	start_batch()
	facade()
	timeserver()
	housing()
	workbench()
	switches()
	if chapter>0:skyway()
	finish_batch("Auxiliary")
	impeller()
	start_batch()
	for i in [-1,1]:box(Y*.046*i+Z*.014,Vector3(.024,.025,.004),AMBER)
	dots=finish_batch("Minutes")
	dots.position=WATCH
	setup_panels()
	if chapter>0:express()
	tick(0.)

func timeserver():
	var p=WATCH
	# Physical clock on a suspension rail, running from its own battery.
	for k in [-1,1]:
		var v=p+X*k*.437
		box(v+Y*.563-Z*.117,Vector3(.046,.893,.076),STEEL)
		box(v+Y*.471-Z*.063,Vector3(.057,.114,.062),INK)
		box(v+Y*.439-Z*.03,Vector3(.063,.012,.02),GOLD)
		box(v+Y*.82-Z*.131,Vector3(.096,.17,.077),BASE)
		box(v+Y*.777-Z*.07,Vector3(.083,.036,.031),EDGE)
	for i in 3:
		var off=Vector3(i*.036,.275,-.135)
		wire(p+off-X*.488,p+off-X*1.14+Y*(.358+i*.117),Vector3(.06,-.162+i*.033,0),.013,INK)
	box(p-Z*.11,Vector3(1.157,.589,.184),STEEL)
	box(p-Z*.052,Vector3(1.119,.554,.086),INK)
	box(p-Z*.019,Vector3(1.023,.491,.029),BASE)
	box(p-Z*.006,Vector3(.989,.359,.014),INK)
	for k in [-1,1]:
		for v in [-1,1]:
			var at=p+X*.538*k+Y*v*.245
			rod(at-Z*.015,at+Z*.003,.015,EDGE,8)
		box(p+X*k*.536,Vector3(.021,.326,.013),GOLD)
		box(p+Y*.19*k,Vector3(.991,.007,.006),EDGE)
	# Each digit consists of seven individually bevelled glass bars.
	for i in 4:
		var o=p+X*[-.35,-.144,.144,.35][i]+Z*.008
		for n in 7:
			var v=o+Vector3([0.,.077,.077,0.,-.077,-.077,0.][n],[.141,.071,-.071,-.141,-.071,.071,0.][n],0)
			var axis=X if n in [0,3,6] else Y
			var norm=Z.cross(axis)*.0125
			var half=axis*.049 if axis==Y else axis*.056
			var tip=half+axis*.0125
			var color=AMBER if HOURS[i]&(1<<n) else Color("#562024")
			quad(v-tip,v-half-norm,v+half-norm,v+tip,color)
			quad(v-tip,v+tip,v+half+norm,v-half+norm,color)
	label("N X   /    T I M E     S E R V E R",p+Y*.22+Z*.008,.033,IVORY,Vector3.ZERO,true)
	label("WATCHDOG    //    TIMER   IRQ",p-Y*.222+Z*.008,.039,AMBER,Vector3.ZERO,true)
	glow(p+Z*.029,1.716,.919,Color("#fd461d").darkened(.29))

func housing():
	var p=ROTOR
	box(p-X*.126,Vector3(.198,1.277,1.288),BASE)
	rod(p-X*.10,p-X*.022,.602,INK,48)
	for n in 40:
		var rot=Basis(X,n*TAU/40.)
		box(p+rot.y*.561,Vector3(.168,.065,.086),STEEL if n%5!=0 else GOLD,rot)
		box(p+rot.y*.50+X*.08,Vector3(.038,.027,.083),EDGE,rot)
	for i in [-1,1]:
		box(p+Z*.613*i,Vector3(.173,1.202,.062),INK)
		box(p+Y*.606*i,Vector3(.173,.068,1.28),INK)
		box(p+Y*.615*i+X*.091,Vector3(.018,.015,.896),WARM)
		for j in [-1,1]:
			var corner=p+Y*.519*i+Z*.52*j
			rod(corner,corner+X*.12,.037,EDGE,8)
			rod(corner+X*.117,corner+X*.126,.021,INK,6)
	for i in range(8):
		var spoke=Y.rotated(X,(i+.5)*TAU/8.)
		rod(p+X*.094+spoke*.165,p+X*.093+spoke*.542,.009,INK,6)
	rod(p+X*.074,p+X*.109,.176,BASE,24)
	rod(p+X*.107,p+X*.119,.152,INK,24)
	label("O2",p+X*.124,.116,FROST,Y*PI/2.)
	box(p+Z*1.379-X*.177,Vector3(.233,.399,1.147),INK)
	box(p+Z*1.379-X*.058,Vector3(.025,.289,1.02),BASE)
	label("AIR    /    17",p+Z*1.379-X*.04+Y*.054,.106,LIGHT,Y*PI/2.,true)
	wire(p+Y*.523+Z*.55-X*.076,p+Y*.215+Z*1.857-X*.11,Vector3(0,.18,0),.024,GOLD)
	wire(p-Y*.538+Z*.477-X*.076,p-Y*.195+Z*1.759-X*.12,Vector3(0,-.183,0),.016,INK)
	for i in 17:
		box(p+Z*(.91+.058*i)-Y*.074-X*.036,Vector3(.017,.051,.042),INK)

func impeller():
	start_batch()
	# Curved blades, independently rotating behind the fixed grille.
	for i in 7:
		var tip=Y.rotated(X,TAU*i/7.)
		var inner=tip*.128
		var left=inner.rotated(X,-.218)
		var right=inner.rotated(X,.219)
		for j in range(1,6):
			var unit=j*.2
			var axis=tip.rotated(X,unit*unit*.51)*(.117+unit*.356)+X*unit*.02
			var a=axis.rotated(X,-.185)
			var b=axis.rotated(X,.184)
			quad(left,a,b,right,IVORY if j<5 else EDGE)
			left=a
			right=b
		box(tip.rotated(X,.479)*.44+X*.029,Vector3(.014,.012,.125),GOLD,Basis(X,TAU*i/7.+.479))
	blade=finish_batch("AirTurbine")
	blade.position=ROTOR
	start_batch()
	for i in 4:
		var rot=Basis(X,(i+.5)*PI/2.)
		box(rot.y*.134,Vector3(.021,.013,.029),SEA,rot)
	bearing=finish_batch("Intake")
	bearing.position=ROTOR+X*.122
	start_batch()
	for i in 17:box(Z*.058*i,Vector3(.019,.045,.041),SEA)
	progress=finish_batch("AirFlow")
	progress.position=ROTOR+Z*.91-Y*.074-X*.017
	progress.visible=false

func switches():
	var p=KIOSK
	# Leave the engraved lock and original Nexus instrument graphics exposed.
	# The legend now describes power and air instead of a later deadlock.
	box(p-Y*.309+Z*.004,Vector3(.743,.129,.004),Color("#170712",.2))
	box(p-Y*.421+Z*.004,Vector3(.499,.061,.004),Color("#100e22",.2))
	panel_title=label("REBOOT",p-Y*.308+Z*.012,.103,ALERT)
	panel_caption=label("LIFE   SUPPORT",p-Y*.419+Z*.012,.038,FROST,Vector3.ZERO,true)
	for i in [-1,1]:
		var v=p+X*.225*i+Y*.069
		box(v+Z*.006,Vector3(.103,.061,.006),Color("#091323",.2))
		panel_codes.append(label("AC" if i<0 else "O2",v+Z*.013,.035,LIGHT))
	# A secondary control bank on the storage wall mirrors the usable floors.
	box(Vector3(3.307,1.633,4.036),Vector3(2.189,1.023,.136),INK)
	label("N E X U S    /    A C C E S S",Vector3(3.292,1.989,3.947),.088,IVORY,Y*PI,true)
	for i in 3:
		var at=Vector3(3.306,1.788-i*.219,3.961)
		box(at,Vector3(1.962,.187,.017),BASE)
		label(["01   /   LAB","02   /   RAIL","00   /   VAULT"][i],at+X*.405-Z*.014,.095,FROST,Y*PI,true)
		section_labels.append(label("WAIT",at-X*.644-Z*.015,.088,ALERT,Y*PI,true))
		for k in range(3):
			box(at+X*(.833+.029*k)-Z*.022,Vector3(.016,.077,.015),GOLD,Basis(Z,-.47))

func workbench():
	# A framed fragment of the network chart beside the archive stack.
	var at=Vector3(-3.847,1.203,-3.662)
	box(at,Vector3(.428,.303,.068),INK)
	box(at+Z*.042,Vector3(.379,.254,.024),IVORY)
	box(at+Z*.058+Y*.007,Vector3(.355,.215,.01),BASE)
	for j in 15:
		var h=.023+.125*absf(sin(j*1.42+.5)*cos(j*.367))
		box(at+Vector3(j*.022-.154,-.087+h*.5,.068),Vector3(.019,h,.007),EDGE)
		if j==5:box(at+Vector3(j*.022-.154,-.002,.074),Vector3(.013,.164,.009),PINK)
	rod(at+Vector3(.089,.039,.067),at+Vector3(.089,.039,.073),.037,WARM,18)
	# Each visit adds another physical record print-out.
	for i in chapter:
		var angle=.18*i-.15
		var page=Vector3(-4.097+i*.063,.835+i*.007,-3.317)
		var frame=Basis(Y,angle)
		box(page,Vector3(.273,.006,.292),IVORY,frame)
		for j in 5:
			var line=page+frame.z*(-.104+j*.029)+Y*.005
			box(line,Vector3(.213,.002,.009),INK if j>0 else GOLD,frame)
		label("NX    /   0"+str(i+1),page+frame.z*.083+Y*.009,.026,INK,Vector3(-PI/2.,angle,0),true)
	# An instrument pair over the bed records the archive connection.
	for k in [-1,1]:
		var corner=Vector3(-5.067,2.349,2.043+k*.397)
		box(corner,Vector3(.119,.237,.293),INK)
		box(corner+X*.065,Vector3(.016,.215,.063),GOLD)
		for j in range(3):box(corner+Y*(j-1)*.043+X*.075,Vector3(.012,.021,.159),EDGE)

func setup_panels():
	var p=LOG+X*.252+Z*.006
	start_batch()
	box(p,Vector3(.785,.439,.006),Color("#081933",.2))
	for i in [-1,1]:
		box(p+Y*.211*i+Z*.007,Vector3(.771,.004,.004),SEA)
		for j in 3:
			box(p+X*i*(.339-.016*j)+Y*.166+Z*.009,Vector3(.009,.026,.005),GOLD,Basis(Z,-.45))
	for j in range(15):
		box(p+Y*(.187-j*.027)+Z*.005,Vector3(.764,.001,.004),Color("#11233b",.2))
	pc=finish_batch("Directory")
	for i in 3:
		var pos=p+Y*[.154,.043,-.072][i]+Z*.017
		headers.append(label("",pos,[.043,.092,.044][i],FROST,Vector3.ZERO,i!=1))
	start_batch()
	for i in 32:
		var x=(i-15.5)*.0202
		var h=.011+.035*absf(cos(i*.7)*sin(i*.49))
		box(X*x,Vector3(.013,h,.006),SEA if i<24 else GOLD)
	wave=finish_batch("Signal")
	wave.position=p-Y*.159+Z*.014
	start_batch()
	box(Vector3.ZERO,Vector3(.09,.006,.006),WARM)
	prompt=finish_batch("Scanning")
	prompt.position=LOG-Y*.243+Z*.016
	set_text([],SEA)

func set_text(lines:Array,tint:Color):
	pc.visible=not lines.is_empty()
	wave.visible=pc.visible
	prompt.visible=pc.visible
	for i in headers.size():
		var row=headers[i]
		row.visible=pc.visible
		if not pc.visible:continue
		row.text=lines[i]
		row.modulate=Color(tint if i!=1 else FROST,1.)
		# Keep all readouts within the physical edges of the monitor.
		var width=row.font.get_string_size(row.text,HORIZONTAL_ALIGNMENT_LEFT,-1,80).x*row.pixel_size
		row.scale=Vector3.ONE*minf(1.,(.571 if i==0 else .71)/maxf(.01,width))

func skyway():
	# Suspended line visible beyond the wet glass after leaving Research.
	for j in 2:
		var y=1.341-j*.118
		box(Vector3(-1.,y,-9.614),Vector3(35.,.101,.491),INK)
		box(Vector3(-1.,y+.024,-9.358),Vector3(34.,.026,.02),GOLD if j else SEA)
	for i in range(-10,11):
		box(Vector3(i*1.57,1.294,-9.355),Vector3(.049,.20,.049),STEEL,Basis(Z,.46))
	for i in range(-4,5):
		var p=Vector3(i*7.17+1.07,-1.627,-9.59)
		box(p,Vector3(.35,5.461,.636),BASE)
		for k in [-1,1]:
			rod(p+Y*2.,p+X*.673*k+Y*2.89,.077,STEEL)
		box(p+Y*2.194+Z*.321,Vector3(.318,.097,.021),WARM)

func express():
	start_batch()
	var tone=[SEA,AMBER,SEA,SEA][chapter]
	if ending=="audit":tone=VIOLET
	if ending=="isolate":tone=EDGE
	for i in range(-1,2):
		var p=Vector3(i*3.49,0,0)
		box(p,Vector3(3.396,.653,.711),STEEL)
		box(p+Y*.289,Vector3(3.217,.179,.639),INK)
		box(p-Y*.243+Z*.378,Vector3(3.383,.077,.061),tone)
		box(p+Y*.236+Z*.379,Vector3(3.383,.041,.061),GOLD)
		for j in 11:
			var s=p+X*(j-5)*.296+Z*.37
			box(s,Vector3(.281,.331,.059),INK)
			box(s+Z*.034+Y*.021,Vector3(.241,.205,.031),tone if j%5!=0 else FROST)
			if (i+j)%3==1:box(s+Z*.06-Y*.054,Vector3(.12,.097,.013),BASE)
		for k in [-1,1]:
			box(p+X*k*1.161-Y*.338,Vector3(.576,.193,.45),INK)
			box(p+X*k*1.691,Vector3(.12,.491,.527),INK)
		if i==1:
			box(p+X*1.737-Y*.021,Vector3(.578,.489,.708),BASE,Basis(Z,-.695))
			box(p+X*1.946-Y*.267+Z*.333,Vector3(.283,.069,.036),FROST)
	commuter=finish_batch("SkylineExpress")
	commuter.position=Vector3(-2.6,1.847,-9.605)
	if ending=="link":
		for j in 3:
			var pos=Vector3(-8.1+j*6.16,2.539+(j%2)*1.663,-13.9)
			start_batch()
			box(pos,Vector3(3.22,1.454,.052),INK)
			box(pos+Y*.611+Z*.076,Vector3(3.017,.038,.064),PINK)
			box(pos-Y*.611+Z*.076,Vector3(3.017,.038,.064),PINK)
			finish_batch("Relay")
			label("L I N A",pos+Z*.126,.493,FROST)
			glow(pos+Z*.25,5.024,2.604,PINK)

func restore():
	if repaired:return
	set_repaired(true)
	age=0.
	screen.visible=false
	panel_title.visible=false
	panel_caption.visible=false
	for l in panel_codes:l.visible=false
	cabin_sign.modulate=Color(SEA,1.)
	tick(0.)

func _activate():
	screen.visible=true
	panel_title.visible=true
	panel_caption.visible=true
	panel_title.text="ONLINE"
	panel_caption.text=["RESEARCH    01","DISPATCH    02","VAULT    00","HABITAT    17"][chapter]
	panel_title.modulate=Color(SEA,1.)
	for l in panel_codes:l.visible=true
	for i in range(3):
		if chapter>=i:
			section_labels[i].text="OPEN"
			section_labels[i].modulate=Color(SEA,1.)

func _reveal():
	if ending in END_STATE:
		set_text(END_STATE[ending],VIOLET if ending=="audit" else SEA)
	elif chapter==0:
		set_text(["UNAUTHORIZED PROCESS","PID   317","IDENTITY    /    LINA"],ALERT)
	elif chapter==1:
		set_text(["ACTIVE INSTANCES","317  /  318","TRANSIT    ON HOLD"],AMBER)
	elif chapter==2:
		set_text(["TRANSIT RESTORED","03 : 18","LOCAL CLOCK    -01"],SEA)
	else:
		set_text(["NEXUS SYSTEM","ONLINE","PLAYER   UNKNOWN"],SEA)

func postscript():
	post=true
	post_time=0.
	set_text(["NEXUS SYSTEM RESTORED","02   ACTIVE","CONSCIOUSNESSES"],SEA)

func tick(delta:float):
	super.tick(delta)
	if repaired:age+=delta
	var power=smoothstep(.28,1.9,age)
	metal.set_shader_parameter("recovery",power)
	metal.set_shader_parameter("blackout",clampf(dim+.235*(1.-power),0.,1.))
	blade.rotation.x=fposmod(blade.rotation.x+5.18*delta*smoothstep(.34,2.09,age),TAU)
	bearing.rotation.x=fposmod(age*.95,TAU)
	progress.visible=age>.38
	progress.scale.z=maxf(.004,smoothstep(.38,2.59,age))
	dots.scale.x=.84+.16*cos(clock*PI)
	if age>=.92 and sections==0:
		_activate()
		sections=1
	if age>=2.35 and sections==1:
		if not post:_reveal()
		sections=2
	if wave.visible:
		wave.scale.y=1.08+.28*sin(clock*4.65)
		prompt.position.x=LOG.x+.253+.345*sin(clock*1.68)
	if chapter>=2:
		commuter.position.x=fposmod(clock*4.438+19.,47.)-23.5
	if post:
		var previous=post_time
		post_time+=delta
		if previous<1.2 and post_time>=1.2:
			set_text(["UNKNOWN PROCESS","PLAYER","IDENTITY  UNVERIFIED"],AMBER)
		if previous<4.8 and post_time>=4.8:
			set_text(["INITIALIZING","N E X U S","NEXT SESSION   ..."],VIOLET)

func facade():
	# Outside the same window: the player can see the furniture, clock casing
	# and moving lift from the street instead of cutting away to a still.
	var outer=Y*PI
	for i in range(-2,3):
		var dy=i*3.87
		var level=Vector3(0,dy,-4.4)
		box(level+X*(-2.454)-Y*.047,Vector3(6.852,.488,.86),BASE)
		box(level+X*(-2.454)+Y*.168-Z*.208,Vector3(6.614,.101,.477),INK)
		box(level+X*(-2.454)+Y*.141-Z*.464,Vector3(6.392,.044,.033),SEA if i==0 else EDGE)
		for j in range(7):
			var p=level-X*(j-.513)-Z*.462
			box(p,Vector3(.362,.101,.063),STEEL)
			box(p-Z*.045,Vector3(.132,.074,.049),INK)
		if i!=0:
			var window=level+Vector3(-2.39,1.891,-.015)
			box(window,Vector3(6.682,3.39,.147),INK)
			for j in range(4):
				var x=(j-1.5)*1.565
				var base=window+X*x-Z*.097
				box(base,Vector3(1.48,2.954,.062),BASE if j==0 else STEEL)
				for k in range(10):
					var glass=base+Y*(1.347-.302*k)-Z*.034
					box(glass,Vector3(1.356,.243,.057),BASE if k%3==1 else INK)
					if (k+j+i)%8==0:
						box(glass-Z*.044,Vector3(1.281,.116,.029),WARM if j%3!=0 else SEA)
				box(base+Y*1.503-Z*.12,Vector3(1.526,.152,.419),STEEL)
				box(base+Y*1.414-Z*.338,Vector3(1.383,.037,.052),PINK if i%2 else SEA)
		var sig=Vector3(1.049,1.903+dy,-6.526)
		box(sig,Vector3(.825,3.836,1.126),BASE)
		box(sig-Z*.589,Vector3(.715,3.128,.267),INK)
		for z in [-1,1]:
			box(sig-Z*.723+X*.306*z,Vector3(.048,3.153,.073),STEEL)
		for j in range(9):
			box(sig-Z*.747+Y*(.299+.099*j),Vector3(.464,.049,.033),EDGE if j!=0 else GOLD)
		if i==0:
			label("N X",sig-Z*.766+Y*1.297,.178,WARM,outer)
			label("17",sig-Z*.766-Y*.087,.354,FROST,outer)
			label("03  /  17",sig-Z*.766-Y*1.043,.082,SEA,outer,true)
			box(sig-Z*.755-Y*.465,Vector3(.561,.098,.053),GOLD)
			for j in 5:
				box(sig-Z*.756-Y*.729+X*(j-2)*.09,Vector3(.045,.192,.053),STEEL,Basis(Z,.464))
			box(sig-Z*.755-Y*1.306,Vector3(.566,.051,.057),GOLD)
		else:
			box(sig-Z*.755,Vector3(.557,.278,.057),EDGE)
			for j in 4:
				box(sig-Z*.756-Y*(.55+.134*j),Vector3(.375,.071,.065),GOLD if j==1 else BASE)
		for k in [-1,1]:
			var post=level+X*(-2.433+3.246*k)-Z*.277+Y*1.85
			box(post,Vector3(.361,3.83,.667),INK)
			box(post-Z*.343,Vector3(.217,3.806,.039),STEEL)
			box(post-Z*.375,Vector3(.068,2.804,.041),SEA if k<0 else EDGE)
			for t in [-1,1]:
				box(post-Z*.267+Y*1.667*t,Vector3(.703,.445,.532),BASE)
				box(post-Z*.565+Y*1.637*t,Vector3(.472,.171,.098),GOLD)
				for j in range(4):
					box(post-Z*.627+Y*1.637*t+X*.092*(j-1.5),Vector3(.044,.159,.04),INK,Basis(Z,.39))
	# Thick frames, condensate line and red beacons above apartment 317.
	box(Vector3(-2.448,3.457,-4.403),Vector3(6.538,.183,.263),STEEL)
	for x in [-4.933,-1.264]:
		box(Vector3(x,3.477,-4.572),Vector3(.288,.168,.17),INK)
		box(Vector3(x,3.477,-4.668),Vector3(.182,.078,.052),PINK)
	for i in 4:
		rod(Vector3(-5.41,3.521+i*.041,-4.657),Vector3(.679,3.521+i*.041,-4.657),.026,BASE,6)
	box(Vector3(-2.469,.332,-4.592),Vector3(6.415,.184,.326),BASE)
	label("R E S I D E N C E    /    3 1 7",Vector3(-2.427,.334,-4.767),.106,IVORY,outer,true)
