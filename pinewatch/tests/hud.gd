extends SceneTree
class Mock:
	extends "res://ui/hud.gd"
	func _ready():
		profile=Profile.new("")
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		game=B.new(0)
		board=Board.new()
		add_child(board)
		board.setup(game)
		board.sync(.54)
		forecast=Waves.summary(game.trail,1,0,0)
		scene="battle"
	func _draw():
		layout()
		hits.clear()
		hud()
func _initialize():
	render.call_deferred()
func render():
	var view:=Mock.new()
	root.add_child(view)
	var b:=view.game
	for i in 6:
		match i:
			1:
				view.tool="build"
				view.site=0
			2:
				b.build(0,0)
				b.upgrade(0)
				view.tool="tower"
			3:
				b.station(0)
				view.tool="bell"
			4:
				b.ring(0)
				view.tool=""
				view.site=-1
			5:
				b.launch()
				for k in 110: b.tick()
		view.board.sync(.611)
		view.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var err:=root.get_texture().get_image().save_png(OS.get_environment("HOME")+"/hud%d-%d.png"%[i,root.size.x])
		print(i," ",error_string(err))
	quit()
