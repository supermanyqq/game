extends SceneTree
class Mock:
	extends "res://ui/front.gd"
	func _ready():
		profile=Profile.new("")
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	func _draw():
		layout()
		hits.clear()
		if scene=="title": title_screen()
		else:
			map_screen()
			if pop=="mission": mission()
func _initialize():
	render.call_deferred()
func render():
	var view:=Mock.new()
	root.add_child(view)
	for i in 4:
		match i:
			1: view.scene="world"
			2:
				view.pop="mission"
				view.preview=Mock.Trails.new(0)
			3:
				view.pop=""
				view.scene="title"
				view.profile.checkpoint={"level":11,"wave":5,"mode":0}
		view.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var err:=root.get_texture().get_image().save_png(OS.get_environment("HOME")+"/menu%d-%d.png"%[i,root.size.x])
		print(i," ",error_string(err))
	quit()
