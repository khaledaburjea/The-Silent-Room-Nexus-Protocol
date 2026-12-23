extends SceneTree
## Run on a real or virtual display with a renderer:
## godot --audio-driver Dummy --fixed-fps 15 --script life/tests/BoardPointerTest.gd
## All 20 boards must draw, receive pointer coordinates and finish in Arabic.
## This supplies synthetic mouse events to the board input methods. It is not
## an end-to-end mouse driver or a substitute for observed player sessions.
var done=false
var taps=0
var results={}

func _initialize():
	if DisplayServer.get_name()=="headless":
		print("SKIP pointer regression. It requires a display and a renderer.")
		quit()
	else:
		call_deferred("verify")

func tap(b:Node,pt:Vector2):
	taps+=1
	for state in [true,false]:
		var event=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=pt
		event.global_position=pt
		event.pressed=state
		b._input(event)

func report(stats:Dictionary):
	done=true
	results=stats

func verify():
	for g in ["boot","life","rail"]:
		done=false
		results.clear()
		var b=load("res://"+g+"/Board.gd").new()
		b.lang="ar"
		b.mode="story"
		b.evidence={"rescue":true,"e1":true}
		b.completed.connect(report)
		root.add_child(b)
		b.set_process(false)
		for step in 150:
			for j in 15:b._process(.1)
			await process_frame
			await RenderingServer.frame_post_draw
			if g=="boot":
				if b.done_age>=0.:tap(b,Vector2(640,525))
				else:tap(b,b.POS[b.board.actions().find(b.board.suggested())])
			elif g=="life":
				if b.s.won:tap(b,Vector2(1100,551))
				else:tap(b,b.zone(b.model.guide()).get_center())
			else:
				if b.result:tap(b,b.buttons.continue.get_center())
				elif b.mission==7 and b.sim.q!=4:tap(b,b.buttons.plus.get_center())
				elif b.progress<=0.:tap(b,b.buttons["train"+str(b.sim.recommended())].get_center())
			if done:break
		print(g," completed=",done," total taps=",taps," mistakes=",results.get("mistakes",-1))
		b.free()
		if not done or results.get("mistakes",-1)!=0:
			quit(1)
			return
	quit()
