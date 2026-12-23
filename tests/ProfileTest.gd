extends SceneTree
const P=preload("res://core/Profile.gd")
var checks=0
var failures=0
var file="user://test-nexus-profile-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]

func check(ok,message):
	checks+=1
	if not ok:
		failures+=1
		printerr(message)

func write(value):
	var f=FileAccess.open(file,FileAccess.WRITE)
	f.store_string(value if value is String else JSON.stringify(value))
	f.close()

func _initialize():
	var p=P.new()
	p.file=file
	p.read()
	check(p.run.is_empty(),"Blank start")
	p.options.lang="en"
	p.options.size=30
	p.options.guide=KEY_Q
	p.options.flashes=true
	p.options.music=35
	p.chapter_open=2
	p.run=p.fresh(1)
	p.run.evidence.e0=true
	p.run.radio=["NX_CH00_001"]
	p.run.phase="board"
	p.run.mission=4
	p.records={"training/1/2":3}
	p.endings=["haven"]
	check(p.save(),"First save")
	p.run.mission=5
	check(p.save(),"Second save")
	p.read()
	check(p.run.mission==5 and p.run.phase=="board","Mission resume")
	check(p.options.lang=="en" and p.options.size==30 and p.options.guide==KEY_Q and p.options.flashes and p.options.music==35,"Settings resume")
	check(p.records["training/1/2"]==3 and p.chapter_open==2 and p.endings==["haven"],"Account history")
	check(p.run.evidence.e0 and p.run.radio==["NX_CH00_001"],"Evidence resume")
	write("{truncated")
	p.read()
	check(p.fallback and p.run.mission==4,"Recover prev")
	check(p.save(),"Save recovered copy")
	var valid=JSON.parse_string(FileAccess.get_file_as_string(file))
	for change in [{"mission":6},{"phase":"end","ending":"audit"},{"phase":"invented"},{"chapter":-1},{"evidence":[]},{"evidence":{"e3":"true"}},{"quick":1},{"completed":[77]},{"results":{"1":{"mistakes":[]}}},{"radio":[5]},{"ledger":[]}]:
		var bad=valid.duplicate(true)
		bad.run.merge(change,true)
		write(bad)
		p.read()
		check(p.fallback and p.run.mission==4 and not p.future,"Malformed data "+str(change))
	var newer=valid.duplicate(true)
	newer.schema+=1
	write(newer)
	p.read()
	check(p.future and not p.save() and JSON.parse_string(FileAccess.get_file_as_string(file)).schema==newer.schema,"Future save protected")
	valid.options.guide=KEY_E
	valid.options.size=999
	valid.options.master=-100
	write(valid)
	p.read()
	check(not p.future and p.options.guide==KEY_G and p.options.size==32 and p.options.master==0,"Settings bounds and duplicate key repair")
	p.run=p.fresh(2)
	p.run.phase="board"
	p.run.mission=8
	check(not p.save(),"Prevent unreachable rescue")
	p.run.evidence.rescue=true
	check(p.save(),"Save rescue with manifest")
	p.run.quick=true
	check(not p.save(),"Reject unreachable compact mission")
	p.run.mission=3
	check(p.save(),"Compact mission")
	for suffix in ["",".prev",".tmp"]:
		if FileAccess.file_exists(file+suffix):DirAccess.remove_absolute(file+suffix)
	print("Profile checks ",checks," / failures ",failures)
	quit(1 if failures else 0)
