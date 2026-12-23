extends RefCounted
## First-person control and optional walking assistance. The physical rooms own
## their collision tests and interaction points, including any moving barriers.
signal step

const CELL = .14
const HEIGHT = 1.61
const UP = Vector3.UP
const RIGHT = Vector3.RIGHT
const BACK = Vector3.BACK

var room
var camera:Camera3D
var options:Dictionary
var goal:=""
var path:Array[Vector3]=[]
var heading:=Vector2.ZERO
var velocity:=Vector3.ZERO
var stride:=0.
var weight:=0.
var blocked:=0.
var elapsed:=0.

func setup(room_node,camera_node,settings:Dictionary):
	room=room_node
	camera=camera_node
	options=settings
	warp()

func warp():
	cancel()
	elapsed=0.
	stride=0.
	weight=0.
	camera.position=room.spawn
	camera.fov=68.
	camera.look_at(room.targets.terminal)
	heading=Vector2(camera.rotation.y,camera.rotation.x)

func cancel():
	goal=""
	path.clear()
	velocity=Vector3.ZERO
	blocked=0.

func look(delta:Vector2):
	if delta.is_zero_approx():return
	if goal!="":cancel()
	heading-=delta*.0023*float(options.get("sensitivity",100))*.01
	heading.y=clampf(heading.y,-1.38,1.38)

func near()->String:
	var focus=""
	var best=.902
	for id in room.targets:
		if not room.repaired and id in ["link","isolate","haven","audit"]:continue
		var ray:Vector3=room.targets[id]-camera.position
		var distance=ray.length()
		if distance>2.22:continue
		var dot_product=-camera.basis.z.dot(ray.normalized())
		# A small preference for nearer controls when two switches overlap.
		var score=dot_product-.009*distance
		if score>best:
			best=score
			focus=id
	return focus

func _clear(a:Vector3,b:Vector3)->bool:
	var n=maxi(1,ceili(a.distance_to(b)/.034))
	for i in range(1,n+1):
		if not room.can_enter(a.lerp(b,i/float(n))):return false
	return true

func _point(cell:Vector2i)->Vector3:
	return Vector3(cell.x*CELL,HEIGHT,cell.y*CELL)

func _nearest(map:AStarGrid2D,point:Vector3)->Vector2i:
	var cell=Vector2i(roundi(point.x/CELL),roundi(point.z/CELL))
	var best=cell
	var d=INF
	for y in range(-2,3):
		for x in range(-2,3):
			var k=cell+Vector2i(x,y)
			if not map.is_in_boundsv(k) or map.is_point_solid(k):continue
			var p=_point(k)
			var cost=point.distance_squared_to(p)
			if cost<d and _clear(point,p):
				d=cost
				best=k
	return best

func _route(a:Vector3,b:Vector3):
	if _clear(a,b):
		path.append(b)
		return
	# Only the furnished apartment needs a detour. Build the grid on demand
	# to reflect the actual position of the lift doors, then string-pull it.
	var map=AStarGrid2D.new()
	map.region=Rect2i(-40,-45,81,76)
	map.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	map.update()
	for y in range(map.region.position.y,map.region.end.y):
		for x in range(map.region.position.x,map.region.end.x):
			var k=Vector2i(x,y)
			if not room.can_enter(_point(k)):map.set_point_solid(k)
	var grid_path=map.get_id_path(_nearest(map,a),_nearest(map,b))
	if grid_path.is_empty():return
	var last=a
	var previous=a
	for cell in grid_path:
		var next=_point(cell)
		if not _clear(last,next):
			if last==previous:return
			path.append(previous)
			last=previous
		previous=next
	if not _clear(last,b):path.append(previous)
	path.append(b)

func go(id:String):
	cancel()
	if not room.approaches.has(id):return
	goal=id
	if room.can_enter(room.approaches[id]):
		_route(_ground(),room.approaches[id])
		if path.is_empty():cancel()

func _ground()->Vector3:
	return Vector3(camera.position.x,HEIGHT,camera.position.z)

func _key(id:String,default_key:int)->int:
	return int(Input.is_physical_key_pressed(options.get(id,default_key)))

func tick(dt:float)->String:
	elapsed+=dt
	var keys=Vector2(_key("right",KEY_D)-_key("left",KEY_A),_key("back",KEY_S)-_key("forward",KEY_W))
	var arrows=Vector2(int(Input.is_key_pressed(KEY_LEFT))-int(Input.is_key_pressed(KEY_RIGHT)),
		int(Input.is_key_pressed(KEY_UP))-int(Input.is_key_pressed(KEY_DOWN)))
	if (keys!=Vector2.ZERO or arrows!=Vector2.ZERO) and goal!="":cancel()
	var p=_ground()
	var start=p
	var motion=Vector3.ZERO
	var calm=options.get("motion",false)
	var arrived=""
	if goal!="":
		if path.is_empty():
			# Wait for opening doors without letting guidance ghost through them.
			if not room.can_enter(room.approaches[goal]):
				blocked+=dt
				if blocked>2.5:cancel()
				return ""
			_route(p,room.approaches[goal])
			if path.is_empty():
				cancel()
				return ""
		var target:Vector3=path.front()
		var facing:Vector3=room.targets[goal]
		if path.size()>1 and not calm:
			facing=target
		var ray=(facing-p).normalized()
		var yaw=atan2(-ray.x,-ray.z)
		var pitch=asin(clampf(ray.y,-1.,1.))
		var aim=1. if calm else 1.-exp(-dt*6.)
		heading.x=lerp_angle(heading.x,yaw,aim)
		heading.y=lerpf(heading.y,pitch,aim)
		motion=p.move_toward(target,dt*2.94)-p
	else:
		heading+=arrows*Vector2(1.95,1.35)*dt
		heading.y=clampf(heading.y,-1.38,1.38)
		var dir=Vector3(keys.x,0,keys.y).normalized().rotated(UP,heading.x)
		var pace=4.25 if Input.is_physical_key_pressed(KEY_SHIFT) else 2.77
		velocity=velocity.move_toward(dir*pace,dt*17.)
		motion=velocity*dt
	var substeps=ceili(motion.length()/.032)
	for i in substeps:
		var delta=motion/substeps
		if room.can_enter(p+delta):p+=delta
		else:
			if room.can_enter(p+RIGHT*delta.x):p.x+=delta.x
			if room.can_enter(p+BACK*delta.z):p.z+=delta.z
	if goal!="" and p.distance_squared_to(path.front())<.0004:
		if path.size()>1:path.pop_front()
		else:
			# Let the camera settle on the device before performing its action.
			var forward=-Basis.from_euler(Vector3(heading.y,heading.x,0)).z
			var to_device:Vector3=room.targets[goal]-p
			if forward.dot(to_device.normalized())>.993:
				arrived=goal
				cancel()
	elif goal!="" and start.distance_squared_to(p)<.0000001:
		blocked+=dt
		if blocked>.25:cancel()
	var distance=start.distance_to(p)
	stride+=distance
	if stride>=.89:
		step.emit()
		stride=fposmod(stride,.89)
	weight=lerpf(weight,minf(distance/maxf(.001,dt)/2.7,1.),minf(1.,dt*9.))
	var rise=.019*weight*sin(stride*TAU/.89)+.003*sin(elapsed*2.66)
	camera.position=p if calm else p+UP*rise
	camera.rotation=Vector3(heading.y,heading.x,0. if calm else -velocity.x*.0026)
	return arrived
