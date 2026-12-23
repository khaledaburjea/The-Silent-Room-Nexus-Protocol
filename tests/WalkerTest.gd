extends SceneTree
## godot --headless --fixed-fps 15 --script res://tests/WalkerTest.gd
## Walk each approach pair, check every sampled camera position and verify E
## still addresses the right device on arrival. No user profile is loaded.
var trials:=0
var errors:=0

func _initialize():
	run.call_deferred()

func trial(w,room,cam,to,dt):
	var start=cam.position
	w.go(to)
	trials+=1
	for s in ceili(7./dt):
		room.tick(dt)
		var arrive=w.tick(dt)
		if not room.can_enter(cam.position):
			printerr("Collision ",to," @",start," to ",cam.position)
			errors+=1
			return
		if arrive==to:
			if w.near()!=to:
				printerr("Cannot interact ",to," @",start," near=",w.near())
				errors+=1
			return
		if w.goal=="":break
	printerr("Failed to reach ",to," from ",start," end ",cam.position," path ",w.path)
	errors+=1

func apartment_tests(w,room,cam,opt):
	# Earlier regressions let the player clip through the planter, the
	# chair or the gap between the archive and the wall.
	for point in [Vector3(5.288,1.61,2.703),Vector3(-2.71,1.61,-2.8667),Vector3(-4.84,1.61,-3.12)]:
		if room.can_enter(point):
			printerr("Furniture collision missing at ",point)
			errors+=1
	# Include many off-route starts under reduced motion.
	var rng=RandomNumberGenerator.new()
	rng.seed=174
	opt.motion=true
	for i in 350:
		var p=Vector3(rng.randf_range(-5.34,5.34),1.61,rng.randf_range(-6.01,4.02))
		if not room.can_enter(p):continue
		for to in room.targets:
			w.warp()
			cam.position=p
			trial(w,room,cam,to,.076)
	w.warp()
	w.go("clue")
	w.look(Vector2(10.,-2.))
	w.tick(.02)
	if w.goal!="" or cam.position!=room.spawn:
		printerr("Manual look did not stop automatic walking")
		errors+=1

func run():
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	for c in 4:
		var room=load("res://world/Suite.gd" if c==0 else "res://world/Facility.gd").new()
		room.chapter=c
		root.add_child(room)
		var opt=load("res://core/Profile.gd").new().options
		var w=load("res://core/Walker.gd").new()
		w.setup(room,cam,opt)
		trial(w,room,cam,"clue",1./120.)
		trial(w,room,cam,"echo",1./120.)
		trial(w,room,cam,"terminal",1./120.)
		room.restore()
		# Walk to the lift immediately, during its opening animation.
		trial(w,room,cam,"exit",1./60.)
		for dt in [.0167,.067,.22]:
			for to in room.targets:
				for source in room.approaches:
					w.warp()
					cam.position=room.approaches[source]
					trial(w,room,cam,to,dt)
		if c==0:apartment_tests(w,room,cam,opt)
		room.queue_free()
		await process_frame
	print("Walker • %d route trials, %d errors" % [trials,errors])
	quit(1 if errors else 0)
