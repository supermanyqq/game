## Shared touch targets and visual language. Positions are in logical pixels.
extends Control
const A=preload("res://core/atlas.gd")
const B=preload("res://core/battle.gd")
const Profile=preload("res://core/profile.gd")
const Trails=preload("res://core/trails.gd")
const Waves=preload("res://core/waves.gd")
const Board=preload("res://view/board.gd")
const Magic=preload("res://view/magic.gd")
const FONT=preload("res://art/WoodlandSC.otf")
const NUM=preload("res://art/Numerals.tres")
const KIT=preload("res://art/kit.png")
const SCOUT=preload("res://art/scout.png")
const FOES=preload("res://art/foes.png")
const TITLE=preload("res://art/title.png")
const WORLD=preload("res://art/worlds.png")
const INK=Color("261b31")
const COCOA=Color("50252a")
const CHOC=Color("592917")
const CREAM=Color("fff5d1")
const PALE=Color("ffe5a6")
const SKY=Color("86efe6")
const GOLD=Color("ffcd44")
const HONEY=Color("ffa529")
const LIME=Color("8edf4b")
const MINT=Color("23c693")
const BLUE=Color("398fde")
const VIOLET=Color("9763dc")
const CORAL=Color("fc6353")
const AQUA=Color("21c3d9")
const NIGHT=Color("192540")
const SLATE=Color("304565")
const TEAL=Color("195764")
const LAGOON=Color("107780")
const SMOKE=Color("91a8b8")
const MILK=Color("fffff3")
const TRACK=Color("101930")
const DIM=Color("0d0c289f")
const FONT_SOFT=Color("b8dbe1")
const CHROME=Color("604331")
const CX=Vector2.RIGHT
const CY=Vector2.DOWN

var profile:Profile
var game:B
var board:Board
var fx:Magic
var scene:="title"
var pop:=""
var stack:Array[String]=[]
var chapter:=0
var level:=0
var mode:=0
var pact:=0
var preview:Trails
var guide_tab:=0
var guide_id:=0
var guide_page:=0
var wardrobe:=0
var loadout:=[]
var chosen:=0
var spell_view:=0
var speed:=1
var site:=-1
var tool:="" # build, tower, bell, move, magic
var aim:=-1
var pos:=Vector2.ZERO
var aiming:=false
var aim_valid:=false
var aim_world:=Vector2.ZERO
var bell_view:=-1
var build_info:=-1
var forecast:=[]
var forecast_wave:=-1
var forecast_pick:=-1
var gate_counts:=PackedInt32Array()
var gate_totals:=PackedInt32Array()
var queue_size:=-1
var now:=0.
var scene_age:=0.
var pop_age:=0.
var tool_age:=0.
var notice:=""
var notice_time:=0.
var notice_good:=true
var next_timer:=-1.
var last_press:=""
var held:=0.
var over:=""
var hits:=[]
var backgrounded:=false
var W:=1280.
var H:=720.
var L:=0.
var R:=1280.
var T:=0.
var D:=720.
var mx:=640.
var my:=360.
var styles:={}
var widths:={}
var test_insets:=Vector4.ZERO
var last_insets:=Vector4.ZERO
var safe_size:=Vector2.ZERO
var refresh_insets:=0

func layout():
	W=size.x
	H=size.y
	var insets:=test_insets
	if OS.has_feature("android"):
		# Avoid repeated JNI round trips while the viewport is unchanged.
		# Check periodically too, since rotating 180° can swap notch insets.
		var ms:=Time.get_ticks_msec()
		if safe_size!=size or ms>=refresh_insets:
			refresh_insets=ms+500
			safe_size=size
			var bounds:=DisplayServer.get_display_safe_area()
			var display:=DisplayServer.screen_get_size()
			if bounds.has_area() and display.x>=display.y:
				last_insets=Vector4(bounds.position.x*W/display.x,bounds.position.y*H/display.y,
					(display.x-bounds.end.x)*W/display.x,(display.y-bounds.end.y)*H/display.y)
		insets=last_insets
	L=clampf(insets.x,0.,W*.13)
	R=W-clampf(insets.z,0.,W*.13)
	T=clampf(insets.y,0.,H*.1)
	D=H-clampf(insets.w,0.,H*.1)
	mx=(L+R)*.5
	my=(T+D)*.5

func alpha(color:Color,value:float) -> Color:
	return Color(color,clampf(value,0.,1.))

func center(x:float,y:float,w:float,h:float) -> Rect2:
	return Rect2(x-w*.5,y-h*.5,w,h)

func box(p:Vector2,w:float,h:float) -> Rect2:
	return center(p.x,p.y,w,h)

func shift(r:Rect2,y:float) -> Rect2:
	return Rect2(r.position+CY*y,r.size)

func target(key:String,r:Rect2):
	if not key.is_empty(): hits.append([key,r])

func at(p:Vector2) -> String:
	for i in range(hits.size()-1,-1,-1):
		if hits[i][1].has_point(p): return hits[i][0]
	return ""

func rect_for(key:String) -> Rect2:
	for hit in hits:
		if hit[0]==key: return hit[1]
	return Rect2()

func down(key:String) -> bool:
	return not key.is_empty() and last_press==key and over==key

func plate(r:Rect2,c:Color,rad:=16,rim:=Color.TRANSPARENT,border:=0):
	if r.size.x<=0 or r.size.y<=0: return
	var key:=[c,rad,rim,border]
	if not styles.has(key):
		var s:=StyleBoxFlat.new()
		s.set_corner_radius_all(rad)
		s.set_border_width_all(border)
		s.border_color=rim
		s.bg_color=c
		s.corner_detail=9
		s.anti_aliasing=true
		if styles.size()>192: styles.clear()
		styles[key]=s
	draw_style_box(styles[key],r)

func panel(r:Rect2,c:=NIGHT,radius:=28,trim:=GOLD):
	plate(shift(r,9).grow(5),Color("120d253f"),radius+4)
	plate(shift(r,5).grow(1),INK,radius+2)
	plate(r,c.darkened(.33),radius,INK,4)
	plate(shift(r.grow(-4),-1),c,radius-4,trim,3)
	plate(shift(r.grow(-9),-1),c,radius-9,c.lightened(.14),2)

func well(r:Rect2,c:=TRACK,rad:=17):
	plate(shift(r,2),Color("ffffff23"),rad)
	plate(r,c,rad,INK,2)

func shine(r:Rect2,c:Color,rad:=17):
	plate(r,c,rad)
	var t:Rect2=r.grow(-4)
	t.size.y=maxf(1.,t.size.y*.44)
	plate(t,alpha(MILK,.15),rad-4)
	if r.size.x>70 and r.size.y>44:
		draw_line(r.position+Vector2(rad,6),r.position+Vector2(rad+15,6),Color("ffffed8b"),2.5,true)

func measure(msg:String,pt:int=22,font:Font=FONT) -> float:
	var key:=[msg,pt,font]
	if not widths.has(key):
		if widths.size()>1250: widths.clear()
		widths[key]=font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	return widths[key]

func text(p:Vector2,msg:String,pt:=22,c:=CREAM,stroke:=0,edge:=INK,maxw:=-1.,font:Font=FONT):
	if msg.is_empty(): return
	var w:=measure(msg,pt,font)
	if w>maxw and maxw>0:
		pt=maxi(10,floori(pt*maxw/w))
		w=measure(msg,pt,font)
	var y:=floorf((font.get_ascent(pt)-font.get_descent(pt))*.5)
	var q:=(p+Vector2(-w*.5,y)).round()
	if stroke>0: draw_string_outline(font,q,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,stroke,edge)
	draw_string(font,q,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,c)

func digits(p:Vector2,msg:String,pt:=29,c:=MILK,stroke:=5,edge:=INK,maxw:=-1.):
	text(p,msg,pt,c,stroke,edge,maxw,NUM)

func left_text(x:float,y:float,msg:String,pt:=22,c:=CREAM,maxw:=-1.,outline:=0):
	var w:=measure(msg,pt)
	if w>maxw and maxw>0: w=maxw
	text(Vector2(x+w*.5,y),msg,pt,c,outline,INK,maxw)

func paragraph(r:Rect2,msg:String,pt:=21,c:=CREAM,centered:=true):
	var rows:=[]
	var row:=""
	var length:=0.
	for ch in msg:
		var w:=measure(ch,pt)
		if ch=="\n" or (length+w>r.size.x and ch not in "，。、！？）"):
			rows.append(row)
			row=""
			length=0.
			if ch=="\n": continue
		row+=ch
		length+=w
	rows.append(row)
	var dy:=pt*1.48
	var y:=r.get_center().y-(rows.size()-1)*dy*.5
	for part in rows:
		if centered: text(Vector2(r.get_center().x,y),part,pt,c,0,INK,r.size.x+4)
		else: left_text(r.position.x,y,part,pt,c,r.size.x)
		y+=dy

func glint(p:Vector2,r:float,c:=MILK,angle:=0.):
	if r<=.5: return
	var pts:=PackedVector2Array()
	for i in 8:
		pts.append(p+Vector2.from_angle(angle+i*TAU/8.)*r*(.27 if i%2 else 1.))
	draw_colored_polygon(pts,c)

func star(p:Vector2,r:float,on:=true,angle:=0.):
	if r<1.: return
	var poly:=PackedVector2Array()
	for i in 10:
		poly.append(p+Vector2.from_angle(-PI*.5+angle+i*PI/5.)*r*(.56 if i%2 else 1.))
	var line:=poly.duplicate()
	line.append(poly[0])
	draw_polyline(line,COCOA if on else INK,maxf(2.,r*.29),true)
	draw_colored_polygon(poly,GOLD if on else Color("687690"))
	for i in 5:
		draw_colored_polygon(PackedVector2Array([p,poly[i*2],poly[i*2+1]]),Color("fff4a6") if on and i in [0,4] else (HONEY if on else Color("8293a4")))

func star_row(p:Vector2,r:float,n:int,distance:=0.):
	for i in 3:
		star(p+Vector2((r*2.3+distance)*(i-1),-r*.22 if i==1 else r*.09),r*(1.1 if i==1 else 1.),i<n,(i-1)*.17)

func circle(p:Vector2,r:float,c:Color,rim:=INK,border:=3.):
	draw_circle(p,r,c,true,-1,true)
	if border>0: draw_arc(p,r,-PI,PI,54,rim,border,true)

func coin(p:Vector2,r:=16.):
	circle(p+Vector2(0,r*.11),r,Color("bd5817"),COCOA,maxf(1.,r*.16))
	circle(p-CY*r*.068,r*.91,HONEY,Color("ffec77"),r*.17)
	circle(p-CY*r*.048,r*.63,GOLD,Color("dc7319"),r*.115)
	draw_line(p-CY*r*.37,p+CY*r*.26,Color("d37b22"),r*.25,true)
	glint(p-Vector2(.42,.68)*r,r*.32)

func heart(p:Vector2,r:=18.):
	var poly:=PackedVector2Array()
	for i in 52:
		var u:=i*TAU/52.
		var v:=Vector2(16.*pow(sin(u),3.),-13.*cos(u)+5.*cos(2*u)+2.*cos(3*u)+cos(4*u))
		poly.append(p+(v-Vector2(0,2))*r/16.)
	draw_colored_polygon(poly,Color("ff4354"))
	poly.append(poly[0])
	draw_polyline(poly,Color("640c38"),3.,true)
	draw_arc(p+Vector2(-.43,-.27)*r,r*.305,3.23,5.39,9,Color("ffb3a2"),r*.201,true)

func drop(p:Vector2,r:=13.):
	circle(p+CY*r*.18,r*.8,Color("36c3ff"),Color("12376a"),2.8)
	draw_colored_polygon(PackedVector2Array([p-CY*r*1.27,p+Vector2(-.7,-.13)*r,p+Vector2(.7,-.13)*r]),Color("36c3ff"))
	draw_circle(p+Vector2(-.34,.04)*r,r*.21,Color("d7ffff"))

func bar(r:Rect2,amount:float,c:Color):
	well(r,TRACK,roundi(r.size.y*.5))
	if amount<=.001: return
	var fill:=r.grow(-3)
	fill.size.x*=clampf(amount,0.,1.)
	plate(fill,c,roundi(fill.size.y*.5))
	fill.size.y*=.47
	plate(fill,Color("ffffff4a"),roundi(fill.size.y*.5))


func badge(p:Vector2,id:int,r:float,dim:=false):
	var poly:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var tint:=PackedColorArray()
	var off:=Vector2(id%4+.5,id/4+.5)*.25 if id>=0 else Vector2(.5,.5)
	var radial:=.1224 if id>=0 else .467
	circle(p+CY*3.,r+1.,INK,Color("170f298c"),3.)
	for j in 56:
		var v:=Vector2.from_angle(j*TAU/56.)
		poly.append(p+v*r)
		uv.append(off+v*radial)
		tint.append(Color("8b8ba1") if dim else Color.WHITE)
	draw_polygon(poly,tint,uv,KIT if id>=0 else SCOUT)
	draw_arc(p,r,0.,TAU,56,SMOKE if dim else GOLD,2.5,true)

func foe(p:Vector2,id:int,r:float,frame:=true):
	if frame:
		circle(p,r,Color(A.INK[id]).darkened(.45),GOLD if A.is_boss(id) else SLATE,3.)
		draw_circle(p,r*.91,alpha(Color(A.INK[id]),.68))
	draw_texture_rect_region(FOES,box(p,r*2.06,r*2.06),Rect2(id%6*256+1,id/6*256+1,254,254))

func stroke(p:Vector2,points:Array,r:float,color:Color,weight:=.196):
	var pts:=PackedVector2Array()
	for pt in points: pts.append(p+pt*r)
	for v in pts: draw_circle(v,weight*r*.5,color,true,-1,true)
	draw_polyline(pts,color,weight*r,true)

func glyph(p:Vector2,id:String,r:=17.,c:=CREAM):
	match id:
		"left","right","back":
			var s:=1. if id=="right" else -1.
			var v:=Vector2(s*.52,0.)
			stroke(p,[Vector2(-s*.34,-.74),v,Vector2(-s*.34,.74)],r,c,.36)
			if id=="back": stroke(p,[v,CX*.89],r,c,.33)
		"play":
			draw_colored_polygon(PackedVector2Array([p+Vector2(-.61,-.91)*r,p+CX*r,p+Vector2(-.61,.91)*r]),c)
		"pause":
			for i in [-1,1]: stroke(p,[Vector2(.39*i,-.63),Vector2(.39*i,.63)],r,c,.44)
		"plus","close":
			var dir:=Vector2.from_angle(PI*.25 if id=="close" else 0.)
			for v in [dir,dir.orthogonal()]: stroke(p,[-v*.85,v*.85],r,c,.36)
		"check": stroke(p,[Vector2(-.72,-.03),Vector2(-.23,.52),Vector2(.77,-.6)],r,c,.37)
		"lock":
			draw_arc(p-CY*.23*r,r*.46,PI,TAU,17,c,r*.23,true)
			plate(box(p+CY*r*.24,1.4*r,1.1*r),c,int(.22*r))
			draw_circle(p+CY*r*.17,r*.14,SLATE)
			draw_line(p+CY*r*.19,p+CY*r*.46,SLATE,r*.14,true)
		"gear":
			for i in 8:
				var dir:=Vector2.from_angle(TAU*i/8.)
				draw_line(p+dir*r*.51,p+dir*r,c,.32*r,true)
			draw_arc(p,.55*r,0,TAU,37,c,.42*r,true)
		"book":
			for s in [-1,1]:
				var v:Vector2=CX*s
				draw_colored_polygon(PackedVector2Array([p+(v*.07-CY*.55)*r,p+(v*.89-CY*.76)*r,p+(v*.89+CY*.56)*r,p+(v*.07+CY*.78)*r]),c)
				for y in [-.24,.08]:
					stroke(p,[v*.25+CY*y,v*.69+CY*(y-.13)],r,SLATE,.08)
		"cup":
			for i in [-1,1]:
				draw_arc(p+Vector2(.6*i,-.33)*r,r*.338,0,TAU,14,c,.17*r,true)
			draw_arc(p-CY*.4*r,r*.331,0,PI,20,c,r*.65,true)
			draw_rect(Rect2(p+Vector2(-.64,-.8)*r,Vector2(1.28,.48)*r),c)
			stroke(p,[CY*.12,CY*.64],r,c,.259)
			stroke(p,[Vector2(-.45,.72),Vector2(.45,.72)],r,c,.29)
		"retry":
			draw_arc(p,r*.71,-PI*.66,PI*1.06,28,c,.266*r,true)
			draw_colored_polygon(PackedVector2Array([p+Vector2(-.85,-.69)*r,p+Vector2(-.98,.21)*r,p+Vector2(-.12,-.22)*r]),c)
		"bell":
			draw_circle(p-CY*r*.64,r*.27,COCOA)
			draw_circle(p+CY*r*.67,r*.26,HONEY)
			draw_circle(p-CY*r*.16,r*.62,GOLD)
			plate(box(p+CY*.2*r,1.25*r,.62*r),GOLD,3)
			plate(box(p+CY*.4*r,1.69*r,.35*r),HONEY,5)
			plate(box(p+CY*.31*r,1.63*r,.18*r),PALE,4)
			draw_arc(p-CY*.14*r,r*.433,PI,PI*1.53,12,MILK,.14*r,true)
		"flag":
			stroke(p,[Vector2(-.51,-.87),Vector2(-.51,.86)],r,c,.2)
			draw_colored_polygon(PackedVector2Array([p+Vector2(-.51,-.79)*r,p+Vector2(.93,-.28)*r,p+Vector2(-.51,.18)*r]),c)
		"swap":
			for i in [-1,1]:
				var q:Vector2=p+CY*.34*r*i
				stroke(q,[CX*i*.78,-CX*i*.78,Vector2(-.42,.36)*i],r,c,.225)
		_: text(p,id,roundi(r*1.35),c,2)

func button(key:String,r:Rect2,label:String,c:=GOLD,pt:=25,symbol:="",active:=true):
	target(key,r.grow(3))
	var offset:=4. if down(key) else 0.
	var y:=r.get_center().y+offset
	var rect:=shift(r,offset)
	var corner:=mini(25,roundi(r.size.y*.33))
	var face:=c if active else Color("576681")
	var dark:bool=face in [GOLD,LIME,CREAM,HONEY,PALE,SKY,Color("56f4ff"),Color("ffc151")]
	var color:=CHOC if dark else (MILK if active else Color("c5cee0"))
	var edge:=COCOA if dark else INK
	plate(shift(r,6).grow(2),edge,corner+1)
	plate(shift(r,5),face.darkened(.32),corner,edge,2)
	plate(rect,face,corner,edge,3)
	shine(rect.grow(-4),face,corner-4)
	var d:=0.
	if not symbol.is_empty():
		d=pt*1.25
		var x:=r.get_center().x-minf(r.size.x-pt*1.78,measure(label,pt))*.5-3
		glyph(Vector2(x,y),symbol,pt*.67,color)
	var pos_label:=Vector2(r.get_center().x+d*.5,y-1)
	if dark: text(pos_label+CY*2.,label,pt,alpha(MILK,.53),0,INK,r.size.x-d-18)
	text(pos_label,label,pt,color,0 if dark else 3,face.darkened(.53),r.size.x-d-18)

func round_button(key:String,p:Vector2,symbol:String,r:=30.,c:=TEAL):
	target(key,box(p,r*2.+10,r*2.+10))
	var q:=p+CY*(3. if down(key) else 0.)
	circle(p+CY*4.,r,c.darkened(.42),INK,4.)
	circle(q,r,c,INK,3.)
	draw_arc(q,r-3.,0,TAU,48,GOLD if c==TEAL else c.lightened(.45),2.4,true)
	draw_arc(q,r-6.,PI*1.23,PI*1.66,13,Color("ffffff71"),2.,true)
	glyph(q,symbol,r*.57,CHOC if c in [CREAM,GOLD] else MILK)

func ribbon(p:Vector2,w:float,label:String,c:=LAGOON,pt:=29):
	var ends:=w*.495
	for i in [-1,1]:
		var q:Vector2=p+CX*i*ends
		var pts:=PackedVector2Array([q+Vector2(-i*46,1),q+Vector2(i*28,-14),q+Vector2(i*17,11),q+Vector2(i*34,34),q+Vector2(-i*42,31)])
		draw_colored_polygon(pts,c.darkened(.35))
		pts.append(pts[0])
		draw_polyline(pts,COCOA,4.,true)
	var r:=box(p,w,54)
	plate(shift(r,5).grow(2),COCOA,15)
	plate(r,c,13,GOLD,3)
	draw_line(r.position+Vector2(10,6),r.position+Vector2(w-10,6),alpha(MILK,.22),2.,true)
	text(p-CY,label,pt,MILK,5,c.darkened(.66),w-18.)

func panorama(ch:int,r:Rect2):
	var src:=WORLD.get_size()*.5
	var ratio:=minf((src.x-8.)/r.size.x,(src.y-8.)/r.size.y)
	var pick:=src*Vector2(ch%2+.5,ch/2+.5)
	draw_texture_rect_region(WORLD,r,box(pick,r.size.x*ratio,r.size.y*ratio))

func motes(c:=GOLD,count:=32):
	if not profile.options.motion: return
	for i in count:
		var t:=now*(.65+((i*5)%17)*.05)+i*6.73
		var x:=fposmod(i*171.7+sin(t*.64)*41.,W)
		var y:=fposmod(i*113.33-t*22.,H)
		var glow:=.55+.42*sin(t*2.3)
		draw_circle(Vector2(x,y),6.,alpha(c,glow*.16))
		if i%3==0: glint(Vector2(x,y),5.*glow,alpha(MILK,glow),t*.42)
		else: draw_circle(Vector2(x,y),1.9,alpha(c,glow))
