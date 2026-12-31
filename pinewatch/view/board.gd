extends Node3D
const B=preload("res://core/battle.gd")
const A=preload("res://core/atlas.gd")
const S=preload("res://view/shape.gd")
const Island=preload("res://view/island.gd")
const Rig=preload("res://view/creatures.gd")
var game:B
var island:=Island.new()
var camera:=Camera3D.new()
var light:=DirectionalLight3D.new()
var motion:=true
var detail:=true
var outfit:=0
var real_time:=0.
var view_time:=0.
var shake:=0.
var agents:={}
var buildings:={}
var captain:Rig
var rest:=Vector3(0.,19.,13.8)
var center:=Vector3(0.,-.24,0.)

func setup(b:B,quality:=true,dress:=0,animate:=true):
	game=b
	outfit=dress
	detail=quality
	motion=animate
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.position=rest+center
	camera.look_at(center)
	camera.near=.16
	camera.far=78.
	camera.current=true
	camera.environment=Environment.new()
	camera.environment.background_mode=Environment.BG_COLOR
	camera.environment.background_color=Color("186a82")
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color("d2cde2")
	camera.environment.ambient_light_energy=.145
	resize()
	add_child(light)
	light.rotation_degrees=Vector3(-48.,-38.,0.)
	light.light_energy=1.06
	light.shadow_enabled=quality
	light.shadow_opacity=.94
	light.shadow_normal_bias=1.37
	light.shadow_bias=.036
	light.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	light.directional_shadow_max_distance=40.
	add_child(island)
	island.setup(b.trail,quality)
	island.update(.01,animate)

func set_detail(enabled:bool):
	detail=enabled
	light.shadow_enabled=enabled
	island.set_detail(enabled)

func resize():
	var size:=get_viewport().get_visible_rect().size
	camera.size=maxf(12.73,22.93*size.y/size.x)

func pos(p:Vector2,h:=0.) -> Vector3:
	return Vector3(p.x,h,p.y)

func point(p:Vector2,h:=0.) -> Vector2:
	return camera.unproject_position(pos(p,h))

func ground(at:Vector2) -> Vector2:
	var origin:=camera.project_ray_origin(at)
	var dir:=camera.project_ray_normal(at)
	var v:=origin-dir*(origin.y/dir.y)
	return Vector2(v.x,v.z)


const Tower=preload("res://view/tower.gd")
var shadows:={}
var tower_ghosts:=[]
var defeated:=[]
var landings:=[]
var trees:=[]
var flight:=0.
var previous:=Vector3.ZERO
var anchor:=Vector3.ZERO
var last_station:=-1
var pick_radius:=52.
var marks:=[]
var last_step:=0.

func select(at:Vector2) -> int:
	var site:=-1
	var best:=pick_radius
	for i in game.trail.sites.size():
		var p:=game.place(i)
		var low:=point(p,.13)
		var high:=point(p,1.45 if game.towers.has(i) else .21)
		var d:=at.distance_to(Geometry2D.get_closest_point_to_segment(at,low,high))
		if d<best:
			site=i
			best=d
	return site

func captain_target() -> Vector3:
	var site:=game.captain
	var p:=game.place(site)
	if site<0:
		var dir:=game.trail.heading(0,game.trail.lengths[0])
		var q:=p+Vector2(-dir.y,dir.x)*1.08
		if q.y<p.y-.14 or absf(q.x)>10.24: q=2.*p-q
		return pos(q)
	return pos(p+Vector2(-.512,.594),.354)

func unit_point(id:int,offset:=.68) -> Vector2:
	if agents.has(id):
		var c:Rig=agents[id]
		return camera.unproject_position(c.position+Vector3.UP*offset*c.visual_scale)
	return Vector2(-999,-999)

func muzzle(site:int) -> Vector2:
	if site<0: return Vector2.ZERO
	if buildings.has(site):
		var b:Tower=buildings[site]
		var origin:=b.position+Vector3.UP*(b.base+.42)
		if b.kind<=1: origin+=b.cap.transform.basis.z*.58
		return camera.unproject_position(origin)
	return point(game.place(site),1.58)

func event(e:Dictionary):
	match e.type:
		"build":
			if buildings.has(e.site):
				buildings[e.site].queue_free()
				buildings.erase(e.site)
		"shoot":
			if e.kind==7:
				if captain:
					captain.attack=1.
					var dir:Vector2=e.to-e.p
					captain.rotation.y=atan2(dir.x,dir.y)
			elif buildings.has(e.site):
				buildings[e.site].pulse()
		"arc","laser":
			if buildings.has(e.site): buildings[e.site].pulse()
		"rally":
			if captain:
				previous=captain.position
				flight=1.
				last_station=e.site
		"hit":
			if agents.has(e.id):
				agents[e.id].hit=1.
		"pop":
			if agents.has(e.id) and motion:
				defeated.append({"at":agents[e.id].position,"obj":agents[e.id],"age":0.,"side":1 if e.id%2==0 else -1,"boss":e.boss,"yaw":agents[e.id].rotation.y})
				agents.erase(e.id)
		"power":
			if agents.has(e.id): agents[e.id].release_power(e.word)
			if e.word=="震地": shake=.17
		"blast","counter":
			if e.type=="counter" and agents.has(e.id): agents[e.id].countered(B.STAGGER)
			if e.type=="counter" or e.kind==6: shake=.19
		"leak": shake=.13
		"zone":
			if e.kind==8:
				var rig:=Rig.new(Rig.TREE)
				rig.position=pos(e.p)
				add_child(rig)
				trees.append({"obj":rig,"left":9.,"age":0.})
		"stomp":
			for item in trees: item.obj.attack=1.

func _shadow(id:int):
	var obj:=S.part(self,S.shade(),Vector3.ZERO,false)
	shadows[id]=obj

func _move_agent(e:Dictionary,dt:float,alpha:float):
	var id:int=e.id
	var body:Rig
	if not agents.has(id):
		body=Rig.new(e.kind,0,e.elite)
		agents[id]=body
		add_child(body)
		body.position=pos(e.p)
		var dir:=game.trail.heading(e.lane,e.dist)
		body.rotation.y=atan2(dir.x,dir.y)
		_shadow(id)
	else:
		body=agents[id]
	var p:Vector2=e.last.lerp(e.p,alpha)
	if e.id%2==0 and not e.boss:
		var normal:=game.trail.heading(e.lane,e.dist).orthogonal()
		p+=normal*(.099 if e.id%4==0 else -.114)
	var travel:Vector2=e.p-e.last
	var h:=0.06
	if e.flying: h+=.65+sin(view_time*4.+id)*.118
	if e.hidden>0: h-=.816
	if e.jump>0: h+=sin(PI*e.jump/.55)*1.25
	var d:=game.trail.heading(e.lane,e.dist)
	var y:=atan2(d.x,d.y)
	body.rotation.y=lerp_angle(body.rotation.y,y,1.-exp(-dt*15.))
	var t:=view_time+id*.53
	var age:=maxf(0.,e.life-B.STEP+last_step)
	var factor:=minf(1.,age/(.53 if e.boss else .19)) if motion else 1.
	body.stretch=maxf(.011,1.+2.3*pow(factor-1.,3)+1.3*pow(factor-1.,2))
	if e.boss: h+=.83*sin(factor*PI)
	body.position=pos(p,h)
	body.visible=e.hidden<=0
	body.pose(t,e.walk,minf(1.,travel.length()*17.),dt,e.windup,e.frozen>0)
	# Keep feet aligned to the route, open the torso to a three-quarter
	# view on lateral runs. Blend through corners rather than flipping.
	var cross:=sin(body.rotation.y)
	body.body.rotation.y-=cross*(.66 if e.boss else .61)
	body.body.rotation.x-=.21*absf(cross)
	if e.boss:
		var charge:float=1.-(e.windup+B.STEP-last_step)/B.BOSS_CHARGE
		body.position.y+=body.boss_pose(e.action,charge,dt,motion)
		body.body.rotation.x-=.47*sin(factor*PI)
	var shadow:MeshInstance3D=shadows[id]
	shadow.position=pos(p,.126 if absf(p.x-island.river)<1.13 else .032)
	shadow.scale=Vector3.ONE*(.57 if e.flying else .743)*body.visual_scale*body.stretch
	shadow.visible=body.visible

func _sync_guardian(dt:float):
	if not captain:
		captain=Rig.new(Rig.CAT,outfit)
		add_child(captain)
		last_station=game.captain
		captain.position=captain_target()
		_shadow(-1)
	var goal:=captain_target()
	if game.captain!=last_station:
		flight=1.
		previous=captain.position
		last_station=game.captain
	flight=maxf(0.,flight-dt*2.4) if motion else 0.
	var u:=1.-flight
	captain.position=previous.lerp(goal,u)+Vector3.UP*4.*u*(1.-u)*2.41
	if flight>0:
		captain.rotation.y=atan2(goal.x-previous.x,goal.z-previous.z)
	elif captain.attack<=0.:
		captain.rotation.y=lerp_angle(captain.rotation.y,-.38,dt*2.92)
	captain.pose(view_time,view_time*2.07,flight,dt)
	captain.body.rotation.x-=TAU*smoothstep(0.,1.,u) if flight>0 else 0.
	shadows[-1].position=Vector3(captain.position.x,.194 if game.captain>=0 else .026,captain.position.z)
	shadows[-1].scale=Vector3.ONE*(.63-.2*sin(u*PI))

func sync(dt:float,accum:=0.,wall:=-1.):
	dt=maxf(0.,dt)
	view_time+=dt
	real_time+=wall if wall>=0 else dt
	last_step=accum
	var alpha:=clampf(accum/B.STEP,.0,1.)
	island.update(wall if wall>=0 else dt,motion)
	for id in buildings.keys():
		if not game.towers.has(id):
			buildings[id].queue_free()
			buildings.erase(id)
	for i in game.towers:
		var t:Dictionary=game.towers[i]
		if not buildings.has(i) or not buildings[i].matches(t):
			if buildings.has(i): buildings[i].queue_free()
			var tw:=Tower.new(t)
			tw.position=pos(game.place(i))
			add_child(tw)
			buildings[i]=tw
			tw.cap.rotation.y=tw.yaw
		var b:Tower=buildings[i]
		if game.mobs.has(t.target): b.face(game.mobs[t.target].p-game.place(i))
		b.sync(dt,motion,t.stun>0)
	for id in agents.keys():
		if not game.mobs.has(id):
			agents[id].queue_free()
			agents.erase(id)
	for id in shadows.keys():
		if id!=-1 and not game.mobs.has(id):
			shadows[id].queue_free()
			shadows.erase(id)
	for e in game.mobs.values(): _move_agent(e,dt,alpha)
	for a in defeated.duplicate():
		a.age+=dt
		var u:=clampf(a.age/(.79 if a.boss else .332),.0,1.)
		var rig:Rig=a.obj
		if a.boss:
			var rise:=4.*u*(1.-u)
			rig.position=a.at+Vector3(u*a.side*.44,rise*1.16,u*.29)
			rig.rotation.y=a.yaw+a.side*TAU*smoothstep(.06,1.,u)
			rig.rotation.z=1.4*a.side*smoothstep(.08,.96,u)
			rig.scale=Vector3.ONE*rig.visual_scale*maxf(.002,1.-smoothstep(.19,1.,u))
		else:
			rig.position=a.at+Vector3(u*a.side*.326,2.65*u*(1.-u),u*.21)
			rig.rotation.z=a.side*u*3.7
			rig.scale=Vector3.ONE*rig.visual_scale*maxf(.002,1.-u*u)
		if u>=1.:
			rig.queue_free()
			defeated.erase(a)
	for tree in trees.duplicate():
		tree.left-=dt
		tree.age+=dt
		tree.obj.stretch=maxf(.003,minf(1.,minf(tree.left*3.,tree.age*5.)))
		tree.obj.pose(view_time,0.,0.,dt)
		if tree.left<0. or game.phase!=B.LIVE:
			tree.obj.queue_free()
			trees.erase(tree)
	_sync_guardian(dt)
	shake=maxf(0.,shake-dt*.79) if motion else 0.
	camera.position=rest+center+Vector3(sin(real_time*102.),sin(real_time*71.),0.)*shake*.56
