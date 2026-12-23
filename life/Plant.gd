extends RefCounted
## One CPU, one saved PCB per process and one FIFO mailbox.
## Fork creates a new process with a copied register snapshot and separate memory.
## An unfinished process leaving the CPU saves its registers into its own PCB.
## We charge 2 ticks per actual PID change, excluding initial dispatch and idle.
const STATES := ["NEW","READY","RUNNING","WAITING","TERMINATED"]
const PARENT := 317
const CHILD := 318
const DATA := ["LI","NA","03","17"]
const REPAIRS := [[158,3],[142,7],[151,4]]
const ACTIONS := [
	["admit","dispatch","read","done","irq","exit"],
	["fork","irq","dispatch","a","b","c"],
	["w54","w317","w210","run318"],
	["a_io","a_run","a_done","b_io","b_run","b_done"],
	["send","receive"],
	["p317","p318","p319","post","exit","collect","join"]
]
var s: Dictionary
var mission: int
var history: Array[Dictionary]=[]
var error: String

func make_process(pid:int,ppid:int,pc:int=142,r0:int=7)->void:
	s.procs[pid]={"pid":pid,"parent":ppid,"state":0,"pc":pc,"r0":r0,"r1":0,"priority":3,
		"memory":pid*64,"io":"-","threads":1,"status":-1,"zombie":false,"corrupt":false}

func admit(pid:int)->bool:
	if not s.procs.has(pid) or s.procs[pid].state!=0: return false
	s.procs[pid].state=1
	s.ready.append(pid)
	return true

func dispatch(pid:int)->bool:
	if s.run!=0 or not s.ready.has(pid) or s.procs[pid].corrupt: return false
	var p:Dictionary=s.procs[pid]
	if s.last!=0 and s.last!=pid:
		s.switches+=1
		s.ticks+=2
	s.cpu={"pc":p.pc,"r0":p.r0,"r1":p.r1}
	s.run=pid
	s.last=pid
	p.state=2
	s.ready.erase(pid)
	return true

func leave_cpu(state:int)->bool:
	if s.run==0 or not state in [1,3,4]:return false
	var p:Dictionary=s.procs[s.run]
	p.pc=s.cpu.pc
	p.r0=s.cpu.r0
	p.r1=s.cpu.r1
	p.state=state
	if state==1:
		s.ready.append(s.run)
	elif state==3:
		p.io="DISK"
		s.waiting.append(s.run)
	else:
		p.status=0
		p.zombie=s.procs.has(p.parent)
		# Exit frees execution resources. A zombie retains only a status record.
		p.memory=0
		p.threads=0
	s.run=0
	s.cpu={}
	return true

func finish_io(pid:int)->bool:
	if not s.waiting.has(pid): return false
	s.waiting.erase(pid)
	s.ready.append(pid)
	s.procs[pid].state=1
	s.procs[pid].io="-"
	return true

func fork(pid:int)->bool:
	if s.run==0 or s.procs.has(pid): return false
	# Snapshot immediately after fork() returns. Return value is in R1.
	make_process(pid,s.run,s.cpu.pc,s.cpu.r0)
	s.cpu.r1=pid
	return true

func reap(pid:int)->bool:
	if s.run==0 or not s.procs.has(pid):return false
	var p:Dictionary=s.procs[pid]
	if p.parent!=s.run or not p.zombie:return false
	s.collected[pid]=p.status
	s.procs.erase(pid)
	return true

func reset(which:int)->void:
	mission=which
	error=""
	history.clear()
	s={"procs":{},"ready":[],"waiting":[],"cpu":{},"run":0,"last":0,"switches":0,"ticks":0,
		"collected":{},"preempted":false,"read":false,"saved":false,"repaired":false,"clones":[],
		"box":[],"sent":[],"got":[],"fragments":{},"won":false,"moves":0}
	make_process(PARENT,1)
	if mission==0:return
	admit(PARENT)
	dispatch(PARENT)
	if mission==1:return
	if mission==2:
		for id in [54,210]:
			make_process(id,1,52,2)
			admit(id)
		fork(CHILD)
		admit(CHILD)
		leave_cpu(1)
		dispatch(CHILD)
		leave_cpu(4)
		dispatch(54)
	elif mission==3:
		for i in 2:
			var pid:=PARENT+i
			if i==1:
				make_process(pid,1)
				admit(pid)
			s.procs[pid].threads=2
			s.clones.append({"pid":pid,"code":"0xFE00","data":0,"read":false,"done":false,"blocked":false,
				"second":false,"parallel":false,"threads":[{"pc":142,"r0":7,"sp":"0x80"},{"pc":266,"r0":4,"sp":"0xA0"}]})
	elif mission==4:
		make_process(CHILD,1,84,9)
		admit(CHILD)
	else:
		fork(318)
		admit(318)
		fork(319)
		admit(319)
		leave_cpu(1)
		s.saved=true
	s.switches=0
	s.ticks=0

func undo()->bool:
	if history.is_empty():return false
	s=history.pop_back()
	error=""
	return true

func reason(why:String)->bool:
	error=why
	return false

func apply(action:int)->bool:
	error=""
	if s.won or action<0 or action>=ACTIONS[mission].size():return reason("inactive")
	var past:=s.duplicate(true)
	var ok:bool
	match mission:
		0:ok=life(action)
		1:ok=pcb(action)
		2:ok=ledger(action)
		3:ok=clones(action)
		4:ok=relay(action)
		5:ok=identity(action)
	if ok:
		s.moves+=1
		if history.size()>=64:history.pop_front()
		history.append(past)
	else:
		s=past
		if error=="":error="inactive"
	return ok

func life(a:int)->bool:
	match a:
		0: return admit(PARENT) or reason("not_new")
		1: return dispatch(PARENT) or reason("not_ready")
		2:
			if s.run==0:return reason("not_running")
			s.cpu.pc+=1
			return leave_cpu(3)
		3:
			if not finish_io(PARENT):return reason("no_io")
			s.read=true
			return true
		4:
			if s.run==0:return reason("not_running")
			s.preempted=true
			return leave_cpu(1)
		5:
			if s.run==0:return reason("not_running")
			if not s.read or not s.preempted:return reason("unfinished")
			s.won=leave_cpu(4)
			return s.won
	return false

func pcb(a:int)->bool:
	match a:
		0:
			if not fork(CHILD):return reason("fork_err")
			return admit(CHILD)
		1:
			if not s.procs.has(CHILD):return reason("need_fork")
			if s.run==0:return reason("not_running")
			if s.run==PARENT:
				leave_cpu(1)
				var p:Dictionary=s.procs[PARENT]
				s.snapshot=[p.pc,p.r0]
				p.corrupt=true
				p.pc=-1
				p.r0=-1
				s.saved=true
			else:
				# Child advances independently. Parent record must stay unchanged.
				s.cpu.pc+=9
				s.cpu.r0=4
				leave_cpu(1)
			return true
		2:
			if s.run!=0:return reason("busy")
			var pid:int=s.ready.front()
			if not dispatch(pid):return reason("corrupt")
			if pid==PARENT:
				s.won=s.cpu.pc==142 and s.cpu.r0==7 and s.cpu.r1==CHILD
			return true
		_:
			if not s.saved or s.repaired:return reason("no_damage")
			if REPAIRS[a-3]!=s.snapshot:return reason("wrong_bank")
			var p:Dictionary=s.procs[PARENT]
			p.pc=REPAIRS[a-3][0]
			p.r0=REPAIRS[a-3][1]
			p.corrupt=false
			s.repaired=true
			return true

func select_cpu(pid:int)->bool:
	if pid==s.run:return true
	if not s.ready.has(pid):return false
	if s.run!=0:leave_cpu(1)
	return dispatch(pid)

func ledger(a:int)->bool:
	if a==3:return reason("zombie")
	# Each lever invokes a waitpid(318) from the selected caller.
	var caller:int=[54,317,210][a]
	if caller!=s.procs[CHILD].parent:return reason("not_parent")
	if not select_cpu(caller):return false
	s.won=reap(CHILD)
	return s.won

func clones(a:int)->bool:
	var i:=0 if a<3 else 1
	var part:Dictionary=s.clones[i]
	var cmd:=a%3
	match cmd:
		0:
			if part.read:return reason("again")
			select_cpu(part.pid)
			part.read=true
			part.blocked=true
			part.threads[0].pc+=1
			s.procs[part.pid].io="DISK"
			if i==0:leave_cpu(3)
			else:leave_cpu(1)
		1:
			if not part.read:return reason("read_first")
			if part.second:return reason("again")
			if i==0 and part.blocked:return reason("one_kernel")
			select_cpu(part.pid)
			part.second=true
			part.parallel=part.blocked
			part.threads[1].pc+=1
			part.threads[1].r0+=1
			part.data+=1
		2:
			if not part.blocked:return reason("no_io")
			if i==1 and not part.second:return reason("show_progress")
			if i==0:finish_io(part.pid)
			s.procs[part.pid].io="-"
			part.blocked=false
			part.done=true
			part.threads[0].r0=0
	s.won=s.clones.all(func(c):return c.done and c.second) and s.clones[1].parallel
	return true

func relay(a:int)->bool:
	# Nonblocking send/receive. A full/empty mailbox changes no state.
	if a==0:
		if s.sent.size()==DATA.size():return reason("all_sent")
		if s.box.size()==2:return reason("full")
		select_cpu(PARENT)
		var part:String=DATA[s.sent.size()]
		s.box.append(part)
		s.sent.append(part)
	else:
		if s.box.is_empty():return reason("empty")
		select_cpu(CHILD)
		s.got.append(s.box.pop_front())
	s.cpu.pc+=1
	s.won=s.got==DATA
	return true

func identity(a:int)->bool:
	if a<3:
		var pid:=PARENT+a
		if pid==s.run:return reason("already")
		if not select_cpu(pid):return reason("zombie")
		return true
	if s.run==0:return reason("idle")
	match a:
		3:
			if s.run==PARENT:return reason("not_sender")
			if s.run in s.sent:return reason("again")
			s.box.append({"pid":s.run,"fragment":"LI" if s.run==CHILD else "NA"})
			s.sent.append(s.run)
			s.cpu.pc+=1
		4:
			if s.run==PARENT or s.run not in s.sent:return reason("early_exit")
			leave_cpu(4)
		5:
			if s.run!=PARENT:return reason("not_parent")
			if s.box.is_empty():return reason("empty")
			var msg:Dictionary=s.box.pop_front()
			s.fragments[msg.pid]=msg.fragment
			s.cpu.pc+=1
		6:
			if s.run!=PARENT:return reason("not_parent")
			if not s.procs[CHILD].zombie or not s.procs[319].zombie:return reason("no_exit")
			if s.fragments.size()!=2:return reason("more_data")
			if s.cpu.pc!=144 or s.cpu.r0!=7:return reason("wrong_bank")
			if not reap(CHILD) or not reap(319):return false
			s.won=s.fragments[318]+s.fragments[319]=="LINA"
	return true

## A guided move recomputed after every event. No scene may replace this
## function with direct state edits during the demonstration.
func guide()->int:
	if s.won:return -1
	match mission:
		0:
			match s.procs[PARENT].state:
				0:return 0
				1:return 1
				2:return 2 if not s.read else (4 if not s.preempted else 5)
				3:return 3
		1:
			if not s.procs.has(CHILD):return 0
			if s.run!=0:return 1
			if s.ready.front()==PARENT and not s.repaired:return 4
			return 2
		2:return 1
		3:
			for i in 2:
				var c:Dictionary=s.clones[i]
				if not c.read:return 3*i
				if c.blocked and i==0:return 2
				if not c.second:return 3*i+1
				if c.blocked:return 3*i+2
		4:return 0 if s.sent.size()<DATA.size() and s.box.size()<2 else 1
		5:
			for pid in [318,319]:
				if s.procs[pid].zombie:continue
				if s.run!=pid:return pid-PARENT
				return 4 if pid in s.sent else 3
			if s.run!=PARENT:return 0
			return 5 if not s.box.is_empty() else 6
	return -1
