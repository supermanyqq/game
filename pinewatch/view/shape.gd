## Batched procedural miniatures. Coordinates use +Z forward and Y up.
## A batch has one surface. Shared meshes never get mutated per instance.
extends RefCounted
var vertices:=PackedVector3Array()
var colors:=PackedColorArray()
var normals:=PackedVector3Array()
var frame:=Transform3D.IDENTITY
const ShaderFile=preload("res://view/toy.gdshader")
static var _paint:ShaderMaterial

# Android loads meshes baked from these same generators. An editor session
# always reflects source changes unless explicitly testing the baked assets.
const BAKED_DIR="res://art/baked/"
static var use_baked:=OS.has_feature("android") or "--baked" in OS.get_cmdline_user_args()
static var baked_hits:=0

static func cached(cache:Dictionary,kind:String,key:int) -> bool:
	if cache.has(key): return true
	if not use_baked: return false
	var path:=BAKED_DIR+"%s%d.res"%[kind,key]
	if not ResourceLoader.exists(path): return false
	var lib:=ResourceLoader.load(path)
	if not lib or not lib.has_meta("parts"): return false
	cache[key]=lib.get_meta("parts")
	baked_hits+=1
	return true

static func paint() -> ShaderMaterial:
	if not _paint:
		_paint=ShaderMaterial.new()
		_paint.shader=ShaderFile
	return _paint

func mesh(mat:Material=null) -> ArrayMesh:
	var m:=ArrayMesh.new()
	if vertices.is_empty(): return m
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_COLOR]=colors
	a[Mesh.ARRAY_NORMAL]=normals
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	m.surface_set_material(0,mat if mat else paint())
	return m

static func part(parent:Node,m:Mesh,at:=Vector3.ZERO,shadow:=true) -> MeshInstance3D:
	var o:=MeshInstance3D.new()
	o.mesh=m
	o.position=at
	if not shadow: o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(o)
	return o

func finish(parent:Node,at:=Vector3.ZERO,mat:Material=null,shadow:=true) -> MeshInstance3D:
	return part(parent,mesh(mat),at,shadow)

# Clockwise winding when seen from outside.
func tri(a:Vector3,b:Vector3,c:Vector3,u:Vector3,v:Vector3,w:Vector3,tint:Color):
	vertices.append(a)
	vertices.append(c)
	vertices.append(b)
	normals.append(u)
	normals.append(w)
	normals.append(v)
	colors.append(tint)
	colors.append(tint)
	colors.append(tint)

func face(a:Vector3,b:Vector3,c:Vector3,tint:Color):
	var n:=frame.basis*(b-a).cross(c-a).normalized()
	tri(frame*a,frame*b,frame*c,n,n,n,tint)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color):
	face(a,b,c,color)
	face(a,c,d,color)

func box(p:Vector3,size:Vector3,color:Color,rot:=Basis.IDENTITY):
	var x:=rot.x*size.x*0.5
	var y:=rot.y*size.y*0.5
	var z:=rot.z*size.z*0.5
	quad(p-x-y+z,p+x-y+z,p+x+y+z,p-x+y+z,color)
	quad(p+x-y-z,p-x-y-z,p-x+y-z,p+x+y-z,color)
	quad(p+x-y+z,p+x-y-z,p+x+y-z,p+x+y+z,color)
	quad(p-x-y-z,p-x-y+z,p-x+y+z,p-x+y-z,color)
	quad(p-x+y+z,p+x+y+z,p+x+y-z,p-x+y-z,color)
	quad(p-x-y-z,p+x-y-z,p+x-y+z,p-x-y+z,color)

static func align(dir:Vector3) -> Basis:
	var y:=dir.normalized()
	if y.length_squared()<0.1: return Basis.IDENTITY
	var x:=y.cross(Vector3.BACK if absf(y.z)<0.99 else Vector3.RIGHT).normalized()
	return Basis(x,y,x.cross(y))

func beam(a:Vector3,b:Vector3,w:float,d:float,color:Color):
	box((a+b)*0.5,Vector3(w,a.distance_to(b),d),color,align(b-a))

func rod(a:Vector3,b:Vector3,r:float,s:float,color:Color,n:=8,soft:=0.53):
	cone(a,r,s,a.distance_to(b),color,n,align(b-a),soft)

func drum(y:float,r:float,s:float,h:float,c:Color,n:=12):
	cone(Vector3(0,y,0),r,s,h,c,n)

func cone(p:Vector3,r:float,s:float,h:float,color:Color,n:=10,rot:=Basis.IDENTITY,soft:=0.45):
	var tr:=frame*Transform3D(rot,p)
	var up:=tr.basis.y
	var pivot:=tr.origin
	var end:=pivot+up*h
	var u:=tr.basis.x
	var a:=pivot+u*r
	var b:=end+u*s
	var na:=(u*h+up*(r-s)).normalized()
	for i in range(1,n+1):
		var t:=TAU*i/n
		u=tr.basis.x*cos(t)+tr.basis.z*sin(t)
		var c:=pivot+u*r
		var d:=end+u*s
		var nc:=(u*h+up*(r-s)).normalized()
		var flat:=(na+nc).normalized()
		var n1:=flat.lerp(na,soft).normalized()
		var n2:=flat.lerp(nc,soft).normalized()
		if r>0:
			tri(a,b,c,n1,n1,n2,color)
			tri(pivot,a,c,-up,-up,-up,color)
		if s>0:
			tri(b,d,c,n1,n2,n2,color)
			tri(end,d,b,up,up,up,color)
		a=c
		b=d
		na=nc

func ball(p:Vector3,size:Vector3,color:Color,n:=10,m:=7,soft:=0.91,rot:=Basis.IDENTITY):
	var tr:=frame*Transform3D(rot,p)
	var points:=PackedVector3Array()
	var ns:=PackedVector3Array()
	for j in m+1:
		var phi:=PI*(float(j)/m-0.5)
		var radius:=cos(phi)
		for i in n+1:
			var t:=TAU*i/n
			var u:=Vector3(radius*cos(t),sin(phi),radius*sin(t))
			points.append(tr*(size*u))
			ns.append((tr.basis*(u/size)).normalized())
			if j==0 or i==0: continue
			var a:=points.size()-n-3
			var b:=points.size()-2
			var flat:=(ns[a]+ns[a+1]+ns[b]+ns[b+1]).normalized()
			var n1:=flat.lerp(ns[a],soft).normalized()
			var n2:=flat.lerp(ns[b],soft).normalized()
			var n3:=flat.lerp(ns[a+1],soft).normalized()
			var n4:=flat.lerp(ns[b+1],soft).normalized()
			if j>1: tri(points[a],points[b],points[a+1],n1,n2,n3,color)
			if j<m: tri(points[b],points[b+1],points[a+1],n2,n4,n3,color)

func orb(p:Vector3,r:float,c:Color,n:=8,m:=5):
	ball(p,Vector3.ONE*r,c,n,m)

func ring(p:Vector3,r:float,inner:float,h:float,color:Color,n:=24,rot:=Basis.IDENTITY):
	var tr:=frame*Transform3D(rot,p)
	var up:=tr.basis.y
	var o:=tr.origin
	var center:=o+up*h
	for i in n:
		var a:=TAU*i/n
		var b:=TAU*(i+1)/n
		var x:=tr.basis.x*cos(a)+tr.basis.z*sin(a)
		var z:=tr.basis.x*cos(b)+tr.basis.z*sin(b)
		tri(center+x*r,center+x*inner,center+z*r,up,up,up,color)
		tri(center+x*inner,center+z*inner,center+z*r,up,up,up,color)
		if h>0:
			tri(o+x*r,center+x*r,o+z*r,x,x,z,color)
			tri(center+x*r,center+z*r,o+z*r,x,z,z,color)
			tri(o+x*inner,o+z*inner,center+x*inner,-x,-z,-x,color)
			tri(o+z*inner,center+z*inner,center+x*inner,-z,-z,-x,color)
			tri(o+x*r,o+z*r,o+x*inner,-up,-up,-up,color)
			tri(o+x*inner,o+z*r,o+z*inner,-up,-up,-up,color)

func crystal(p:Vector3,r:float,length:float,c:Color,rot:=Basis.IDENTITY):
	cone(p,0.,r,length*0.32,c,6,rot,0.02)
	cone(p+rot.y*length*0.32,r,r*0.85,length*0.34,c.lightened(0.07),6,rot,0.02)
	cone(p+rot.y*length*0.66,r*0.85,0.,length*0.34,c.lightened(0.23),6,rot,0.02)


static var _shadow:PlaneMesh
static func shade() -> PlaneMesh:
	if not _shadow:
		_shadow=PlaneMesh.new()
		_shadow.size=Vector2(2.,2.)
		var material:=ShaderMaterial.new()
		material.shader=preload("res://view/shade.gdshader")
		_shadow.material=material
	return _shadow
