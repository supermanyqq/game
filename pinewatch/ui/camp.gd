extends "res://ui/hud.gd"
const Showcase=preload("res://ui/showcase.gd")
var showcase:Showcase
var variant_index:=0

func refresh_model():
	variant_index=0
	if guide_tab>=2:
		if showcase:
			showcase.queue_free()
			showcase=null
		return
	if not showcase:
		showcase=Showcase.new()
		add_child(showcase)
	showcase.display(guide_tab,guide_id,variant_index,profile.options.detail)

func guide_model(p:Vector2,w:float):
	if not showcase: return
	var enemy:=guide_tab==0
	var hue:=Color(A.INK[guide_id] if enemy else A.COLOR[guide_id])
	circle(p,72.,hue.darkened(.55),hue.lightened(.13),2.)
	draw_arc(p,62.,0.,TAU,48,alpha(MILK,.21),2.,true)
	var texture:=box(p,178.,178.)
	draw_texture_rect(showcase.get_texture(),texture,false)
	target("inspect",box(p,176.,153.))
	var side:=w*.348
	if enemy:
		var action:=A.move_name(guide_id,showcase.attacks)
		if showcase.charge>0.: action=showcase.performing
		if action=="": action="动作"
		var a:=p-CX*side
		var b:=p+CX*side
		button("turn",box(a-CY*4.,86.,52.),"转身",LAGOON,19)
		text(a+CY*41.,"可拖动",16,FONT_SOFT,0)
		button("demo",box(b-CY*4.,86.,52.),action,GOLD,19)
		if showcase.charge>0.:
			var span:=B.BOSS_CHARGE if A.is_boss(guide_id) else B.FOE_CHARGE
			bar(box(b+CY*40.,82.,16.),showcase.charge/span,CORAL)
		else: text(b+CY*41.,"看动作",16,FONT_SOFT,0)
	else:
		var options:=["一级","二级",A.BRANCH[guide_id][0],A.BRANCH[guide_id][1]]
		for i in 4:
			var at:=p+Vector2(-side if i<2 else side,-33. if i%2==0 else 31.)
			button("variant:%d"%i,box(at,86.,49.),options[i],GOLD if variant_index==i else LAGOON,18)

func equipment():
	var w:=minf(R-L-48.,1040.)
	var r:=modal_start("术法书",w,582.)
	var top:=r.position.y
	var base:=r.position.x
	var x:=base+w*.34
	var info:=base+w*.813
	var region:=w*.613
	var note:="点选一个槽位，再从下方挑选术法"
	if scene=="battle": note="备战时可更换术法，冷却保留"
	text(Vector2(x,top+67),note,20,PALE)
	for i in 4:
		var p:=Vector2(x+(i-1.5)*region*.226,top+146.)
		target("slot:%d"%i,box(p,120.,113.))
		if chosen==i:
			circle(p,56.,Color("ffae4841"),GOLD,3.)
			glint(p+Vector2(34,-40),11.,MILK,now)
		badge(p,loadout[i]+6,45.)
		circle(p+Vector2(-35,-32),14.,TEAL if i!=chosen else HONEY,COCOA,2.)
		digits(p+Vector2(-35,-32),str(i+1),18)
	draw_line(Vector2(x-region*.5,top+214.),Vector2(x+region*.5,top+214.),SLATE,2.,true)
	for i in 10:
		var p:=Vector2(x+(i%5-2)*region*.2,top+284.+i/5*131.)
		var selected:=loadout.find(i)
		var focused:=i==spell_view
		if focused: plate(box(p+CY*12.,region*.19,133.),SLATE,18,SKY,2)
		badge(p-CY*4.,6+i,42.)
		target("learn:%d"%i,box(p+CY*10.,region*.197,129.))
		if selected!=-1:
			circle(p+Vector2(31,-30),15.,MINT,INK,2.)
			digits(p+Vector2(31,-30),str(selected+1),19)
		text(p+CY*54.,A.SPELL[i],20,GOLD if focused else MILK)
	for i in A.DECKS.size():
		var p:=Vector2(x+(i-2.5)*region/6.,top+529.)
		var active:bool=A.DECKS[i][1]==loadout
		button("deck:%d"%i,box(p,region/6.-5.,48.),A.DECKS[i][0],TEAL if active else SLATE,17)
	var id:=spell_view
	var pane:=center(info,top+294.,w*.305,484.)
	well(pane)
	badge(Vector2(info,top+113.),id+6,46.)
	text(Vector2(info,top+178.),A.SPELL[id],27,GOLD)
	var cost:=game.mana_cost(id) if game else A.spell_price(id,level,mode if "mission" in stack else 0)
	var recharge:=game.cooldown(id) if game else A.spell_time(id,level,mode if "mission" in stack else 0)
	text(Vector2(info,top+219.),"法力 %d   ·   冷却 %.1f 秒"%[cost,recharge],19,SKY,0,INK,pane.size.x-15.)
	paragraph(center(info,top+287.,w*.268,100.),A.MAGIC_HINTS[id],20,CREAM)
	var finish:int=A.FINISH[id]
	var pair:Array=A.CHAINS[finish]
	var paired:bool=finish in loadout and pair[0] in loadout
	var box_w:=pane.size.x-22.
	var tint:=LIME if paired else PALE
	plate(center(info,top+387.,box_w,94.),TEAL if paired else SLATE,15,tint,1)
	text(Vector2(info,top+357.),("已配齐  ·  " if paired else "连携  ·  ")+pair[1],18,tint,2)
	text(Vector2(info,top+386.),A.chain_order(id),18,MILK,2)
	text(Vector2(info,top+415.),pair[2],17,CREAM,0,INK,box_w-12.)
	button("apply",center(info,top+477.,w*.24,64.),"装配完成",GOLD,25,"check")

func talents():
	var w:=minf(R-L-58.,982.)
	var r:=modal_start("星光天赋",w,504.)
	var y:=r.position.y
	var space:=(w-66.)*.25
	var msg:="可用星星  %d     ·     战役星星  %d / 48"%[profile.points(),profile.stars()]
	text(Vector2(mx,y+73),msg,23,PALE)
	for i in 4:
		var x:=mx+space*(i-1.5)
		var n:int=profile.talents[i]
		well(center(x,y+260.,space-14.,304.))
		badge(Vector2(x,y+176.),[5,0,9,14][i],46.)
		text(Vector2(x,y+250.),A.TALENT[i],25,MILK)
		for j in 4:
			var q:=Vector2(x+(j-1.5)*31.,y+286.)
			plate(box(q,24.,12.),GOLD if j<n else SLATE,6)
		text(Vector2(x,y+319.),A.GROWTH[i]+" / 级",18,SKY,0,INK,space-26.)
		if n<4:
			var fee:int=A.FEES[n]
			button("talent:%d"%i,center(x,y+365.,space-61.,52.),"投入 %d 星"%fee,TEAL,20,"",profile.points()>=fee)
		else: text(Vector2(x,y+365.),"已满级",21,GOLD)
	text(Vector2(mx-135.,y+452.),"天赋从新一局生效。重置会退回全部星星。",19,FONT_SOFT)
	button("refund",center(mx+286.,y+448.,207.,52.),"免费重置",VIOLET,21,"retry")

func wardrobe_screen():
	var w:=minf(R-L-58.,934.)
	var r:=modal_start("队长栗栗",w,530.)
	var t:=r.position.y
	var x:=mx-213.
	var p:=Vector2(x,t+230.)
	circle(p,149.,Color(A.OUTFIT_COLOR[wardrobe]).darkened(.46),PALE,4.)
	for i in 11:
		var a:=i*TAU/11.+now*.12
		glint(p+Vector2.from_angle(a)*119.,maxf(1.,6.+sin(now+i*4.)*5.),PALE,a)
	if showcase:
		draw_texture_rect(showcase.get_texture(),box(p-CY*8.,321.,321.),false)
	text(Vector2(x,t+419.),A.OUTFIT[wardrobe],28,GOLD)
	var unlocked:=profile.dressed(wardrobe)
	var info:="点左下角换防，跳向友塔并击退附近敌人。"
	if not unlocked: info="通过第 %d 关解锁装扮"%int(wardrobe*4)
	text(Vector2(x,t+469.),info,18,FONT_SOFT,0,INK,405.)
	var y:=mx+188.
	for i in 5:
		var q:=Vector2(y,t+93.+i*70.)
		var key:="costume:%d"%i
		var on:=i==wardrobe
		plate(box(q,381.,58.),SLATE if on else TRACK,17,GOLD if on else SLATE,2)
		target(key,box(q,381.,66.))
		circle(q-145.*CX,15.,Color(A.OUTFIT_COLOR[i]),PALE,2.)
		text(q,A.OUTFIT[i],22,CREAM)
		if not profile.dressed(i): glyph(q+CX*148.,"lock",16.,SMOKE)
		elif i==profile.dress: glyph(q+CX*148.,"check",18.,LIME)
	button("wear",center(y,t+457.,324.,64.),"已穿戴" if wardrobe==profile.dress else "穿戴",GOLD,23,"",unlocked and profile.dress!=wardrobe)

func achievements():
	var w:=minf(R-L-62.,1070.)
	var r:=modal_start("守卫勋章   %d / 12"%profile.medals.size(),w,552.)
	var space:=(w-60.)/3.
	var t:=r.position.y+109.
	for i in 12:
		var p:=Vector2(mx+space*(i%3-1),t+119.*(i/3))
		var on:=i in profile.medals
		plate(box(p,space-10.,103.),TEAL if on else TRACK,17,GOLD if on else SLATE,2)
		var q:=p-CX*(space*.5-49.)
		circle(q,28.,VIOLET if on else SLATE,GOLD if on else SMOKE,2.8)
		if on: star(q,19.)
		else: glyph(q,"lock",15.,SMOKE)
		text(p+Vector2(31,-18),A.MEDALS[i][0],23,GOLD if on else CREAM,0,INK,space-98.)
		text(p+Vector2(31,18),A.MEDALS[i][1],17,CREAM if on else FONT_SOFT,0,INK,space-101.)

const LESSONS=[
	["布置防线","在带加号的台座上建塔。长按建塔选项查看射程。不同的塔相邻可共鸣，双方伤害提高 15%。三级塔可选择永久分支。"],
	["引导岔路","点道路上的风铃，选 A 或 B。每波一次，持续 6 秒。只影响从一号门出发、还未过岔路的普通地面怪，飞行怪和首领不受影响。"],
	["队长换防","点换防后选择一座已建的塔，栗栗会在附近射击。战斗中换防还会解除该塔的冰封，击退周围普通敌人，冷却 12 秒。"],
	["施法与破招","点选术法再点地面，或拖到目标处松手。瞄准时战斗放慢。首领蓄力出现红圈时，对准它释放范围术法能破盾、打断并使它易伤。"],
	["波次与祝福","点入口查看待发数与下一波。敌军出完可抢开换金币、缩短冷却。第 2 波起每三波可选祝福，选前不能抢开。"],
	["计分与存档","满血得三星，剩余至少半血得两星。仅战役星星可投入天赋。每波前保存，返回地图后可继续。演练不写入战役进度。"]]

func guide_screen():
	var w:=minf(R-L-52.,1084.)
	var r:=modal_start("守卫手册",w,582.)
	var y:=r.position.y
	for i in 4:
		button("tab:%d"%i,center(mx+(i-1.5)*189.,y+82.,174.,53.),["怪物","防御塔","术法","玩法"][i],GOLD if guide_tab==i else SLATE,22)
	var x:=r.position.x+w*.303
	var info:=r.position.x+w*.776
	var body:=center(info,y+334.,w*.377,401.)
	well(body)
	var count:int=[12,6,10,6][guide_tab]
	var cols:int=[4,3,5,2][guide_tab]
	var gap:=w*.508/cols
	var row:=minf(169.,337./(count/cols))
	for i in count:
		var id:=i+guide_page*12
		var p:=Vector2(x+gap*(i%cols-(cols-1)*.5),y+144.+row*(i/cols+.5))
		var key:="info:%d"%id
		var box_size:=box(p,gap-6.,row-8.)
		target(key,box(p,gap,row))
		if guide_id==id: plate(box_size,TEAL,15,GOLD,2)
		match guide_tab:
			0:
				foe(p-CY*12.,id,32.)
				text(p+CY*32.,A.FOES[id],18,CREAM,0,INK,gap-8.)
			1,2:
				badge(p-CY*15.,id if guide_tab==1 else id+6,minf(gap*.38,52.))
				text(p+CY*52.,A.TOWERS[id] if guide_tab==1 else A.SPELL[id],19,CREAM,0,INK,gap-8.)
			3: button(key,box(p,gap-12.,73.),LESSONS[id][0],LAGOON if guide_id==id else SLATE,22)
	var k:=guide_id
	var label:String
	var flavor:String
	var detail:String
	var note:String
	match guide_tab:
		0:
			label=A.FOES[k]
			var group:="首领" if A.is_boss(k) else ("飞行" if k in A.FLIERS else ("支援" if k in A.SUPPORTS else "地面"))
			flavor="%s  ·  基础生命 %d  ·  移速 %.2f"%[group,A.STATS[k][0],A.STATS[k][1]]
			detail=A.FOE_HINTS[k]
			note="首领突破，灯塔直接失守" if A.is_boss(k) else "漏过一只扣 %d 点生命"%A.STATS[k][3]
			guide_model(Vector2(info,y+215.),body.size.x)
			for j in 2: button("page:%d"%j,center(x+(j-.5)*184,y+516.,167.,46.),"%02d  -  %02d"%[j*12+1,(j+1)*12],TEAL if guide_page==j else SLATE,19)
		1:
			var tier:=mini(variant_index+1,3)
			var path:=maxi(-1,variant_index-2)
			var cost:int=A.COST[k]
			for i in tier-1: cost+=A.PRICE[k][i]
			label=A.TOWERS[k]
			if path>=0: label+="  ·  "+A.BRANCH[k][path]
			flavor="总价 %d   ·   射程 %.2f   ·   %.2f 秒"%[cost,A.base_range(k,tier,path),A.base_interval(k,tier)]
			detail=A.TOWER_HINTS[k] if path<0 else A.BRANCH_INFO[k][path]
			note="三级分支   ·   %s 或 %s"%A.BRANCH[k] if path<0 else A.TRAITS[k][path]
			guide_model(Vector2(info,y+215.),body.size.x)
		2:
			label=A.SPELL[k]
			flavor="法力 %d   ·   冷却 %d 秒"%[A.COST_MP[k],A.CD[k]]
			detail=A.MAGIC_HINTS[k]
			note="全场生效" if k in [5,7] else "范围 %.1f   ·   可打断首领"%A.RADIUS[k]
			badge(Vector2(info,y+225.),k+6,61.)
		3:
			label=LESSONS[k][0]
			detail=LESSONS[k][1]
			badge(Vector2(info,y+218.),-1,56.)
	text(Vector2(info,y+313.),label,26,GOLD)
	if guide_tab==2:
		var pair:Array=A.CHAINS[A.FINISH[k]]
		text(Vector2(info,y+352.),flavor+"  ·  "+note,18,SKY,0,INK,body.size.x-24.)
		paragraph(center(info,y+409.,body.size.x-42.,88.),detail,19,CREAM)
		text(Vector2(info,y+473.),pair[1]+"   ·   "+A.chain_order(k),19,GOLD,2,INK,body.size.x-22.)
		text(Vector2(info,y+505.),pair[2],18,PALE,0,INK,body.size.x-22.)
	else:
		text(Vector2(info,y+355.),flavor,19,SKY,0,INK,body.size.x-12.)
		paragraph(center(info,y+431.,body.size.x-42.,104.),detail,20,CREAM)
		text(Vector2(info,y+501.),note,18,PALE,0,INK,body.size.x-22.)
