extends RefCounted
## Discrete chamber operations are shared by mouse, keyboard, hints and playback.
const R=preload("res://vault/Resources.gd")
const VALVES=[2,0,3,1]
const METHODS=[3,0,1,2] # order, share, all at once, reclaim
var mission:int
var state:Dictionary
var logbook:Array=[]
var feedback=""
var mistake=false

func setup(level:int):
	mission=level
	logbook.clear()
	feedback=""
	mistake=false
	state={"phase":0,"order":[],"done":false,"selection":[],"method":-1,"ledger":{},"report":"","cost":0}
	match mission:
		2:state.ledger=R.RACK.duplicate(true)
		3:state.ledger=R.bank()
		4:state.ledger=R.order_state(0)
		5:state.ledger=R.SCAN.duplicate(true)
		6:state.ledger=R.RECOVERY.duplicate(true)
		7:
			state.ledger=R.bank()
			state.pcb=[{"state":"READY","burst":6},{"state":"READY","burst":2},{"state":"WAIT","burst":1}]
			state.privilege="USER"

func undo():
	if not logbook.is_empty(): state=logbook.pop_back()
	feedback=""
	mistake=false

func schedule()->int:
	var eligible=-1
	for i in state.pcb.size():
		var p=state.pcb[i]
		if p.state=="READY" and (eligible<0 or p.burst<state.pcb[eligible].burst):eligible=i
	return eligible

func job()->Array:
	return R.ORDERS[0 if mission==7 else state.phase]

func solution()->int:
	var s=state
	if s.done:return -1
	match mission:
		1:return METHODS.find(VALVES[s.phase])
		2,3:
			for i in s.ledger.allocation.size():
				if s.order.has(i): continue
				var target=s.ledger.need if mission==3 else s.ledger.request
				if R.fits(target[i],s.ledger.available): return i
		4:return R.ACTIONS.find(R.request(s.ledger,job()[0],job()[1]).status)
		5:
			var dead=R.scan(s.ledger,true).stuck
			for i in 5:
				if dead.has(i)!=s.selection.has(i):return i
			return 5
		6:
			if s.phase==0:return 1
			return [0,2,1][s.method]
		7:
			match s.phase:
				0,3:return schedule()
				1:return 1
				2:return 2
				4:return R.ACTIONS.find(R.request(s.ledger,job()[0],job()[1]).status)
				5:
					for i in 3:
						if s.selection.has(i)!=R.scan(s.ledger,true).stuck.has(i):return i
					return 3
				6:return 2
	return -1

func reject(reason:String):
	feedback=reason
	mistake=true

func _select(i:int):
	var s=state
	if i==s.ledger.allocation.size():
		var proof=R.scan(s.ledger,true)
		if proof.stuck!=s.selection:
			reject("dead_wrong")
			return
		s.trace=proof.order
		if mission==7:
			s.channel_dead=s.selection.duplicate()
			s.selection.clear()
		s.report="detected"
		s.phase+=1
		feedback="detected"
		if mission==5:s.done=true
	elif s.selection.has(i):s.selection.erase(i)
	else:
		s.selection.append(i)
		s.selection.sort()

func apply(i:int):
	mistake=false
	feedback=""
	var s=state
	if i<0 or s.done:return
	var prev=s.duplicate(true)
	match mission:
		1:
			if i!=solution():
				reject("seal_wrong")
				return
			s.order.append(VALVES[s.phase])
			feedback="trade"+str(VALVES[s.phase])
			s.phase+=1
			if s.phase==4:
				s.done=true
				s.report="seals"
		2,3:
			if s.order.has(i):
				reject("finished")
				return
			if not R.finish(s.ledger,i):
				reject("need" if mission==3 else "hold")
				return
			s.order.append(i)
			s.phase+=1
			feedback="released"
			if s.order.size()==s.ledger.allocation.size():
				s.done=true
				s.report="bank" if mission==3 else "graph"
		4:
			if i!=solution():
				reject("check")
				return
			var result=R.request(s.ledger,job()[0],job()[1])
			feedback=result.status
			s.ledger=result.ledger
			s.order.append(result.status.to_upper())
			s.phase+=1
			s.done=s.phase==4
			if s.done:s.report="requests"
		5:_select(i)
		6:
			if s.phase==0:
				s.method=i
				s.phase=1
			else:
				var method=R.REPAIR[s.method]
				var next=R.recover(s.ledger,i,method)
				if next.is_empty():
					reject("not_"+method)
					return
				s.ledger=next
				if R.scan(next,true).complete:
					s.done=true
					s.report=method
					s.cost=[2,4,9][s.method]
					s.victim=i
		7:_protocol(i)
	if not mistake:logbook.append(prev)

func _protocol(i:int):
	var s=state
	match s.phase:
		0,3:
			if i!=schedule():
				reject("eligible")
				return
			s.pcb[i].state="RUN"
			feedback="dispatch" if s.phase==0 else "dma"
		1:
			if i!=1:
				reject("trap")
				return
			s.privilege="KERNEL"
			feedback="gate"
		2:
			if i!=2:
				reject("iostate")
				return
			s.pcb[1].state="WAIT"
			s.pcb[2].state="READY"
			feedback="woken"
		4:
			var result=R.request(s.ledger,1,[1,0,2])
			if i!=R.ACTIONS.find(result.status):
				reject("check")
				return
			s.cache=result.ledger
			s.order=result.proof.order
			s.ledger=R.RECOVERY.duplicate(true)
			feedback="grant"
		5:
			_select(i)
			return
		6:
			var next=R.recover(s.ledger,i,"rollback")
			if next.is_empty():
				reject("not_rollback")
				return
			if not R.scan(next,true).complete:return
			s.ledger=next
			s.done=true
			s.report="protocol"
			s.privilege="USER"
	s.phase+=1
