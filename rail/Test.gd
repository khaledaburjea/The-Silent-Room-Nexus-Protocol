extends SceneTree
## godot --headless --script res://rail/Test.gd [-- --out=/absolute/path.json]
const Model=preload("res://rail/Timetable.gd")
var errors=0
var runs=[]
var sim=Model.new()

func verify(ok:bool, reason:String):
	if ok:return
	printerr("FAIL  ",reason)
	errors+=1

func validate(d):
	var title="%d %s "%[d.mission,d.policy]
	var cursor=0
	var switches=0
	var old=""
	var executed={}
	for seg in d.gantt:
		verify(seg.start==cursor and seg.end>cursor,title+"contiguous")
		cursor=seg.end
		if seg.pid=="CS":
			verify(seg.end-seg.start==d.cost,title+"switch length")
			continue
		if seg.pid=="IDLE":
			old=""
			continue
		if old!="" and old!=seg.pid:switches+=1
		old=seg.pid
		var job=d.jobs[int(seg.pid.substr(1))-1]
		verify(job.arrival<=seg.start,title+"arrival respected")
		for j in job.needs:verify(d.jobs[j].completion<=seg.start,title+"dependency")
		if d.policy=="RR":verify(seg.end-seg.start<=d.q,title+"quantum")
		executed[seg.pid]=executed.get(seg.pid,0)+seg.end-seg.start
	verify(switches==d.switches and cursor==d.elapsed,title+"time accounting")
	for p in d.jobs:
		verify(executed.get(p.pid)==p.burst and p.remaining==0,title+"burst conservation")
		verify(p.waiting>=p.response and p.response>=0,title+"response")
		verify(p.waiting==p.completion-p.arrival-p.burst,title+"waiting")

func sequence(index:int, expected:String, waiting:float, tat:float):
	sim.setup(index)
	var data=sim.solve()
	var seq=""
	for item in data.gantt:
		if item.pid.begins_with("P"):seq+=item.pid.substr(1)
	verify(seq==expected,"order "+seq)
	verify(is_equal_approx(waiting,data.waiting) and is_equal_approx(tat,data.turnaround),"averages")

func _initialize():
	for mission in 9:
		for policy in Model.METHODS:
			if policy=="EDF" and mission!=8: continue
			if policy=="Aging" and mission not in [4,5]:continue
			for q in ([1,2,4,10] if policy=="RR" and mission==7 else [0]):
				sim.setup(mission,policy,q)
				var data=sim.solve()
				runs.append(data)
				validate(data)
	sequence(0,"123",17,27)
	sequence(1,"4132",7,13)
	sequence(2,"25134",8.2,12)
	sequence(3,"12311111",17./3.,47./3.)
	sim.setup(6)
	verify(sim.t==2 and sim.issue(1)=="early","initial idle")
	verify(sim.solve().gantt[4]=={"pid":"IDLE","start":9,"end":11},"second idle")
	sim.setup(5)
	verify(sim.solve().jobs[0].first==6,"aging reaches priority 1 at t6")
	sim.setup(4)
	verify(sim.solve().jobs[0].first==12,"starvation illustration")
	sim.setup(6,"RR",3)
	sim.dispatch(0)
	verify(sim.queue==[1,2,0],"boundary arrivals before requeue")
	sim.setup(7,"RR",4)
	var q4=sim.solve()
	verify(sim.meets_budget() and q4.elapsed==18 and q4.switches==3,"Q4 budget")
	sim.undo()
	sim.dispatch(sim.recommended())
	verify(q4==sim.report(),"undo and replay")
	sim.setup(7)
	sim.solve()
	verify(not sim.meets_budget(),"Q2 misses budget")
	sim.setup(8)
	verify(sim.issue(3)=="blocked","locked bridge")
	sim.dispatch(0)
	verify(sim.missed()==1,"deadline failure")
	sim.undo()
	sim.solve()
	verify(sim.missed()==-1 and sim.t==9,"all rescued")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			var file=FileAccess.open(arg.substr(6),FileAccess.WRITE)
			file.store_string(JSON.stringify(runs,"  ",false,true))
			file.close()
	print("Rail | %d schedule runs | %d errors"%[runs.size(),errors])
	quit(1 if errors else 0)
