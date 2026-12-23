extends SceneTree
## Exercise the actual window-close path while a music loop is playing.
func _initialize():
	launch.call_deferred()
func launch():
	var g=load("res://Main.tscn").instantiate()
	g.profile.writes=false
	root.add_child(g)
	for frame in 18:await process_frame
	g.score.cue("tap")
	g.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	if not g.closing or g.score._state!="off" or g.score.is_processing():
		printerr("FAIL mixer shutdown")
		quit(1)
	else:print("Close request released the score")
