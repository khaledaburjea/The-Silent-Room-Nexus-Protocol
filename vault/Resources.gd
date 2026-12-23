extends RefCounted
## Reusable multi-instance safety, request, detection and recovery model.
## All rows and PIDs are zero-indexed. Safety uses future maximum claims;
## detection only uses each process's current outstanding request.
## Bank & detection fixtures follow Operating System Concepts, Deadlocks.
## The allocation graph and recovery fixtures are original reduced examples.
const BANK={
	"available":[3,3,2],
	"allocation":[[0,1,0],[2,0,0],[3,0,2],[2,1,1],[0,0,2]],
	"max":[[7,5,3],[3,2,2],[9,0,2],[2,2,2],[4,3,3]]}
const SCAN={
	"available":[0,0,0],
	"allocation":[[0,1,0],[2,0,0],[3,0,3],[2,1,1],[0,0,2]],
	"request":[[0,0,0],[2,0,2],[0,0,1],[1,0,0],[0,0,2]]}
const RACK={
	"available":[0,0],
	"allocation":[[1,0],[0,1],[1,0]],
	"request":[[0,1],[1,0],[0,0]]}
const RECOVERY={
	"available":[0,0],
	"allocation":[[1,0],[0,1],[1,0]],
	"request":[[0,1],[1,0],[0,1]]}
const ACTIONS=["grant","wait","unsafe","invalid"]
const REPAIR=["preempt","rollback","terminate"]
const ORDERS=[[1,[1,0,2]],[4,[3,3,0]],[0,[0,2,0]],[3,[1,0,0]]]

static func fits(v:Array,limit:Array)->bool:
	if v.size()!=limit.size(): return false
	for j in v.size():
		if v[j]<0 or v[j]>limit[j] or not (v[j] is int): return false
	return true

static func add(a:Array,b:Array,sign_:int=1)->Array:
	var c=a.duplicate()
	for j in c.size(): c[j]+=sign_*b[j]
	return c

static func total(data:Dictionary)->Array:
	var sum=data.available.duplicate()
	for row in data.allocation: sum=add(sum,row)
	return sum

static func need(data:Dictionary)->Array:
	var rows=[]
	for i in data.allocation.size(): rows.append(add(data.max[i],data.allocation[i],-1))
	return rows

static func bank()->Dictionary:
	var data=BANK.duplicate(true)
	data.need=need(data)
	return data

static func scan(data:Dictionary,detection:bool)->Dictionary:
	var work=data.available.duplicate()
	var remaining=[]
	var sequence=[]
	for i in data.allocation.size():
		if detection and data.allocation[i].max()==0: continue
		remaining.append(i)
	var targets=data.request if detection else need(data)
	var trace=[work.duplicate()]
	while not remaining.is_empty():
		var ready=-1
		for i in remaining:
			if fits(targets[i],work):
				ready=i
				break
		if ready<0: break
		work=add(work,data.allocation[ready])
		sequence.append(ready)
		trace.append(work.duplicate())
		remaining.erase(ready)
	return {"order":sequence,"stuck":remaining,"trace":trace,"complete":remaining.is_empty()}

## Pure transaction. Nothing modifies the incoming state; only 'grant'
## returns a new ledger. A rejected trial can be inspected through 'proof'.
static func request(data:Dictionary,pid:int,vector:Array)->Dictionary:
	var result={"status":"invalid","ledger":data,"proof":{}}
	if pid<0 or pid>=data.allocation.size() or not fits(vector,need(data)[pid]): return result
	if not fits(vector,data.available):
		result.status="wait"
		return result
	var trial=data.duplicate(true)
	trial.available=add(data.available,vector,-1)
	trial.allocation[pid]=add(data.allocation[pid],vector)
	trial.need=need(trial)
	result.trial=trial
	result.proof=scan(trial,false)
	assert(total(trial)==total(data))
	if result.proof.complete:
		result.status="grant"
		result.ledger=trial
	else:
		result.status="unsafe"
	return result

static func order_state(index:int)->Dictionary:
	var data=bank()
	if index>0:
		data=request(data,ORDERS[0][0],ORDERS[0][1]).ledger
	return data

## A completed row gives back its original assignment. Borrowing and returning
## the remaining demand cancel, so Work increases only by that assignment.
static func finish(data:Dictionary,pid:int)->bool:
	var target=data.request if data.has("request") else data.need
	if pid<0 or pid>=target.size() or not fits(target[pid],data.available): return false
	var before=total(data)
	data.available=add(data.available,data.allocation[pid])
	data.allocation[pid].fill(0)
	target[pid].fill(0)
	if data.has("max"): data.max[pid].fill(0)
	assert(before==total(data))
	return true

## P0's sole allocation is a reclaimable read cache. P2 has a pre-lock
## checkpoint. A suspended process must reacquire anything it gives back.
static func recover(data:Dictionary,pid:int,method:String)->Dictionary:
	if not method in REPAIR or not pid in scan(data,true).stuck: return {}
	if method=="rollback" and pid!=2 or method=="preempt" and pid!=0: return {}
	var trial=data.duplicate(true)
	var held=trial.allocation[pid]
	trial.available=add(trial.available,held)
	if method=="terminate": trial.request[pid].fill(0)
	else: trial.request[pid]=add(trial.request[pid],held)
	held.fill(0)
	assert(total(trial)==total(data))
	return trial

static func verify_data()->Dictionary:
	var output={"bank":bank(),"detection":SCAN.duplicate(true),"rag":RACK.duplicate(true),"recovery":RECOVERY.duplicate(true),"requests":[]}
	output.bank.sequence=scan(output.bank,false).order
	for name in ["detection","rag","recovery"]:
		var proof=scan(output[name],true)
		output[name].dead=proof.stuck
		output[name].sequence=proof.order
	for i in ORDERS.size():
		var data=order_state(i)
		var order=ORDERS[i]
		var result=request(data,order[0],order[1])
		data=data.duplicate(true)
		data.pid=order[0]
		data.request=order[1]
		data.status=result.status
		data.sequence=result.proof.get("order",[])
		data.post_available=result.ledger.available
		output.requests.append(data)
	output.repairs=[]
	for method in REPAIR:
		for pid in 3:
			var after=recover(RECOVERY,pid,method)
			if after.is_empty():continue
			after.dead=scan(after,true).stuck
			after.pid=pid
			after.method=method
			output.repairs.append(after)
	return output
