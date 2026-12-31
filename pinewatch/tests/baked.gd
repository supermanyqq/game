## Verify Android-ready assets after tools/bake.gd. Optional -- render
## compares real frames against the procedural path with the same camera.
extends SceneTree
const S=preload("res://view/shape.gd")
const B=preload("res://core/battle.gd")
const View=preload("res://view/board.gd")
const Rig=preload("res://view/creatures.gd")
const Tower=preload("res://view/tower.gd")
const A=preload("res://core/atlas.gd")
var failures:=0
var render:=false

func _initialize():
	run.call_deferred()

func check(ok:bool,msg:String):
	if ok: return
	failures+=1
	printerr("FAIL ",msg)

func clear_models():
	Rig.cache.clear()
	Tower.cache.clear()

func run():
	render="render" in OS.get_cmdline_user_args()
	S.use_baked=true
	for kind in Rig.CAT:
		for elite in [false,true]: Rig.new(kind,0,elite).free()
	for outfit in A.OUTFIT.size(): Rig.new(Rig.CAT,outfit).free()
	Rig.new(Rig.TREE).free()
	for kind in A.PRICE.size():
		for step in [[1,-1],[2,-1],[3,0],[3,1]]:
			Tower.new({"kind":kind,"tier":step[0],"branch":step[1],"forge":0,"site":0}).free()
	var hits:=S.baked_hits
	check(hits==78,"all 78 models loaded from resources")
	for model in Rig.cache.values():
		check(model.body.get_surface_count()==1 and model.face.get_surface_count()==1,"actor mesh")
	for model in Tower.cache.values():
		check(model[0].get_surface_count()==1 and model[1].get_surface_count()==1,"tower mesh")
	for stage in A.COUNT:
		var sample:Image
		if render: sample=await board_image(stage,false)
		var result:Image=await board_image(stage,true)
		if render:
			var metrics:=sample.compute_image_metrics(result,false)
			print("Island ",stage+1," mean difference ",metrics.mean)
			check(metrics.mean<0.002,"island render "+str(stage+1))
	print("Baked assets: 16 scenes, ",hits," models, failures ",failures)
	quit(int(failures>0))

func board_image(stage:int,baked:bool) -> Image:
	S.use_baked=baked
	clear_models()
	var b:=B.new(stage)
	var v:=View.new()
	root.add_child(v)
	v.setup(b,true,stage%5)
	check(v.island.baked==baked,"asset path "+str(stage+1))
	check(v.island.gates.size()==b.trail.entries.size(),"gate count")
	check(v.island.pool.size()>=6 and v.island.busy.size()>8,"scenery present")
	if render:
		b.build(0,stage%6)
		for i in 5: b.spawn((stage+i*5)%24,0,float(i*2+1),1.,i==0)
	v.sync(.55)
	v.island.update(1.4,true)
	var image:Image
	if render:
		await process_frame
		await RenderingServer.frame_post_draw
		image=root.get_texture().get_image()
	v.free()
	return image
