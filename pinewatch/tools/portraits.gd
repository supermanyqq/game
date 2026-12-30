## Generate field guide portraits from the actual 3D character rigs.
extends SceneTree
const Rig=preload("res://view/creatures.gd")
func _initialize():
	go.call_deferred()
func go():
	var vp:=SubViewport.new()
	vp.size=Vector2i(1536,1024)
	vp.transparent_bg=true
	vp.msaa_3d=Viewport.MSAA_4X
	vp.own_world_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam:=Camera3D.new()
	vp.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=4.*2.03
	cam.position=Vector3(0,0,14)
	cam.current=true
	var sun:=DirectionalLight3D.new()
	vp.add_child(sun)
	sun.rotation_degrees=Vector3(-39,-35,0)
	sun.light_energy=1.06
	var ambient:=Environment.new()
	ambient.background_mode=Environment.BG_COLOR
	ambient.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	ambient.ambient_light_color=Color("d5e7f7")
	ambient.ambient_light_energy=0.26
	cam.environment=ambient
	for i in 24:
		var pivot:=Node3D.new()
		vp.add_child(pivot)
		pivot.position=Vector3((i%6-2.5)*2.03,(1.5-i/6)*2.03,0.)
		pivot.rotation.x=0.18
		var c:=Rig.new(i)
		pivot.add_child(c)
		c.visual_scale=.81 if c.winged else (.935 if i in [2,6,7,8,14,18,21,20] else 1.1)
		c.position.y=-c.visual_scale*.62
		c.rotation.y=-.27
		c.pose(1.33,0,0,0)
		c.body.rotation.x=-.25
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var output:=vp.get_texture().get_image()
	var err:=output.save_png("res://art/foes.png")
	print("Portrait atlas ",error_string(err))
	quit(err)
