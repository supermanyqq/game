## A little floating landscape surrounding a playable route network.
## Foliage is generated once per species then batched with MultiMesh.
extends Node3D
const S=preload("res://view/shape.gd")
const A=preload("res://core/atlas.gd")
const Trails=preload("res://core/trails.gd")
const GROUND=preload("res://view/ground.gdshader")
const SEA=preload("res://view/water.gdshader")
const GATE=preload("res://view/portal.gdshader")
const FIELD=preload("res://art/roads.png")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const SUN=Color("ffb52d")
const WOOD=Color("955235")
const BARK=Color("663241")
const CREAM=Color("fff4c9")
const INK=Color("43294d")
const TEAL=Color("218e77")
const PALETTE=[
	["79bd58","efbd7a","9b755a","228baa","2bddd1","409d36","89c240","146348","fbe465"],
	["d7994c","ffe0aa","a35341","24788c","1de9c7","e55220","ff9922","a72e2c","ffce2f"],
	["b9e4fa","87b1db","705284","354771","47d8ef","267797","e3faff","224378","70cde7"],
	["cb8653","ffdaa1","aa4742","26325a","09beb9","329673","a6d63e","137062","ffd671"]]
const STREAM=[17.,-1.56,4.65,-4.75,1.6,-1.55,16.,4.66,-4.7,1.57,4.72,16.,1.58,-1.55,-4.67,1.57]
var path:Trails
var biome:int
var rng:=RandomNumberGenerator.new()
var cols:PackedColorArray
var water:=ShaderMaterial.new()
var ground:=ShaderMaterial.new()
var gates:=[]
var wheel:Node3D
var flame:Node3D
var river:float
var time:=0.
var pool:={}
var matrices:={}
var busy:=[]
var baked:=false
var leaf_cloud:MultiMeshInstance3D
var accents:Array[MultiMeshInstance3D]=[]

func pos(p:Vector2,y:=0.) -> Vector3:
	return Vector3(p.x,y,p.y)

func setup(t:Trails,quality:=true):
	path=t
	biome=t.level/4
	river=STREAM[t.level]
	if river<15:
		# Align the stream to the midpoint of a cell column.
		var column:=clampi(roundi((river+9.42)/3.14-.5),0,5)
		river=(t.nodes[Trails.CODES[column]].x+t.nodes[Trails.CODES[column+1]].x)*.5
	rng.seed=9527+path.level*231
	for c in PALETTE[biome]: cols.append(Color(c))
	if S.use_baked: baked=_mount()
	if not baked: _generate()
	_batch()
	_weather()
	set_detail(quality)

func _mount() -> bool:
	var filename:=S.BAKED_DIR+"island%d.scn"%path.level
	if not ResourceLoader.exists(filename): return false
	var scene:=ResourceLoader.load(filename) as PackedScene
	if not scene: return false
	var model:=scene.instantiate()
	add_child(model)
	var detail:Dictionary=model.get_meta("island")
	ground=detail.ground
	water=detail.water
	flame=model.get_node(detail.flame)
	if not detail.wheel.is_empty(): wheel=model.get_node(detail.wheel)
	for item in detail.gates:
		gates.append([model.get_node(item[0]),item[1],model.get_node(item[2]),item[3]])
	pool=detail.pool
	matrices=detail.matrices
	busy=detail.busy
	return true

func _generate():
	_land()
	_bridges()
	_plinths()
	for gate in path.entries.size(): _portal(gate)
	_home()
	_scenery()

func _land():
	var beach:=S.new()
	var top:=S.new()
	var loops:=[]
	for i in 116:
		var a:=TAU*i/116.
		var x:=cos(a)
		var z:=sin(a)
		var d:=pow(pow(absf(x),6.)+pow(absf(z),6.),-1./6.)*(1.+rng.randf_range(-.011,.009))
		loops.append(Vector3(x*11.21*d,0,z*6.62*d))
	for i in loops.size():
		var a:Vector3=loops[i]
		var b:Vector3=loops[(i+1)%loops.size()]
		top.face(Vector3.ZERO,b,a,Color.WHITE)
		for h in 3:
			var p:Vector3=a*[1.,1.002,1.008][h]-Y*[.0,.18,.36][h]
			var q:Vector3=b*[1.,1.002,1.008][h]-Y*[.0,.18,.36][h]
			var r:Vector3=a*[1.002,1.008,1.024][h]-Y*[.18,.36,.91][h]
			var v:Vector3=b*[1.002,1.008,1.024][h]-Y*[.18,.36,.91][h]
			var c:Color=cols[0].darkened(.21) if h==0 else cols[2].darkened(.15*h).lightened(rng.randf()*.063)
			beach.quad(p,q,v,r,c)
	beach.finish(self)
	ground.shader=GROUND
	ground.set_shader_parameter("map_tex",FIELD)
	ground.set_shader_parameter("sheet_offset",Vector2(path.level%4,path.level/4)*.25)
	ground.set_shader_parameter("grass",cols[0])
	ground.set_shader_parameter("sand",cols[1])
	ground.set_shader_parameter("rocks",cols[2])
	ground.set_shader_parameter("river",river)
	ground.set_shader_parameter("theme",float(biome))
	top.finish(self,Vector3.ZERO,ground,false)
	water.shader=SEA
	water.set_shader_parameter("deep",cols[3])
	water.set_shader_parameter("shore",cols[4])
	var plane:=PlaneMesh.new()
	plane.size=Vector2(88.,60.)
	plane.material=water
	S.part(self,plane,Vector3(0,-.63,0),false)

func _bridges():
	if river>=15: return
	var b:=S.new()
	for a in path.edges:
		var p:Vector2=path.nodes[a]
		if p.x>=river: continue
		for to in path.edges[a]:
			var q:Vector2=path.nodes[to]
			if q.x<river: continue
			b.frame.origin=Vector3(river,0.,p.y)
			b.box(Y*.024,Vector3(2.08,.065,1.395),BARK)
			for i in 8:
				var x:float=-.91+.26*i
				b.box(Vector3(x,.066,0),Vector3(.245,.067,1.34),WOOD.lightened(rng.randf_range(.28,.45)),Basis(Y,rng.randf_range(-.04,.04)))
			for side in [-1,1]:
				b.box(Vector3(.0,.128,.641*side),Vector3(2.09,.125,.084),Color("be723a"))
				for end in [-1,1]:
					b.cone(Vector3(end*.854,.0,.655*side),.091,.095,.249,WOOD,7)
					b.cone(Vector3(end*.854,.219,.655*side),.104,.11,.048,SUN,7)
	if not b.vertices.is_empty(): b.finish(self)

func _plinths():
	var b:=S.new()
	for p in path.sites:
		b.frame=Transform3D(Basis.IDENTITY,pos(p))
		b.drum(.0,.849,.803,.075,Color("754534"),16)
		b.drum(.065,.819,.777,.075,Color("cb8448"),16)
		b.drum(.125,.72,.674,.046,Color("ffdd9a"),16)
		b.ring(Vector3(0,.168,0),.633,.607,.012,Color("f8ba6b"),24)
		for i in 8:
			var a:=TAU*i/8.
			b.box(Vector3(cos(a)*.739,.144,sin(a)*.739),Vector3(.148,.097,.512),Color("fff2bf") if i%2 else Color("ffce7c"),Basis(Y,-a))
	b.finish(self)

func _portal(id:int):
	var anchor:=Node3D.new()
	add_child(anchor)
	var p:Vector2=path.entries[id]
	anchor.position=pos(p)
	var color:=Color(A.COLOURS[id])
	var b:=S.new()
	b.drum(.0,.886,.843,.122,Color("432148"),12)
	b.drum(.11,.822,.702,.107,Color("795778"),12)
	b.ring(Y*.213,.762,.585,.034,color)
	var o:=Node3D.new()
	anchor.add_child(o)
	o.position=Vector3(0,.442,-.136)
	o.rotation.x=-.94
	for i in 12:
		var a:=TAU*i/12.
		var q:=b
		q.frame=Transform3D(Basis(Vector3.RIGHT,-.94)*Basis(Z,a),o.position)
		q.box(Vector3(.0,.655,0.),Vector3(.31,.239 if i%3 else .368,.297),Color("68417e") if i%2 else Color("492659"))
		if i%3==0: q.box(Vector3(.0,.727,.151),Vector3(.169,.169,.054),color,Basis(Z,.785))
	b.finish(anchor)
	var disc:=S.new()
	disc.rod(Z*.025,Z*.079,.577,.577,Color.WHITE,32)
	var mat:=ShaderMaterial.new()
	mat.shader=GATE
	mat.set_shader_parameter("glow",color)
	disc.finish(o,Vector3.ZERO,mat,false)
	var halo:=S.new()
	halo.ring(Z*.078,.598,.54,.028,color,30,Basis(X,PI*.5))
	for s in [-1,1]:
		halo.crystal(Vector3(0.579*s,-.108,.184),.086,.199,Color.WHITE)
	var rotor:=halo.finish(o,Vector3.ZERO,null,false)
	gates.append([anchor,mat,rotor,id*.85])

func _home():
	var b:=S.new()
	var p:=path.exit_pos
	b.drum(0.,.966,.933,.18,INK,12)
	b.drum(.14,.897,.847,.19,Color("eee4bc"))
	b.drum(.28,.812,.637,.861,CREAM,14)
	for i in 10:
		var a:=TAU*i/10.
		b.box(Vector3(cos(a)*.727,.699,sin(a)*.727),Vector3(.118,.746,.093),WOOD,Basis(Y,-a))
	b.box(Vector3(.0,.423,.724),Vector3(.396,.663,.183),BARK)
	b.ball(Vector3(.0,.71,.701),Vector3(.198,.181,.121),BARK,8,4)
	b.orb(Vector3(.087,.476,.834),.044,SUN)
	var hue:=Color("218469") if biome!=2 else Color("3171b4")
	b.drum(1.,.863,.992,.122,Color("623343"))
	for i in 3:
		b.drum(1.1+i*.221,.954-.201*i,.609-.203*i,.277,hue.lightened(.09*i))
	b.drum(1.714,.349,.333,.156,SUN)
	b.drum(1.84,.337,.389,.057,WOOD)
	b.finish(self,pos(p))
	var gem:=S.new()
	gem.ball(Vector3.ZERO,Vector3(.28,.394,.278),Color("c56b0f"))
	for layer in 3:
		for j in 7:
			var a:=TAU*(j+.5*(layer%2))/7
			var dir:=Vector3(cos(a),0.,sin(a))
			gem.rod(dir*.21+Y*(-.28+layer*.19),dir*.294+Y*(.014+layer*.19),.118,.034,Color("ffd33d"),6)
	gem.orb(Vector3(0,.341,0),.107,Color("fff9a4"))
	flame=gem.finish(self,pos(p,2.14),null,false)

func _apart(p:Vector2,r:float) -> bool:
	if absf(p.x-river)<.51+r: return false
	if r>.24 and p.distance_to(path.exit_pos)<2.19+r: return false
	for v in path.sites:
		if v.distance_to(p)<.98+r: return false
	for curve in path.lanes:
		if curve.get_closest_point(p).distance_to(p)<.736+r: return false
	for q in busy:
		if Vector2(q.x,q.z).distance_to(p)<q.y+r: return false
	return true

func _put(key:String,p:Vector2,s:float,angle:float):
	if not matrices.has(key):
		matrices[key]=[]
		pool[key]=_plant(key)
	matrices[key].append(Transform3D(Basis(Y,angle).scaled(Vector3.ONE*s),pos(p,.012)))

func _scenery():
	var slots:=[]
	for y in [-5.86,5.84]:
		for x in range(-9,10,2):
			var p:=Vector2(x+rng.randf_range(-.39,.39),y)
			if _apart(p,.70): slots.append(p)
	if not slots.is_empty():
		var p:Vector2=slots[path.level%slots.size()]
		_landmark(p)
		busy.append(Vector3(p.x,1.41,p.y))
	for i in 470:
		var p:=Vector2(rng.randf_range(-10.53,10.53),rng.randf_range(-6.06,6.06))
		if absf(p.x)>9.15 and absf(p.y)>5.02: continue
		var outer:=absf(p.x)>9.8 or absf(p.y)>5.17
		var ratio:=rng.randf_range(.80,1.23) if outer else rng.randf_range(.51,.82)
		var size:=.69*ratio
		if not _apart(p,size): continue
		var which:=rng.randi_range(0,5)
		if i>265 and which<3: which=4
		var key:String=["pine","oak","oak2","rock","bush","bush"][which]
		if biome==3 and which<=2: key="palm" if which==0 else "cactus"
		_put(key,p,ratio,rng.randf()*TAU)
		busy.append(Vector3(p.x,size*.92,p.y))
	for i in 830:
		var p:=Vector2(rng.randf_range(-10.36,10.36),rng.randf_range(-6.08,6.08))
		if absf(p.x)>9.15 and absf(p.y)>5.19: continue
		if not _apart(p,.078): continue
		var which:=rng.randi_range(0,11)
		var key:="grass" if which<6 else ("bloom" if which<9 else "tiny")
		if biome==3 and which<8: key="tiny"
		_put(key,p,rng.randf_range(.57,1.28),rng.randf()*TAU)
	for lane in path.lanes:
		for j in range(1,int(lane.get_baked_length()),2):
			var p:Vector2=lane.sample_baked(j+rng.randf())
			p+=Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.31,.64)
			if absf(p.x-river)<1.06 or not _near_road(p): continue
			_put("grit",p,rng.randf_range(.29,.78),rng.randf()*TAU)

func _near_road(p:Vector2) -> bool:
	for v in path.sites:
		if p.distance_to(v)<1.: return false
	return true


func _plant(key:String) -> Mesh:
	var b:=S.new()
	match key:
		"pine":
			b.drum(0.,.214,.11,1.35,WOOD,8)
			for i in 3:
				var h:=.367+i*.431
				var r:=.793-i*.149
				b.drum(h,r,.04,1.01,cols[7].lightened(i*.117),9)
				if biome==2: b.drum(h+.16,r*.91,.01,.897,cols[6],9)
		"oak","oak2":
			var c:=cols[5] if key=="oak" else cols[6]
			b.drum(0.,.211,.118,1.37,WOOD,8)
			b.ball(Y*1.37,Vector3(.786,.859,.758),c,9,6,.32)
			for i in 5:
				var a:=TAU*i/5
				var p:=Vector3(cos(a)*.427,1.24+.165*(i%2),sin(a)*.418)
				b.ball(p,Vector3(.466,.534,.429),c.lightened(i*.038),7,5,.41)
			if biome==2: b.ball(Y*1.93,Vector3(.665,.382,.681),Color("edfaff"),8,5,.51)
		"palm":
			b.rod(Vector3.ZERO,Vector3(.18,1.572,0),.206,.126,WOOD)
			for i in 7:
				var rot:=Basis(Y,TAU*i/7.)*Basis(Z,.19-.49*(i%2))
				b.ball(Vector3(.18,1.57,0)+rot.x*.48,Vector3(.691,.113,.238),cols[5 if i%2 else 6],7,4,.41,rot)
			b.orb(Vector3(.223,1.389,.142),.166,BARK)
		"cactus":
			b.drum(.0,.224,.224,1.084,cols[5],8)
			b.orb(Y*1.08,.225,cols[5])
			for i in [-1,1]:
				var h:float=.44+.158*i
				b.rod(Y*h,Vector3(.422*i,h+.17,0),.166,.147,cols[5])
				b.cone(Vector3(.412*i,h+.12,0),.157,.145,.366,cols[5])
				b.orb(Vector3(.412*i,h+.472,0),.147,cols[5])
			b.orb(Y*1.32,.128,Color("ef486a"))
		"rock":
			for i in 3:
				var a:=TAU*i/3
				var p:=Vector3(cos(a)*.281,.131,sin(a)*.254)
				b.ball(p,Vector3(.464,.738-.183*i,.45),cols[2].lerp(Color("978f98"),.5).lightened(i*.093),6,4,.073,Basis(Z,.27*i))
			if biome>=2:
				b.crystal(Vector3(.296,.151,.272),.262,.955,Color("33f6f4"),Basis(Z,-.28))
		"bush":
			for j in 3:
				b.ball(Vector3(.351*(j-1),.181,.172*(j%2)),Vector3(.326,.391-.07*j,.381),cols[5].lightened(.08*j),7,5,.18)
			for j in 5:
				b.orb(Vector3(.15*(j-2),.432,.117*(j%2)),.085,cols[8] if j%2 else CREAM,6,4)
		"bloom":
			if biome==0:
				b.drum(.0,.061,.055,.151,CREAM,7)
				b.ball(Y*.161,Vector3(.154,.098,.153),Color("fe4530"),7,4)
				b.orb(Vector3(.03,.248,.03),.034,CREAM,6,4)
			elif biome==1:
				b.ball(Y*.157,Vector3(.235,.195,.232),Color("ff7724"),8,5,.54)
				b.cone(Y*.295,.053,.036,.118,cols[7],6)
			else: b.crystal(Vector3.ZERO,.134,.38,cols[8])
		"grass":
			for i in 3:
				b.rod(Vector3((i-1)*.043,0.,0.),Vector3((i-1)*.176,.164+i*.049,-.093),.047,0.,cols[6],4)
		"tiny":
			b.orb(Y*.028,.121,cols[2].lightened(.32),6,4)
			b.orb(Vector3(.138,.03,.087),.077,cols[2].lightened(.42),5,4)
		"grit":
			b.ball(Vector3.ZERO,Vector3(.147,.036,.086),cols[1].lightened(.36),6,4)
			b.ball(Vector3(.141,0.,.117),Vector3(.081,.031,.076),cols[1].darkened(.153),5,4)
	return b.mesh()

func _batch():
	var spots:=[]
	for p in path.sites:
		spots.append(Vector3(p.x,1.114,p.y))
	for p in path.entries:
		spots.append(Vector3(p.x,1.273,p.y))
	spots.append(Vector3(path.exit_pos.x,1.264,path.exit_pos.y))
	for p in busy:
		spots.append(Vector3(p.x,p.y*1.42,p.z))
	var shadows:=MultiMesh.new()
	shadows.transform_format=MultiMesh.TRANSFORM_3D
	shadows.mesh=S.shade()
	shadows.instance_count=spots.size()
	for i in spots.size():
		var p:Vector3=spots[i]
		shadows.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(p.y,1.,p.y)),Vector3(p.x+.062,.021,p.z+.018)))
	var shade:=MultiMeshInstance3D.new()
	shade.multimesh=shadows
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shade)
	for key in matrices:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=pool[key]
		mm.instance_count=matrices[key].size()
		for j in mm.instance_count: mm.set_instance_transform(j,matrices[key][j])
		var obj:=MultiMeshInstance3D.new()
		obj.multimesh=mm
		if key in ["grass","grit","tiny"]:
			obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			accents.append(obj)
		add_child(obj)

func _landmark(p:Vector2):
	var b:=S.new()
	var r:=S.new()
	var offset:=Vector3(0.,1.362,.0)
	if biome==1 or biome==0:
		b.drum(.0,.64,.437,1.495,Color("ffdc96"),8)
		b.drum(.322,.676,.664,.115,WOOD,8)
		b.drum(1.28,.671,.661,.142,WOOD,8)
		b.drum(1.404,.711,.073,.728,Color("d93631") if biome==1 else TEAL,8)
		b.box(Vector3(0,.379,.519),Vector3(.32,.633,.179),BARK)
		if biome==1:
			for i in 4:
				r.frame=Transform3D(Basis(Z,TAU*i/4.),Vector3.ZERO)
				r.box(Y*.629,Vector3(.064,1.32,.067),WOOD)
				r.box(Vector3(.118,.887,.027),Vector3(.201,.689,.045),CREAM)
			r.frame=Transform3D.IDENTITY
			r.orb(Z*.04,.142,Color("d03e28"))
			offset.z=.675
		else:
			offset.y=2.083
			r.drum(0.,.064,.049,.57,WOOD,7)
			r.box(Vector3(.26,.41,0.),Vector3(.489,.301,.038),Color("f55825"))
	else:
		var c:=cols[2].lightened(.35)
		for i in [-1,1]:
			b.cone(X*(i*.529),.246,.177,1.292,c,7)
			b.cone(Vector3(i*.529,1.232,0.),.263,.261,.145,SUN,8)
			b.crystal(Vector3(i*.529,1.344,0.),.206,.624,cols[4])
		r.ring(Vector3.ZERO,.704,.65,.066,SUN,25,Basis(X,1.13))
		r.ring(Vector3.ZERO,.581,.54,.063,CREAM,25,Basis(Z,1.33))
		r.crystal(-Y*.463,.303,.922,Color("53fcfe"))
		offset.y=1.06
	b.finish(self,pos(p))
	wheel=r.finish(self,pos(p)+offset)

func _weather():
	var b:=S.new()
	if biome==2:
		b.orb(Vector3.ZERO,.041,Color.WHITE,5,3)
	else:
		b.ball(Vector3.ZERO,Vector3(.121,.019,.051),cols[8],5,3)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=b.mesh()
	mm.instance_count=36 if biome!=2 else 92
	leaf_cloud=MultiMeshInstance3D.new()
	leaf_cloud.multimesh=mm
	leaf_cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(leaf_cloud)

func set_detail(enabled:bool):
	for obj in accents: obj.visible=enabled
	var mm:=leaf_cloud.multimesh
	mm.visible_instance_count=mm.instance_count if enabled else mm.instance_count/3

func update(dt:float,moving:bool):
	if moving: time+=dt
	var t:=time
	ground.set_shader_parameter("cycle",t)
	water.set_shader_parameter("cycle",t)
	for item in gates:
		item[1].set_shader_parameter("cycle",t+item[3])
		item[2].rotation.z=t*.92+item[3]
	flame.position.y=2.211+sin(t*2.61)*.106
	flame.rotation.y=t*.862
	if wheel:
		if biome==1: wheel.rotation.z=-t*.86
		elif biome==0: wheel.rotation.y=sin(t*4.)*.47
		else: wheel.rotation.y=t
	leaf_cloud.visible=moving
	if not moving: return
	var mm:=leaf_cloud.multimesh
	for i in mm.visible_instance_count:
		var u:=float(i)
		var h:=fposmod(8.+u*1.553-t*(.63+fmod(u,5.)*.073),7.)
		var x:=fposmod(u*9.423+t*.636+sin(u*18.59+t*1.242)*.31,23.)-11.5
		var z:=fposmod(u*7.833+sin(u*.44+t),15.)-6.45
		var rot:=Basis(Y,u+t*1.69)*Basis(X,sin(u+t)*1.54)
		mm.set_instance_transform(i,Transform3D(rot,Vector3(x,h,z)))
