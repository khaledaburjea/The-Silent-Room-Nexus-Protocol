extends RefCounted
## All paths, including skips, go through Main.finish_scene. Each shot holds
## at least as long as the voice clip, with an unvoiced timing fallback.
var g
var scene=""
var shots=[]
var beats=[]
var index=0
var elapsed=0.
var duration=0.
var shade=0.
var caption=""
var active=false

func start(host,kind:String):
	g=host
	scene=kind
	shots=g.room.shots
	beats=[]
	index=-1
	active=true
	var ids=g.radio.ids(g.run.chapter,kind)
	if kind=="reset" and g.run.chapter==3 and g.allowed("haven"):ids.append_array(g.radio.ids(3,"safe"))
	for id in ids:g.learn(id)
	match kind:
		"open":
			beats=[[1,4.8,"","rain"],[8,4.6,"",""],[6,4.6,"",""],[0,4.7,"","clock"],[7,2.8,"","cut"],[2,3.5,ids[0],"alarm"],[6,6.,ids[1],"voice"],[7,5.,ids[2],""],[2,6.,ids[3],"ping"]]
		"intro":
			beats=[[0,3.1,"","lift"],[2,4.,ids[0],""],[1,4.,ids[1],""],[0,4.,ids[2],""]]
		"return":beats=[[1,2.2,"","lift"],[4,4.,ids[0],""]]
		"reset":
			beats=[[3,2.2,"","solve"],[3,3.,ids[0],""],[4,4.,ids[1],"ping"],[4,3.,ids[2],""],[5,4.,ids[3],""]]
			if ids.size()>4:beats.append([5,4.,ids[4],"safe"])
		"after":
			beats=[[1,3.2,"","rain"],[0,3.2,"","clock"],[4,4.,ids[0],"post"],[7,5.,ids[1],"voice"]]
		_:
			shots=g.room.verdict_shots(kind)
			beats=[[0,1.6,"","lock"],[0,4.,ids[0],""],[1,5.,ids[1],""],[2,5.,ids[2],""]]
	g.persist()
	step()

func step():
	index+=1
	if index>=beats.size():
		skip()
		return
	elapsed=0.
	var beat=beats[index]
	duration=beat[1]
	caption=beat[3]
	match caption:
		"rain":g.score.atmosphere("rain");g.score.mode("off")
		"cut":g.score.atmosphere("off");g.score.mode("off")
		"alarm":g.score.cue("alarm");g.score.mode("depth")
		"post":g.room.postscript();g.score.cue("boot")
		"clock":g.score.cue("step")
		_:if caption!="":g.score.cue(caption)
	if beat[2]!="":
		var pos=g.room.targets.get("echo",Vector3.INF)
		duration=maxf(duration,g.radio.play(beat[2],g.lang,pos)+.48)
	pose()

func pose():
	var shot=shots[beats[index][0]]
	var p=clampf(elapsed/duration,0.,1.)
	var drift=0. if g.opts.motion else smoothstep(0.,1.,p)-.5
	var center:Vector3=shot[1]
	var eye:Vector3=shot[0]
	var a=center-eye
	var side=a.normalized().cross(Vector3.UP)
	var move=side*.12*drift*(-1. if index%2 else 1.)+a*.038*drift
	g.cam.position=eye+move
	g.cam.look_at(center+move*.5)
	g.cam.fov=shot[2]-2.2*drift
	shade=maxf(1.-smoothstep(0.,1.8 if scene=="open" and index==0 else .35,elapsed),smoothstep(duration-.32,duration,elapsed))
	if scene=="open":
		g.room.dim=1. if index==4 else (1.-smoothstep(0.,1.3,elapsed) if index==5 else 0.)
		if index==4:shade=maxf(.92,shade)

func tick(dt:float):
	if not active:return
	elapsed+=dt
	if elapsed>=duration and g.radio.current=="":
		step()
	else:pose()

func skip():
	if not active:return
	active=false
	g.room.dim=0.
	shade=0.
	g.radio.stop()
	g.finish_scene(scene)
