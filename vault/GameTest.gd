extends SceneTree
## UI-level regression tests. Use the live board and virtual fixed steps.
const Board=preload("res://vault/Board.gd")
const R=preload("res://vault/Resources.gd")
var failures=0
var checks=0
var visited=[]
var finished={}

func check(condition:bool,description:String):
	checks+=1
	if not condition:
		printerr("FAIL ",description)
		failures+=1

func new_game(idx:int,mode:String="training",lang:String="en"):
	var g=Board.new()
	g.lang=lang
	g.mode=mode
	g.mission=idx
	finished={}
	visited.clear()
	g.checkpoint.connect(func(i):visited.append(i))
	g.completed.connect(func(stats):finished=stats)
	root.add_child(g)
	return g

func key(g,k):
	var ev=InputEventKey.new()
	ev.keycode=k
	ev.pressed=true
	g._input(ev)

func run_story(lang:String):
	var g=new_game(0,"story",lang)
	for i in 4500:
		if g.done:break
		g.demo_tick(.05)
		g._process(.05)
		if g.robot:g.robot._process(.05)
	check(g.done and finished.get("protocol",false),"complete story path")
	check(visited==[1,2,3,4,5,6,7],"chapter checkpoints")
	check(finished.get("rollbacks",0)==2 and finished.get("cycles",0)==1,"robot interlocks")
	check(finished.get("recovery")=="rollback","checkpoint saved")
	check(finished.get("requests")==R.ACTIONS,"all four decisions")
	check(finished.get("dead")==[1,2,3,4],"stuck set")
	check(finished.get("mistakes",-1)==0,"clean demo")
	g.free()

func run_showcase():
	for idx in 8:
		var g=new_game(idx,"showcase","ar")
		g.reduced=true
		for i in 1200:
			if g.done:break
			if i%7==0:
				for k in [KEY_TAB,KEY_R,KEY_Z,KEY_2,KEY_ENTER]:key(g,k)
			g.demo_tick(.1)
			g._process(.1)
			if g.robot:g.robot._process(.1)
		check(g.done and not finished.is_empty(),"automated showcase "+str(idx))
		check(finished.get("resets",-1)==0,"no outside input in demo")
		g.free()

func test_probes():
	var g=new_game(4)
	for i in 4:
		var before=g.chamber.state.duplicate(true)
		key(g,KEY_TAB)
		check(g.trial.invalid==(i in [1,3]),"claim and availability")
		if i==0:
			key(g,KEY_2)
			check(g.trial.order==[1] and g.trial.ledger.available==[5,3,2],"grant release")
			key(g,KEY_Z)
			check(g.trial.ledger.available==[2,3,0],"trial undo")
			for k in [KEY_2,KEY_4,KEY_1,KEY_3,KEY_5]:key(g,k)
			check(g.trial.order.size()==5,"complete safe trial")
		if i==2:
			for j in 5:key(g,KEY_1+j)
			check(g.trial.order.is_empty(),"unsafe trial")
		key(g,KEY_TAB)
		check(g.chamber.state==before and not g.trial,"trial discarded")
		key(g,KEY_1+(i+1)%4)
		check(g.chamber.mistake and g.chamber.state==before,"wrong request ignored")
		key(g,KEY_1+i)
		check(g.chamber.state.phase==i+1,"accepted action")
	g.free()
	g=new_game(5)
	key(g,KEY_1)
	key(g,KEY_TAB)
	for j in 5:key(g,KEY_1+j)
	check(g.trial.order==[0],"detection simulation")
	key(g,KEY_TAB)
	check(g.chamber.state.selection==[0] and g.chamber.state.ledger==R.SCAN,"selection preserved")
	key(g,KEY_6)
	check(g.chamber.mistake,"bad scan")
	key(g,KEY_R)
	for k in [KEY_2,KEY_3,KEY_4,KEY_5,KEY_6]:key(g,k)
	check(g.chamber.state.done,"accepted scan")
	g.free()

func test_answers():
	for i in 3:
		for pid in 3:
			var g=new_game(6)
			key(g,KEY_1+i)
			key(g,KEY_1+pid)
			if i==2 or (i==1 and pid==2) or (i==0 and pid==0):
				check(g.chamber.state.done and g.stats.recovery==R.REPAIR[i],"recovery method")
				check(g.stats.victim==pid and g.stats.lost_ticks==[2,4,9][i],"recovery consequence")
			else:check(g.chamber.mistake and g.chamber.state.ledger==R.RECOVERY,"disallowed recovery")
			g.free()
	var g=new_game(3,"challenge")
	for j in 3:key(g,KEY_H)
	check(g.exhausted and g.stats.hints==2,"hint limit")
	for pid in [3,1,4,2,0]:key(g,KEY_1+pid)
	check(g.chamber.state.done,"alternate safe order")
	key(g,KEY_R)
	check(g.chamber.state.ledger==R.bank(),"retry")
	g.free()
	g=new_game(0)
	var robot=g.robot
	robot.pos=robot.DOCKS[0]
	robot._activate()
	check(robot.board.cycle()==[],"robot rollback")
	robot._undo()
	check(robot.board.cycle()==[0,1],"robot undo")
	g.free()

func saved_recovery():
	var g=new_game(6,"story")
	key(g,KEY_1)
	key(g,KEY_1)
	key(g,KEY_ENTER)
	var evidence=JSON.parse_string(JSON.stringify(g.evidence))
	check(g.mission==7 and evidence.has("vault_checkpoint"),"recovery checkpoint created")
	g.free()
	g=Board.new()
	g.mission=7
	g.mode="story"
	g.evidence=evidence
	root.add_child(g)
	check(g.stats.get("recovery")=="preempt" and g.stats.get("victim")==0,"recovery choice survives JSON roundtrip")
	for i in 500:
		if g.done:break
		g.demo_tick(.1)
		g._process(.1)
	check(g.done and g.stats.get("recovery")=="preempt" and not evidence.has("vault_checkpoint"),"restored route can finish")
	g.free()

func test_guidance():
	for lang in ["ar","en"]:
		for i in range(1,8):
			var g=new_game(i,"instructor",lang)
			var valid=true
			for action in 20:
				if g.chamber.state.done:break
				for level in [1,2,3]:
					if g._hint_text(level).length()==0:valid=false
				g._press(g.chamber.solution())
			check(valid and g.chamber.state.done,"localized guidance "+lang+str(i))
			g.free()

func _initialize():
	run.call_deferred()

func run():
	for lang in ["en","ar"]:run_story(lang)
	run_showcase()
	test_probes()
	test_answers()
	saved_recovery()
	test_guidance()
	print("Vault gameplay | ",checks," checks | errors ",failures)
	quit(1 if failures else 0)
