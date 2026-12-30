## The wardrobe uses the same animated character and outfit meshes as the island.
extends SubViewport
const Rig=preload("res://view/creatures.gd")
var actor:Rig
var selected:=-1
var pivot:=Node3D.new()

func _ready():
	size=Vector2i(512,512)
	transparent_bg=true
	msaa_3d=Viewport.MSAA_2X
	own_world_3d=true
	render_target_update_mode=SubViewport.UPDATE_ALWAYS
	var cam:=Camera3D.new()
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
