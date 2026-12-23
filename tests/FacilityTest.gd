extends SceneTree
const FAC=preload("res://world/Facility.gd")
const NAV=preload("res://core/Walker.gd")
func _initialize():call_deferred("exercise")

func exercise():
	var eye=Camera3D.new()
	root.add_child(eye)
	var n=0
	for reduced in [false,true]:
		for c in [1,2,3]:
			var r=FAC.new()
			r.chapter=c
			r.reduced=reduced
			root.add_child(r)
			var control=NAV.new()
			control.setup(r,eye,{"motion":reduced})
			assert(r.screen.visible)
			if c==3:
				eye.position=r.approaches.link
				eye.look_at(r.targets.link)
				assert(control.near()=="")
			r.restore()
			r.tick(12.)
			for p in [r.spawn]+r.approaches.values():
				for key in r.approaches.keys():
					control.warp()
					eye.position=p
					control.go(key)
					var id=""
					for i in 140:
						id=control.tick(1./23.)
						if id!="":break
					assert(id==key,"route %s to %s returned %s"%[p,key,id])
					assert(control.near()==id,"crosshair mismatch %s"%id)
					n+=1
			r.operate("echo")
			r.tick(.85)
			assert(r.trays.echo.model.position.length()>.31)
			r.operate("clue")
			r.tick(.81)
			assert(r.trays.clue.model.position.length()>.31)
			assert(not r.screen.visible)
			match c:
				1:
					assert(r.statuses[0].text.ends_with("RUNNING"))
					assert(r.statuses[2].text.ends_with("SLEEP"))
				2:
					assert(r.watches[1].text=="03:17")
					assert(r.watches[2].text=="03:18")
					assert(r.trains[0].position.x!=0.)
				3:
					assert(r.lock_parts[1].position.x>2.4)
					for key in FAC.RULINGS:
						r.operate(key)
						r.tick(12.)
						assert(r.handles[key].rotation.x>.54)
						if key=="isolate":assert(r.lock_parts[1].position.x<.05)
						else:assert(r.lock_parts[1].position.x>2.5)
			r.free()
	print("PASS ",n," assisted routes and crosshair hits across both motion settings. All archive drawers, clocks, cells and endpoint states passed.")
	quit()
