extends SceneTree
## godot --headless --script life/tests/PlantTest.gd
## Prove safety conditions after each accepted operation. Exercise rollback and
## re-execution from the same input, plus each of the published answer paths.
const Simulator=preload("res://life/Plant.gd")
const Text=preload("res://life/Text.gd")
var m=Simulator.new()
var tested=0
var bad=0

func check(ok:bool, note:String):
	tested+=1
	if not ok:
		printerr("FAIL mission %d: %s"%[m.mission,note])
		bad+=1

func verify():
	var s=m.s
	var present=0
	for id in s.procs:
		var p=s.procs[id]
		check(s.ready.count(id)==int(p.state==1),"ready membership")
		check(s.waiting.count(id)==int(p.state==3),"I/O wait membership")
		check((s.run==id)==(p.state==2),"one CPU owner")
		if p.zombie:
			check(p.status==0 and p.memory==0 and p.threads==0 and p.state==4,"zombie has status only")
		if p.state in [1,2,3]:present+=1
	check(s.switches*2==s.ticks,"switch overhead")
	check(s.ready.size()+s.waiting.size()+int(s.run!=0)==present,"no duplicate jobs in queues")
	check((s.run==0)==s.cpu.is_empty(),"register file belongs to a running process")
	check(s.box.size()<=2,"bounded FIFO")

func step(act:int, expect:bool=true):
	var snapshot=m.s.duplicate(true)
	check(m.apply(act)==expect,"unexpected acceptance for %d (%s)"%[act,m.error])
	verify()
	if not expect:
		check(snapshot==m.s,"rejected operation was not atomic")
		check(Text.STR.has(m.error),"missing localized explanation "+m.error)
	elif m.s!=snapshot:
		var destination=m.s.duplicate(true)
		check(m.undo() and m.s==snapshot,"undo must restore full snapshot")
		check(m.apply(act) and m.s==destination,"redo fidelity")

func _initialize():
	for i in Simulator.ACTIONS.size():
		m.reset(i)
		verify()
		for op in Text.KEYS[i].split(" ",false):
			step(int(op)-1)
		check(m.s.won,"published answer key")
		m.reset(i)
		for j in 30:
			if m.s.won:break
			step(m.guide())
		check(m.s.won and m.guide()==-1,"adaptive guide")
	m.reset(0)
	for op in [1,2,3,4,5]:step(op,false)
	step(0)
	step(0,false)
	step(1)
	step(5,false)
	step(2)
	step(1,false)
	step(4,false)
	step(3)
	step(1)
	check(m.s.cpu.pc==143,"saved PC restored on I/O return")
	step(4)
	step(1)
	step(5)
	check(not m.dispatch(317),"terminated PID cannot run")
	m.reset(1)
	step(1,false)
	step(0)
	check(m.s.procs[318].parent==317 and m.s.procs[318].memory!=m.s.procs[317].memory,"separate child address space")
	check(m.s.cpu.r1==318 and m.s.procs[318].r1==0,"fork return values")
	step(1)
	step(3,false)
	step(2)
	step(1)
	step(2,false)
	step(4)
	step(2)
	check(m.s.cpu=={"pc":142,"r0":7,"r1":318},"parent context restored")
	check(m.s.procs[318].pc==151 and m.s.procs[318].r0==4,"child context preserved")
	check(m.s.switches==2 and m.s.ticks==4,"two PID changes")
	m.reset(2)
	for op in [0,2,3]:step(op,false)
	check(not m.reap(318),"not the parent")
	step(1)
	check(not m.s.procs.has(318) and m.s.collected[318]==0,"waitpid collects child's status")
	check(not m.reap(318),"no duplicate wait")
	m.reset(3)
	step(0)
	step(1,false)
	step(3)
	check(m.s.waiting==[317] and m.s.ready==[318],"one of two processes can run")
	step(4)
	check(m.s.clones[1].blocked and m.s.clones[1].data==1,"thread progressed during blocked read")
	check(m.s.clones[1].threads[0].sp!=m.s.clones[1].threads[1].sp,"private stacks")
	for op in [2,1,5]:step(op)
	check(m.s.won,"opposite chamber order")
	m.reset(4)
	step(1,false)
	step(0)
	step(0)
	step(0,false)
	step(1)
	check(m.s.got==["LI"] and m.s.box==["NA"],"FIFO order")
	m.reset(5)
	step(2)
	step(4,false)
	for op in [3,4,0,5]:step(op)
	step(6,false)
	for op in [1,3,4,0,5,6]:step(op)
	check(m.s.won and m.s.collected=={318:0,319:0},"out of order delivery joined by sender PID")
	print("Process Life | ",tested," assertions | ",bad," errors")
	quit(int(bad!=0))
