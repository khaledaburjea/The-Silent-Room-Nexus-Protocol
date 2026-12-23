extends SceneTree
## Cross-chapter board regression for the first three districts. Run headless.
## The actual input methods, clocks, next-button logic, checkpoints and
## completion signals are used. This test does not award story progress.
const GAMES={"boot":5,"life":6,"rail":9}
var checks=0
var errors=0
var history=[]
var result={}
var runs=0

func _initialize():
	call_deferred("run_tests")

func check(ok:bool,note:String):
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL: "+note)

func get_board(g:String,start:int,variant:String):
	history.clear()
	result.clear()
	var b=load("res://%s/Board.gd"%g).new()
	b.mode=variant
	b.mission=start
	b.lang="ar" if start%2==0 else "en"
	b.reduced=variant=="challenge"
	b.evidence={"rescue":true,"e1":true}
	b.completed.connect(func(stats):
		check(result.is_empty(),"one completion")
		result=stats)
	b.checkpoint.connect(func(index):history.append(index))
	root.add_child(b)
	b.set_process(false)
	return b

func key(b:Node,k:int):
	var evt=InputEventKey.new()
	evt.pressed=true
	evt.physical_keycode=k
	b._input(evt)

func playback(g:String,start:int,variant:String):
	var b=get_board(g,start,variant)
	var label="%s.%d %s"%[g,start,variant]
	if variant=="challenge":
		for press in 4:key(b,KEY_H)
		check(b.stats.hints==2,label+" hint budget")
		key(b,KEY_R)
	if variant=="showcase":
		key(b,KEY_H)
		key(b,KEY_R)
		check(b.stats.hints==0 and b.stats.resets==0,label+" manual commands disabled")
	for frame in 4400:
		if not result.is_empty():break
		b._process(.1)
		b.demo_tick(.1)
	check(not result.is_empty(),label+" cannot reach completion")
	check(history==(range(start,GAMES[g]) if variant=="story" else []),label+" wrong checkpoints "+str(history))
	if not result.is_empty():
		check(result.mistakes==0 and result.seconds>0,label+" incorrect play")
		if g=="rail":
			check(result.runs.size()==(GAMES[g]-start if variant=="story" else 1),label+" report count")
	b.free()
	runs+=1

func run_tests():
	for g in GAMES:
		for n in GAMES[g]:
			for kind in ["story","showcase","instructor","training","challenge"]:
				playback(g,n,kind)
	# Real keys for gate order, input refusal, inspect, comparison and rewind.
	var boot=get_board("boot",0,"training")
	key(boot,KEY_1)
	check(boot.stats.mistakes==1 and boot.board.s.steps==0,"refused boot module")
	for number in [3,6,1,7,4,5,2]:
		for j in 3:boot._process(.1)
		key(boot,KEY_0+number)
	for j in 8:boot._process(.1)
	key(boot,KEY_ENTER)
	check(result.get("steps",0)==7,"keyboard boot")
	boot.free()
	var life=get_board("life",2,"training")
	key(life,KEY_I)
	key(life,KEY_2)
	check(not life.s.won and life.inspect,"paused during inspection")
	key(life,KEY_I)
	key(life,KEY_4)
	check(not life.s.won and life.feedback=="zombie","false instruction blocked")
	key(life,KEY_2)
	check(life.s.won and life.s.collected[318]==0,"waitpid key path")
	life.free()
	var train=get_board("rail",0,"training")
	for n in [1,2,3]:
		key(train,KEY_0+n)
		for j in 15:train._process(.1)
	check(train.result and train.answers[0].waiting==17.,"FCFS results")
	key(train,KEY_TAB)
	check(train.answers[train.view].policy=="SJF","comparison selected")
	key(train,KEY_Y)
	check(train.sim.policy=="SJF" and train.sim.t==0,"new SJF simulation")
	key(train,KEY_2)
	for j in 10:train._process(.1)
	key(train,KEY_Z)
	check(train.reversing and train.sim.t==0,"rewind comparison")
	train.free()
	var rescue=get_board("rail",8,"story")
	rescue.evidence.clear()
	key(rescue,KEY_2)
	check(rescue.sim.t==0 and rescue.code=="stale","physical clue gate")
	rescue.evidence.rescue=true
	key(rescue,KEY_1)
	for j in 10:rescue._process(.1)
	check(rescue.sim.missed()==1 and rescue.code=="late","missed deadline")
	key(rescue,KEY_Z)
	for j in 10:rescue._process(.1)
	check(rescue.sim.missed()==-1 and rescue.sim.t==0,"deadline restored")
	rescue.free()
	var rotation=get_board("rail",3,"training")
	for n in [1,2,3,1,1,1,1,1]:
		key(rotation,KEY_0+n)
		for j in 9:rotation._process(.1)
	var grouped=rotation._intervals(rotation.answers[0])
	check(rotation.result and grouped.size()==4 and grouped.back()=={"pid":"P1","start":10,"end":30},"four reference chart intervals")
	check(rotation.answers[0].gantt.size()==8,"comparison display does not mutate raw RR slices")
	key(rotation,KEY_Z)
	for j in 40:rotation._process(.1)
	check(rotation.sim.t==26 and not rotation.result,"manual rewind holds for review")
	rotation.free()
	var lab=get_board("rail",7,"instructor")
	check(lab.sim.q==4 and lab.answers[0].switches==3,"Quantum Lab answer starts at Q4")
	lab.free()
	for i in 5:
		var tutor=get_board("boot",i,"instructor")
		for op in tutor.answer_key.split(" ",false):
			for j in 4:tutor._process(.1)
			for j in 15:
				if tutor.board.s.phase!="running":break
				tutor._process(.1)
			key(tutor,KEY_0+int(op))
		check(tutor.done_age>=0. and tutor.stats.mistakes==0,"instructor key %d"%i)
		key(tutor,KEY_Z)
		check(tutor.done_age<0. and tutor.board.s.steps==tutor.board.total()-1,"move back from recap")
		tutor.free()
	print("Board playback | ",runs," runs | ",checks," assertions | ",errors," errors")
	quit(int(errors!=0))
