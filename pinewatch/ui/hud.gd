extends "res://ui/front.gd"
const BRANCH_COLORS=[Color("56f4ff"),Color("ffc151")]
var hud_scale:=1.
var halo_pulse:=0.
var streak_time:=-1.
var streak_count:=0
var best_streak:=0

func hud():
	if not board or not game: return
	hud_scale=(board.point(Vector2.RIGHT)-board.point(Vector2.ZERO)).x/56.
	halo_pulse=.5+.5*sin(now*4.) if profile.options.motion else .5
	var prep:=game.phase==B.PREP
	if not game.live(): return
	if (prep and tool in ["","bell"]) or tool=="bell" or game.bell_time>0: route_marks()
	if tool not in ["magic","move","bell"]: pads()
	if tool=="move": stations()
	if tool=="magic": reticle()
	if tool in ["","bell"]:
		gates()
		junction()
	header()
	match tool:
		"build": build_tray()
		"tower": tower_tray()
		"bell": bell_tray()
		"move": task_tray()
		"magic": task_tray()
		_: action_bar()
	if tool=="" and profile.options.tips and notice_time<=0 and pop=="": tutorial()

func area(p:Vector2,radius:float,c:Color,opacity:=.13,line:=3.):
	var a:=board.point(p)
	var target_r:=56.*radius*hud_scale
	draw_set_transform(a,0.,Vector2(1.,.809))
	draw_circle(Vector2.ZERO,target_r,alpha(c,opacity))
	draw_arc(Vector2.ZERO,target_r,0.,TAU,74,alpha(INK,.54),line+2.,true)
	draw_arc(Vector2.ZERO,target_r,0.,TAU,74,c,line,true)
	for j in 4:
		var angle:=TAU*j*.25+now*.83
		draw_arc(Vector2.ZERO,target_r-6.,angle,angle+.38,8,alpha(MILK,.75),2.,true)
	draw_set_transform(Vector2.ZERO)

func route_marks():
	var t:=game.trail
	var chosen_lane:=game.bell
	if tool=="bell" and bell_view>=0: chosen_lane=bell_view
	var fork:=tool=="bell" or chosen_lane>=0
	var live_path:=game.phase==B.LIVE and tool!="bell"
	var seen:={}
	for i in t.steps.size():
		if fork and i>=2: continue
		if tool!="bell" and chosen_lane>=0 and i!=chosen_lane: continue
		var path:String=t.steps[i]
		var strong:=fork and (chosen_lane<0 or chosen_lane==i)
		var col:Color=Color(A.COLOURS[t.gate_for(i)]) if not fork else BRANCH_COLORS[i]
		if strong or tool=="bell":
			var pts:=PackedVector2Array()
			var until:=minf(t.lengths[i],t.fork_dist+3.33) if live_path else t.lengths[i]
			for j in range(int(t.fork_dist*6),int(until*6)-2,2):
				pts.append(board.point(t.point(i,j/6.),.08))
			if pts.size()>1:
				draw_polyline(pts,alpha(INK,.16 if live_path else .34),9. if live_path else 13.,true)
				draw_polyline(pts,alpha(col,.47 if live_path else (.84 if strong else .44)),4. if live_path else 7.,true)
		for j in path.length()-1:
			var start:=path[j]
			var end:=path[j+1]
			var key:=start+end
			if seen.has(key): continue
			seen[key]=1
			var d0:=t.lanes[i].get_closest_offset(t.nodes[start])
			var d1:=t.lanes[i].get_closest_offset(t.nodes[end])
			var d:=lerpf(d0,d1,.22+.56*(fposmod(now*.93,1.) if profile.options.motion else .5))
			if d<1. or t.lengths[i]-d<1. or (i<=1 and absf(t.fork_dist-d)<.82): continue
			if live_path:
				if d<t.fork_dist or d>t.fork_dist+3.5: continue
				var busy:=false
				for enemy in game.mobs.values():
					if t.point(i,d).distance_to(enemy.p)<.88:
						busy=true
						break
				if busy: continue
			var p:=board.point(t.point(i,d),.055)
			var v:=t.heading(i,d)*Vector2(1.,.81)
			var side:=v.orthogonal()
			var poly:=PackedVector2Array([p+(-v*.52-side*.62)*16.*hud_scale,p+v*6.*hud_scale,p+(-v*.52+side*.62)*16.*hud_scale])
			draw_polyline(poly,alpha(CHOC,.59),8.,true)
			draw_polyline(poly,alpha(MILK if fork else col.lightened(.42),.94),4.,true)

func gates():
	var t:=game.trail
	for i in t.entries.size():
		var p:=board.point(t.entries[i],1.64)
		p.y=maxf(T+103.,p.y-13.)
		p.x=clampf(p.x,L+25.,R-25.)
		var c:=Color(A.COLOURS[i])
		var prep:=game.phase==B.PREP
		var sz:=19. if prep else 14.
		if not prep and i<gate_counts.size():
			if gate_counts[i]>0:
				var part:=gate_counts[i]/float(maxi(1,gate_totals[i]))
				draw_arc(p,sz+5.,0.,TAU,28,INK,6.,true)
				draw_arc(p,sz+5.,-PI*.5,-PI*.5+part*TAU,28,c,3.,true)
			else: c=c.lerp(SMOKE,.73)
		circle(p,sz,c,INK,3.)
		digits(p,str(i+1),roundi(sz*1.4),INK,0)
		target("forecast:%d"%i,box(p+CY*12.,65,74))
		if prep:
			draw_colored_polygon(PackedVector2Array([p+Vector2(-7,16),p+Vector2(7,16),p+Vector2(0,24)]),c)

func bell_point() -> Vector2:
	return board.point(game.trail.fork_pos,.23)

func junction():
	var p:=bell_point()
	var on:=game.bell>=0
	var ready:=game.bell_free or game.phase==B.PREP
	var radius:=28. if ready or on else 17.
	var c:Color=BRANCH_COLORS[game.bell] if on else (GOLD if ready else SMOKE)
	circle(p+CY*3.,radius,INK,INK,3.)
	circle(p,radius,TEAL if ready or on else SLATE,c,3.)
	var ang:=.2*sin(now*3.) if ready and profile.options.motion else 0.
	draw_set_transform(p,ang)
	glyph(Vector2.ZERO,"bell",radius*.75)
	draw_set_transform(Vector2.ZERO)
	if ready: glint(p+Vector2(16,-17),5.+halo_pulse*6.)
	if on:
		var dur:=B.SWITCH_TIME*(2. if 13 in game.boons else 1.)
		if game.bell_time>0: draw_arc(p,radius+5.,-PI*.5,-PI*.5+TAU*game.bell_time/dur,44,c,4.,true)
		circle(p+Vector2(23,-21),13.,c,INK,2.5)
		digits(p+Vector2(23,-21),"AB"[game.bell],17,INK,0)
	target("bell",box(p,74,74))
	if tool=="bell":
		for i in 2:
			var q:=board.point(game.trail.point(i,game.trail.fork_dist+1.56))
			circle(q,22.,BRANCH_COLORS[i],INK,3.)
			digits(q,"AB"[i],28,INK,0)
			target("route:%d"%i,box(q,68,68))

func pads():
	var selected:=site>=0 and tool in ["build","tower"]
	var kind:=build_info
	if selected:
		var focus:=game.place(site)
		if game.towers.has(site):
			var t:Dictionary=game.towers[site]
			kind=t.kind
			area(focus,t.reach,Color(A.COLOR[t.kind]).lightened(.19))
		else:
			area(focus,game.range_of(kind) if kind>=0 else 3.44,Color(A.COLOR[kind]) if kind>=0 else PALE,.11)
		for i in game.towers:
			if game.place(i).distance_to(focus)<=A.LINK and i!=site and game.towers[i].kind!=kind:
				var a:=board.point(focus,.5)
				var b:=board.point(game.place(i),.5)
				draw_line(a,b,Color("134d6cb4"),7.,true)
				draw_line(a,b,SKY,3.,true)
				glint(a.lerp(b,fposmod(now,1.)),8.,MILK)
	for i in game.trail.sites.size():
		var p:=board.point(game.place(i),.18)
		if not game.towers.has(i):
			var r:float=19.*hud_scale
			var active:bool=selected and i==site
			if active:
				draw_arc(p,43.*hud_scale,0.,TAU,48,GOLD,4.,true)
				draw_circle(p,r+3.,INK)
			var tint:=GOLD if active else Color("fcf5cb")
			glyph(p,"plus",r*.94,Color("744421"))
			glyph(p-CY*2.,"plus",r*.77,tint)
		else:
			var t:Dictionary=game.towers[i]
			var show:=game.phase==B.PREP or selected
			if show:
				var col:=SKY if t.linked else GOLD
				var q:=p+Vector2(0,23)*hud_scale
				plate(box(q,(t.tier+1)*10.+3,16),Color("19112eda"),8)
				for j in t.tier:
					var loc:Vector2=q+CX*(j-(t.tier-1)*.5)*10.
					glint(loc,6.,col,0.)
			if t.stun>0:
				digits(p-CY*64.,str(ceili(t.stun)),23,SKY)
			if i==site and selected:
				draw_arc(p,46.*hud_scale,0.,TAU,45,PALE,3.,true)

func stations():
	for i in game.towers:
		var p:=board.point(game.place(i),.52)
		var here:bool=i==game.captain
		circle(p,33.+halo_pulse*3.,Color("132343a1"),GOLD if here else SKY,3.)
		glyph(p,"check" if here else "flag",22.,PALE if here else SKY)

func reticle():
	if not aiming: return
	var c:=Color(A.ELEMENT[aim]) if aim_valid else CORAL
	var p:=board.point(aim_world)
	area(aim_world,game.radius(aim),c,.209,4.)
	draw_arc(p,16.+halo_pulse*4.,0,TAU,31,MILK,3.,true)
	draw_circle(p,5.,c)
	for i in 4:
		var v:=Vector2.from_angle(i*PI*.5)
		draw_line(p+v*11.,p+v*33.,MILK,3.,true)
	if not aim_valid:
		text(p-CY*47.,"取消",21,MILK,5)
		return
	var count:=0
	var parry:=false
	for enemy in game.mobs.values():
		if enemy.p.distance_to(aim_world)>game.radius(aim): continue
		count+=1
		var q:=board.unit_point(enemy.id,1.87)
		var special:bool=enemy.boss and enemy.windup>0
		parry=parry or special
		glint(q,14. if special else 8.,INK)
		glint(q,11. if special else 6.,GOLD if special else c)
	var caption:="将打断首领" if parry else "范围内 %d 名敌人"%count
	if not parry and game.chain_available(aim,aim_world):
		caption="可连携  ·  "+A.CHAINS[aim][1]
		c=GOLD
	if aim==2 and count==0: caption="圈内没有目标"
	var label_p:=Vector2(clampf(p.x,L+99.,R-99.),maxf(T+104.,p.y-93.))
	if label_p.y>p.y-53.: label_p.y=p.y+82.
	plate(box(label_p,179.,38.),NIGHT,18,GOLD if parry else c,2)
	text(label_p,caption,19,PALE if parry else MILK,2)

func header():
	var top:=T+43.
	var stats:=Rect2(L+16,T+14,274,58)
	plate(shift(stats,4),Color("23152ada"),23)
	plate(stats,Color("15223bf2"),23,PALE,2)
	heart(Vector2(L+46,top),18.)
	digits(Vector2(L+94,top),str(game.health),32)
	if game.shield>0:
		circle(Vector2(L+134,top),14.,BLUE,SKY,2.)
		digits(Vector2(L+134,top),str(game.shield),18,MILK,2)
	draw_line(Vector2(L+151,top-16),Vector2(L+151,top+16),SLATE,2.)
	coin(Vector2(L+177,top),16.)
	digits(Vector2(L+240,top),str(game.coins),29,PALE,3,INK,79)
	var n:=game.wave+(1 if game.phase==B.PREP else 0)
	var wave:="第 %d / %d 波"%[n,game.total] if game.total>0 else "无尽  ·  第 %d 波"%n
	var boss:=game.lead_boss()
	var post:=mx
	var wide:=minf(424.,R-L-641.)
	var ribbon_box:=center(post,top,wide,60.)
	plate(shift(ribbon_box,4),INK,19)
	plate(ribbon_box,Color("13263eef"),19,PALE,2)
	target("forecast",ribbon_box.grow(6))
	var start:=ribbon_box.position.x+25.
	glyph(Vector2(start+4,top),"flag",17.,GOLD)
	text(Vector2(start+101.,top-2.),wave,23,MILK,3,INK,146.)
	draw_line(Vector2(start+186,top-16),Vector2(start+186,top+16),SLATE,2.)
	if game.phase==B.PREP:
		var ids:=forecast_kinds(forecast)
		var shown:=mini(3,ids.size())
		var from:=start+220.
		for i in shown:
			foe(Vector2(from+i*39.,top-2.),ids[i],21.)
		text(Vector2(ribbon_box.end.x-50.,top-2.),"预览",20,SKY,3)
	else:
		text(Vector2(start+275,top-1),"剩余  %d"%game.left(),22,PALE,3,INK,138.)
		glyph(Vector2(ribbon_box.end.x-27.,top),"book",15.,SKY)
	if not boss.is_empty():
		var c:=Vector2(mx,T+100)
		well(box(c,411,42),NIGHT,17)
		foe(c-CX*191.,boss.kind,28.)
		text(c-CX*112.,A.FOES[boss.kind],20,PALE,3,INK,105.)
		bar(box(c+CX*68.,216,22),boss.hp/boss.maxhp,CORAL)
		if boss.shield>0: bar(box(c+Vector2(68,12),216,10),minf(1.,boss.shield/boss.maxhp*4.35),AQUA)
		digits(c+CX*70.,str(ceili(100*boss.hp/boss.maxhp))+"%",18,MILK,3)
		if boss.windup>0:
			var tell:=c+CY*42.
			well(box(tell,356,42),Color("49152cf7"),16)
			text(tell-CX*48.,"定点施法打断"+boss.action+"！",22,PALE,3)
			bar(box(tell+CX*107.,102,19),boss.windup/B.BOSS_CHARGE,CORAL if boss.windup>.57 else GOLD)
		elif boss.vulnerable>0. and notice_time<=0.:
			text(c+CY*39.,"易伤   +%d%%     %.1f 秒"%[roundi((B.EXPOSE_DAMAGE-1.)*100.),boss.vulnerable],22,GOLD,5)
		elif boss.life<2.45 and tool=="" and notice_time<=0.:
			text(c+CY*39.,"蓄力时瞄准红圈施法，可打断并破盾",21,PALE,5)
	elif game.phase==B.LIVE and streak_count>=5 and streak_time>0. and pop=="":
		text(Vector2(R-148,T+106),"%d 连击"%streak_count,26,GOLD,5)
	round_button("pause",Vector2(R-47,top),"pause",29.,TEAL)
	button("speed",center(R-138,top-1.,91,54),str(speed)+"×",GOLD if speed>1 else TEAL,26)
	round_button("guide",Vector2(R-230,top),"book",28.,TEAL)

func forecast_kinds(groups:Array) -> Array:
	var ids:=[]
	for group in groups:
		for key in group:
			if key not in ids:
				if A.is_boss(key): ids.push_front(key)
				else: ids.append(key)
	return ids

func _cooldown(p:Vector2,r:float,time:float,full:float):
	if time<=0.: return
	draw_circle(p,r,Color("0e0d23a4"))
	draw_arc(p,r-3.,-PI*.5,-PI*.5+TAU*(1.-time/full),46,SKY,5.,true)
	digits(p,str(ceili(time)),31,MILK,5)

func action_bar():
	var by:=D-72.
	var prep:=game.phase==B.PREP
	var bounds:=minf(R-L-33.,1336.)
	var left:=mx-bounds*.5
	var right:=mx+bounds*.5
	var y:=by-4.
	var pos_captain:=Vector2(left+61.,by-4.)
	var card:=center(left+154.,by,293.,105.)
	panel(card,TEAL,24,Color("dab36c"))
	badge(pos_captain,-1,49.,game.move_cd>0.)
	target("move",Rect2(card.position,Vector2(113.,112.)))
	_cooldown(pos_captain,48.,game.move_cd,6. if 14 in game.boons else 12.)
	text(pos_captain+CY*42.,"换防",18,PALE,5)
	var x:=left+199.
	drop(Vector2(x-54.,by-21.),13.)
	digits(Vector2(x+12.,by-22.),"%d / 100"%int(game.mana),25,Color("98f3ff"),3)
	bar(center(x,by+15.,148.,22.),game.mana/100.,AQUA)
	var u:=left+300.
	var v:=right-254.
	var interval:=minf(126.,(v-u-101.)/4.)
	var start:=(u+v)*.5-interval*1.5-45.
	if R-L<1130: start-=14.
	for i in 4:
		var p:=Vector2(start+i*interval,y-6.)
		var id:int=game.hand[i]
		var rad:=minf(44.,interval*.448)
		var key:="spell:%d"%id
		if down(key): p+=CY*4.
		var price:=game.mana_cost(id)
		var ready:=game.ready_spell(id)
		badge(p,id+6,rad,not ready and not prep)
		if ready and game.mana>=96.:
			draw_arc(p,rad+4.,now+i,now+i+1.43,15,alpha(SKY,.84),3.,true)
		_cooldown(p,rad,game.cd[id],game.cooldown(id))
		if ready and game.chain_available(id):
			var title:=p-CY*(rad-2.)
			draw_arc(p,rad+4.,0.,TAU,36,GOLD,3.,true)
			plate(box(title,62.,28.),Color("66223c"),13,GOLD,2)
			text(title,A.CHAINS[id][1],18,PALE,2)
		var cost:=p+Vector2(26,33)
		plate(box(cost,57.,29.),NIGHT,14,SLATE,2)
		drop(cost-CX*15.,9.7)
		digits(cost+CX*7.,str(price),21,SKY if game.mana>=price else CORAL,2)
		text(p+CY*58.,A.SPELL[id],18,CREAM,5,INK,interval-2.)
		target(key,box(p+CY*8.,interval-4,122.))
	var button_x:=v-44.
	if prep: round_button("equip",Vector2(button_x,by-3.),"swap",29.,TEAL)
	else:
		var count:=game.boons.size()
		round_button("boons",Vector2(button_x,by-3.),"cup",28.,VIOLET)
		digits(Vector2(button_x+23.,by+17.),str(count),20,PALE,4)
	var start_box:=center(right-121.,by-1.,226.,88.)
	if prep:
		if next_timer>0.:
			button("autooff",start_box,"取消  %d"%ceili(next_timer),AQUA,27,"pause")
		else:
			button("wave",start_box,"开战" if game.wave==0 or game.final_drill else "下一波",GOLD,31,"play",not game.towers.is_empty())
	elif game.can_rush():
		button("wave",start_box,"抢开  +%d"%game.rush_gold(),GOLD,26,"play")
	else:
		button("forecast",start_box,"敌情",LAGOON,25,"book")

func build_tray():
	var w:=minf(R-L-36.,1310.)
	var by:=D-80.
	var tray:=center(mx,by,w,133.)
	panel(tray,NIGHT,22,PALE)
	var stride:=(w-118.)/6.
	var selected:=build_info
	var label:="选择防御塔    ·    按住查看射程与特性"
	if selected>=0:
		label=A.TOWER_HINTS[selected]+"  射程 %.1f"%game.range_of(selected)
	var cap:=center(mx,by-93.,minf(780.,measure(label,21)+62.),45.)
	plate(cap,TEAL,20,PALE,2)
	text(cap.get_center(),label,21,CREAM,2,INK,cap.size.x-14)
	for i in 6:
		var key:="build:%d"%i
		var can:bool=game.coins>=A.COST[i]
		var p:=Vector2(tray.position.x+18.+stride*(i+.5),by)
		var pick:bool=selected==i
		var r:=box(p,stride-9.,104.)
		var color:=Color(A.COLOR[i])
		plate(shift(r,3),INK,18)
		plate(r,SLATE if can else Color("292f47"),18,color if can else SMOKE,3 if pick else 1)
		if pick: plate(r,alpha(color,.3),18,color,3)
		badge(p-CX*stride*.235-CY*12.,i,minf(34.,stride*.207),not can)
		var q:=p+CX*stride*.194
		text(q-CY*23.,A.TOWERS[i],21,CREAM,3,INK,stride*.52)
		coin(q+Vector2(-24,7),10.7)
		digits(q+Vector2(10,6),str(A.COST[i]),23,PALE if can else CORAL,3)
		text(p+CY*33.,A.ROLES[i],17,color.lightened(.18) if can else SMOKE,1)
		target(key,r.grow(3))
	round_button("cancel",Vector2(tray.end.x-52.,by),"close",29.,CORAL)

func tower_tray():
	if not game.towers.has(site): return
	var t:Dictionary=game.towers[site]
	var w:=minf(R-L-34.,1265.)
	var by:=D-80.
	var tray:=center(mx,by,w,135.)
	var start:=tray.position.x
	var end:=tray.end.x
	panel(tray,NIGHT,22,PALE)
	badge(Vector2(start+60,by),t.kind,42.)
	var tower_name:String=A.TOWERS[t.kind] if t.tier<3 else A.BRANCH[t.kind][t.branch]+" · "+A.TOWERS[t.kind]
	left_text(start+116,by-31,tower_name,23,GOLD,210.)
	var grade:="  +%d"%t.forge if t.forge>0 else ""
	left_text(start+116,by,"等级 %d%s    击退 %d"%[t.tier,grade,t.tally],19,CREAM,214.)
	left_text(start+116,by+31,"共鸣 +%d%%"%game.resonance() if t.linked else "邻近异塔可共鸣",18,SKY,210.)
	var pay:=game.price(t)
	var afford:=game.coins>=pay
	var x:=start+335.
	var right:=end-415.
	var width:=right-x
	if t.tier==2:
		for j in 2:
			var q:=Vector2(x+(j+.5)*width*.5,by-4)
			var key:="branch:%d"%j
			var rect:=box(q,width*.5-8.,88.)
			button(key,rect,"",TEAL if j==0 else SLATE,21,"",afford)
			text(q+Vector2(-33,-17),A.BRANCH[t.kind][j],23,GOLD,3)
			coin(q+Vector2(18,-16),11.)
			digits(q+Vector2(54,-17),str(pay),23,PALE if afford else CORAL,3)
			text(q+CY*17.,A.TRAITS[t.kind][j],18,CREAM,2,INK,rect.size.x-14.)
	elif t.tier<2 or (game.mode==B.ENDLESS and t.forge<5):
		var label:="升级  %d"%pay if t.tier<2 else "精炼  %d"%pay
		var desc:="伤害 +76%   ·   射程 +0.2   ·   射速 +8%" if t.tier<2 else "单塔基础伤害 +18%   ·   上限 5 次"
		button("upgrade",center(x+width*.5,by-20.,minf(281.,width-7.),59.),label,GOLD,25,"plus",afford)
		text(Vector2(x+width*.5,by+33.),desc,18,PALE,0,INK,width-6.)
	else:
		text(Vector2(x+width*.5,by-19.),"已满级   ·   "+str(A.BRANCH[t.kind][t.branch]),24,GOLD,2,INK,width-6.)
		text(Vector2(x+width*.5,by+20.),A.TRAITS[t.kind][t.branch],21,CREAM,2,INK,width-6.)
	button("focus",center(end-330.,by-1.,154.,75.),A.FOCUS[t.focus],LAGOON,22,"swap")
	button("sell",center(end-174.,by-1.,137.,75.),"卖 %d"%t.refund,CORAL,22)
	round_button("cancel",Vector2(end-53.,by),"close",29.,TEAL)
	var caption:="每击 %.1f   ·   间隔 %.2f 秒   ·   射程 %.1f   ·   点右侧切换目标"%[t.power,t.delay,t.reach]
	plate(center(mx,by-92.,676,43),NIGHT,19,PALE,2)
	text(Vector2(mx,by-93.),caption,20,CREAM,0,INK,650.)

func bell_tray():
	var by:=D-79.
	var tray:=center(mx,by,975.,128.)
	panel(tray,NIGHT,23,PALE)
	var seconds:=12 if 13 in game.boons else 6
	text(Vector2(mx-265,by-22),"风铃引路  ·  持续 %d 秒"%seconds,24,GOLD)
	var note:="只影响一号门普通地面敌人，每波一次"
	if game.bell>=0 and game.phase==B.PREP: note="已预设 %s 线，再选一次取消"%"AB"[game.bell]
	text(Vector2(mx-265,by+18),note,19,CREAM)
	for i in 2:
		var p:=Vector2(mx+44.+i*211.,by-3.)
		var title:="%s 线   %.1f"%["AB"[i],game.trail.lengths[i]]
		button("route:%d"%i,box(p,197.,69.),title,BRANCH_COLORS[i],24,"check" if game.bell==i else "flag")
	round_button("cancel",Vector2(mx+424.,by),"close",29.,CORAL)

func task_tray():
	var q:=Vector2(mx,D-76.)
	var r:=box(q,765.,110.)
	panel(r,NIGHT,24,PALE)
	var move:=tool=="move"
	badge(q-CX*318.,-1 if move else aim+6,41.)
	var label:String="队长换防" if move else A.SPELL[aim]
	var hint:="点一座塔，栗栗将赶去支援并解除冰封" if move else "点战场施放，或拖动选区后松手"
	if not move and game.chain_available(aim):
		label+="  ·  "+A.CHAINS[aim][1]
		hint=A.CHAINS[aim][2]
	text(q+Vector2(-78,-19),label,25,GOLD)
	text(q+Vector2(-78,19),hint,19,CREAM,0,INK,422.)
	var cancel:=center(mx+268.,q.y-3.,176.,70.)
	button("cancel",cancel,"取消",CORAL,24,"close")

func tutorial():
	if level!=0 or mode!=B.STORY or profile.story[0]>0: return
	var label:=""
	var focus:=Vector2.ZERO
	if game.phase==B.PREP and game.wave==0:
		if game.towers.is_empty():
			label="点亮起的空地，在交汇处建第一座塔"
			focus=board.point(game.place(0),.16)
		elif game.towers.size()==1 and game.coins>=85:
			label="在附近建另一种塔，触发共鸣增伤"
			var closest:=-1
			var d:=INF
			for i in game.trail.sites.size():
				if i in game.towers: continue
				var dist:=game.place(i).distance_to(game.place(game.towers.keys()[0]))
				if dist<d:
					d=dist
					closest=i
			if closest>=0: focus=board.point(game.place(closest),.16)
		elif game.captain<0:
			label="点左下角换防，再点一座塔派栗栗支援"
			focus=rect_for("move").get_center()
		elif game.bell<0:
			label="点风铃选择岔路，或直接开战"
			focus=bell_point()
		else: label="准备完毕，点右下角开战"
	elif game.phase==B.LIVE and game.wave==1 and game.casts==0 and game.clock>3. and game.clock<13.:
		label="拖动火球瞄准敌群，松手施放"
	elif game.phase==B.PREP and game.wave==1: label="点已有的塔来升级，点双箭头更换术法"
	if not label.is_empty():
		var p:=Vector2(mx,T+108.)
		plate(box(p,measure(label,22)+60.,46.),Color("13243ef0"),21,GOLD,2)
		text(p,label,22,PALE,3)
	if focus!=Vector2.ZERO:
		draw_arc(focus,46.+6.*halo_pulse,0,TAU,47,CREAM,4.,true)
		var q:=focus-CY*(65.+9.*halo_pulse)
		stroke(q,[Vector2(-.59,-.5),Vector2(0,.04),Vector2(.59,-.5)],28.,INK,.48)
		stroke(q,[Vector2(-.59,-.5),Vector2(0,.04),Vector2(.59,-.5)],28.,GOLD,.28)
