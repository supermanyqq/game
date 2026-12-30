extends SceneTree
const B=preload("res://core/battle.gd")
const Board=preload("res://view/board.gd")
const Rig=preload("res://view/creatures.gd")
func _initialize():
	run.call_deferred()
func run():
	root.msaa_3d=Viewport.MSAA_2X
	for item in OS.get_cmdline_user_args():
		var n:=int(item)
		var board:=Board.new()
		root.add_child(board)
		var game:=B.new(n-1)
		board.setup(game)
		board.island.update(.5,true)
		for i in 6:
			var obj:=Rig.new([0,23,5,4,11,24][i])
			board.add_child(obj)
			obj.position=board.pos(game.trail.point(0,2.2+i*2.),.18 if i!=3 else .79)
			obj.pose(.321,.36,1.,.01)
		for j in 5: await process_frame
		await RenderingServer.frame_post_draw
		var err:=root.get_texture().get_image().save_png(OS.get_environment("HOME")+"/island%d.png"%n)
		print(n," ",error_string(err)," ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		board.queue_free()
		await process_frame
	quit()
