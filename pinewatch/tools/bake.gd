## Build-time only. No baked scenes or platform-specific caches are required
## to work in the editor. Never uses headless MultiMesh buffers as source data.
extends SceneTree
const Island=preload("res://view/island.gd")
const Trails=preload("res://core/trails.gd")
const S=preload("res://view/shape.gd")
const Rig=preload("res://view/creatures.gd")
const Tower=preload("res://view/tower.gd")
const A=preload("res://core/atlas.gd")
var failed:=false

func _initialize():
	run.call_deferred()

func run():
	S.use_baked=false
	var err:=DirAccess.make_dir_recursive_absolute(S.BAKED_DIR)
	if err!=OK:
		printerr("Cannot create bake directory: ",error_string(err))
		quit(1)
		return
	for level in 16: bake_island(level)
	for kind in Rig.CAT:
		for elite in [false,true]: Rig.new(kind,0,elite).free()
	for outfit in A.OUTFIT.size(): Rig.new(Rig.CAT,outfit).free()
	Rig.new(Rig.TREE).free()
	for kind in A.PRICE.size():
		for step in [[1,-1],[2,-1],[3,0],[3,1]]:
			Tower.new({"kind":kind,"tier":step[0],"branch":step[1],"forge":0,"site":0}).free()
	bake_models("actor",Rig.cache)
	bake_models("tower",Tower.cache)
	print("Baked 16 islands, ",Rig.cache.size()," actors and ",Tower.cache.size()," towers.")
	quit(int(failed))

func bake_models(label:String,cache:Dictionary):
	for key in cache:
		var resource:=Resource.new()
		resource.set_meta("parts",cache[key])
		save(resource,"%s%d.res"%[label,key])

func save(resource:Resource,filename:String):
	var err:=ResourceSaver.save(resource,S.BAKED_DIR+filename,ResourceSaver.FLAG_COMPRESS)
	if err!=OK:
		printerr(filename,": ",error_string(err))
		failed=true

func own(model:Node3D,parent:Node3D):
	for part in parent.get_children():
		part.name="Part%d"%part.get_index()
		part.owner=model
		own(model,part)

func bake_island(level:int):
	var island:=Island.new()
	island.setup(Trails.new(level))
	var model:=Node3D.new()
	model.name="Island%d"%level
	for part in island.get_children():
		if part is MultiMeshInstance3D: continue
		island.remove_child(part)
		model.add_child(part)
	own(model,model)
	var gates:=[]
	for item in island.gates:
		gates.append([model.get_path_to(item[0]),item[1],model.get_path_to(item[2]),item[3]])
	model.set_meta("island",{
		"flame":model.get_path_to(island.flame),
		"wheel":model.get_path_to(island.wheel) if island.wheel else NodePath(),
		"water":island.water,"ground":island.ground,"gates":gates,
		"pool":island.pool,"matrices":island.matrices,"busy":island.busy})
	var packed:=PackedScene.new()
	if packed.pack(model)!=OK:
		printerr("Cannot pack island ",level)
		failed=true
	else: save(packed,"island%d.scn"%level)
	model.free()
	island.free()
