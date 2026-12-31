extends "res://ui/skin.gd"

func title_screen():
	var width:=maxf(W,minf(H*2.,W*1.025))
	var height:=width*.5
	var top:=(H-height)*.5
	var x:=(W-width)*.5
	if H>height:
		panorama(0,Rect2(0,0,W,H))
		draw_rect(Rect2(0,0,W,H),Color("0b393ded"))
	var r:=Rect2(x,top,width,height)
	draw_texture_rect(TITLE,r,false)
	if H>height:
		for i in 14:
			draw_rect(Rect2(0,top+i*3.,W,3),alpha(Color("113a3c"),.88-i*.061))
			draw_rect(Rect2(0,top+height-(i+1)*3.,W,3),alpha(Color("113a3c"),.88-i*.061))
	motes(Color("ffdd62"),38)
	var p:=Vector2(x+width*.237,top+height*.434)
	var subtitle:="四境交锋"
	for i in subtitle.length():
		var shift_x:=(i-1.5)*width*.033
		draw_set_transform(p+Vector2(shift_x,(i-1.5)*(i-1.5)*height*.006),.057*(i-1.5))
		text(Vector2.ZERO,subtitle[i],roundi(height*.038),PALE,3,Color("0d5b44"))
	draw_set_transform(Vector2.ZERO)
	for i in 6:
		var t:=sin(now*1.7+i*4.) if profile.options.motion else .2
		var spot:Vector2=[Vector2(.06,.296),Vector2(.25,.227),Vector2(.393,.31),Vector2(.801,.073),Vector2(.915,.70),Vector2(.58,.681)][i]
		glint(r.position+spot*r.size,12.*t,Color("fffeca"),t)
	var cx:=maxf(L+201.,p.x)
	var by:=minf(top+height*.655,D-205.)
	var have:=not profile.checkpoint.is_empty()
	if have:
		var s:=profile.checkpoint
		var sub:="第 %02d 关  ·  %s  ·  第 %d 波"%[s.level+1,A.MODE[s.mode],s.wave+1]
		plate(center(cx,by-74,321,39),Color("15243ae6"),18,GOLD,2)
		text(Vector2(cx,by-75),sub,19)
	button("play",center(cx,by,358,86),"继续守卫" if have else "开始冒险",GOLD,38,"play")
	button("practice",center(cx-90,by+98,170,62),"四门演练",LAGOON,25)
	button("world",center(cx+90,by+98,170,62),"冒险地图" if have else "选择关卡",LAGOON,25)
	round_button("settings",Vector2(R-55,T+55),"gear",33.)
	round_button("guide",Vector2(R-136,T+55),"book",33.)
	var base_y:=minf(D-29.,top+height*.957)
	left_text(L+27,base_y,"v0.10.0",16,CREAM,105,4)
	if profile.recovered or profile.last_error!=OK:
		text(Vector2(cx,by+163),"已恢复备用存档" if profile.recovered else "存档读取失败",18,GOLD,3)

func _map_point(i:int) -> Vector2:
	var percent:float=[.445,.58,.389,.493][(i+chapter)%4]
	var usable:=minf(R-L-332,1092)
	return Vector2(mx+(i-1.5)*usable/3.,T+(D-T)*percent)

func map_screen():
	panorama(chapter,Rect2(0,0,W,H))
	draw_rect(Rect2(0,0,W,H),Color("0a19341f"))
	motes(CREAM if chapter==2 else GOLD,26)
	for i in 3:
		for j in 15:
			var a:=_map_point(i)
			var b:=_map_point(i+1)
			var v:=float(j+1)/16.
			var p:=Vector2(lerpf(a.x,b.x,v),lerpf(a.y,b.y,smoothstep(0.,1.,v)))
			if minf(a.distance_to(p),b.distance_to(p))<72: continue
			circle(p+CY*2.,6.,Color("c47837"),CHOC,2.)
			draw_circle(p,5.,GOLD if profile.story[chapter*4+i]>0 else CREAM)
	for i in 4:
		var id:=chapter*4+i
		var r:=54. if i<3 else 62.
		var at_node:=_map_point(i)
		var open:=profile.open(id)
		var done:bool=profile.story[id]>0
		var color:=Color("7646a5") if i==3 else (MINT if done else HONEY)
		if not open: color=SLATE
		if id==profile.frontier():
			var t:=.5+.5*sin(now*3.) if profile.options.motion else .5
			circle(at_node,r+13.+t*7.,alpha(GOLD,.27),alpha(CREAM,.87-t*.45),4.)
		var key:="stage:%d"%id
		target(key,box(at_node+CY*14.,174.,182.))
		var v:=at_node+CY*(4. if down(key) else 0.)
		circle(at_node+CY*7.,r+1.,color.darkened(.6),INK,5.)
		circle(v,r,color,COCOA,5.)
		circle(v,r-5.,color,PALE if open else SMOKE,4.)
		draw_arc(v,r-10.,PI*1.12,PI*1.81,26,Color("ffffff87"),3.,true)
		if i==3:
			foe(v-CY*6.,A.boss(id),53.,false)
			digits(v+CY*29.,str(id+1),31)
		elif open:
			digits(v-CY*5.,str(id+1),49,CREAM,7,COCOA)
		else:
			glyph(v-CY*9.,"lock",20.,Color("b7ceed"))
			digits(v+CY*22.,str(id+1),23)
		if done: star_row(v-CY*r,18.,profile.story[id])
		if not open and i==3:
			circle(v+Vector2(43,-35),19.,SLATE)
			glyph(v+Vector2(43,-35),"lock",12.)
		plate(box(v+CY*(r+16.),167,43),Color("18233cf5"),19,PALE if open else SMOKE,2)
		text(v+CY*(r+16.),A.NAMES[id],22,CREAM if open else FONT_SOFT)
		if profile.heroic[id]>0:
			circle(v+CX*r,18.,VIOLET,CREAM,2.)
			glyph(v+CX*r,"cup",13.,GOLD)
	round_button("home",Vector2(L+52,T+52),"back",33.)
	round_button("settings",Vector2(R-52,T+52),"gear",33.)
	panel(center(mx,T+55,369,79),TEAL,27)
	text(Vector2(mx,T+53),A.CHAPTERS[chapter],36,MILK,5,INK)
	for i in 4:
		var p:=Vector2(mx+(i-1.5)*31,T+111)
		circle(p,8. if i==chapter else 5.,GOLD if i==chapter else MILK,INK,2.)
	plate(center(L+211,T+52,167,56),Color("13233ae4"),24,PALE,2)
	star(Vector2(L+158,T+52),21.)
	digits(Vector2(L+230,T+52),"%d / 48"%profile.stars(),27)
	round_button("prev",Vector2(L+51,my),"left",34.)
	round_button("next",Vector2(R-51,my),"right",34.)
	var avail:=minf((R-L-50.)/5.,208.)
	for i in 5:
		var label:String=["天赋","术法","队长","图鉴","勋章"][i]
		var key:String=["talents","equip","closet","guide","medals"][i]
		var p:=Vector2(mx+(i-2)*avail,D-65)
		var rect:=box(p,avail-12.,76.)
		button(key,rect,"",TEAL)
		match i:
			0: star(p-CX*42.,23.)
			1: badge(p-CX*43.,profile.hand[0]+6,25.)
			2: badge(p-CX*44.,-1,26.)
			3: glyph(p-CX*40.,"book",23.,PALE)
			4: glyph(p-CX*41.,"cup",24.,GOLD)
		text(p+CX*24.,label,26,MILK,4)
		if i==0 and profile.points()>0:
			circle(rect.end-Vector2(12,69),18.,CORAL,INK,3.)
			digits(rect.end-Vector2(12,69),str(profile.points()),22,MILK,3)
	if not profile.checkpoint.is_empty():
		button("resume",center(R-202,T+52,175,54),"继续守卫",GOLD,22,"play")

func modal_start(title:String,w:float,h:float,close:=true) -> Rect2:
	hits.clear()
	draw_rect(Rect2(-2,-25,W+4,H+52),DIM)
	var r:=center(mx,my+7,w,h)
	panel(r)
	ribbon(Vector2(mx,r.position.y+9.),minf(w*.66,399.),title)
	if close:
		round_button("back",r.position+Vector2(w-16,15),"close",29.,CORAL)
	return r

func _mini_point(p:Vector2,r:Rect2) -> Vector2:
	return r.get_center()+p*Vector2(r.size.x/22.2,r.size.y/11.47)

func miniature(r:Rect2):
	var tone:Color=[Color("66ab48"),Color("de8136"),Color("7ac9e4"),Color("eba44b")][level/4]
	plate(r,tone,24,INK,4)
	for i in 24:
		var pt:=Vector2(30+fposmod((i+2)*73.24,r.size.x-53),26+fposmod(i*95.24,r.size.y-51))
		draw_circle(r.position+pt,5.+2.*sin(i*3.),alpha(tone.darkened(.32),.38))
	for edge in [true,false]:
		for lane in preview.lanes:
			var points:=PackedVector2Array()
			var source:PackedVector2Array=lane.get_baked_points()
			for j in range(0,source.size(),3): points.append(_mini_point(source[j],r))
			points.append(_mini_point(source[-1],r))
			draw_polyline(points,CHROME if edge else PALE,19 if edge else 13,true)
	for s in preview.sites:
		circle(_mini_point(s,r),7.5,CREAM,CHROME,2.)
	for i in preview.entries.size():
		var p:=_mini_point(preview.entries[i],r)
		circle(p,16.,Color(A.COLOURS[i]),INK,2.5)
		digits(p,str(i+1),20,INK,0)
	var end:=_mini_point(preview.exit_pos,r)
	circle(end,18.,TEAL)
	glyph(end,"flag",13.,PALE)
	var bell:=_mini_point(preview.fork_pos,r)
	circle(bell,14.,COCOA)
	glyph(bell,"bell",13.)

func mission():
	var wide:=minf(R-L-52,1070.)
	var r:=modal_start(A.name_at(level),wide,570.)
	var t:=r.position.y
	var x:=r.position.x+wide*.265
	var y:=r.position.x+wide*.735
	var a:=wide*.43
	var open:=profile.open(level,mode)
	miniature(center(x,t+196,a,254))
	var wave_name:="无尽" if mode==B.ENDLESS else "%d 波"%A.WAVES[level]
	var facts:="%d 个入口   /   %d 处塔位   /   %s"%[preview.entries.size(),preview.sites.size(),wave_name]
	text(Vector2(x,t+351),facts,23,GOLD,0,INK,a)
	paragraph(center(x,t+402,a,81),A.BRIEF[level],21,CREAM)
	if profile.story[level]>0:
		star_row(Vector2(x-112,t+462),20.,profile.story[level])
		text(Vector2(x+73,t+462),"英雄 %d 星  ·  无尽 %d 波"%[profile.heroic[level],profile.records[level]],19,FONT_SOFT,0,INK,258.)
	else:
		text(Vector2(x,t+462),"演练可自由选关，不消耗战役存档",20,FONT_SOFT)
	var preset:=A.recommend(level,mode,pact)
	button("suggest",center(x,t+512.,a-18.,51.),"建议搭配   ·   "+str(A.DECKS[preset][0]),LAGOON,21,"book")
	for i in 4:
		var here:=profile.open(level,i)
		button("mode:%d"%i,center(y+a*.25*(i-1.5),t+93,a*.25-7.,53),A.MODE[i],GOLD if i==mode else SLATE,22,"",here)
	var note:String=A.MOD_HELP[mode]
	if mode==1: note=A.TRIALS[level/4][0]+" · "+A.TRIALS[level/4][1]
	if A.supply(level,mode,pact)>0: note+="，补给 +%d 金"%A.supply(level,mode,pact)
	if mode==B.PRACTICE: note="全程多 600 金币，末波自带防线。均不计进度。"
	paragraph(center(y,t+160,a,55),note,20,FONT_SOFT)
	for i in 3:
		button("pact:%d"%i,center(y+a/3.*(i-1),t+224,a/3.-8,52),A.PACTS[i],[MINT,HONEY,CORAL][i] if i==pact else SLATE,22)
	text(Vector2(y,t+282),A.PACT_HELP[pact],19,PALE,0,INK,a)
	var box_hand:=center(y,t+363,a,101)
	well(box_hand)
	target("equip",box_hand)
	for i in 4: badge(Vector2(y-a*.41+i*a*.18,t+362),profile.hand[i]+6,a*.076)
	text(Vector2(y+a*.351,t+362),"换术法",21,SKY,0,INK,a*.232)
	if mode==B.PRACTICE:
		button("enter",center(y-a*.25,t+494,a*.47,76.),"全程演练",LAGOON,24,"play")
		var boss:=Waves.boss_for(level,A.WAVES[level],B.PRACTICE)
		button("drill",center(y+a*.25,t+494,a*.47,76.),"首领演练" if boss>=0 else "末波演练",GOLD,24,"cup")
	else:
		button("enter",center(y,t+494,a-16.,76.),"出发" if open else "本关尚未解锁",GOLD,31,"play" if open else "lock",open)
