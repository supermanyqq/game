## Exercise all combat effect paths in quick succession, on a staged stress scene.
extends SceneTree
const B=preload("res://core/battle.gd")
const Board=preload("res://view/board.gd")
const Magic=preload("res://view/magic.gd")
func _initialize():
	render.call_deferred()

func render():
	var b:=B.new(15,B.PRACTICE,1)
	var board:=Board.new()
	var fx:=Magic.new()
	root.add_child(board)
	board.setup(b)
	root.add_child(fx)
	fx.setup(board)
	b.coins=10000
	for i in b.trail.sites.size():
		b.build(i,i%6)
		b.upgrade(i)
		b.upgrade(i,i/6)
	b.station(4)
	b.launch()
	for j in b.trail.lanes.size():
		for i in 5:
			var e:=b.spawn((i+j*5)%24,j,1.18+i*1.9,4.,i==2)
			e.skill=1.75
	for i in 152:
		if i%15==0 and i<150:
			var spell:=i/15
			b.mana=100.
			b.hand=[spell]
			b.cast(spell,b.mobs.values()[i/15].p)
			if i==45: b.station(7)
		b.tick()
		for e in b.events:
			board.event(e)
			fx.event(e)
		b.events.clear()
		board.sync(.05)
		fx.sync(.05)
		if i%3!=0: continue
		await process_frame
		await RenderingServer.frame_post_draw
		if i%15==6:
			var err:=root.get_texture().get_image().save_png(OS.get_environment("HOME")+"/fx%d.png"%(i/15))
			print(i/15," ",error_string(err)," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," calls")
	quit()
