extends SceneTree
## Replays the reference answers through the simulation models, bypassing presentation.
## Use from the project root after import. No changes to player settings or saves.
const Machine = preload("res://boot/BootMachine.gd")
const Plant = preload("res://life/Plant.gd")
const Trains = preload("res://rail/Timetable.gd")
const Locks = preload("res://net/Allocation.gd")
const Chamber = preload("res://vault/Chamber.gd")
const Resources = preload("res://vault/Resources.gd")
var failures := 0
var checked := 0

func expect(ok:bool, label:String):
	checked+=1
	if not ok:
		printerr("Key mismatch | ",label)
		failures+=1

func boot_answers():
	var routes=[
		"firmware hardware loader kernel init services session",
		"proc file info file protect dev comm proc",
		"call access reject return call access drive return",
		"save device ack resume + + + save timer ack dispatch resume",
		"dev access drive return + save device ack resume + + save timer ack dispatch resume comm"
	]
	var machine=Machine.new()
	for i in routes.size():
		machine.setup(i)
		for cmd in routes[i].split(" "):
			var ok=machine.tick() if cmd=="+" else machine.apply(cmd)==""
			expect(ok,"Boot %d | %s"%[i,cmd])
		expect(machine.s.phase=="done" and machine.s.mode=="USER","Boot %d end"%i)

func life_answers():
	var routes=[
		"admit dispatch read done dispatch irq dispatch exit",
		"fork irq dispatch irq b dispatch",
		"w317",
		"a_io a_done a_run b_io b_run b_done",
		"send send receive send receive send receive receive",
		"p318 post exit p319 post exit p317 collect collect join"
	]
	var plant=Plant.new()
	for i in routes.size():
		plant.reset(i)
		for cmd in routes[i].split(" "):
			expect(plant.apply(Plant.ACTIONS[i].find(cmd)),"Life %d | %s"%[i,cmd])
		expect(plant.s.won,"Life %d end"%i)
		if i==1:
			expect(plant.s.switches==2 and plant.s.ticks==4,"parent to child and back")
			expect(plant.s.cpu=={"pc":142,"r0":7,"r1":318},"restored registers")
		if i==4:expect(plant.s.got==["LI","NA","03","17"],"relay order")
		if i==5:expect(plant.s.collected=={318:0,319:0},"two children collected")

func rail_answers():
	var routes=["123","4132","25134","12311111","23451","23145","1324","12311","2134"]
	var cpu=Trains.new()
	for i in routes.size():
		cpu.setup(i,"",4)
		for pid in routes[i]:
			expect(cpu.dispatch(int(pid)-1),"Rail %d | P%s"%[i,pid])
		expect(cpu.done() and cpu.missed()==-1 and cpu.meets_budget(),"Rail %d end"%i)
	for q in range(1,25):
		cpu.setup(7,"RR",q)
		cpu.solve()
		expect(cpu.meets_budget()==(q==4),"Quantum Lab q=%d"%q)

func lock_answers():
	var pair=Locks.new()
	pair.setup(1)
	for i in [0,1,0,0]:pair.interact(i)
	expect(pair.cleared(),"WFG pair")
	pair.setup(2)
	for i in [1,0,2,2]:pair.interact(i)
	expect(pair.cleared(),"WFG triple")
	var c=Chamber.new()
	var routes=[[],[3,1,0,2],[2,1,0],[1,3,0,2,4],[0,1,2,3],[1,2,3,4,5],[1,2],[1,1,2,2,0,0,1,2,3,2]]
	for i in range(1,routes.size()):
		c.setup(i)
		for cmd in routes[i]:
			c.apply(cmd)
			expect(not c.mistake,"Vault %d | action %d"%[i,cmd])
		expect(c.state.done,"Vault %d end"%i)
	for repair in [[0,0],[1,2],[2,0],[2,1],[2,2]]:
		c.setup(6)
		c.apply(repair[0])
		c.apply(repair[1])
		expect(c.state.done and c.state.cost==[2,4,9][repair[0]],"repair "+str(repair))

func bank_orders(c, left:Array)->int:
	if left.is_empty():return int(c.state.done)
	var n=0
	for pid in left:
		var before=c.state.duplicate(true)
		var valid=Resources.fits(before.ledger.need[pid],before.ledger.available)
		c.apply(pid)
		expect(c.mistake!=valid,"Bank admission "+str(before.order)+" P"+str(pid))
		if valid and not c.mistake:
			var rest=left.duplicate()
			rest.erase(pid)
			n+=bank_orders(c,rest)
			c.undo()
		expect(before==c.state,"Bank undo or refusal")
	return n

func _initialize():
	boot_answers()
	life_answers()
	rail_answers()
	lock_answers()
	var c=Chamber.new()
	c.setup(3)
	expect(bank_orders(c,range(5))==16,"all 16 safe orders playable")
	print("Answer routes | 28 missions | %d checks | %d errors"%[checked,failures])
	quit(1 if failures else 0)
