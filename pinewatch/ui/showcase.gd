## The handbook and wardrobe share a small, independent inspection stage.
extends SubViewport
const Rig=preload("res://view/creatures.gd")
const A=preload("res://core/atlas.gd")
const B=preload("res://core/battle.gd")
const Tower=preload("res://view/tower.gd")
var actor:Rig
var tower:Tower
var cam:=Camera3D.new()
var yaw:=.32
var manual:=false
var age:=0.
var performing:=""
var charge:=0.
var attacks:=0
var jump:=0.
var selected:=-1
var pivot:=Node3D.new()

func _ready():
	size=Vector2i(512,512)
	transparent_bg=true
	msaa_3d=Viewport.MSAA_2X
	own_world_3d=true
	render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=2.58
	cam.position=Vector3(0,0,10)
	cam.current=true
	var sun:=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-36,-37,0)
	sun.light_energy=1.06
	var ambient:=Environment.new()
	ambient.background_mode=Environment.BG_COLOR
	ambient.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	ambient.ambient_light_color=Color("dbe3fb")
	ambient.ambient_light_energy=0.28
	cam.environment=ambient
	add_child(pivot)
	pivot.rotation.x=.17

func pose(outfit:int,t:float):
	if not actor or selected!=outfit:
		if actor: actor.queue_free()
		selected=outfit
		actor=Rig.new(Rig.CAT,outfit)
		pivot.add_child(actor)
		actor.position.y=-.88
	actor.rotation.y=.24+sin(t*.95)*.57
	actor.pose(t,0.,0.,.016)
	actor.body.rotation.x=-.09

func display(tab:int,id:int,variant:int,quality:bool):
	var key:=id if tab==0 else 100+id*4+variant
	if key==selected: return
	var keep_heading:=key>=100 and selected>=100 and (key-100)/4==(selected-100)/4
	selected=key
	if actor:
		actor.queue_free()
		actor=null
	if tower:
		tower.queue_free()
		tower=null
	age=0.
	if not keep_heading:
		manual=false
		yaw=.32
	charge=0.
	jump=0.
	attacks=0
	performing=""
	msaa_3d=Viewport.MSAA_2X if quality else Viewport.MSAA_DISABLED
	size=Vector2i(336,336) if quality else Vector2i(224,224)
	if tab==0:
		pivot.rotation.x=.09
		actor=Rig.new(id)
		actor.visual_scale=1.
		pivot.add_child(actor)
		cam.size=2.72 if actor.winged else 2.2
		if id==8: cam.size=2.55
	else:
		pivot.rotation.x=.39
		var data:={"kind":id,"tier":mini(3,variant+1),"branch":maxi(-1,variant-2),"site":0,"forge":0}
		tower=Tower.new(data)
		pivot.add_child(tower)
		cam.size=3.29
		tower.position.y=-1.16
		tower.drop=1.
	update(0.,false)

func turn(angle:float):
	manual=true
	yaw=wrapf(yaw+angle,-PI,PI)

func play_move():
	if tower: tower.pulse()
	if not actor: return
	performing=A.move_name(actor.kind,attacks)
	attacks+=1
	if performing=="":
		jump=.67
		actor.attack=1.
	else:
		charge=B.BOSS_CHARGE if A.is_boss(actor.kind) else B.FOE_CHARGE
		actor.power_left=0.

func update(dt:float,animate:bool):
	if animate: age+=dt
	if not manual: yaw=.32+sin(age*.87)*.43
	if tower:
		tower.rotation.y=yaw
		tower.sync(dt,animate,false)
		return
	if not actor: return
	var boss:=A.is_boss(actor.kind)
	if charge>0.:
		charge=maxf(0.,charge-dt)
		if charge<=0.:
			actor.release_power(performing)
			if performing in ["冲锋","夜袭"]: jump=.67
			performing=""
	jump=maxf(0.,jump-dt)
	actor.rotation.y=yaw
	var speed:=.72 if animate and charge<=0. else 0.
	actor.pose(age,age*1.3,speed,dt,charge)
	actor.body.rotation.x+=.47
	actor.position.y=-.76+.37*sin(jump*PI/.67)
	if actor.flying: actor.position.y+=sin(age*4.)*.103+.11
	if boss:
		var lift:=actor.boss_pose(performing,1.-charge/B.BOSS_CHARGE,dt,true)
		actor.position.y+=lift*.27
	if actor.kind==15 and charge>0.: actor.body.rotation.x+=.71*sin(charge*PI/B.FOE_CHARGE)
