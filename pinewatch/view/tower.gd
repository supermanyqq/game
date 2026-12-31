## Turrets are articulated: the ring, rotating plate, barrel, jaws and
## secondary ornaments all have different pivots.
extends Node3D
const S=preload("res://view/shape.gd")
const A=preload("res://core/atlas.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const STONE=Color("ecdbba")
const SLATE=Color("504361")
const OAK=Color("91512a")
const TEAK=Color("b16c37")
const GOLD=Color("ffae23")
const CREAM=Color("fff7af")
const MOSS=Color("489633")
const DARK=Color("302238")
const JADE=Color("146958")
const RED=Color("d43632")
const HEIGHT=[1.17,1.08,1.01,1.12,1.09,1.24]
static var cache:={}
var cap:=Node3D.new()
var pivot:=Node3D.new()
var part_a:MeshInstance3D
var part_b:MeshInstance3D
var kind:int
var tier:int
var branch:int
var idx:int
var forged:int
var color:Color
var base:float
var yaw:float
var kick:=0.
var drop:=0.
var alive:=0.
var presentation:=true

func matches(t:Dictionary) -> bool:
	return t.kind==kind and t.tier==tier and t.branch==branch and t.forge==forged

func _init(t:Dictionary):
	kind=t.kind
	tier=t.tier
	branch=t.branch
	forged=t.forge
	idx=t.site
	var key:=(kind*10+tier)*10+branch
	color=Color(A.COLOR[kind])
	base=HEIGHT[kind]+(tier-1)*.102
	if not S.cached(cache,"tower",key):
		var foot:=S.new()
		var head:=S.new()
		var first:=S.new()
		var second:=S.new()
		_common(foot)
		match kind:
			0: _archer(foot,head,first,second)
			1: _gun(foot,head,first,second)
			2: _ice(foot,head,first,second)
			3: _storm(foot,head,first,second)
			4: _vine(foot,head,first,second)
			5: _sun(foot,head,first,second)
		cache[key]=[foot.mesh(),head.mesh(),first.mesh(),second.mesh()]
	var meshes:Array=cache[key]
	S.part(self,meshes[0])
	add_child(cap)
	cap.position.y=base
	cap.add_child(pivot)
	S.part(pivot,meshes[1])
	part_a=S.part(pivot,meshes[2])
	part_b=S.part(pivot,meshes[3])
	yaw=-.6 if idx%2==0 else .65
	if forged>0:
		var jewel:=S.new()
		for i in forged:
			var a:float=(i-2.)*.46
			jewel.crystal(Vector3(sin(a)*.624,.314,cos(a)*.624),.097,.343,Color("ffe752"))
		jewel.finish(self)

func _common(b:S):
	b.drum(.169,.707,.626,.176,SLATE)
	b.drum(.248,.641,.554,base-.48,STONE)
	for i in 10:
		var a:=TAU*i/10
		b.frame=Transform3D(Basis(Y,a),Vector3.ZERO)
		b.box(Vector3(0.,.335,.555),Vector3(.329,.236,.149),STONE.lightened(.14) if i%2 else STONE.darkened(.12))
		if tier>1:
			b.box(Vector3(0.,.526,.539),Vector3(.306,.116,.085),color.darkened(.31))
		if i%2==0:
			b.box(Vector3(.0,base*.5,.553),Vector3(.083,base-.391,.114),OAK if kind in [0,4] else SLATE)
	b.frame=Transform3D.IDENTITY
	b.drum(base-.414,.562,.62,.247,color.darkened(.21))
	b.drum(base-.235,.673,.704,.112,GOLD if tier>=2 else TEAK)
	b.drum(base-.146,.636,.66,.075,SLATE)
	if tier==3:
		for i in 6:
			var a:=TAU*i/6
			var d:=Vector3(cos(a),.0,sin(a))
			b.orb(Y*(base-.18)+d*.66,.074,Color("afffff") if branch==0 else CREAM,7,4)

func _archer(b:S,h:S,a:S,d:S):
	b.drum(base-.57,.727,.313,.335,JADE,9)
	for i in 8:
		var t:=TAU*i/8.
		var unit:=Vector3(sin(t),0.,cos(t))
		b.ball(unit*.471+Y*(base-.428),Vector3(.245,.115,.421),MOSS.lightened(.045*(i%3)),7,4,.65,Basis(Y,t)*Basis(X,.55))
	b.drum(base-.184,.552,.502,.173,TEAK)
	h.drum(-.092,.33,.25,.284,OAK,9)
	var n:=2 if branch==1 else 1
	for j in n:
		var pos:=Vector3((j*.37-.185) if n==2 else 0.,.231,.0)
		var p:=pos+Z*.304
		h.box(pos,Vector3(.154,.144,1.182 if branch==0 else .992),OAK)
		h.box(pos+Z*.336,Vector3(.201,.157,.126),GOLD)
		var reach:=.517 if n==2 else .733
		for side in [-1,1]:
			var knee:Vector3=p+X*side*reach*.63-Z*.087
			var end:Vector3=p+X*reach*side-Z*.38
			h.beam(p,knee,.127,.117,TEAK)
			h.beam(knee,end,.116,.114,GOLD if tier>1 else TEAK)
			h.orb(end,.077,GOLD)
			h.rod(end,pos-Z*.364,.019,.019,CREAM,5)
		a.rod(pos-Z*.409+Y*.106,pos+Z*.571+Y*.106,.049,.049,Color("fff5da"))
		a.rod(pos+Z*.509+Y*.106,pos+Z*.83+Y*.106,.13,0.,ICE_TIP if branch==0 else SLATE,5)
		d.box(pos-Z*.378+Y*.119,Vector3(.207,.106,.191),Color("db4833"))
		if branch==0:
			h.rod(pos+Y*.209-Z*.305,pos+Y*.209+Z*.119,.119,.095,GOLD)
			h.orb(pos+Y*.218+Z*.114,.088,ICE_TIP)

const ICE_TIP=Color("80f3fc")
func _gun(b:S,h:S,a:S,d:S):
	b.drum(base-.556,.638,.542,.297,RED)
	for i in 8:
		var t:=TAU*i/8
		b.box(Y*(base-.244)+Vector3(cos(t)*.608,0,sin(t)*.608),Vector3(.17,.214,.308),STONE,Basis(Y,-t))
	h.drum(-.131,.531,.504,.232,Color("922733"))
	for side in [-1,1]:
		h.rod(Vector3(.33*side,.086,0.),Vector3(.476*side,.086,0.),.242,.186,OAK)
		h.orb(Vector3(.482*side,.096,0.),.128,GOLD)
	var steel:=Color("373454") if branch!=0 else Color("b82a26")
	var r:=.286 if branch!=1 else .366
	a.orb(Vector3(0.,.05,-.246),r*1.183,steel,12,8)
	a.rod(Vector3(0.,.05,-.211),Vector3(0.,.05,.633),r,r*.84,steel,12)
	for f in [-.203,.278,.596]:
		a.rod(Vector3(0.,.05,f),Vector3(0.,.05,f+.102),r*1.11,r*1.07,GOLD if tier>=2 else color,12)
	a.rod(Vector3(0.,.05,.702),Vector3(0.,.05,.714),r*.806,r*.806,Color("261a35"),12)
	if branch==0:
		a.rod(Vector3(0.,.05,.716),Vector3(0.,.05,.72),r*.56,r*.56,Color("ff7622"),10)
	d.ball(Vector3(0.,.014,-.32),Vector3(.183,.114,.205),RED)
	if branch==1:
		for side in [-1,1]:
			h.box(Vector3(.443*side,.073,.0),Vector3(.157,.293,.559),SLATE)

func _ice(b:S,h:S,a:S,d:S):
	b.drum(base-.51,.651,.589,.28,Color("598bd7"),10)
	h.drum(-.061,.562,.452,.157,Color("1c62a0"))
	h.ring(Y*.073,.5,.386,.084,ICE_TIP)
	a.crystal(-Y*.234,.372,.987,Color("16ddff") if branch!=1 else Color("3164ff"))
	d.ring(-Y*.027,.495,.468,.04,Color("e1ffff"),18)
	for j in (5 if branch==0 else 3):
		var t:=TAU*j/(5 if branch==0 else 3)
		var rot:=Basis(Y,t)*Basis(Z,-.47)
		d.crystal(Vector3(cos(t)*.409,-.111,-sin(t)*.409),.144,.511,ICE_TIP,rot)
	if tier>=2:
		for j in 6:
			var t:=TAU*j/6
			h.rod(Y*.021+Vector3(cos(t)*.49,0.,sin(t)*.49),Y*.34+Vector3(cos(t)*.63,.0,sin(t)*.63),.082,0.,GOLD)

func _storm(b:S,h:S,a:S,d:S):
	b.drum(base-.517,.723,.439,.289,Color("703498"),10)
	b.drum(base-.393,.613,.546,.249,Color("a544d6"),10)
	h.drum(-.138,.467,.231,.515,Color("552bbe"),10)
	for i in 3:
		var r:=.50-.066*i
		h.ring(Vector3(0,i*.132,.0),r,r-.143,.062,GOLD,15)
	a.orb(Vector3.ZERO,.32 if branch!=1 else .416,Color("d875ff"),12,8)
	a.ring(Vector3.ZERO,.474,.43,.039,Color("ffd5ff"),19,Basis(Z,.384))
	d.ring(Vector3.ZERO,.429,.396,.041,GOLD,17,Basis(X,.677))
	if tier>1:
		for i in (5 if branch==0 else 3):
			var t:=TAU*i/(5 if branch==0 else 3)
			d.orb(Vector3(cos(t)*.548,.042,sin(t)*.548),.115,Color("64eafb"))

func _vine(b:S,h:S,a:S,d:S):
	b.drum(base-.541,.71,.481,.412,Color("239b62"))
	h.drum(-.21,.306,.188,.46,MOSS,9)
	for i in 7:
		var t:=TAU*i/7
		var dir:=Vector3(sin(t),0.,cos(t))
		h.ball(dir*.418-Y*.039,Vector3(.203,.144,.443),Color("69c62b"),8,5,.62,Basis(Y,t)*Basis(X,-.441))
	var c:=Color("d9357d") if branch!=1 else Color("873bd9")
	for part in [a,d]:
		var s:=1 if part==a else -1
		part.ball(Vector3(0.,s*.112,.127),Vector3(.454,.231,.444),c)
		part.ball(Vector3(0.,s*.027,.288),Vector3(.438,.112,.356),Color("83cc22"))
		for j in 5:
			var x:float=(j-2)*.156
			var p:=Vector3(x,.016*s,.608-1.31*x*x)
			part.rod(p,p-Y*s*.173,.062,.0,CREAM,6)
	for side in [-1,1]:
		a.orb(Vector3(.191*side,.289,.19),.078,Color("ffd378"))
		if tier>=2:
			a.rod(Vector3(.177*side,.209,.042),Vector3(.322*side,.529,-.031),.081,0.,GOLD)

func _sun(b:S,h:S,a:S,d:S):
	b.drum(base-.53,.647,.581,.32,Color("e5831b"))
	b.drum(base-.437,.677,.635,.076,CREAM)
	h.drum(-.102,.471,.217,.263,GOLD)
	h.ring(Y*.091,.416,.316,.082,JADE)
	for i in 4:
		var t:=TAU*i/4.
		var dir:=Vector3(sin(t),0.,cos(t))
		h.box(dir*.437+Y*.069,Vector3(.391,.455,.083),Color("f9b938"),Basis(Y,t)*Basis(X,.85))
		h.box(dir*.415+Y*.131,Vector3(.312,.359,.084),ICE_TIP,Basis(Y,t)*Basis(X,.85))
	a.orb(Vector3.ZERO,.274,Color("fff251"),12,7)
	a.ring(Vector3.ZERO,.366,.301,.072,Color("ff8726"),17,Basis(X,1.22))
	for j in 10:
		var t:=TAU*j/10
		var dir:=Vector3(cos(t),sin(t),0.)
		d.rod(dir*.332,dir*(.636 if branch==0 else .509),.084,0.,GOLD if j%2 else CREAM,5)
	if tier>1:
		for j in 3:
			var t:=TAU*j/3
			d.orb(Vector3(cos(t)*.539,sin(t)*.539,0.),.114,Color("ff7e2b") if branch!=1 else ICE_TIP)

func face(dir:Vector2):
	yaw=atan2(dir.x,dir.y)

func pulse():
	kick=1.

func sync(dt:float,moving:bool,stunned:bool):
	if not stunned:
		alive+=dt
		cap.rotation.y=lerp_angle(cap.rotation.y,yaw,1.-exp(-dt*18.))
	drop=minf(1.,drop+dt*3.2)
	kick=maxf(0.,kick-dt*(4.25 if kind!=1 else 2.91))
	var t:=alive if moving else 0.
	var f:=sin(PI*kick)
	var bounce:=1.+.51*pow(1.-drop,2)*sin(drop*10.1-.98) if moving else 1.
	scale=Vector3(1.,bounce,1.)*(1.+.04*forged)
	var idle:=.061*sin(t*2.73) if moving else 0.
	pivot.rotation.x=-.175*f
	match kind:
		0:
			pivot.rotation.x=-.271-.184*f
			pivot.position.z=-.138*f
			part_a.scale=Vector3.ONE*(1.-.76*kick)
		1:
			part_a.rotation.x=-.54-.25*f
			part_a.position=Vector3(0.,.13-.086*f,-.279*f)
		2:
			part_a.position.y=.378+idle
			part_a.rotation.y=t*1.52
			part_a.scale=Vector3.ONE*(1.+.18*f)
			part_b.position.y=.288-idle
			part_b.rotation.y=-t*1.27
		3:
			part_a.position.y=.58+idle
			part_b.position.y=.58+idle
			part_a.rotation.y=t*2.7
			part_b.rotation.y=-t*2.
			part_a.scale=Vector3.ONE*(1.+.27*f)
		4:
			pivot.rotation.x=-.365+.207*f
			part_a.position.y=.481+idle-.117*f
			part_a.rotation.x=-.26-.031*sin(t*4.)+.236*f
			part_b.position.y=.214+idle+.087*f
			part_b.rotation.x=.241-.231*f
		5:
			pivot.rotation.y=-cap.rotation.y
			part_a.position.y=.511+idle
			part_b.position.y=.511+idle
			part_b.rotation=Vector3(-.82,0.,t*.96)
			part_a.rotation=Vector3(-.492,0.,.0)
			part_a.scale=Vector3.ONE*(1.+.131*f)
