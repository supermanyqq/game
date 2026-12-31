extends "res://ui/camp.gd"

const SETTINGS=[
	["music","背景音乐"],["effects","战斗音效"],["vibrate","触感反馈"],["detail","精细画面"],
	["motion","环境动效"],["auto","自动开波"],["tips","首关引导"]]
const LICENSES=["Godot","GodotThirdParty","Fredoka","WoodlandSC"]
var licence:=0
var licence_page:=0
var licence_pages:=[]
var result_delay:=0.
var forecast_detail:=-1
var intel_wave:=-1
var intel_groups:=[]
var gate_times:=[]
var last_arrival:=0.

func settings_screen():
	var r:=modal_start("设置",803.,534.)
	var top:=r.position.y
	for i in SETTINGS.size():
		var p:=Vector2(mx+(i%2-.5)*357,top+102.+i/2*84.)
		var key:String=SETTINGS[i][0]
		var on:bool=profile.options[key]
		var rect:=box(p,331.,67.)
		well(rect)
		target("opt:"+key,rect.grow(5))
		text(p-CX*57.,SETTINGS[i][1],23,CREAM)
		plate(box(p+CX*94.,94.,40.),MINT if on else SLATE,20,INK,2)
		circle(p+CX*(116. if on else 72.),17.,MILK if on else SMOKE,INK,2.)
		text(p+CX*(78. if on else 110.),"开" if on else "关",17,MILK,2)
	button("licenses",center(mx+178.,top+352.,326.,61.),"开源许可",SLATE,21,"book")
	text(Vector2(mx,top+425.),"关闭精细画面可减少阴影与特效，帧率上限降至 30。",19,FONT_SOFT)
	button("back",center(mx,top+478.,265.,56.),"完成",GOLD,23,"check")

func load_licence(index:int):
	licence=index
	licence_page=0
	licence_pages.clear()
	var raw:=FileAccess.get_file_as_string("res://legal/"+LICENSES[index]+".txt")
	var lines:=[]
	for line in raw.split("\n"):
		while line.length()>86:
			var cut:=line.rfind(" ",85)
			if cut<2: cut=86
			lines.append(line.left(cut))
			line=line.substr(cut).strip_edges()
		lines.append(line)
	for i in range(0,lines.size(),15): licence_pages.append(lines.slice(i,i+15))

func licences_screen():
	var r:=modal_start("开源许可",1016.,576.)
	var t:=r.position.y
	for j in LICENSES.size():
		button("license:%d"%j,center(mx+(j-1.5)*229.,t+73.,214.,44.),["Godot","Third Party","Fredoka","Woodland SC"][j],TEAL if licence==j else SLATE,19)
	well(center(mx,t+306.,960.,373.))
	if licence_pages.is_empty(): return
	for i in licence_pages[licence_page].size():
		left_text(mx-455.,t+141.+i*23.4,licence_pages[licence_page][i],17,CREAM,911.)
	round_button("lic_prev",Vector2(mx-155,t+529),"left",24.)
	round_button("lic_next",Vector2(mx+155,t+529),"right",24.)
	digits(Vector2(mx,t+528.),"%d / %d"%[licence_page+1,licence_pages.size()],22)

func pause_screen():
	var r:=modal_start("暂停守卫",737.,506.)
	var t:=r.position.y
	text(Vector2(mx,t+81.),"%s   ·   %s   ·   %s"%[A.name_at(level),A.MODE[mode],A.PACTS[pact]],24,GOLD)
	var info:="返回地图会保留最近一次备战，继续时从该波开始。"
	if game.mode==B.PRACTICE: info="演练进度不会保存，原战役不受影响。"
	text(Vector2(mx,t+126.),info,20,FONT_SOFT,0,INK,684.)
	var y:=t+204.
	for i in 4:
		var key:String=["forecast","boons","settings","guide"][i]
		button(key,center(mx+(i%2-.5)*309.,y+i/2*78.,287.,59.),["来袭预览","本局祝福","设置","手册"][i],SLATE,23,["flag","cup","gear","book"][i])
	button("restart",center(mx-154.,t+358.,287.,58.),"重新挑战",VIOLET,23,"retry")
	button("leave",center(mx+154.,t+358.,287.,58.),"返回地图",LAGOON,23,"back")
	button("back",center(mx,t+438.,477.,68.),"继续守卫",GOLD,28,"play")

func confirm_screen():
	var title:=""
	var note:=""
	var label:=""
	match pop:
		"confirm_restart":
			title="重新挑战"
			note="会从第一波重新开始，当前这局的进度会被替换。"
			if game.final_drill: note="重新载入末波和预设防线，本次演练的布置会被替换。"
			label="重新开始"
		"confirm_sell":
			var t:Dictionary=game.towers[site]
			title="出售"+A.TOWERS[t.kind]
			note="返还 %d 金币。备战时的投入全额退回，战斗中的投入返还 72%%。"%t.refund
			label="出售"
		"confirm_quit":
			title="暂别群岛"
			note="退出游戏并保留本机存档。"
			label="退出游戏"
		"confirm_leave":
			title="离开演练"
			note="当前的演练进度会丢失。"
			label="返回地图"
		"confirm_start":
			var s:=profile.checkpoint
			title="替换守卫进度"
			note="开始本关会替换「%s」第 %d 波的备战进度。已获得的星星和天赋都会保留。"%[A.NAMES[s.level],s.wave+1]
			label="开始新局"
		"confirm_refund":
			title="重置天赋"
			note="全部天赋等级归零，返还所有投入的星星。已开始的对局保持原有天赋。"
			label="免费重置"
	var r:=modal_start(title,691.,303.,false)
	paragraph(center(mx,r.position.y+127.,566.,114.),note,22,CREAM)
	button("back",center(mx-143.,r.end.y-66.,253.,67.),"取消",TEAL,24)
	button("yes",center(mx+143.,r.end.y-66.,253.,67.),label,GOLD,24)

func wave_forecast():
	var w:=minf(1078.,R-L-63.)
	var r:=modal_start("第 %d 波   ·   %s"%[intel_wave,Waves.RHYTHM[Waves.cycle(level,intel_wave)]],w,564.)
	var top:=r.position.y
	var x:=r.position.x+32.
	var ahead:=intel_wave>forecast_wave
	var active:=game.phase==B.LIVE and not ahead
	var ww:=w*.645
	var tip:="本波完整编队" if active else "来袭编队"
	text(Vector2(x+ww*.5,top+70.),tip+"   ·   金星标出精英，点头像查看克制方法",20,FONT_SOFT)
	if ahead or game.total==0 or forecast_wave<game.total:
		button("flipwave",center(r.end.x-w*.166,top+73.,w*.204,48.),"返回本波" if ahead else "预览下一波",LAGOON,20,"swap")
	else:
		text(Vector2(r.end.x-w*.166,top+72.),"最后一波",21,GOLD)
	var height:=minf(104.,409./intel_groups.size())
	var sy:=top+305.-height*intel_groups.size()*.5+height*.5
	for i in intel_groups.size():
		var y:=sy+height*i
		var tint:=Color(A.COLOURS[i])
		var group:Dictionary=intel_groups[i]
		var rect:=Rect2(x,y-height*.46,ww,height*.91)
		plate(rect,TRACK,17,tint if forecast_pick==i else SLATE,2)
		var portal:=Vector2(x+42.,y-13.)
		circle(portal,20.,tint,INK,2.)
		digits(portal,str(i+1),27,INK,0)
		var amount:=0
		for enemy_count in group.values(): amount+=enemy_count[0]
		var note:="待发 %d"%gate_counts[i] if active else "共 %d"%amount
		text(portal+CY*37.,note,17,tint,1,INK,78.)
		arrival_line(i,Vector2(x+ww-107.,y),tint,active)
		var gap:=minf(90.,(ww-290.)/group.size())
		var j:=0
		for id in group:
			var q:=Vector2(x+76.+gap*(j+.5),y)
			var count:Array=group[id]
			var rad:=minf(30.,gap*.42)
			foe(q-CY*9.,id,rad)
			target("intel:%d"%id,box(q,gap-2.,height*.84))
			if forecast_detail==id: draw_arc(q-CY*9.,rad+1.,0.,TAU,36,GOLD,3.,true)
			digits(q+CY*28.,"x%d"%count[0],20)
			if count[1]>0:
				star(q+Vector2(20,-30),10.)
				digits(q+Vector2(29,-20),str(count[1]),16)
			j+=1
	var p:=Vector2(r.end.x-w*.166,top+224.)
	var k:=forecast_detail
	if k>=0:
		foe(p,k,76.)
		text(p+CY*106.,A.FOES[k],25,GOLD)
		paragraph(box(p+CY*182.,w*.239,100.),A.FOE_HINTS[k],20)
	button("back",center(p.x,top+497.,w*.249,57.),"了解",GOLD,24,"check")

# Rows share the same clock, so staggered groups line up across entrances.
func arrival_line(gate:int,p:Vector2,tint:Color,active:bool):
	var line:Array=gate_times[gate]
	if line.is_empty(): return
	var elapsed:=game.clock if active else 0.
	var a:=p+Vector2(-81,14)
	var b:=p+Vector2(81,14)
	draw_line(p+Vector2(-96,-29),p+Vector2(-96,29),SLATE,2.)
	draw_line(a,b,SLATE,4.,true)
	var label:="%.1f - %.1f 秒"%[line[0].at,line.back().at]
	if active: label="已全部出发"
	var pending:=false
	for unit in line:
		var mark:=a.lerp(b,unit.at/last_arrival)
		var passed:bool=unit.at<=elapsed
		var chief:=A.is_boss(unit.kind)
		if not passed and active and not pending:
			label="%.1f 秒后 · %s"%[unit.at-elapsed,A.FOES[unit.kind]]
			pending=true
		var dot:Color=SLATE if passed else (GOLD if unit.elite or chief else tint)
		if chief: glint(mark,13.,dot)
		else: draw_circle(mark,5.4 if unit.elite else 3.9,dot)
	if active and elapsed<=last_arrival:
		var cursor:=a.lerp(b,elapsed/last_arrival)
		draw_line(cursor-CY*9.,cursor+CY*9.,MILK,2.8,true)
	text(p-CY*16.,label,18,PALE if pending else FONT_SOFT,1,INK,176.)

func gift_screen():
	var w:=minf(1030.,R-L-70.)
	var r:=modal_start("林间祝福",w,464.,false)
	var n:=game.offers.size()
	var dx:=minf(310.,(w-60.)/n)
	var t:=r.position.y
	text(Vector2(mx,t+75.),"已守住 %d 波，选择一项陪伴本局余下旅程"%game.completed,22,PALE)
	for i in n:
		var id:int=game.offers[i]
		var p:=Vector2(mx+dx*(i-(n-1)*.5),t+268.)
		var key:="gift:%d"%id
		var rect:=box(p,dx-16.,309.)
		panel(rect,TEAL if i==1 else SLATE,27,GOLD)
		var icon:=p-CY*74.
		badge(icon,A.BOON[id][2],56.)
		glint(icon+Vector2(37,-44),11.,PALE,now)
		text(p+CY*12.,A.BOON[id][0],26,GOLD,4)
		text(p+CY*56.,A.BOON[id][1],19,CREAM,1,INK,dx-36.)
		button(key,box(p+CY*106.,dx-82.,52.),"选择",GOLD,22)
		target(key,rect)

func boons_screen():
	var r:=modal_start("本局祝福",963.,520.)
	var t:=r.position.y
	if game.boons.is_empty():
		badge(Vector2(mx,t+188.),14,75.)
		text(Vector2(mx,t+310.),"目前还没有祝福",26,GOLD)
		text(Vector2(mx,t+361.),"守住第 2 波后可以从三项随机祝福中挑选一项。",19,FONT_SOFT)
		return
	for i in game.boons.size():
		var id:int=game.boons[i]
		var p:=Vector2(mx+(i%2-.5)*444.,t+91.+i/2*53.)
		well(box(p,431.,46.),TRACK,12)
		badge(p-CX*188.,A.BOON[id][2],18.)
		left_text(p.x-157,p.y,A.BOON[id][0],19,GOLD,89.)
		left_text(p.x-58,p.y,A.BOON[id][1],18,CREAM,250.)

func results():
	var win:=game.phase==B.WIN
	var endless:=game.mode==B.ENDLESS
	var practice:=game.mode==B.PRACTICE
	var title:="守卫成功" if win else ("无尽战报" if endless else "灯塔熄灭")
	var r:=modal_start(title,852.,538.,false)
	var y:=r.position.y
	var age:=pop_age if profile.options.motion else 6.
	if win:
		for i in 3:
			var p:=Vector2(mx+(i-1)*104.,y+117.-(1 if i==1 else 0)*13.)
			var f:=clampf((age-i*.164)/.37,0.,1.)
			var size_star:float=(52. if i==1 else 42.)*(1.+2.9*pow(f-1.,3)+1.9*pow(f-1.,2))
			var gold:=i<game.stars()
			star(p,size_star,gold,(i-1)*.19+(1.-f)*1.5)
			if gold: glint(p+Vector2(29,-19),11.*f,CREAM,now)
		for i in 48:
			var u:=clampf((age-i*.016)/2.19,0.,1.)
			if u>0. and u<1.:
				var d:=1 if i%2==0 else -1
				var v:=Vector2(mx+d*(385.+sin(2.85*i)*105.*u),y+66.+u*481.-sin(u*PI)*169.)
				var color:Color=[GOLD,CORAL,MINT,SKY][i%4]
				glint(v,9.*sin(u*PI),color,i+u*6.)
	else:
		var k:=game.leaked_kind
		if k>=0:
			foe(Vector2(mx-263.,y+131.),k,51.)
			text(Vector2(mx+45,y+90.),"突破防线  ·  "+str(A.FOES[k]),23,GOLD)
			paragraph(center(mx+45,y+148.,487.,69.),A.FOE_HINTS[k],19,CREAM)
	var desc:="%s   ·   %s   ·   %s"%[A.name_at(level),A.MODE[mode],A.PACTS[pact]]
	text(Vector2(mx,y+211.),desc,23,PALE)
	well(center(mx,y+284.,750.,92.))
	var values:=[str(game.waves_defended()),str(game.kills),str(game.casts),str(game.counters),"%02d:%02d"%[int(game.elapsed)/60,int(game.elapsed)%60]]
	for j in 5:
		var x:=mx+(j-2)*142.
		digits(Vector2(x,y+267.),values[j],29)
		text(Vector2(x,y+304.),["守住波数","击退","施法","破招","用时"][j],18,FONT_SOFT)
	var reward:=""
	if practice: reward="演练结束，不计入关卡进度"
	elif endless: reward="本关最高纪录   %d 波"%profile.records[level]
	elif not win: reward="试试改换术法、调整塔位或降低难度"
	elif game.mode==B.HEROIC: reward="英雄试炼通过   ·   最高 %d 星"%profile.heroic[level]
	elif game.level==15: reward="四境重归平静，天穹龙王退去！"
	elif profile.new_stars>0: reward="新获 %d 颗天赋星星   ·   可在营地投入天赋"%profile.new_stars
	else: reward="本关最佳   %d 星"%profile.story[level]
	text(Vector2(mx,y+368.),reward,21,GOLD)
	if not profile.new_medals.is_empty():
		var label:="新勋章   "+str(A.MEDALS[profile.new_medals[0]][0])
		if profile.new_medals.size()>1: label+="   等 %d 枚"%profile.new_medals.size()
		text(Vector2(mx,y+405.),label,20,SKY)
	elif win and level%4==3 and mode==B.STORY:
		text(Vector2(mx,y+405.),"队长装扮已解锁  ·  "+str(A.OUTFIT[level/4+1]),20,SKY)
	button("leave",center(mx-253.,y+467.,228.,68.),"冒险地图",LAGOON,23,"back")
	button("review",center(mx,y+467.,228.,68.),"调整阵容" if not win else "关卡详情",SLATE,23,"gear")
	var forward:=win and mode==B.STORY and level+1<A.COUNT
	button("advance" if forward else "again",center(mx+253.,y+467.,228.,68.),"下一关" if forward else "再来一局",GOLD,23,"play" if forward else "retry")

func overlay():
	match pop:
		"mission": mission()
		"settings": settings_screen()
		"licenses": licences_screen()
		"guide": guide_screen()
		"closet": wardrobe_screen()
		"medals": achievements()
		"talents": talents()
		"equip": equipment()
		"pause": pause_screen()
		"forecast": wave_forecast()
		"gift": gift_screen()
		"boons": boons_screen()
		"results": results()
		_:
			if pop.begins_with("confirm_"): confirm_screen()
	if notice_time>0.:
		var p:=Vector2(mx,D-44.)
		if scene=="battle" and pop=="":
			var boss:=game.lead_boss()
			p.y=T+(108. if boss.is_empty() else (193. if boss.windup>0. else 151.))
		plate(box(p,measure(notice,22)+56,48),Color("1a1e39f4"),19,SKY if notice_good else CORAL,2)
		text(p,notice,22,CREAM,3)
	if profile.last_error!=OK and scene!="title":
		left_text(L+6.,D-14.,"本机存档异常",15,CORAL,-1,4)
