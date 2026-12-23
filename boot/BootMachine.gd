extends RefCounted
## A single-core, fixed-tick teaching machine. Only user execution consumes a
## slice here. A trap latches the return PC in hardware, then the interrupt
## prologue saves the rest of the context in software. No nested interrupts.
const COLD = ["firmware","hardware","loader","kernel","init","services","session"]
const PANELS = {
	"boot":["loader","session","firmware","init","services","hardware","kernel"],
	"calls":["proc","file","dev","info","comm","protect"],
	"gate":["return","reject","call","drive","access","direct"],
	"irq":["ack","timer","save","resume","device","dispatch"]
}
const CALLS = [
	["fork", "proc"], ["open", "file"], ["clock_gettime","info"], ["read","file"],
	["access", "protect"], ["ioctl","dev"], ["sendmsg","comm"], ["exit","proc"]
]
const AFTER = [7,8,8,9,14]
const SLICE = 3
var s:Dictionary
var history:Array[Dictionary]=[]

func setup(number:int):
	history.clear()
	s={"mission":number, "phase":"boot", "bank":"boot","steps":0, "mode":"ROM",
		"services":0,"route":0, "active":17,"pc":301, "register":7, "ticks":SLICE,
		"irq":"","pending":"","latched_pc":0, "prologue":false, "contexts":{31:[91,5]},
		"access":"", "fan":false, "denied":0,"completed_io":0,"switches":0,
		"return_to":17, "ack":false, "lit":[], "log":[]}
	if number==0: return
	s.mode="USER"
	match number:
		1: _panel("calls","route")
		2: _panel("gate","call")
		3: _raise_interrupt("device")
		4: _panel("calls","route")

func actions()->Array:
	return PANELS[s.bank]

func total()->int:
	return AFTER[s.mission]

func _panel(bank:String,phase:String):
	s.bank=bank
	s.phase=phase
	s.lit=[]

func undo()->bool:
	if history.is_empty(): return false
	s=history.pop_back()
	return true

func request()->Array:
	if s.mission==4:
		return ["ioctl","dev"] if s.route==0 else ["sendmsg","comm"]
	return CALLS[mini(CALLS.size()-1,s.route)]

func suggested()->String:
	match s.phase:
		"boot": return COLD[s.steps]
		"route": return request()[1]
		"vector": return s.irq
		"running","done": return ""
		_: return s.phase

func _raise_interrupt(source:String):
	s.pending=source
	s.irq=source
	s.mode="KERNEL"
	s.latched_pc=s.pc
	s.return_to=s.active
	s.prologue=false
	s.ack=false
	_panel("irq","save")

func tick()->bool:
	if s.phase!="running" or s.mode!="USER": return false
	s.pc+=1
	s.register+=2
	s.ticks-=1
	if s.mission==4 and s.completed_io==0 and s.ticks==2:
		_raise_interrupt("device")
	elif s.ticks==0:
		_raise_interrupt("timer")
	return true

func _refusal(a:String)->String:
	if s.phase in ["running","done"]: return "hold"
	if not a in actions(): return "absent"
	match s.bank:
		"boot": return "powered" if a in s.lit else "order"
		"calls": return "misroute"
		"gate":
			if a=="direct": return "privileged"
			if s.mode=="USER": return "trap"
			if a=="drive" and s.access=="blocked": return "violation"
			if a=="return": return "unfinished"
			if s.access=="": return "unchecked"
			if a=="reject" and s.access=="allowed": return "permitted"
			return "state"
		"irq":
			if s.phase=="save": return "save_first"
			if a in ["device","timer"] and s.phase=="vector": return "wrong_irq"
			if a=="dispatch" and s.irq!="timer": return "no_switch"
			if a=="resume" and s.phase=="dispatch": return "starve"
			if a=="resume" and not s.ack: return "no_ack"
			if a=="ack" and s.phase=="vector": return "no_vector"
			return "state"
	return "absent"

## Returns an empty string on success or a stable reason code on refusal.
## Failed requests leave the live machine and its rewind log untouched.
func apply(a:String)->String:
	if a.is_empty() or a!=suggested(): return _refusal(a)
	history.append(s.duplicate(true))
	s.log.append(a)
	s.lit.append(a)
	s.steps+=1
	match s.phase:
		"boot":
			if a=="kernel": s.mode="KERNEL"
			if a=="session":
				s.mode="USER"
				s.phase="done"
		"route":
			s.route+=1
			if s.mission==4 and s.route==1:
				# Expanding the selected device syscall into visible stages.
				s.mode="KERNEL"
				_panel("gate","access")
			else:
				# Ordinary calls are abstracted as one complete kernel service.
				s.services+=1
				if s.mission==4 or s.route==CALLS.size(): s.phase="done"
				if s.phase!="done" and a in actions(): s.lit.erase(a)
		"call":
			s.mode="KERNEL"
			s.phase="access"
		"access":
			s.access="blocked" if s.active==17 and s.mission==2 else "allowed"
			s.phase="reject" if s.access=="blocked" else "drive"
		"reject":
			s.denied+=1
			s.phase="return"
		"drive":
			s.fan=true
			s.phase="return"
		"return":
			s.mode="USER"
			s.services+=1
			if s.mission==4:
				_panel("irq","running")
			elif s.denied==1 and not s.fan:
				s.active=22
				s.access=""
				_panel("gate","call")
			else: s.phase="done"
		"save":
			s.contexts[s.active]=[s.latched_pc,s.register]
			s.prologue=true
			s.phase="vector"
		"vector":
			if s.irq=="device": s.completed_io+=1
			s.phase="ack"
		"ack":
			s.pending=""
			s.ack=true
			s.phase="dispatch" if s.irq=="timer" else "resume"
		"dispatch":
			s.switches+=1
			s.return_to=31
			s.ticks=SLICE
			s.phase="resume"
		"resume":
			s.active=s.return_to
			s.pc=s.contexts[s.active][0]
			s.register=s.contexts[s.active][1]
			s.mode="USER"
			s.prologue=false
			if s.irq=="device": _panel("irq","running")
			elif s.mission==4: _panel("calls","route")
			else: s.phase="done"
			s.irq=""
	return ""
