## Transient, camera-projected combat effects. They never mutate the simulation.
extends Node2D
const B=preload("res://core/battle.gd")
const A=preload("res://core/atlas.gd")
const Board=preload("res://view/board.gd")
const INK=Color("251c42")
const WHITE=Color("ffffec")
const AMBER=Color("ffc039")
const BLUE=Color("66f7ff")
const FIRE=Color("ff6827")
const GRASS=Color("a8f63e")
const RED=Color("ff4765")
const FONT=preload("res://art/WoodlandSC.otf")
const ETA=Vector2(1.,.809)
var board:Board
var game:B
var tracks:=[]
var labels:Array[Rect2]=[]
var serial:=0
var unit:=56.
var k:=1.
var now:=0.
var detail:=true
var motion:=true
var glow:GradientTexture2D

func setup(view:Board):
	board=view
	game=view.game
	detail=view.detail
	motion=view.motion
	glow=GradientTexture2D.new()
	glow.width=96
	glow.height=96
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(.5,.5)
	glow.fill_to=Vector2(1.,.5)
	glow.gradient=Gradient.new()
	glow.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.47),Color(1,1,1,.127),Color(1,1,1,0.)])
	glow.gradient.offsets=PackedFloat32Array([0.,.27,.62,1.])

func event(e:Dictionary):
	var duration:float
	match e.type:
		"hit": return
		"shoot": duration=.14
		"arc": duration=.42 if e.spell else .21
		"laser": duration=.265 if e.site>=0 else .19
		"pop": duration=1.66 if e.boss else .74
		"spawn":
			if not detail: return
			duration=.31
		"shatter","break","armor","combo","counter","leak","bless": duration=1.03
		"build","rally","sell","bell","heal","icehex","breath","power","boss": duration=.73
		"spell": duration=1.27 if e.id in [5,7] else .8
		"stomp","blast","frost","toxin": duration=.64 if e.get("kind",0)==6 else .45
		"redirect":
			if not detail: return
			duration=.29
		_: return
	serial+=1
	tracks.append({"e":e,"age":0.,"life":duration,"seed":serial})
	if tracks.size()>184: tracks.pop_front()

func sync(delta:float):
	if delta>0:
		for i in range(tracks.size()-1,-1,-1):
			tracks[i].age+=delta
			if tracks[i].age>=tracks[i].life: tracks.remove_at(i)
	queue_redraw()

func _draw():
	if not board or not board.is_inside_tree(): return
	unit=(board.point(Vector2.RIGHT)-board.point(Vector2.ZERO)).x
	k=unit/56.
	now=board.view_time
	for z in game.zones: _zone(z)
	for e in game.mobs.values(): _status(e)
	for t in game.towers.values():
		if t.stun>0: _frozen(board.point(game.place(t.site),1.3),40.*k,.6)
	for s in game.shots: _shot(s)
	for track in tracks: _effect(track.e,clampf(track.age/track.life,0.,1.),track.seed)
	labels.clear()
	for e in game.mobs.values():
		if e.boss: _hp(e)
	for e in game.mobs.values():
		if not e.boss: _hp(e)

func _a(c:Color,alpha:float) -> Color:
	return Color(c,clampf(alpha,0.,1.))

func _light(p:Vector2,r:float,c:Color):
	if r<.1: return
	draw_texture_rect(glow,Rect2(p-Vector2.ONE*r,Vector2.ONE*2.*r),false,c)

func _disk(p:Vector2,r:float,c:Color,thick:=0.,start:=0.,span:=TAU,aspect:=.809):
	if r<1.0: return
	draw_set_transform(p,0.,Vector2(1.,aspect))
	if thick==0.:
		draw_circle(Vector2.ZERO,r,c)
	else:
		draw_arc(Vector2.ZERO,r,start,start+span,42,c,maxf(1.,thick*k),true)
	draw_set_transform(Vector2.ZERO)

func _word(p:Vector2,msg:String,shade:Color,alpha:float,size:=21):
	var pt:=roundi(size*k)
	var q:=(p+Vector2(-110,pt*.32)).round()
	draw_string_outline(FONT,q,msg,HORIZONTAL_ALIGNMENT_CENTER,220,pt,maxi(4,int(k*6)),_a(INK,alpha))
	draw_string(FONT,q,msg,HORIZONTAL_ALIGNMENT_CENTER,220,pt,_a(shade,alpha))

func _spark(p:Vector2,l:float,c:Color,angle:=0.):
	if l<.5: return
	var v:=Vector2.from_angle(angle)*l
	var w:=v.orthogonal()
	var poly:=PackedVector2Array([p+v,p+(v+w)*.22,p+w,p+(w-v)*.22,p-v,p-(v+w)*.22,p-w,p+(v-w)*.22])
	draw_colored_polygon(poly,c)

func _leaf(p:Vector2,v:Vector2,c:Color):
	var w:=v.orthogonal()*.53
	draw_colored_polygon(PackedVector2Array([p,p+v*.44-w,p+v,p+v*.44+w]),c)
	draw_colored_polygon(PackedVector2Array([p,p+v*.44-w,p+v]),c.lightened(.39))

func _spray(p:Vector2,r:float,c:Color,t:float,seed:int,count:=9,lift:=1.):
	var opacity:=1.-t*t
	var n:=count if detail and motion else maxi(3,count/3)
	for j in n:
		var v:=Vector2.from_angle(j*TAU/n+seed*2.73)
		var q:=p+(v*ETA*(.64+.36*sin(j*4.1+seed))*(1.-pow(1.-t,3))-Vector2.UP*lift*(1.73*t*t-1.51*t))*r
		var w:=k*(5.+2.*cos(j*3.))*(1.-t)
		if w<.55: continue
		var a:=_a(c.lerp(WHITE,absf(sin(j*7.7))*.77),opacity)
		if j%3==0:
			_spark(q,w*1.92,a,t*4.+j)
		else:
			draw_line(q,q-v*w*2.,a,w,true)

func _starburst(p:Vector2,r:float,c:Color,t:float,n:int):
	var poly:=PackedVector2Array()
	for j in 2*n:
		var length:=r*(1.-t*t)*(.32 if j%2 else .88+.12*sin(j*8.1))
		poly.append(p+Vector2.from_angle(j*PI/n+t*.56)*length)
	if r*(1.-t*t)>1.:
		draw_colored_polygon(poly,_a(c,.7*(1.-t)))
	_light(p,r*1.67,_a(c,(1.-t)*.83))

func _status(e:Dictionary):
	var p:=board.point(e.p,.06)
	var body:=board.unit_point(e.id)
	var r:float=(29. if e.boss else 20.)*k
	var t:float=now*4.3+e.id
	if e.hidden>0.:
		_disk(p,k*20.,Color("68401d9f"))
		for i in 6:
			var w:=Vector2.from_angle(i*1.047)*ETA
			draw_circle(p+w*k*18.+Vector2.UP*absf(sin(i+t))*7.*k,(5.+sin(t+i))*k,Color("ab6b39"))
		return
	if e.windup>0.:
		var span:float=1.-e.windup/(B.BOSS_CHARGE if e.boss else B.FOE_CHARGE)
		var dist:=unit*(1.34 if e.boss else .71)
		_disk(p,dist,_a(RED,.16+.09*sin(now*15.)))
		_disk(p,dist,Color("7f173b"),4.)
		_disk(p,dist,Color("ff5742"),3.)
		_disk(p,dist,WHITE,4.,-PI*.5,span*TAU)
		if e.boss:
			if e.action=="震地":
				var danger:=B.SLAM_RADIUS*unit
				_disk(p,danger,_a(FIRE,.08+.11*span))
				for j in 16:
					_disk(p,danger,_a(RED,.85),3.4,TAU*j/16.,.24)
			if motion and detail:
				for j in 9:
					var phase:=fposmod(now*1.52+j/9.,1.)
					var v:=Vector2.from_angle(j*TAU/9.+now)*ETA
					var q:Vector2=p.lerp(body,phase)+v*(1.32-phase)*dist
					_spark(q,(4.+5.*phase)*k,_a(AMBER,sin(PI*phase)),phase*PI)
			for j in 6:
				var a:=Vector2.from_angle(now+j*TAU/6.)
				_leaf(p+a*ETA*dist*1.34,-a*ETA*17.*k,RED)
	if e.boss and e.vulnerable>0.:
		for j in 3:
			var ring:=(now if motion else 0.)*1.7+TAU*j/3.
			_disk(p,r*1.54,AMBER,3.,ring,1.48)
			if e.root>0.:
				var star:=body+Vector2(cos(ring),sin(ring)*.32-1.04)*r*1.22
				_spark(star,11.*k,INK,ring)
				_spark(star,8.*k,AMBER,ring)
	if e.frozen>0:
		_frozen(body,r*1.43,.83)
	elif e.root>0. and (not e.boss or e.vulnerable<=0.):
		for i in 2:
			var pts:=PackedVector2Array()
			var c:=Color("38812e") if i==0 else Color("a5ef32")
			for j in 25:
				var a:=j*.33+i*2.4
				var q:=body+Vector2(cos(a)*r,8.*k-j*.64*k+sin(a)*.33*r)
				pts.append(q)
				if j%8==0: _leaf(q,Vector2(signf(cos(a))*.6,-.8)*r*.57,c)
			draw_polyline(pts,Color("225022"),4.8*k,true)
			draw_polyline(pts,c,2.83*k,true)
	if e.shield>0.:
		draw_circle(body,r*1.64,Color("4baaff36"))
		draw_arc(body,r*1.52,0,TAU,32,Color("8aefffab"),2.*k,true)
		draw_arc(body,r*1.4,3.45,4.64,11,Color("ffffffb3"),3.*k,true)
	elif e.guard>0. or e.buff>0.:
		_disk(p,r*1.15,AMBER if e.guard>0 else Color("ffa3c1"),3.,t,4.)
	if e.slow>0. and e.frozen<=0.: _disk(p,r,BLUE,2.,t,4.8)
	if e.poison>0. or e.burn>0.:
		for i in 3:
			var u:=fposmod(t*.44+i*.36,1.)
			var q:=body+Vector2(cos(i*2.5+t)*r,(.37-u)*r*2.)
			draw_circle(q,r*.274*(1.-u),_a(GRASS if e.poison>0 else AMBER,1.-u))
	if e.dash>0 or e.slip>0:
		var v:=game.trail.heading(e.lane,e.dist)*ETA
		if e.slip>0: v=-v
		for i in [-1,0,1]:
			var a:Vector2=body+v.orthogonal()*r*i*.55
			draw_line(a-v*r,a-v*r*(2.57+.5*cos(t+i)),Color("ffffcdae"),k*2.,true)

func _frozen(p:Vector2,r:float,opacity:float):
	var corners:=PackedVector2Array()
	for j in 7: corners.append(p+Vector2.from_angle(j*TAU/6.)*r*Vector2(.95,1.19))
	draw_colored_polygon(corners.slice(0,6),_a(BLUE,.27*opacity))
	draw_polyline(corners,_a(WHITE,opacity),2.4*k,true)
	for j in 3:
		var q:=corners[j]
		draw_colored_polygon(PackedVector2Array([p,q,corners[j+1]]),_a(BLUE,(.28+j*.11)*opacity))
	_spark(corners[4],7.*k,_a(WHITE,opacity))

func _hp(e:Dictionary):
	if e.hidden>0. or e.life<.09: return
	var p:=board.unit_point(e.id,1.61)
	var width:float=(72. if e.boss else (42. if e.elite else 32.))*k
	if e.windup>0.:
		var q:=p+Vector2.UP*20.*k
		var label:=Rect2(q-Vector2(34,14)*k,Vector2(68,28)*k)
		var ok:=true
		for box in labels:
			if label.intersects(box):
				ok=false
				break
		if ok:
			labels.append(label)
			_word(q,e.action+"！",Color("ffde70"),1.,21 if e.boss else 17)
	if not e.boss and not e.elite and e.hp>=e.maxhp and e.shield<=0: return
	var corner:=(p-Vector2(width*.5,5.*k)).round()
	var h:float=(7. if e.boss else 4.5)*k
	var bar:=Rect2(corner,Vector2(width,h))
	draw_rect(bar.grow(1.69*k),INK)
	draw_rect(bar,Color("653647"))
	bar.size.x=maxf(1.,width*e.hp/e.maxhp)
	draw_rect(bar,RED if e.boss else Color("aae936"))
	if e.shield>0:
		draw_rect(Rect2(corner-Vector2(0,3)*k,Vector2(minf(1.,2.*e.shield/e.maxhp)*width,3.*k)),BLUE)
	if e.elite:
		_spark(corner,9.*k,INK)
		_spark(corner,7.*k,AMBER)

func _zone(z:Dictionary):
	var c:Vector2=board.point(z.p,.084)
	var r:float=z.r*unit
	var t:float=z.age+board.last_step
	var a:=minf(1.,minf(t*5.,z.ttl*2.6))
	if z.kind==9:
		var center:=c-Vector2(0,14.*k)
		if z.tuned:
			center+=Vector2.UP*(37.+4.*sin(t*6.))*k
			draw_line(c,center,_a(BLUE,.71),2.*k,true)
			for j in 3:
				_disk(center+Vector2.DOWN*(j*11.)*k,(33.-j*6.)*k,_a(BLUE,.9),3.,j+t*5.,4.8,.35)
		_disk(c,21.*k,Color("50203866"))
		for i in [0,1]:
			_disk(c,(16.+fposmod(t*37.+i*13.,26.))*k,_a(AMBER,.5),1.7)
		draw_circle(center,16.*k,INK)
		draw_circle(center,13.*k,Color("c96b26"))
		for i in [-1,0,1]:
			_leaf(center+Vector2(i*5,-4)*k,Vector2(i*7,9)*k,AMBER)
		draw_line(center+Vector2(-14,-7)*k,center+Vector2(13,-6)*k,INK,7.*k,true)
		draw_line(center+Vector2(-3,-8)*k,center+Vector2(6,-22)*k,INK,4.*k,true)
		_spark(center+Vector2(6,-22)*k,k*(9.+sin(now*15.)*4.),Color("fffa95"),t)
		return
	var color:=FIRE if z.kind==10 else Color(A.ELEMENT[z.kind])
	if z.tuned and z.kind==8:
		for j in 12:
			var dir:=Vector2.from_angle(j*TAU/12.)*ETA
			_leaf(c+dir*r*.77,dir*k*(21.+sin(j+t*6.)*5.),GRASS)
	_disk(c,r,_a(color,.126*a))
	_disk(c,r,_a(color,.71*a),2.)
	for i in 4:
		_disk(c,r*.948,_a(WHITE,.72*a),2.6,t+i*PI*.5,.581)
	match z.kind:
		3:
			for j in (26 if detail else 12):
				var x:=Vector2.from_angle(j*5.4)*ETA*r*sqrt((j+.1)/26.)
				var u:=fposmod(t*1.57+j*.764,1.)
				var end:=c+x
				if u<.76:
					var v:=Vector2(21.*k,-132.*k)*(.76-u)
					var p:=end+v
					var h:=minf(u*5.,1.)*a
					draw_line(p,p+Vector2(4,-25)*k,_a(BLUE,.42*h),4.*k,true)
					_leaf(p,Vector2(3,-16)*k,_a(WHITE,h))
				else: _spark(end,k*(1.-u)*29.,_a(BLUE,a),j)
			for j in 6:
				var p:=c+(Vector2.from_angle(t*.76+j*TAU/6.)*ETA)*r*.8
				draw_line(c,p,_a(BLUE,a*.36),1.5*k,true)
		4:
			for i in 7:
				var u:=fposmod(i/7.+t*.93,1.)
				var p:=c+Vector2(sin(u*4.1+t*4.)*.21,-u)*r
				_disk(p,r*(.2+.65*u),_a(WHITE,sin(u*PI)*a),5.,u*4.-t*12.,5.1,.4)
				_disk(p,r*(.27+.55*u),_a(color,sin(u*PI)*a),9.,u*3.-t*12.,4.2,.44)
				var q:=p+Vector2.from_angle(t*8.+i)*Vector2(1.,.44)*r*(.31+.6*u)
				_leaf(q,Vector2.from_angle(now+i)*k*17.,GRASS)
		6:
			for j in (17 if detail else 8):
				var u:=fposmod(t*.66+j*.647,1.)
				var p:=c+Vector2.from_angle(j*3.84+t*.17)*ETA*r*(.47+.37*cos(j*2.1))-Vector2(0.,u*r*.4)
				draw_circle(p,r*(.18+.14*u),_a(color,.3*sin(u*PI)*a))
				draw_arc(p,(u+.25)*11.*k,0,TAU,12,_a(WHITE,a*sin(u*PI)),1.67*k,true)
		10:
			for j in (14 if detail else 7):
				var u:=fposmod(t*2.2+j*.517,1.)
				var p:=c+Vector2.from_angle(j*2.7)*ETA*r*(.51+.4*sin(j*7.))-Vector2(0.,u*24.*k)
				draw_circle(p,k*(14.-u*10.),_a(FIRE,.46*sin(u*PI)*a))
				_leaf(p,Vector2(sin(t*6.+j)*4.,-18.*(1.-u))*k,_a(AMBER,sin(u*PI)*a))

func _shot(s:Dictionary):
	var meteor:bool=s.kind==6
	var t:=clampf(1.-(s.remain-board.last_step)/s.flight,0.,1.)
	var p:Vector2=board.point(s.from,6.5) if meteor else board.muzzle(s.site)
	if s.kind==7:
		p=board.camera.unproject_position(board.captain.position+Vector3.UP*.82)
	var q:Vector2=board.unit_point(s.id) if board.agents.has(s.id) else board.point(s.to,0.16 if meteor else (.6 if not s.air else 1.25))
	var height:float=(1.09 if s.kind==1 else (.21 if s.kind in [2,4] else 0.))*unit
	var v:=(q-p-Vector2(0.,height*4.*(1.-2.*t))).normalized()
	var tip:=p.lerp(q,t)-Vector2(0.,height*4.*t*(1.-t))
	var color:=AMBER if s.kind>=6 else Color(A.COLOR[s.kind])
	if s.kind in [0,7]:
		draw_line(tip,tip-v*46.*k,_a(color,.71),4.8*k,true)
		draw_line(tip,tip-v*27.*k,INK,4.73*k,true)
		draw_line(tip,tip-v*24.*k,WHITE,2.38*k,true)
		_leaf(tip,-v*14.*k,AMBER if s.kind==7 else WHITE)
		return
	var size:float=(23. if meteor else (9. if s.kind==1 else 6.))*k
	if meteor:
		_disk(q,game.radius(0)*unit,Color("ff5a261f"))
		_disk(q,(1.-t)*game.radius(0)*unit,AMBER,3.2)
		_spark(q,18.*k,Color("fff4aab3"),now)
	_light(tip,size*3.66,_a(color,.79))
	for i in range(8 if meteor else 4,0,-1):
		var u:=maxf(0.,t-.026*i)
		var dot_pos:=p.lerp(q,u)-Vector2(0.,height*4.*u*(1.-u))
		if meteor: dot_pos+=v.orthogonal()*sin(now*23.+i)*k*.71*i
		draw_circle(dot_pos,size*(1.-.1*i),_a(FIRE if meteor else color,.81-.077*i))
	if s.kind==1:
		draw_circle(tip,10.4*k,AMBER)
		draw_circle(tip,8.4*k,INK)
		draw_circle(tip-Vector2(2,3)*k,3.*k,WHITE)
	elif s.kind==2:
		_leaf(tip,-v*25.*k,BLUE)
		_spark(tip-v*5.*k,k*7.,WHITE,now)
	else:
		draw_circle(tip,size,color)
		draw_circle(tip-v*size*.21,size*.62,WHITE)

func _bolt(p:Vector2,q:Vector2,c:Color,w:float,t:float,seed:int):
	var side:=(q-p).normalized().orthogonal()
	var points:=PackedVector2Array([p])
	var count:=clampi(int(q.distance_to(p)/14.),5,32)
	for i in range(1,count):
		var x:=sin(seed*4.1+i*17.+floor(t*6.)*8.7)
		var v:=p.lerp(q,i/float(count))+side*x*k*w*1.74
		points.append(v)
		if detail and i%4==2:
			draw_polyline(PackedVector2Array([v,v-side*x*k*15.,v-side*x*k*31.+Vector2(0,14)*k]),_a(c,.8*(1.-t)),k*2.,true)
	points.append(q)
	draw_polyline(points,_a(c,.25*(1.-t)),k*3.5*w,true)
	draw_polyline(points,_a(c,.96*(1.-t)),k*w*1.57,true)
	draw_polyline(points,_a(WHITE,1.-t*t),k*w*.58,true)
	_spark(q,k*w*2.6*(1.-t),WHITE,t*2.)

func _impact(e:Dictionary,p:Vector2,t:float,seed:int):
	var r:float=e.r*unit
	var shock:bool=e.type=="blast" or e.type=="stomp"
	var c:Color={"frost":BLUE,"toxin":GRASS,"stomp":AMBER,"blast":FIRE}[e.type]
	var u:=1.-pow(1.-t,3.)
	_disk(p,r*u,_a(c,.26*(1.-t)))
	_disk(p,r*u,_a(c,1.-t),6.8 if shock else 3.)
	if shock:
		_disk(p,r*u*.9,_a(WHITE,1.-t),3.8)
		for j in 8:
			var v:=Vector2.from_angle(j*TAU/8.+seed)
			var q:=p+v*ETA*r*.64*u+Vector2.UP*k*34.*sin(t*PI)
			draw_circle(q,r*.267*(1.-t),_a(c.lerp(WHITE,.42*t),.82*(1.-t)))
		_starburst(p,r*.62,Color("fff293"),minf(t*1.77,1.),9)
	_spray(p,r*1.17,c,t,seed,16 if shock else 6,1.22)

func _effect(e:Dictionary,t:float,seed:int):
	var p:=board.point(e.p,.09)
	var u:=1.-t
	match e.type:
		"blast","stomp","frost","toxin": _impact(e,p,t,seed)
		"shoot":
			if e.kind!=7:
				_starburst(board.muzzle(e.site),k*(28. if e.kind==1 else 12.),AMBER if e.kind==1 else WHITE,t,6)
		"arc","laser":
			var q:=board.unit_point(e.id) if board.agents.has(e.id) else board.point(e.to,.6)
			var v:=board.point(e.p,.61)
			if e.site>=0 and (e.type=="laser" or e.first): v=board.muzzle(e.site)
			if e.type=="laser":
				var size:float=k*(2.4+minf(e.hot,10)*.43)*(.9+.1*sin(now*38.))
				draw_line(v,q,_a(FIRE,.28*u),size*3.45,true)
				draw_line(v,q,_a(AMBER,1.-t*t),size*1.86,true)
				draw_line(v,q,_a(WHITE,1.-t*t*t),size*.81,true)
				_spark(q,size*3.*u,AMBER,t*TAU)
				_spark(v.lerp(q,t),size*1.5,WHITE,t*TAU)
			else:
				if e.spell and e.first: v=q+Vector2(-54.*k,-q.y-32.)
				_bolt(v,q,Color("ffcb3b") if e.spell else Color("b655ff"),8.5 if e.spell else 4.7,t,seed)
		"pop","sell":
			var boss:bool=e.get("boss",false)
			var color:=Color(A.INK[e.kind]) if e.type=="pop" else AMBER
			_spray(p-Vector2(0,23)*k,k*(122. if boss else 46.),color,t,seed,24 if boss else 7)
			if boss and motion:
				var q:=p+Vector2.UP*33.*k
				var burst:=clampf((t-.3)*2.1,0.,1.)
				if burst>0. and burst<1.:
					_disk(p,k*(34.+97.*burst),_a(AMBER,1.-burst),5.)
					_starburst(q,k*84.,AMBER,burst,9)
					_spray(q,k*105.,WHITE,burst,seed+5,16,1.1)
			if e.value>=8 or boss or e.type=="sell":
				_word(p-Vector2(sin(seed)*17.,38.+(1.-u*u)*62.)*k,"+%d"%e.value,Color("ffdc4f"),minf(1.,u*3.),28 if boss else 19)
		"spawn","boss","redirect":
			var c:=AMBER if e.type=="redirect" else Color(A.COLOURS[e.gate])
			_disk(p,k*(11.+32.*t),_a(c,u),3.)
			if e.type=="boss":
				_spray(p,112.*k,Color("ee6eff"),t,seed,17,1.45)
				_disk(p,(1.-u*u)*k*76.,_a(AMBER,u),6.)
				if t>.32: _disk(p,(t-.32)*k*97.,_a(WHITE,u),3.)
		"spell":
			var col:=Color(A.ELEMENT[e.id])
			if e.id in [5,7]:
				var center:=get_viewport_rect().size*.5
				_disk(center,unit*(2.+(t if e.id==5 else u)*8.),_a(col,sin(t*PI)*.6),9.,0.,TAU,1.)
				if e.id==5:
					for i in game.towers:
						var q:=board.point(game.place(i),1.7+t)
						for v in [Vector2.UP,Vector2.RIGHT]: draw_line(q-v*k*11.,q+v*k*11.,_a(col,sin(t*PI)),6.*k,true)
					_spray(board.point(e.p,1.58),115.*k,col,t,seed,22,2.5)
				else:
					var r:=unit*2.2
					_disk(center,r,_a(col,sin(t*PI)*.42),5.,0.,TAU,1.)
					for i in 12:
						var v:=Vector2.from_angle(i*TAU/12.)
						draw_line(center+v*r*.86,center+v*r,_a(WHITE,.67*sin(t*PI)),3.*k,true)
					for i in [1,2]:
						draw_line(center,center+Vector2.from_angle(-t*5.*i)*r*(.29*i),_a(WHITE,sin(t*PI)*.7),6.*k,true)
			else:
				_disk(p,e.r*unit*(1.-u*u*u),_a(col,u),3.4)
				if e.id==1:
					for j in 12:
						var v:=Vector2.from_angle(j*TAU/12.)*ETA
						var q:Vector2=p+v*e.r*unit*(1.-u*u*u)
						draw_line(p,q,_a(col,u*.7),6.*k*u,true)
						_leaf(q,v*k*29.*u,col)
				elif e.id!=0: _spray(p,unit*e.r,col,t,seed,17)
		"icehex","breath":
			var q:=board.point(e.to,1.36)
			_bolt(board.point(e.p,1.11),q,BLUE if e.type=="icehex" else FIRE,6.,t,seed)
		"power":
			var c:=Color("ee8fff") if e.word!="震地" else RED
			_disk(p,(1.-u*u)*unit*(B.SLAM_RADIUS if e.word=="震地" else 1.63),_a(c,u),6.*u)
			_spray(p,unit,c,t,seed,8)
		"rally","build","bell","bless":
			if e.type=="rally": t=clampf(t*2.-1.,0.,1.)
			var c:=AMBER if e.type!="build" else Color(A.COLOR[e.kind])
			_disk(p,(1.-pow(1.-t,3.))*unit*(2.5 if e.type=="rally" else 1.04),_a(c,1.-t),5.)
			if t>0.: _spray(p,unit*1.31,c,t,seed,14,2.72)
		"heal":
			var q:=p-Vector2(0,24.+49.*t)*k
			for v in [Vector2.UP,Vector2.RIGHT]: draw_line(q-v*k*8.,q+v*k*8.,_a(GRASS,u),k*5.,true)
		"combo":
			var shade:=Color(A.ELEMENT[A.CHAINS[e.kind][0]])
			var q:=p-Vector2.DOWN*23.*k
			if e.kind==5:
				q=get_viewport_rect().size*.5
				_spark(q,43.*k*u,AMBER,-t*PI)
			else:
				_disk(p,e.r*unit*(1.-u*u*u),_a(shade,u),4.*u)
			if e.kind==2 and t<.36:
				for j in 5:
					var d:=Vector2.from_angle(TAU*j/5.+seed)*ETA
					_bolt(p,p+d*unit*e.r,GRASS,4.,t/.36,seed+j)
			_spray(q,115.*k,shade,t,seed,14)
			var msg:String=A.CHAINS[e.kind][1]+"！"
			if e.kind==5: msg+="  冷却 -6 秒"
			_word(q-Vector2.DOWN*(25.+52.*(1.-u*u))*k,msg,AMBER,minf(1.,u*3.),26)
		"shatter","break","armor","counter","leak":
			var text:String={"shatter":"破盾","break":"打断","armor":"重铸","counter":"破招！","leak":"-%d"%e.get("value",0)}[e.type]
			var c:=RED if e.type=="leak" else (BLUE if e.type in ["shatter","armor"] else AMBER)
			var big:bool=e.type in ["leak","counter"]
			if e.type=="counter" and motion and t<.54:
				var fade:=1.-t/.54
				var q:=p+Vector2.UP*22.*k
				_disk(p,(1.-fade*fade)*k*96.,_a(AMBER,fade),6.)
				for side in [-1,1]:
					var v:=Vector2(side,.72).normalized()*(1.-fade*fade)*k*96.
					if v.length_squared()>4.:
						draw_line(q-v,q+v,_a(FIRE,fade),11.*k*fade,true)
						draw_line(q-v,q+v,_a(WHITE,fade),5.*k*fade,true)
						_spark(q+v,21.*k*fade,AMBER,t*7.)
			if e.type=="leak" and e.value==0:
				text="抵挡"
				c=BLUE
			_spray(p-Vector2(0,27)*k,k*(96. if big else 63.),c,t,seed,15)
			_word(p-Vector2(0,57.+(1.-u*u)*47.)*k,text,c,minf(1.,u*3.),32 if big else 21)
