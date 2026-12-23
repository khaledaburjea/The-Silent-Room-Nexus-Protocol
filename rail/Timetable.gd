extends RefCounted
## CPU dispatch simulator. Time is in integer ticks. Durations exclude switch
## overhead. A round-robin expiration enqueues arrivals before the old owner.
const NAMES := ["Convoy", "Short Lines", "Services", "Time Slices", "Night Freight", "Fair Access", "Mixed Arrivals", "Quantum Lab", "Emergency Rescue"]
const POLICIES := ["FCFS","SJF","Priority","RR","Priority","Aging","SJF","RR","EDF"]
# [release, burst, base priority]. Order is PID order.
const WORK := [
	[[0,24,1],[0,3,1],[0,3,1]],
	[[0,6,1],[0,8,1],[0,7,1],[0,3,1]],
	[[0,10,3],[0,1,1],[0,2,4],[0,1,5],[0,5,2]],
	[[0,24,1],[0,3,1],[0,3,1]],
	[[0,4,4],[0,3,1],[2,3,1],[5,3,1],[8,3,1]],
	[[0,4,4],[0,3,1],[2,3,1],[5,3,1],[8,3,1]],
	[[2,4,3],[3,2,2],[5,1,1],[11,3,2]],
	[[0,9,3],[0,4,2],[0,2,1]],
	[[0,3,2],[0,2,1],[1,2,3],[0,2,4]]
]
const NEEDS := [[],[],[0],[1,2]]
const DUE := [5,4,7,9]
const METHODS := ["FCFS","SJF","Priority","RR","Aging","EDF"]

var mission:int
var policy:String
var q:int
var cost:int
var jobs:Array
var gantt:Array
var queue:Array
var t:int
var last:int
var switches:int
var history:Array

func setup(number:int, method:String="", quantum:int=0):
	mission=number
	policy=POLICIES[number] if method.is_empty() else method
	q=(2 if mission==7 else 4) if quantum==0 else maxi(1,quantum)
	cost=1 if mission==7 else 0
	jobs=[]
	gantt=[]
	queue=[]
	history=[]
	t=0
	switches=0
	last=-1
	for i in WORK[number].size():
		var p=WORK[number][i]
		jobs.append({"pid":"P%d"%(i+1),"arrival":p[0],"burst":p[1],"priority":p[2],
			"needs":NEEDS[i] if number==8 else [], "deadline":DUE[i] if number==8 else -1,
			"remaining":p[1],"first":-1,"completion":-1,"waiting":0,"turnaround":0,"response":0})
	_settle()

func done()->bool:
	for p in jobs:
		if p.remaining>0: return false
	return true

func release(i:int)->int:
	var p=jobs[i]
	var earliest:int=p.arrival
	for dep in p.needs:
		if jobs[dep].completion<0: return -1
		earliest=maxi(earliest,jobs[dep].completion)
	return earliest

func _before(i:int,j:int)->bool:
	if release(i)!=release(j): return release(i)<release(j)
	if jobs[i].arrival!=jobs[j].arrival: return jobs[i].arrival<jobs[j].arrival
	return i<j

func _arrivals(skip:int=-1):
	var incoming=[]
	for i in jobs.size():
		if i==skip or queue.has(i) or jobs[i].remaining==0: continue
		if release(i)>=0 and release(i)<=t: incoming.append(i)
	incoming.sort_custom(_before)
	queue.append_array(incoming)

func _append(pid:String, ticks:int):
	gantt.append({"pid":pid,"start":t,"end":t+ticks})
	t+=ticks

func _settle():
	_arrivals()
	if queue.is_empty() and not done():
		var wake=2147483647
		for i in jobs.size():
			if jobs[i].remaining>0 and release(i)>t:
				wake=mini(wake,release(i))
		assert(wake!=2147483647, "No runnable train and no future release")
		_append("IDLE",wake-t)
		last=-1
		_arrivals()

func rank_at(i:int)->int:
	if policy!="Aging": return jobs[i].priority
	# Non-preemptive, each ready job has waited since its eligibility time.
	var sample=t if jobs[i].first<0 else jobs[i].first
	var wait=0 if release(i)<0 else maxi(0,sample-release(i))
	return maxi(1,jobs[i].priority-floori(wait/2.0))

func _key(i:int)->int:
	match policy:
		"SJF": return jobs[i].burst
		"Priority","Aging":return rank_at(i)
		"EDF":return jobs[i].deadline
	return 0

func recommended()->int:
	if queue.is_empty():return -1
	var top:int=queue.front()
	for i in queue:
		if _key(i)<_key(top): top=i
	return top

func issue(i:int)->String:
	if i<0 or i>=jobs.size():return "unknown"
	if jobs[i].remaining==0:return "done"
	if jobs[i].arrival>t:return "early"
	if release(i)<0:return "blocked"
	if not queue.has(i): return "early"
	if i==recommended() or policy=="EDF":return ""
	if _key(i)==_key(recommended()) and policy not in ["FCFS","RR"]:return "tie"
	return policy

func _snapshot()->Dictionary:
	return {"jobs":jobs.duplicate(true),"queue":queue.duplicate(),"gantt":gantt.duplicate(true),"t":t,"last":last,"switches":switches}

func undo()->bool:
	if history.is_empty(): return false
	var s=history.pop_back()
	queue=s.queue
	jobs=s.jobs
	gantt=s.gantt
	t=s.t
	last=s.last
	switches=s.switches
	return true

func dispatch(i:int)->bool:
	if issue(i)!="":return false
	history.append(_snapshot())
	queue.erase(i)
	if last>=0 and last!=i:
		switches+=1
		if cost>0: _append("CS",cost)
	last=i
	var p=jobs[i]
	if p.first<0:p.first=t
	var slice:int=mini(p.remaining,q) if policy=="RR" else p.remaining
	_append(p.pid,slice)
	p.remaining-=slice
	if p.remaining==0:
		p.completion=t
		p.turnaround=p.completion-p.arrival
		p.response=p.first-p.arrival
		p.waiting=p.turnaround-p.burst
	_arrivals(i)
	if p.remaining>0:queue.append(i)
	_settle()
	return true

func missed()->int:
	for i in jobs.size():
		var p=jobs[i]
		if p.deadline>0 and (p.completion>p.deadline or (p.remaining>0 and t+p.remaining>p.deadline)):
			return i
	return -1

func meets_budget()->bool:
	if mission!=7:return true
	if switches>4:return false
	for p in jobs:
		if p.response>10:return false
	return true

func report()->Dictionary:
	var out={"mission":mission,"title":NAMES[mission],"policy":policy,"q":q,"cost":cost,
		"primary":policy==POLICIES[mission] and q==(2 if mission==7 else 4),
		"jobs":jobs.duplicate(true),"gantt":gantt.duplicate(true),"elapsed":t,"switches":switches}
	var busy=0
	for p in jobs:busy+=p.burst-p.remaining
	out["utilization"]=busy*100.0/maxi(t,1)
	out["throughput"]=jobs.filter(func(p):return p.remaining==0).size()/float(maxi(t,1))
	for metric in ["waiting","turnaround","response"]:
		var value=0
		for p in jobs:value+=p[metric]
		out[metric]=value/float(jobs.size())
	return out

func solve()->Dictionary:
	while not done():
		if not dispatch(recommended()): break
	return report()
