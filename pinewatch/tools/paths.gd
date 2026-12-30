## Bake a metric distance field for seamless intersections, from the same
## curves used by combat. Red = closest path, green = distance to plinth.
extends SceneTree
const Trails=preload("res://core/trails.gd")
const W=512
const H=320
const UNIT=512./24.
const SIZE=25
func _initialize():
	var atlas:=Image.create_empty(W*4,H*4,false,Image.FORMAT_RGB8)
	var brush:=[]
	for y in range(-SIZE,SIZE+1):
		for x in range(-SIZE,SIZE+1):
			var d:=Vector2(x,y).length()/UNIT
			if d<1.15: brush.append(Vector2i((x+y*W)*3,roundi(255*d/1.15)))
	for i in 16:
		var bytes:=PackedByteArray()
		bytes.resize(W*H*3)
		bytes.fill(255)
		var t:=Trails.new(i)
		var painted:={}
		var targets:=PackedVector2Array()
		for path in t.lanes:
			var samples:=ceili(path.get_baked_length()*13.)
			for j in samples+1:
				targets.append(path.sample_baked(path.get_baked_length()*float(j)/samples))
		for channel in 2:
			if channel==1: targets=t.sites
			for p in targets:
				var at:=roundi((p.x+12.)*UNIT)+W*roundi((p.y+7.5)*UNIT)
				var n:=at*3+channel
				if painted.has(n): continue
				painted[n]=true
				for dot:Vector2i in brush:
					var j:=n+dot.x
					if bytes[j]>dot.y: bytes[j]=dot.y
		var tex:=Image.create_from_data(W,H,false,Image.FORMAT_RGB8,bytes)
		atlas.blit_rect(tex,Rect2i(0,0,W,H),Vector2i((i%4)*W,(i/4)*H))
	var err:=atlas.save_png("res://art/roads.png")
	print("Distance fields ",error_string(err))
	quit(err)
