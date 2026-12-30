## A model inspection stage. This is not a playthrough or a player save.
extends SceneTree
const B=preload("res://core/battle.gd")
const Board=preload("res://view/board.gd")
func _initialize():
	render.call_deferred()
func render():
	root.msaa_3d=Viewport.MSAA_2X
	for item in OS.get_cmdline_user_args():
		var n:=int(item)
		var board:=Board.new()
		var b:=B.new(n-1)
		root.add_child(board)
		board.setup(b)
		b.coins=9000
		for i in b.trail.sites.size():
			b.build(i,i%6)
			b.upgrade(i)
			b.upgrade(i,i/6)
		b.station(0)
		b.launch()
		b.events.clear()
		for j in b.trail.lanes.size():
			for k in 4: b.spawn((j*4+k+n)%24,j,1.32+k*1.68,10.)
		for i in 16:
			b.tick()
			for e in b.events: board.event(e)
			b.events.clear()
			board.sync(.05)
		for i in 5: await process_frame
		await RenderingServer.frame_post_draw
		var err:=root.get_texture().get_image().save_png(OS.get_environment("HOME")+"/staged%d.png"%n)
		print(n," ",error_string(err)," ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," triangles")
		board.queue_free()
		await process_frame
	quit()
