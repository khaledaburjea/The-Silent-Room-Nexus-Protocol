extends SceneTree
const R=preload("res://vault/Resources.gd")
var failures=0

func check(condition:bool,label:String):
	if not condition:
		printerr("FAIL ",label)
		failures+=1

func count_orders(d:Dictionary,remaining:Array)->int:
	if not remaining:return 1
	var count=0
	for i in remaining:
		var trial=d.duplicate(true)
		if R.finish(trial,i):
			var rest=remaining.duplicate()
			rest.erase(i)
			count+=count_orders(trial,rest)
	return count

func _initialize():
	var report=R.verify_data()
	var paths=count_orders(R.bank(),range(5))
	check(paths==16,"Expected sixteen valid safety orders")
	check(report.bank.need==[[7,4,3],[1,2,2],[6,0,0],[0,1,1],[4,3,1]],"Needs")
	check(R.total(report.bank)==[10,5,7],"Total")
	check(report.rag.dead==[] and report.rag.sequence==[2,1,0],"Cyclic graph with escape")
	check(report.detection.dead==[1,2,3,4],"Deadlocked set")
	var clear=R.SCAN.duplicate(true)
	clear.request[2][2]=0
	check(R.scan(clear,true).complete,"No P2 request")
	check(report.recovery.dead==[0,1,2],"Recovery set")
	check(report.repairs.size()==5,"Valid repairs")
	for r in report.repairs: check(r.dead.is_empty() and R.total(r)==[2,1],r.method)
	for i in R.ORDERS.size():
		var fixture=R.order_state(i)
		var before=fixture.duplicate(true)
		var order=R.ORDERS[i]
		var result=R.request(fixture,order[0],order[1])
		check(result.status==R.ACTIONS[i],"Request %d"%i)
		check(before==fixture and R.total(result.ledger)==R.total(before),"Request atomicity")
	check(report.requests[0].post_available==[2,3,0],"Safe request grant")
	check(report.requests[2].post_available==[2,3,0],"Unsafe trial reverted")
	for v in [[-1,0,0],[1,0],[0.5,0,0],[2,0,0]]:
		check(R.request(R.bank(),1,v).status=="invalid","Invalid shape, size or claim")
	if OS.get_cmdline_user_args().size()>0:
		var f=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
		f.store_string(JSON.stringify(report,"  "))
		f.close()
	print("Vault validation | safety orders ",paths," | valid repairs ",report.repairs.size()," | errors ",failures)
	quit(1 if failures else 0)
