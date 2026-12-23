extends SceneTree
const Board=preload("res://boot/BootMachine.gd")
var m=Board.new()
var failed:=false
var checks:=0

func check(flag:bool, note:String):
	checks+=1
	if not flag:
		failed=true
		printerr("Boot test failed: "+note)

func play(commands:String):
	for cmd in commands.split(" "):
		if cmd=="+": check(m.tick(),"CPU tick")
		else:
			var snapshot=m.s.duplicate(true)
			for wrong in m.actions():
				if wrong!=cmd:
					check(not m.apply(wrong).is_empty() and m.s==snapshot,"invalid action "+wrong)
			check(m.apply(cmd)=="","cannot perform "+cmd)
			var after=m.s.duplicate(true)
			check(m.undo() and m.s==snapshot,"rewind "+cmd)
			check(m.apply(cmd)=="" and m.s==after,"redo "+cmd)

func _initialize():
	for i in 5:
		m.setup(i)
		match i:
			0: play("firmware hardware loader kernel init services session")
			1:
				play("proc file info file protect dev comm proc")
				check(m.s.services==8, "all requests completed")
			2:
				check(m.apply("direct")=="privileged","user mode protection")
				play("call access")
				check(m.apply("drive")=="violation","permission enforcement")
				play("reject return call access drive return")
				check(m.s.fan and m.s.denied==1,"approved driver command")
			3,4:
				if i==4: play("dev access drive return +")
				var pc=m.s.pc
				var reg=m.s.register
				play("save device ack resume")
				check(m.s.pc==pc and m.s.register==reg,"registers changed")
				if i==3: play("+")
				play("+ +")
				check(m.s.ticks==0 and m.s.mode=="KERNEL" and m.s.pending=="timer","timer IRQ")
				check(not m.tick() and m.s.pc==304,"timer protects CPU")
				play("save timer ack dispatch resume")
				check(m.s.active==31 and m.s.pc==91 and m.s.register==5,"restore next context")
				check(m.s.contexts[17]==[304,13],"previous context")
				if i==4: play("comm")
		check(m.s.phase=="done" and m.s.mode=="USER","mission %d exit"%i)
		check(m.s.steps==m.total(),"progress %d"%i)
		print("M0.",i," ",m.s.log)
	print(checks," boot assertions checked")
	quit(1 if failed else 0)
