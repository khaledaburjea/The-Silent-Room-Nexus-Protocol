extends RefCounted
## Versioned, offline-only profile. Commit the replacement before retiring backup data.
const VERSION=3
const MAX_MISSION=[4,5,8,7]
const DEFAULTS={"lang":"ar","master":90,"music":74,"effects":84,"ambience":77,"dialogue":100,
	"size":24,"sensitivity":100,"motion":false,"flashes":false,"quality":1,"relaxed":false,
	"interact":KEY_E,"guide":KEY_G,"forward":KEY_W,"back":KEY_S,"left":KEY_A,"right":KEY_D}
var options:Dictionary=DEFAULTS.duplicate(true)
var file:="user://nexus-v3.json"
var run:Dictionary={}
var records:Dictionary={}
var endings:Array=[]
var chapter_open:=0
var fallback:=false
var writes:=true
var future:=false

func fresh(c:=0)->Dictionary:
	return {"chapter":c,"phase":"explore","mission":0,"evidence":{},"radio":[],"results":{},"ending":"","completed":[]}

func legal(d)->bool:
	if not (d is Dictionary):return false
	if d.is_empty():return true
	for key in ["chapter","phase","mission","evidence","radio","results","ending","completed"]:
		if not d.has(key):return false
	if typeof(d.chapter) not in [TYPE_FLOAT,TYPE_INT] or typeof(d.mission) not in [TYPE_FLOAT,TYPE_INT]:return false
	if d.chapter<0 or d.chapter>3 or d.chapter!=floor(d.chapter) or d.mission<0 or d.mission>MAX_MISSION[int(d.chapter)] or d.mission!=floor(d.mission):return false
	if d.phase not in ["explore","board","restored","hub","end"]:return false
	if not (d.evidence is Dictionary and d.results is Dictionary and d.radio is Array and d.completed is Array and d.ending is String):return false
	if not (d.get("quick",false) is bool and d.get("ledger",{}) is Dictionary):return false
	if d.phase=="end" and (d.chapter!=3 or d.ending not in ["link","isolate","audit","haven"]):return false
	if d.get("quick",false) and d.phase=="board" and not int(d.mission) in preload("res://core/Atlas.gd").QUICK[int(d.chapter)]:return false
	for flag in d.evidence:
		if flag=="vault_checkpoint":
			if not d.evidence[flag] is Dictionary:return false
		elif not d.evidence[flag] is bool:return false
	if d.phase=="board" and d.chapter==2 and not d.evidence.get("rescue",false):return false
	for ch in d.completed:
		if not typeof(ch) in [TYPE_INT,TYPE_FLOAT] or ch!=floor(ch) or ch<0 or ch>3:return false
	if d.phase=="hub" and int(d.chapter)>2:return false
	for k in d.results:
		if not d.results[k] is Dictionary or k not in ["0","1","2","3"]:return false
		for key in ["mistakes","hints","resets","seconds"]:
			if typeof(d.results[k].get(key,0)) not in [TYPE_INT,TYPE_FLOAT]:return false
	for k in d.radio:
		if not k is String:return false
	return true

func read():
	fallback=false
	future=false
	run={}
	records={}
	endings=[]
	chapter_open=0
	options=DEFAULTS.duplicate(true)
	for path in [file,file+".prev"]:
		if not FileAccess.file_exists(path):continue
		var parser=JSON.new()
		if parser.parse(FileAccess.get_file_as_string(path))!=OK:
			fallback=true
			continue
		var d=parser.data
		if not d is Dictionary or d.get("schema",-1)!=VERSION:
			if d is Dictionary and path==file and str(d.get("schema",-1)).to_float()>VERSION:future=true
			fallback=true
			continue
		if not legal(d.get("run")) or not d.get("options") is Dictionary:
			fallback=true
			continue
		for k in DEFAULTS:
			var value=d.options.get(k,DEFAULTS[k])
			if k=="lang":
				if value in ["ar","en"]: options.lang=value
			elif DEFAULTS[k] is bool:
				if value is bool: options[k]=value
			elif typeof(value) in [TYPE_FLOAT,TYPE_INT]:
				if k in ["guide","interact","forward","back","left","right"]:
					if int(value)>0 and int(value)<33554432: options[k]=int(value)
				else: options[k]=clampi(int(value),0,200 if k=="sensitivity" else 100)
		var actions=preload("res://core/Atlas.gd").KEYS
		var seen=[]
		for action in actions:
			if options[action] in seen or options[action] in [KEY_TAB,KEY_P,KEY_ESCAPE,KEY_ENTER,KEY_M,KEY_F11,KEY_1,KEY_2,KEY_3,KEY_4,KEY_SPACE,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
				for key in actions:options[key]=DEFAULTS[key]
				break
			seen.append(options[action])
		options.size=clampi(options.size,20,32)
		options.sensitivity=maxi(options.sensitivity,25)
		options.quality=clampi(options.quality,0,2)
		run=d.run
		if run:
			run.chapter=int(run.chapter)
			run.mission=int(run.mission)
		var archive=d.get("records",{})
		if archive is Dictionary:
			for k in archive:
				if typeof(archive[k]) in [TYPE_INT,TYPE_FLOAT]:records[k]=maxi(0,int(archive[k]))
		var ends=d.get("endings",[])
		if ends is Array:endings=ends.filter(func(k):return k in ["link","isolate","haven","audit"])
		chapter_open=clampi(int(str(d.get("open",0))),0,3)
		return

func save()->bool:
	if not writes or future or not legal(run):return false
	var data={"schema":VERSION,"options":options,"run":run,"open":chapter_open,"records":records,"endings":endings}
	var temp=file+".tmp"
	var f=FileAccess.open(temp,FileAccess.WRITE)
	if not f:return false
	f.store_string(JSON.stringify(data))
	f.flush()
	var result=f.get_error()
	f.close()
	if result!=OK or JSON.parse_string(FileAccess.get_file_as_string(temp))==null:return false
	if FileAccess.file_exists(file) and not fallback:
		if DirAccess.rename_absolute(file,file+".prev")!=OK:return false
	if DirAccess.rename_absolute(temp,file)!=OK:return false
	fallback=false
	return true
