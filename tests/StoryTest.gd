extends SceneTree
## Real game scene, real guide movement and board operations. No edits to a
## player's profile. Run with --headless --fixed-fps 10 --script res://tests/StoryTest.gd.
var g
var checks=0
var failures=0
var seen=[]
var checkpointed=[]
var panels=[]
var count=0

func _initialize():run.call_deferred()
func check(condition,msg):
	checks+=1
	if not condition:
		failures+=1
		printerr("FAIL ",msg)
func press(code):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	event.physical_keycode=code
	root.push_input(event)
	event.pressed=false
	root.push_input(event)

func wait_for(s,frames=900):
	for i in frames:
		if g.stage==s:return true
		await process_frame
	check(false,"waiting for "+s+" got "+g.stage+" "+str(g.zone))
	return false

func walk(id):
	g.action("walk/"+id)
	for i in 150:
		await process_frame
		if g.walker.goal=="":return
	check(false,"walker stranded "+id)

func play(quick):
	g.new_game(0,quick)
	var steps=0
	for ch in 4:
		check(g.stage=="cinema","intro")
		check(g.zone==ch,"chapter")
		if quick:press(KEY_SPACE)
		check(await wait_for("physical"),"intro "+str(ch))
		check(g.run.radio.size()>0,"archive")
		await walk("echo")
		check(g.found("echo"),"echo")
		await walk("clue")
		check(g.found("clue"),"physical clue")
		await walk("terminal")
		check(g.stage=="dive","enter")
		if quick:press(KEY_SPACE)
		check(await wait_for("digital"),"board")
		press(KEY_P)
		check(g.modal=="pause","pause")
		g.action("open/archive")
		check(g.modal=="archive","archive")
		g.back()
		g.action("resume")
		var ids=[]
		var ticks=0
		while g.stage in ["digital","handover"] and ticks<5800:
			ticks+=1
			if g.stage=="digital":
				var i=g.board.mission
				if i not in ids:
					ids.append(i)
					steps+=1
					check(g.run.mission==i,"checkpoint %s.%s"%[ch,i])
					if not quick and i==[2,2,5,7][ch]:
						var pr=load("res://core/Profile.gd").new()
						pr.file=g.profile.file
						pr.read()
						check(pr.run.mission==i,"disk resume")
						g.run=pr.run
						g.begin_location()
						check(g.board.mission==i,"restored task")
				g.board.demo_tick(.14)
			await process_frame
		print("CH",ch," ",ids,"  /  ",ticks," frames")
		if ticks>=5800:
			check(false,"mission stuck")
			return
		check(g.stage=="surface","surface")
		if quick:press(KEY_SPACE)
		check(await wait_for("cinema"),"outro")
		if quick:press(KEY_SPACE)
		check(await wait_for("physical"),"restoration")
		check(g.run.phase=="restored" and ch in g.run.completed,"restored")
		if ch<3:
			await walk("exit")
			if ch!=0:
				check(g.run.phase=="hub","hub")
				if quick:press(KEY_SPACE)
				check(await wait_for("physical"),"hub walk")
				await walk("exit")
	check(steps==(19 if quick else 28),"mission count")
	check(g.allowed("audit"),"full evidence")
	check(g.run.results["3"].has("recovery"),"preserved recovery")
	print("Recovery ",g.run.results["3"].get("recovery")," / haven ",g.allowed("haven"))
	for end in ["link","isolate","haven","audit"]:
		if end=="haven" and not g.allowed(end):
			g.run.results["3"].recovery="rollback"
		await walk(end)
		check(g.modal=="confirm" and g.choice==end,"lever "+end)
		g.action("yes")
		check(g.run.ending==end,"ending")
		if quick:g.skip()
		check(await wait_for("credits"),"credits")
		if quick:g.skip()
		check(await wait_for("cinema"),"after")
		if quick:g.skip()
		check(await wait_for("summary"),"summary")
		g.action("menu")
		if end!="audit":g.action("revisit")
	check(g.profile.endings.size()==4,"saved endings")

func run():
	g=load("res://Main.tscn").instantiate()
	g.profile.file="user://dedicated-qa-"+str(Time.get_ticks_usec())+".json"
	root.add_child(g)
	await process_frame
	check(g.stage=="menu","main")
	g.action("lang")
	check(g.lang=="en","English")
	await play(false)
	g.action("lang")
	check(g.lang=="ar","Arabic")
	if failures==0:await play(true)
	for ch in 4:
		for mode in ["training","instructor","challenge","showcase"]:
			var original=JSON.stringify(g.run)
			g.launch_case(ch,0,mode)
			await process_frame
			check(g.board.mode==mode,"mode ready")
			g.pause_game()
			check(g.modal=="pause","mode pause")
			g.action("leave")
			g.action("yes")
			check(JSON.stringify(g.run)==original,"preserve story")
	for file in [g.profile.file,g.profile.file+".prev"]:
		if FileAccess.file_exists(file):DirAccess.remove_absolute(file)
	g.queue_free()
	await process_frame
	await process_frame
	print("Story checks ",checks," / failures ",failures)
	quit(1 if failures else 0)
