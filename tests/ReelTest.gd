extends SceneTree
var checks=0
var failures=0
var g
func _initialize():run.call_deferred()
func check(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		printerr(msg)
func shot(id):
	if DisplayServer.get_name()=="headless":return
	g.cut=0.
	await process_frame
	await RenderingServer.frame_post_draw
	var path=OS.get_environment("NEXUS_TEST_IMAGES")
	if path!="":root.get_texture().get_image().save_png(path+"/"+id+".png")
func run():
	g=load("res://Main.tscn").instantiate()
	g.profile.writes=false
	root.add_child(g)
	g.new_game(0)
	g.skip()
	g.memory()
	check(g.stage=="physical","memory remains hidden")
	g.interact("echo")
	var view=g.cam.transform
	g.memory()
	check(g.stage=="reel","memory open")
	for n in 3:
		check(g.reel.page==n and g.reel.inspected==1,"page")
		await shot("A"+str(n))
		g.action("reel/"+str([1,0,2][n]))
		check(not g.reel.solved,"must compare first")
		g.action("reel/toggle")
		await shot("B"+str(n))
		g.action("reel/"+str([2,1,0][n]))
		check(g.reel.miss and not g.reel.solved,"mismatch")
		g.action("reel/"+str([1,0,2][n]))
		check(g.reel.solved,"match")
		g.action("reel/advance")
	check(g.run.evidence.mosaic and g.reel.gallery_ix==0,"studio unlocked")
	for n in 3:
		await shot("gallery"+str(n))
		g.action("reel/next")
	g.back()
	check(g.stage=="physical" and g.room.visible and g.cam.transform.is_equal_approx(view),"live camera")
	g.menu()
	g.action("lang")
	g.action("memory")
	g.action("reel/studio")
	await shot("galleryEN")
	check(g.reel.gallery_ix==0,"replay")
	g.back()
	check(g.stage=="menu","back to title")
	print("Memory checks ",checks," / failures ",failures)
	g.score.finish()
	if DisplayServer.get_name()!="headless":await create_timer(.30).timeout
	g.queue_free()
	for i in 10:await process_frame
	quit(1 if failures else 0)
