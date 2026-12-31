## Shared meshes for the bestiary, combat rigs and companion portraits.
## Each silhouette is assembled in local space around an articulated torso.
extends Node3D
const S=preload("res://view/shape.gd")
const A=preload("res://core/atlas.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const INK=Color("331d35")
const FUR=Color("ef6121")
const WHITE=Color("fff2cd")
const GOLD=Color("ffb329")
const DARK=Color("402141")
const ICE=Color("73edff")
const CREAM=Color("fff9ed")
const CAT=24
const TREE=25
static var cache:={}
var body:=Node3D.new()
var mask_node:MeshInstance3D
var feet:Array[Node3D]=[]
var arms:Array[Node3D]=[]
var tail:Node3D
var kind:int
var base:float
var flying:bool
var clock:=0.
var spin:=0.
var gait:=0.
var hit:=0.
var attack:=0.
var power_left:=0.
var power_name:=""
var stagger:=0.
var stretch:=1.0
var motion:=true
var winged:=false
var alt:=0
var tint:Color
var visual_scale:=1.

func _init(id:=0,outfit:=0,elite:=false):
	kind=id
	alt=outfit
	var key:=id*10+(outfit if id==CAT else int(elite))
	flying=kind in A.FLIERS
	winged=flying or id in [9,23]
	tint=Color(A.INK[id]) if id<CAT else (Color(A.OUTFIT_COLOR[alt]) if id==CAT else Color("936039"))
	base=0.535 if id!=TREE else 0.73
	visual_scale=(A.STATS[id][5] if id<CAT else (1.15 if id==CAT else 1.5))*(1.17 if elite else 1.)
	add_child(body)
	if not S.cached(cache,"actor",key):
		var meshes:={}
		var b:=S.new()
		if id==CAT: _scout(b)
		elif id==TREE: _tree(b)
		else: _monster(b)
		if elite:
			for i in 5:
				var a:=TAU*i/5
				var p:=Vector3(cos(a)*0.26,0.46,sin(a)*0.26)
				b.cone(p,0.11,0.,0.25,GOLD,5)
			b.drum(0.45,0.34,0.34,0.10,GOLD,10)
		meshes.body=b.mesh()
		b=S.new()
		_eyes(b)
		meshes.face=b.mesh()
		for side in [-1,1]:
			b=S.new()
			_appendage(b,side)
			meshes["arm"+str(side)]=b.mesh()
		b=S.new()
		b.ball(Vector3(0,-0.105,0.045),Vector3(0.16,0.155,0.208),INK if id!=TREE else Color("6f462e"),8,5)
		if id in [6,7,8,9,17,20,23,24]:
			b.cone(Vector3(0,-0.08,0),0.16,0.15,0.065,GOLD if id!=6 else WHITE,9)
		meshes.foot=b.mesh()
		b=S.new()
		_tail(b)
		meshes.tail=b.mesh()
		cache[key]=meshes
	var parts:Dictionary=cache[key]
	S.part(body,parts.body)
	mask_node=S.part(body,parts.face,Vector3(0,0.055,0.0),false)
	for side in [-1,1]:
		var arm:=S.part(body,parts["arm"+str(side)],Vector3(side*0.36,0.04 if winged else -0.09,-0.11 if winged else 0.0))
		arms.append(arm)
		if not flying:
			feet.append(S.part(self,parts.foot,Vector3(side*0.20,0.25,0)))
	if parts.tail.get_surface_count()>0:
		tail=S.part(body,parts.tail,Vector3(0,-0.19,-0.24))
	pose(0.,0.,0.,0.)

func _eyepatch(b:S,p:Vector3,side:int,c:Color):
	var tilt:=Basis(Y,0.29*side)*Basis(Z,-0.2*side)
	b.ball(p,Vector3(0.178,0.149,0.046),c,10,6,0.91,tilt)

func _eyes(b:S):
	for s in [-1,1]:
		var dir:=float(s)
		var d:=Basis(Y,dir*0.31)
		var p:=Vector3(0.163*dir,0.,0.424 if kind!=TREE else 0.379)
		if kind==CAT:
			b.ball(p,Vector3(0.108,0.143,0.06),INK,12,7,0.99,d)
			b.ball(p+Vector3(-0.012,0.043,0.051),Vector3(0.039,0.044,0.02),Color.WHITE,8,5)
			b.orb(p+Vector3(0.038,-0.032,0.048),0.017,Color("f3cca0"),6,4)
		else:
			var glow:=ICE if kind in [6,14,20,21,25] else (Color("ff8ce7") if kind in [9,18,23] else Color("ffdc42"))
			var rot:=d*Basis(Z,dir*0.24)
			b.ball(p,Vector3(0.134,0.121,0.049),INK,9,5,0.91,rot)
			b.ball(p+Vector3(dir*0.016,-0.007,0.024),Vector3(0.104,0.086,0.045),glow,10,5,0.88,rot)
			if kind not in [20,25]:
				b.ball(p+Vector3(dir*0.013,0.,0.06),Vector3(0.032,0.061,0.018),INK,7,5)
				b.orb(p+Vector3(-0.006,0.027,0.073),0.016,Color.WHITE,6,4)

func _ear(b:S,s:int,outer:Color,inner:Color,length:=0.38):
	var d:=Vector3(s*0.28,0.31,0.)
	var tip:=d+Vector3(s*0.17,length,0.02)
	b.rod(d,tip,0.202,0.022,outer,8)
	b.rod(d+Z*0.08,tip+Z*0.01-Y*0.063,0.139,0.009,inner,7)

func _horn(b:S,s:int,c:Color,large:=false):
	var p:=Vector3(s*0.311,0.264,0.012)
	var d:=Vector3(s*(0.616 if large else 0.49),0.438,-0.05)
	b.rod(p,d,0.164,0.102,c,8)
	b.rod(d,d+Vector3(0.006*s,0.225 if large else 0.141,-0.059),0.108,0.005,c.lightened(0.15),8)
	if large: b.rod(p,p.lerp(d,0.35),0.177,0.163,GOLD,9)

func _scout(b:S):
	# A red panda, with a cream mask, raised eyebrows, a ringed tail and hood.
	b.ball(Vector3(0.,-0.035,-0.128),Vector3(.535,.56,.47),tint,14,9)
	b.ball(Z*0.034,Vector3(.48,.45,.41),FUR,16,10)
	for s in [-1,1]:
		var p:=Vector3(s*.35,.337,-.029)
		b.ball(p,Vector3(.189,.235,.116),WHITE,10,7,1.,Basis(Z,-s*.43))
		b.ball(p+Z*.047,Vector3(.155,.191,.104),FUR,10,6,1.,Basis(Z,-s*.43))
		b.ball(p+Z*.11,Vector3(.106,.147,.052),INK,10,6)
		_eyepatch(b,Vector3(.263*s,-.083,.329),s,WHITE)
		b.ball(Vector3(s*.191,.232,.354),Vector3(.106,.047,.028),WHITE,9,5,.97,Basis(Y,.38*s)*Basis(Z,.21*s))
		b.rod(Vector3(.29*s,-.123,.22),Vector3(.55*s,-.09,.173),.135,.005,WHITE,8)
	b.ball(Vector3(0.,-.128,.422),Vector3(.198,.123,.085),WHITE,12,7)
	b.ball(Vector3(0.,-.079,.502),Vector3(.085,.056,.045),INK,10,6)
	b.ball(Vector3(0.,-.195,.485),Vector3(.068,.028,.017),INK,9,5)
	b.ball(Vector3(0.,-.331,.0),Vector3(.44,.117,.399),Color("ffb119"),14,5)
	b.orb(Vector3(.02,-.35,.365),.088,Color("71f6f2"))
	for s in [-1,1]:
		b.rod(Vector3(.03,.453,.094),Vector3(.31*s,.361,.254),.031,.022,GOLD,6)
	b.crystal(Vector3(0,.376,.185),.068,.175,ICE)
	if alt>0:
		for i in alt:
			b.rod(Vector3(.27,.366,-.14), Vector3(.46+.07*i,.57+.07*i,-.31),.078,0.,[GOLD,ICE,Color("f59eff"),WHITE][i],6)

func _monster(b:S):
	var sidecolor:=tint.darkened(.28)
	var orbcolor:=tint
	if kind in [2,3,6,7,8,14,15,18,20,21,23]: orbcolor=Color("532841") if kind in [3,8,15] else Color("302244")
	b.ball(Vector3(0.,-.008,.0),Vector3(.469,.449,.465),orbcolor,12,8,.88)
	for s in [-1,1]:
		var brow:=Vector3(.182*s,.16,.434)
		b.ball(brow,Vector3(.161,.041,.058),INK,9,5,.9,Basis(Y,.30*s)*Basis(Z,.38*s))
		if kind not in [5,6,14,20,21]:
			b.rod(Vector3(.088*s,-.104,.449),Vector3(.078*s,-.197,.442),.038,.003,WHITE,7)
	b.ball(Vector3(0.,-.104,.445),Vector3(.139,.043,.027),INK,9,5)
	match kind:
		0,10:
			for s in [-1,1]:
				_horn(b,s,WHITE)
				b.rod(Vector3(.34*s,-.06,0),Vector3(.571*s,.038,-.035),.13,.0,sidecolor)
			for i in 3:
				b.rod(Vector3(-.14+i*.14,.293,-.14),Vector3(-.053+i*.14,.568-i*.038,-.264),.126,0.,tint,7)
		1,11,13:
			for s in [-1,1]:
				_ear(b,s,tint,INK,.278 if kind==11 else .413)
				b.rod(Vector3(.26*s,-.126,.21),Vector3(.536*s,-.075,.25),.127,0.,WHITE,7)
			b.ball(Vector3(0.,-.086,.452),Vector3(.071,.043,.044),INK,8,5)
			b.drum(-.309,.417,.406,.123,[GOLD,Color("d93128"),Color("54d9ea")][[1,11,13].find(kind)])
			if kind==13:
				b.ball(Vector3(0,.328,-.178),Vector3(.406,.268,.416),Color("0e5058"))
				b.orb(Vector3(.293,.337,-.406),.175,GOLD)
			if kind==11:
				b.cone(Vector3(0.,-.473,.364),.277,.277,.30,Color("e64a2b"),10)
				for h in [-.453,-.20]:
					b.cone(Vector3(0.,h,.364),.289,.289,.045,GOLD,10)
		2,6,15:
			b.ball(Vector3(0.,.1,-.254),Vector3(.564,.541,.505),tint,9,6,.17)
			b.drum(.189,.55,.48,.111,ICE if kind==6 else GOLD,12)
			b.drum(.293,.5,.33,.162,tint,10)
			if kind==2:
				b.rod(Vector3(0.,.315,.283),Vector3(0.,.677,.36),.119,.028,INK)
				for j in [-1,1]:
					b.rod(Vector3(0.,.617,.35),Vector3(j*.135,.71,.393),.054,.018,GOLD)
					for i in 3:
						var root:=Vector3(.372*j,-.016,-.237+i*.217)
						var knee:=root+Vector3(.251*j,.127,0.)
						b.rod(root,knee,.079,.064,sidecolor)
						b.rod(knee,knee+Vector3(.084*j,-.327,0.),.067,.014,INK)
			if kind==15:
				b.rod(Vector3(0.,-.039,.407),Vector3(0.,-.033,.783),.129,.001,Color("e8ab42"),8)
				for h in [0.08,.16,.24]:
					var r:float=.132-h*.34
					b.rod(Vector3(.0,-.039,.397+h),Vector3(0.,-.03,.433+h),r,r,Color("736277"))
			for s in [-1,1]:
				b.box(Vector3(s*.406,.02,.136),Vector3(.146,.356,.343),tint,Basis(Z,-.11*s))
				if kind==6:
					b.crystal(Vector3(.207*s,.367,0),.134,.41,ICE,Basis(Z,-s*.36))
				else:
					b.rod(Vector3(.22*s,.364,0),Vector3(.341*s,.611,-.123),.104,.0,WHITE)
			if kind==6: b.crystal(Vector3(0.,.364,0),.14,.546,Color("2fa9ff"))
		3:
			b.drum(.267,.635,.655,.072,WHITE,14)
			b.ball(Vector3(0.,.346,0.),Vector3(.653,.276,.64),tint,14,8)
			b.drum(.27,.66,.66,.1,tint,14)
			for j in 7:
				var a:=TAU*j/7.
				b.orb(Vector3(cos(a)*.46,.514,sin(a)*.46),.112,WHITE,8,4)
			b.orb(Vector3(0.,.62,.05),.122,WHITE)
		4,9,22,23:
			for s in [-1,1]:
				if kind==4: _ear(b,s,tint,Color("eb78ba"),.4)
				else: _horn(b,s,GOLD if kind==23 else WHITE,true)
			if kind==9:
				b.drum(.205,.498,.432,.142,Color("341c62"))
				b.rod(Vector3(0.,-.045,.436),Vector3(0.,-.187,.665),.122,0.,GOLD,5)
				for s in [-1,1]:
					for j in 3:
						b.crystal(Vector3(.127*s,.199,-.058*j),.137,.73-.09*j,Color("c959ef") if j==1 else tint,Basis(Z,-s*(.21+.37*j)))
				b.crystal(Vector3(0.,.147,.465),.082,.283,Color("fe9bff"))
				b.ring(Vector3(0.,.693,-.324),.45,.391,.049,GOLD,20,Basis(X,PI*.5))
			elif kind in [22,23]:
				if kind==23:
					_crown(b,GOLD,Color("ff4bae"))
					for s in [-1,1]:
						b.rod(Vector3(.27*s,.42,.1),Vector3(.43*s,.88,-.44),.115,.0,GOLD)
						b.rod(Vector3(.335*s,-.09,.305),Vector3(.707*s,-.007,.023),.154,0.,Color("db4a82"))
				else:
					for i in 3: b.crystal(Vector3(0.,.388-i*.083,-i*.215),.134,.39,GOLD,Basis(X,-.38))
				b.ball(Vector3(0.,-.152,.464),Vector3(.299,.158,.205),tint)
				for s in [-1,1]:
					b.orb(Vector3(.094*s,-.086,.643),.036,INK)
					b.rod(Vector3(.18*s,-.198,.58),Vector3(.17*s,-.317,.566),.049,0.,WHITE)
				b.drum(-.371,.336,.413,.155,GOLD)
		5,12,16:
			for s in [-1,1]:
				var p:=Vector3(.236*s,.59,-.016)
				b.rod(Vector3(0.,.341,0.),p,.04,.021,INK)
				b.orb(p,.093,GOLD if kind==5 else INK)
			var c:=Color("d9ff82") if kind==5 else INK
			b.drum(-.293,.346,.431,.14,c)
			if kind==5:
				b.ring(Y*.623,.33,.26,.055,GOLD)
				b.crystal(Vector3(0.,.276,.318),.103,.226,GOLD)
		7,8,17:
			for s in [-1,1]:
				_horn(b,s,WHITE if kind!=8 else Color("ff9e2c"),true)
				b.ball(Vector3(.331*s,-.048,-.152),Vector3(.249,.379,.343),tint,7,5,.14)
			if kind==7:
				for i in 7:
					var a:=TAU*i/7
					b.rod(Vector3(0.,.32,0.),Vector3(cos(a)*.58,.514,sin(a)*.52),.166,.013,Color("8cbd38"))
				_crown(b,Color("eb9423"),Color("abff69"))
			elif kind==8:
				for i in 3: b.crystal(Vector3(.226*(i-1),.325,-.14),.197,.63-absf(i-1)*.23,Color("ff6e15"))
				b.drum(.18,.48,.48,.116,Color("57274a"))
			else:
				b.ball(Vector3(0.,-.112,.414),Vector3(.204,.148,.121),Color("fa8e82"))
				for s in [-1,1]: b.orb(Vector3(.082*s,-.104,.52),.04,INK)
		18:
			b.ring(Vector3(0.,.04,-.048),.614,.524,.076,GOLD,8,Basis(X,PI*.5))
			for j in 6:
				var a:=TAU*j/6.
				b.crystal(Vector3(sin(a)*.526,cos(a)*.526,.074),.158,.283,Color("ff86ef"),Basis(Z,-a))
			b.crystal(Vector3(0.,.177,.423),.104,.246,tint)
			b.drum(-.427,.217,.386,.205,tint)
		21:
			b.drum(-.29,.481,.425,.093,GOLD)
			b.drum(.181,.463,.528,.149,Color("e08b23"))
			b.ball(Vector3(0.,.313,0.),Vector3(.536,.225,.513),Color("994289"))
			for h in [.484,.87]: b.drum(h,.246,.246,.069,GOLD)
			b.drum(.549,.205,.038,.143,ICE,6)
			b.drum(.692,.038,.215,.178,ICE,6)
			for j in [-1,1]:
				b.cone(Vector3(.218*j,.504,0.),.024,.024,.421,GOLD,6)
				b.rod(Vector3(.376*j,.231,.236),Vector3(.42*j,-.371,.149),.125,.051,GOLD,7)
			b.crystal(Vector3(0.,.186,.466),.08,.196,ICE)
		14:
			b.drum(.19,.572,.576,.085,tint)
			b.rod(Y*.257,Vector3(-.049,.65,-.035),.47,.213,tint,10)
			b.rod(Vector3(-.049,.64,-.036),Vector3(.223,.904,-.126),.22,.0,tint,9)
			b.crystal(Vector3(0.,.201,.43),.08,.194,ICE if kind==14 else GOLD)
			b.drum(-.459,.444,.362,.19,tint,10)
		19:
			for s in [-1,1]:
				_ear(b,s,tint,WHITE,.227)
			b.crystal(Vector3(0.,.289,.18),.127,.332,GOLD)
		20:
			b.box(Vector3(0.,.18,-.156),Vector3(.917,.786,.751),tint)
			b.drum(.248,.567,.518,.128,GOLD,8)
			b.crystal(Vector3(0.,.37,-.02),.337,.632,Color("ff8e1a"))
			for s in [-1,1]: b.box(Vector3(.426*s,.022,.172),Vector3(.188,.5,.406),tint)


func _tree(b:S):
	b.box(Vector3(0.,0.,0.),Vector3(.844,.785,.719),Color("b2602d"))
	for i in 5:
		b.box(Vector3(-.345+.168*i,.02,.0),Vector3(.154,.835-i%2*.08,.744),Color("c67c3f").lightened(i%2*.13))
	b.drum(-.342,.569,.56,.115,Color("4b8550"))
	for i in 6:
		var a:=TAU*i/6.
		b.ball(Vector3(cos(a)*.277,.415,sin(a)*.285),Vector3(.24,.182,.212),Color("80be30"),7,5,.45)
	b.crystal(Vector3(0.,.425,0.),.177,.432,ICE)

func _crown(b:S,c:Color,gem:Color):
	b.drum(.299,.442,.464,.14,c,10)
	for j in 6:
		var a:=TAU*j/6.
		b.cone(Vector3(cos(a)*.30,.407,sin(a)*.30),.157,.0,.267,GOLD,5)
	b.crystal(Vector3(.0,.275,.452),.106,.215,gem)

func _appendage(b:S,s:int):
	var hue:=tint
	if winged:
		if kind in [12,16]:
			b.ball(Vector3(.245*s,.166,0.),Vector3(.315,.10,.17),Color("cffbff"),9,5,.65,Basis(Z,s*.51))
			b.ball(Vector3(.174*s,-.041,-.207),Vector3(.203,.061,.154),Color("a4e6fa"),8,4)
		else:
			var a:=Vector3(.42*s,.447,-.091)
			var d:=Vector3(.74*s,.173,-.266)
			b.rod(Vector3.ZERO,a,.111,.072,hue,7)
			b.rod(a,d,.072,.025,hue,7)
			var skin:=Color("d44089") if kind!=22 else Color("ff8739")
			var edge:=Vector3(.25*s,-.158,-.185)
			for f in [[Vector3.ZERO,edge,a],[a,edge,d]]:
				b.face(f[0],f[1],f[2],skin)
				b.face(f[0],f[2],f[1],skin)
			b.rod(a,a+Vector3(s*.067,.124,-.01),.064,0.,GOLD,6)
			for i in 3:
				var u:=Vector3(.226*s*(i+1),.055*(i+1)-.185,-.288)
				b.rod(a,u,.082,.032,Color("ef68a7") if kind in [4,9,23] else Color("ffbc4b"),6)
			if kind==19: b.box(Vector3(.337*s,.079,-.055),Vector3(.58,.13,.409),GOLD,Basis(Z,s*.32))
		return
	if kind==CAT:
		var p:=Vector3(0.,-.167,.309)
		b.rod(Vector3.ZERO,p,.13,.107,tint)
		b.orb(p,.125,INK)
		if s>0:
			b.beam(p-Z*.06,p+Z*.433,.098,.123,Color("ab5223"))
			b.beam(p+Z*.151-X*.252,p+Z*.151+X*.252,.077,.067,GOLD)
			for j in [-1,1]:
				b.rod(p+X*(.221*j)+Z*.17,p+X*(.337*j)+Z*.023,.055,.027,Color("fab355"))
			b.rod(p,p+Z*.474,.028,.029,WHITE)
			b.rod(p+Z*.424,p+Z*.562,.073,.0,ICE)
		return
	if kind in [20,25]:
		b.box(Vector3(.206*s,.02,0.),Vector3(.362,.613,.413),tint)
		b.box(Vector3(.232*s,-.299,.117),Vector3(.413,.313,.432),GOLD if kind==20 else Color("b66b35"))
		b.box(Vector3(.214*s,-.212,.11),Vector3(.413,.087,.471),Color("795838"))
		return
	var p:=Vector3(s*.113,-.166,.184)
	b.rod(Vector3.ZERO,p,.128,.093,hue.darkened(.17))
	b.orb(p,.142 if kind in [7,8] else .112,hue)
	if s>0 and kind in [14,18,21,7,5]:
		b.rod(p-Y*.23,p+Y*.671,.045,.055,Color("835235"))
		b.crystal(p+Y*.485,.135,.38,ICE if kind==14 else GOLD)
	if kind==11:
		b.rod(p,p+Z*.31+Y*.147,.037,.026,Color("89512a"))
		b.orb(p+Z*.31+Y*.147,.076,WHITE)
	if kind==6 and s<0:
		b.crystal(p-Y*.312,.286,.69,ICE)
	if kind==8:
		b.orb(p,.219,Color("fc6723"),7,5)

func _tail(b:S):
	if kind in [CAT,1,11,13,22,23]:
		var p:=Vector3.ZERO
		for i in 6:
			var q:=Vector3(.031*i,.069*i,-.162*(i+1))
			var r:float=(.112+.089*sin(PI*(i+1)/6.))*(1. if kind==CAT else .77)
			var tone:=FUR if kind==CAT else tint
			var c:=tone if i%2==0 else (Color("ffbf6c") if kind==CAT else tone.darkened(.32))
			b.rod(p,q,r,r*.96,c)
			if i==5: b.orb(q,r,c)
			p=q
	if kind in [2,15]:
		for j in range(-1,2):
			b.rod(Vector3(j*.15,.22,-.06),Vector3(j*.22,.22,-.578),.12,.0,WHITE)
	if kind==19:
		for j in 4: b.orb(Vector3(0.,-j*.1,-j*.18),.082,GOLD if j%2 else tint)

func pose(t:float,walk:float,speed:float,dt:float,wind:=0.,locked:=false):
	clock=t
	attack=maxf(0.,attack-dt*4.)
	hit=maxf(0.,hit-dt*6.4)
	var kick:=sin(PI*attack)
	var flinch:=sin(PI*hit)
	var phase:=walk*6.5/maxf(0.72,visual_scale)
	var weight:=minf(1.,speed)
	var idle:=sin(t*3.7)*0.034
	var step:=sin(phase)*weight
	var spring:=absf(cos(phase))*weight
	var bob:=spring*.108+idle
	if locked:
		step=0.
		bob=0.
		spring=0.
	var cast:=smoothstep(0.,.18,wind) if not A.is_boss(kind) else 0.
	body.position=Vector3(0.,base+bob-0.117*flinch-.108*cast+.134*kick,0.0)
	body.rotation=Vector3(-.53+.085*weight+.11*step-.31*flinch+.25*kick,.117*step,-step*.117+.047*cast*sin(t*37.))
	var stretch_y:=1.+.066*spring+idle-.192*flinch-.076*cast+.117*kick
	body.scale=Vector3(1./sqrt(stretch_y),stretch_y,1./sqrt(stretch_y))
	mask_node.scale.y=0.075 if fmod(t+kind*.47,3.83)<.105 and not locked else 1.
	for i in 2:
		var sign_x:=i*2.-1.
		if flying or winged:
			var flap:=0. if locked else sin(t*(15. if kind in [12,16] else 8.8))
			arms[i].rotation=Vector3(.55,.26*sign_x,sign_x*(.55*flap+.15+.36*cast))
		else:
			arms[i].rotation=Vector3(step*sign_x*.69-.06-.71*cast+kick*.42,sign_x*.22,sign_x*(.066+cast*.56))
		if not flying:
			var lift:=maxf(0.,step*sign_x)
			feet[i].position=Vector3(.206*sign_x,.25+.171*lift,cos(phase)*weight*.236*sign_x)
			feet[i].rotation.x=.33*step*sign_x
	if tail:
		tail.rotation=Vector3(-.23+cos(phase)*.114+.17*kick,.283*sin(t*4.2)+.31*step,0)
	scale=Vector3.ONE*visual_scale*stretch

# Rebuild every accent from the neutral pose. No tweens or callbacks
# outlive a kill, a pause, a change of speed or an interrupted power.
func release_power(word:String):
	attack=1.
	power_name=word
	power_left=.48

func countered(duration:float):
	power_left=0.
	stagger=duration

# Return the lift above the road, so the shadow and targeting stay grounded.
func boss_pose(action:String,charge:float,dt:float,animate:bool) -> float:
	stagger=maxf(0.,stagger-dt)
	power_left=maxf(0.,power_left-dt)
	if not animate: return 0.
	if stagger>0.:
		var slouch:=smoothstep(0.,.43,stagger)
		var shock:=maxf(0.,stagger-1.74)
		body.rotation.x+=.61*slouch
		body.rotation.z+=sin(clock*22.)*.42*shock
		body.position.y-=.143*slouch
		mask_node.scale.y=.17 if stagger>.45 else 1.
		for i in 2:
			var side:=i*2.-1.
			var rest:=Vector3(.5,.22*side,-side*.93) if winged else Vector3(.76,.06*side,side*.14)
			arms[i].rotation=arms[i].rotation.lerp(rest,slouch)
		if tail: tail.rotation.x+=.39*slouch
		return 0.
	var wind:=not action.is_empty()
	if not wind and power_left<=0.: return 0.
	var word:=action if wind else power_name
	var u:=clampf(charge,0.,1.) if wind else 1.
	var anticipation:=smoothstep(0.,.35,u)
	var ease:=smoothstep(.07,1.,u)
	var follow:=smoothstep(0.,.48,power_left) if not wind else 0.
	var impact:=sin(PI*sqrt(clampf(1.-power_left/.48,0.,1.))) if not wind else 0.
	var weight:=anticipation if wind else follow
	var lift:=0.
	match word:
		"召唤":
			# Thorn King's crystal staff rises, twists and points at the path.
			body.rotation.y+=(-.48+.36*ease)*weight+.27*impact
			body.rotation.x-=.26*weight-.47*impact
			arms[1].rotation.x+=(-.6-.32*ease)*weight+1.8*impact
			arms[1].rotation.z+=.76*weight-.39*impact
			arms[0].rotation.z-=.91*weight
			body.position.y+=.17*weight-.13*impact
		"震地":
			# Compress, push off with both feet, drop and squash on impact.
			var jump:=clampf((u-.46)/.54,0.,1.)
			var coil:=weight*(1.-smoothstep(.32,.6,u))+impact
			lift=sin(jump*PI)*1.34
			body.position.y-=.133*coil
			body.scale*=Vector3(1.+.11*coil,1.-.19*coil,1.+.11*coil)
			body.rotation.x+=.42*coil-.37*lift
			for i in 2:
				var side:=i*2.-1.
				feet[i].rotation.x-=.76*lift
				var angle:=1.72*weight-.38*impact
				if winged: arms[i].rotation.z=lerpf(arms[i].rotation.z,side*(.56*lift-.73*coil),weight)
				else:
					arms[i].rotation.x-=angle
					arms[i].rotation.z+=side*.84*weight
			if tail: tail.rotation.y+=sin(jump*TAU)*.78
		"夜袭":
			# Draw the wings inward first. Fan them apart on the downstroke.
			var fold:=weight*(1.-.65*ease)
			lift=weight*ease*(.68 if kind==23 else .32)
			body.rotation.x+=.42*fold-.43*ease*weight+.49*impact
			for i in 2:
				var side:=i*2.-1.
				var wing:=Vector3(.24,side*(.27+fold*.93),side*(.91-.42*ease))
				arms[i].rotation=arms[i].rotation.lerp(wing,weight)
				arms[i].rotation.z-=side*1.43*impact
				feet[i].rotation.x+=.46*weight
			if tail:
				tail.rotation.x+=.48*ease*weight
				tail.rotation.y+=sin(clock*8.)*.49*weight
	return lift
