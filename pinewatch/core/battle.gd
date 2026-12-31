## Deterministic combat. All distances, impacts, cooldowns and payouts run on
## the same fixed clock. Visuals consume events but never drive damage.
extends RefCounted
const A=preload("res://core/atlas.gd")
const Trails=preload("res://core/trails.gd")
const Waves=preload("res://core/waves.gd")
enum { PREP, LIVE, GIFT, WIN, LOSE }
enum { STORY, HEROIC, ENDLESS, PRACTICE }
enum { PHYSICAL, MAGIC, STORM, PURE }
const STEP:=0.05
const BOSS_CHARGE:=1.75
const FOE_CHARGE:=1.12
const STAGGER:=2.35
const SLAM_RADIUS:=3.29
const EXPOSE_DAMAGE:=1.27
const SURGE_RADIUS:=1.85
const CAP_RADIUS:=3.55
const SWITCH_TIME:=6.0
var rng:=RandomNumberGenerator.new()
var trail:Trails
var level:int
var mode:int
var pact:int
var talents:Array
var hand:Array
var wave:=0
var total:int
var phase:=PREP
var completed:=0
var final_drill:=false
var health:int
var maximum:int
var shield:=0
var coins:int
var mana:=100.0
var spent:=0
var kills:=0
var casts:=0
var counters:=0
var rushes:=0
var redirects:=0
var swaps:=0
var elapsed:=0.0
var clock:=0.0
var captain:=-1
var move_cd:=0.0
var move_reload:=0.0
var cd:Array=[]
var boons:Array=[]
var offers:Array=[]
var towers:Dictionary={}
var mobs:Dictionary={}
var queue:Array=[]
var shots:Array=[]
var zones:Array=[]
var events:Array=[]
var bell:=-1
var bell_free:=true
var bell_time:=0.
var time_warp:=0.
var chain:=0
var _scale:=1.0
var _next:=0
var _boss:=-1
var leaked_kind:=-1
var last_coin:=0

func _init(index:int,rule:int=0,danger:int=0,skills:Array=[0,0,0,0],spells:Array=A.LOADOUT,roll:int=47):
	level=index
	mode=rule
	pact=danger
	talents=skills.duplicate()
	hand=spells.duplicate()
	rng.seed=roll
	trail=Trails.new(index)
	total=0 if mode==ENDLESS else A.WAVES[level]
	maximum=(5 if mode==HEROIC else 10)+talents[3]
	health=maximum
	coins=(570 if mode==ENDLESS else A.GOLD[level])+18*talents[0]
	coins+=maxi(level-5,0)*pact*11
	if mode==HEROIC: coins+=maxi(level-7,0)*16+A.supply(level,mode,pact)
	if mode==PRACTICE:
		coins+=600
	cd.resize(A.SPELL.size())
	cd.fill(0.0)

func live() -> bool:
	return phase==PREP or phase==LIVE

func stars() -> int:
	return 0 if phase!=WIN else (3 if health==maximum else (2 if health*2>=maximum else 1))

func waves_defended() -> int:
	return int(phase==WIN) if final_drill else completed

func left() -> int:
	return queue.size()+mobs.size()

func lead_boss() -> Dictionary:
	if mobs.has(_boss): return mobs[_boss]
	_boss=-1
	for e in mobs.values():
		if e.boss:
			_boss=e.id
			return e
	return {}

func emit(type:String,p:Vector2,info:Dictionary={}):
	info.type=type
	info.p=p
	events.append(info)

func place(site:int) -> Vector2:
	return trail.sites[site] if site>=0 else trail.exit_pos

func build(site:int,kind:int) -> bool:
	if not live() or site<0 or site>=trail.sites.size() or towers.has(site) or kind<0 or kind>=A.TOWERS.size():
		return false
	var cost:int=A.COST[kind]
	if cost>coins: return false
	var t:={"kind":kind,"tier":1,"branch":-1,"focus":0,"charge":0.,"stun":0.,"forge":0,"paid":0,"refund":0,
		"tally":0,"linked":false,"target":-1,"power":0.,"reach":0.,"delay":0.,"heat":0,"site":site}
	towers[site]=t
	_pay(t,cost)
	return true

func price(t:Dictionary) -> int:
	var amount:int=A.PRICE[t.kind][t.tier-1] if t.tier<3 else 160+55*t.forge
	return int(amount*(0.85 if 15 in boons else 1.0))

func _pay(t:Dictionary,cost:int):
	coins-=cost
	spent+=cost
	t.paid+=cost
	t.refund+=cost if phase==PREP else int(cost*0.72)
	refresh()
	emit("build",place(t.site),{"site":t.site,"kind":t.kind,"tier":t.tier})

func upgrade(site:int,path:int=-1) -> bool:
	if not live() or not towers.has(site): return false
	var t:Dictionary=towers[site]
	if (t.tier==1 and path!=-1) or (t.tier==2 and path not in [0,1]) or t.tier>=3: return false
	var cost:=price(t)
	if coins<cost: return false
	t.tier+=1
	t.branch=path
	_pay(t,cost)
	return true

func forge(site:int) -> bool:
	if not live() or mode!=ENDLESS or not towers.has(site): return false
	var t:Dictionary=towers[site]
	if t.tier<3 or t.forge>=5 or coins<price(t): return false
	var cost:=price(t)
	t.forge+=1
	_pay(t,cost)
	return true

func sell(site:int) -> bool:
	if not live() or not towers.has(site): return false
	var t:Dictionary=towers[site]
	coins+=t.refund
	spent-=t.refund
	towers.erase(site)
	if site==captain: captain=-1
	refresh()
	emit("sell",place(site),{"value":t.refund})
	return true

func refocus(site:int) -> bool:
	if not live() or not towers.has(site): return false
	var t:Dictionary=towers[site]
	t.focus=(t.focus+1)%A.FOCUS.size()
	if t.focus==3 and t.kind==1: t.focus=4
	return true

func resonance() -> int:
	return 35 if 7 in boons else 15

func refresh():
	for i in towers:
		var t:Dictionary=towers[i]
		t.linked=false
		for j in towers:
			if t.kind!=towers[j].kind and place(i).distance_to(place(j))<=A.LINK:
				t.linked=true
				break
		t.reach=range_of(t.kind,t.tier,t.branch)
		t.delay=A.base_interval(t.kind,t.tier,1 in boons)
		t.power=A.POWER[t.kind]*[1.0,1.76,2.88][t.tier-1]*(1.+talents[1]*0.04)
		t.power*=(1.+0.18*t.forge)*(1.16 if 0 in boons else 1.)*(1.+resonance()*0.01 if t.linked else 1.)

func range_of(kind:int,tier:=1,path:=-1) -> float:
	var r:=A.base_range(kind,tier,path)
	if 2 in boons: r*=1.14
	if kind==2 and mode==HEROIC and level<4: r*=1.2
	return r

func equip(ids:Array) -> bool:
	if phase!=PREP or ids.size()!=4: return false
	var seen:={}
	for id in ids:
		if not id is int or id<0 or id>=A.SPELL.size() or seen.has(id): return false
		seen[id]=true
	hand=ids.duplicate()
	return true

func station(site:int) -> bool:
	if not live() or site==captain or not towers.has(site) or move_cd>0: return false
	var origin:=place(captain)
	captain=site
	towers[site].stun=0.
	var p:=place(site)
	if phase==LIVE:
		swaps+=1
		move_cd=6.0 if 14 in boons else 12.0
		for e in _around(p,2.7):
			if not e.boss:
				_push(e,1.85)
				_stop(e,0.54)
	emit("rally",p,{"from":origin,"site":site,"combat":phase==LIVE})
	return true

func ring(path:int) -> bool:
	if not live() or path not in [0,1]: return false
	if phase==PREP:
		bell=-1 if path==bell else path
		return true
	if not bell_free: return false
	_start_bell(path)
	return true

func _start_bell(path:int):
	bell=path
	bell_free=false
	bell_time=SWITCH_TIME*(2 if 13 in boons else 1)
	for e in mobs.values(): _guide(e)
	emit("bell",trail.fork_pos,{"lane":path})

func next_gift() -> bool:
	return wave>=2 and (wave-2)%3==0 and wave!=total and boons.size()<A.BOON.size()

func can_rush() -> bool:
	return phase==LIVE and queue.is_empty() and not mobs.is_empty() and wave!=total and not next_gift() and chain<3

func rush_gold() -> int:
	return 15+mini(22,mobs.size()*3)

func launch() -> bool:
	if phase==LIVE and can_rush():
		var coin:=rush_gold()
		coins+=coin
		rushes+=1
		chain+=1
		_hasten(4.)
		emit("rush",trail.exit_pos,{"value":coin})
		bell=-1
	elif phase!=PREP or towers.is_empty():
		return false
	if wave==total and mode!=ENDLESS: return false
	phase=LIVE
	wave+=1
	clock=0.
	bell_free=true
	bell_time=0.
	if bell>=0: _start_bell(bell)
	queue=Waves.formation(trail,wave,mode,pact)
	_scale=(1.10+0.079*level+0.083*(wave-1)+0.010*level*wave)*(1.17 if mode==HEROIC else 1.)
	if mode==ENDLESS:
		_scale=(1.3+0.04*level)*pow(1.125,minf(wave-1,75.))*(1.0+maxi(wave-76,0)*0.2)
	_scale*=[1.,1.25,1.55][pact]
	emit("wave",trail.entries[0],{"wave":wave})
	return true

func _hasten(value:float):
	for i in cd.size(): cd[i]=maxf(0.,cd[i]-value)
	move_cd=maxf(0.,move_cd-value)

func _finish():
	completed=wave
	move_cd=0.
	bell=-1
	bell_time=0.
	bell_free=true
	shots.clear()
	zones.clear()
	time_warp=0.
	_hasten(6.)
	for t in towers.values():
		t.stun=0.
		t.heat=0
		t.target=-1
		t.charge=0.
	if mode!=ENDLESS and wave>=total:
		phase=WIN
		emit("win",trail.exit_pos)
		return
	last_coin=(34+mini(wave,12)*2)*(1+chain)
	chain=0
	coins+=last_coin
	mana=minf(100.,mana+20)
	phase=PREP
	emit("clear",trail.exit_pos,{"value":last_coin})
	if next_gift():
		offers.clear()
		var choices:=[]
		for i in A.BOON.size():
			if i not in boons and (i!=4 or health<maximum) and (i!=8 or mode==ENDLESS or wave<total-1):
				choices.append(i)
		if choices.size()<3:
			for i in [4,8]:
				if i not in boons and i not in choices: choices.append(i)
		while offers.size()<3 and not choices.is_empty():
			offers.append(choices.pop_at(rng.randi_range(0,choices.size()-1)))
		if not offers.is_empty(): phase=GIFT

func pick(id:int) -> bool:
	if phase!=GIFT or id not in offers: return false
	boons.append(id)
	match id:
		3: coins+=160
		4:
			health=mini(maximum,health+4)
			coins+=50
		5:
			for i in cd.size(): cd[i]*=0.75
		11: shield=mini(5,shield+3)
	refresh()
	phase=PREP
	offers.clear()
	emit("bless",trail.exit_pos,{"id":id})
	return true


# A bell assigns orders to reinforcements at spawn and to enemies upstream
# of the junction. The decision persists even after the bell stops ringing.
func _guide(e:Dictionary):
	if e.lane>1 or e.boss or e.flying or e.committed or e.dist>=trail.fork_dist: return
	if bell<0 or bell_time<=0: return
	e.committed=true
	if e.lane!=bell:
		e.lane=bell
		e.left=trail.lengths[bell]-e.dist
		redirects+=1
		emit("redirect",e.p)

func spawn(kind:int,lane:int,distance:float,scale_hp:float,elite:=false,child:=false) -> Dictionary:
	_next+=1
	var boss:=A.is_boss(kind)
	var stat:Array=A.STATS[kind]
	var hp:float=stat[0]*scale_hp*(1.58 if elite else 1.)
	if boss and mode!=ENDLESS:
		hp*=(1.3 if level<8 else (0.98 if kind==23 else 1.0))
	var at:=clampf(distance,0.,trail.lengths[lane]-0.01)
	var p:=trail.point(lane,at)
	var speed:float=stat[1]*(1.+level*0.011)*(1.055 if mode==HEROIC else 1.)*[1.,1.08,1.14][pact]
	if mode==ENDLESS: speed*=minf(1.6,1.+0.012*wave)
	var e:={"kind":kind,"id":_next,"lane":lane,"dist":at,"left":trail.lengths[lane]-at,"p":p,"last":p,
		"hp":hp,"maxhp":hp,"shield":0.,"speed":speed,"armor":stat[4],"boss":boss,"elite":elite,"child":child,
		"flying":kind in A.FLIERS,"committed":distance>=trail.fork_dist,"scale_hp":scale_hp,"walk":0.,
		"skill":(4.3 if boss else (1.1 if kind in [13,15] else 2.2))+(_next%3)*0.23,
		"windup":0.,"action":"","act_n":0,"enraged":false,"root":0.,"slow":0.,"chill":0.,"vulnerable":0.,
		"poison":0.,"venom":0.,"toxin_site":-1,"burn":0.,"buff":0.,"guard":0.,"hidden":0.,"dash":0.,
		"flash":0.,"jump":0.,"life":0.,"frozen":0.,"slip":0.,"illusion":false}
	if kind==6 or kind==23 or (mode==HEROIC and level/4==2 and _next%4==0):
		e.shield=hp*(0.23 if boss else 0.52)
	if boss:
		_boss=e.id
		if kind==23: e.speed*=0.86
	mobs[e.id]=e
	_guide(e)
	emit("boss" if boss else "spawn",p,{"kind":kind,"id":e.id,"gate":trail.gate_for(lane),"child":child})
	return e

func _around(p:Vector2,r:float,ground:=false,visible:=false) -> Array:
	var out:=[]
	for e in mobs.values():
		if e.hp<=0 or (ground and e.flying) or (visible and e.hidden>0): continue
		if p.distance_squared_to(e.p)<=r*r: out.append(e)
	return out

func _reposition(e:Dictionary,distance:float):
	e.dist=clampf(distance,0.,trail.lengths[e.lane])
	e.left=trail.lengths[e.lane]-e.dist
	e.p=trail.point(e.lane,e.dist)
	if e.dist>=trail.fork_dist: e.committed=true

func _push(e:Dictionary,delta:float):
	if e.boss: return
	_reposition(e,e.dist-delta*(0.32 if e.kind==17 or e.elite else 1.))
	e.slip=0.24

func _stop(e:Dictionary,duration:float,ice:=false):
	var span:float=duration*(0.31 if e.boss else (0.66 if e.elite else 1.))
	e.root=maxf(span,e.root)
	if ice: e.frozen=maxf(span,e.frozen)
	if not e.boss:
		e.dash=0.
		if e.windup>0:
			e.windup=0.
			e.skill=3.4
			emit("break",e.p)

func _chill(e:Dictionary,pct:float,duration:float):
	e.slow=maxf(e.slow,duration)
	e.chill=maxf(e.chill,pct)

func _warning(e:Dictionary,act:String):
	e.action=act
	e.windup=BOSS_CHARGE if e.boss else FOE_CHARGE
	emit("warning",e.p,{"id":e.id,"word":act,"boss":e.boss})

func _skill(e:Dictionary):
	var p:Vector2=e.p
	e.act_n+=1
	e.skill=4.8 if e.boss else 5.7
	var area:float=3.24
	var nearest:=-1
	for site in towers:
		if place(site).distance_to(p)<area:
			area=place(site).distance_to(p)
			nearest=site
	match e.action:
		"治疗":
			for ally in _around(p,2.45):
				if ally.poison<=0 and ally.id!=e.id:
					ally.hp=minf(ally.maxhp,ally.hp+minf(e.maxhp*0.4,ally.maxhp*0.3))
					emit("heal",ally.p)
		"鼓舞":
			for ally in _around(p,2.73):
				ally.buff=3.8
		"冲锋":
			e.dash=1.43
		"钻地":
			if e.poison<=0:
				e.hidden=2.6
		"冰封","喷火":
			if nearest>=0:
				var target:=place(nearest)
				towers[nearest].stun=3.1 if e.kind==14 else 1.98
				emit("icehex" if e.kind==14 else "breath",p,{"to":target})
		"镜像":
			for i in 2:
				var copy:=spawn(10,e.lane,e.dist+i*0.64,e.scale_hp,false,true)
				copy.illusion=true
		"风帆":
			e.dash=2.75
		"庇护":
			for ally in _around(p,2.74):
				if ally.id!=e.id: ally.guard=3.65
		"传送":
			for ally in _around(p,2.13):
				if ally.id!=e.id and not ally.boss:
					ally.jump=0.5
					_reposition(ally,ally.dist+1.53)
		"召唤":
			for i in 4:
				spawn(10,e.lane,e.dist-0.32*i,e.scale_hp*1.35,false,true)
		"震地":
			for j in towers:
				if p.distance_to(place(j))<SLAM_RADIUS:
					towers[j].stun=2.3
		"夜袭":
			for i in 2:
				spawn(4 if e.kind==9 else 19,e.lane,e.dist-0.5*i,e.scale_hp*0.76,false,true)
			if e.kind==9:
				e.jump=0.55
				_reposition(e,e.dist+1.25)
	emit("power",p,{"id":e.id,"word":e.action,"kind":e.kind})
	e.action=""

func _advance_enemy(e:Dictionary):
	e.last=e.p
	e.life+=STEP
	if e.illusion and e.life>6.:
		e.hp=0.
		emit("pop",e.p,{"kind":10,"id":e.id,"value":0,"boss":false})
		mobs.erase(e.id)
		return
	for k in ["flash","root","slow","vulnerable","buff","guard","hidden","dash","jump","frozen","slip"]:
		if e[k]>0: e[k]=maxf(0.,e[k]-STEP)
	if e.slow<=0: e.chill=0.
	if e.poison>0:
		e.poison-=STEP
		if e.poison<=0: e.venom=0.
		else: _hurt(e,e.venom*STEP,PURE,e.toxin_site,true)
	if e.hp<=0: return
	if e.hp<0.51*e.maxhp and not e.enraged:
		e.enraged=true
		if e.kind==23:
			e.shield=e.maxhp*0.22
			emit("armor",e.p,{"id":e.id})
		if e.kind==17: emit("power",e.p,{"id":e.id,"kind":17,"word":"狂奔"})
	if e.root>0: return
	if e.windup>0:
		e.windup-=STEP
		if e.windup<=0: _skill(e)
	else:
		e.skill-=STEP
		if e.skill<=0:
			e.skill=999.
			var act:=A.move_name(e.kind,e.act_n)
			if not act.is_empty(): _warning(e,act)
	var sp:float=e.speed
	if e.kind==17 and e.enraged: sp*=1.94
	if mode==HEROIC and level<4 and e.left>trail.lengths[e.lane]*0.5: sp*=1.2
	if e.buff>0: sp*=1.38
	if e.dash>0 and e.kind==13: sp*=2.6
	if e.slow>0: sp*=1.-e.chill*(0.43 if e.shield>0 or e.boss else 1.)
	if time_warp>0: sp*=0.46
	if e.windup>0: sp*=0.73
	e.walk+=sp*STEP
	_reposition(e,e.dist+sp*STEP)

func _leak(e:Dictionary):
	mobs.erase(e.id)
	leaked_kind=e.kind
	var loss:int=A.STATS[e.kind][3]
	if shield>0 and not e.boss:
		shield-=1
		loss=0
	health=maxi(0,health-loss)
	emit("leak",trail.exit_pos,{"id":e.id,"value":loss,"kind":e.kind})
	if health<=0:
		phase=LOSE
		emit("lose",trail.exit_pos)

func _hurt(e:Dictionary,value:float,school:int,site:=-1,dot:=false):
	if e.hp<=0 or not mobs.has(e.id): return
	var power:=value
	if e.vulnerable>0: power*=EXPOSE_DAMAGE
	if e.guard>0: power*=0.61
	if 6 in boons and (e.root>0 or e.slow>0 or time_warp>0): power*=1.35
	if 10 in boons and e.hp<e.maxhp*0.5: power*=1.4
	if school==PHYSICAL:
		power*=1.-e.armor*(0.15 if e.poison>0 else 1.)
	if e.shield>0:
		var factor:=2.0 if school==STORM else 1.0
		var absorb:=minf(e.shield,power*factor)
		e.shield-=absorb
		power-=absorb/factor
		if e.shield<=0:
			emit("shatter",e.p,{"id":e.id})
	e.hp-=maxf(power,0.)
	if not dot:
		e.flash=0.11
		emit("hit",e.p,{"id":e.id,"value":roundi(power),"kind":school,"boss":e.boss})
	if e.hp>0: return
	mobs.erase(e.id)
	kills+=1
	var reward:int=A.STATS[e.kind][2]+(2 if 8 in boons else 0)
	if level/4==1 and mode==HEROIC: reward=maxi(1,reward-1)
	if e.elite: reward+=5
	if e.illusion: reward=0
	if site>=0 and towers.has(site): towers[site].tally+=1
	coins+=reward
	mana=minf(100.,mana+(1.7 if mode==HEROIC and level/4==3 else 0.8))
	emit("pop",e.p,{"kind":e.kind,"value":reward,"id":e.id,"boss":e.boss})
	if e.kind==3 or e.kind==12:
		for j in (3 if e.kind==3 else 2):
			spawn(10 if e.kind==3 else 16,e.lane,e.dist-j*0.39,e.scale_hp,false,true)


func _find(site:int,t:Dictionary,skip:=-1) -> Dictionary:
	var p:=place(site)
	var best:={}
	var high:=-INF
	for e in mobs.values():
		if e.hidden>0 or e.id==skip or (t.kind==1 and e.flying): continue
		if t.kind==0 and e.kind==19 and e.dash>0: continue
		if p.distance_squared_to(e.p)>t.reach*t.reach: continue
		var score:float=-e.left
		match t.focus:
			1: score=e.hp+e.shield
			2: score=e.left
			3:
				if e.flying: score+=200
			4:
				if e.kind in A.SUPPORTS: score+=200
		if score>high:
			high=score
			best=e
	return best

func _arc(start:Vector2,e:Dictionary,n:int,damage:float,site:int,spell:bool):
	var already:={}
	var surge:=Vector2.INF
	var peak:=damage
	var from:=start
	var target:=e
	for i in n:
		if target.is_empty(): break
		already[target.id]=true
		var p:Vector2=target.p
		emit("arc",from,{"to":p,"spell":spell,"first":i==0,"id":target.id,"site":site})
		if spell:
			if not surge.is_finite() and target.poison>0.: surge=p
			if target.shield>0:
				target.shield=0.
				emit("shatter",p,{"id":target.id})
			_stop(target,0.48)
		_hurt(target,damage,STORM,site)
		from=p
		damage*=0.79 if spell else 0.74
		target={}
		var reach:=3.22 if spell else 2.45
		for candidate in mobs.values():
			if already.has(candidate.id) or (candidate.hidden>0 and not spell): continue
			var d:float=from.distance_to(candidate.p)
			if d<reach:
				target=candidate
				reach=d

	# Resolve after the chain, once per cast even in a cloud of poisoned foes.
	if surge.is_finite():
		for foe in _around(surge,SURGE_RADIUS):
			_hurt(foe,peak*.30,STORM)
		_chain(2,surge,SURGE_RADIUS)

func _shoot(site:int,e:Dictionary,kind:int,path:int,power:float):
	var origin:=place(site)
	var destination:Vector2=e.p
	var travel:=clampf(origin.distance_to(destination)*0.06,0.1,0.34)
	if kind==1: travel=0.42
	var shot:={"from":origin,"p":origin,"to":destination,"id":e.id,"site":site,"kind":kind,"power":power,
		"path":path,"flight":travel,"remain":travel,"air":e.flying}
	shots.append(shot)
	emit("shoot",origin,{"id":e.id,"kind":kind,"to":destination,"site":site,"path":path})

func _fire(t:Dictionary):
	if t.stun>0:
		t.stun=maxf(t.stun-STEP,0.)
		return
	t.charge=maxf(0.,t.charge-STEP)
	if t.charge>0.: return
	var i:int=t.site
	var target:=_find(i,t)
	if target.is_empty():
		t.target=-1
		t.heat=0
		return
	var from:=place(i)
	var power:float=t.power
	var branch:int=t.branch
	t.charge=t.delay
	if t.target!=target.id: t.heat=0
	t.target=target.id
	match t.kind:
		0:
			_shoot(i,target,0,branch,power*(1.36 if branch==0 else (0.83 if branch==1 else 1.)))
			if branch==1:
				var other:=_find(i,t,target.id)
				if not other.is_empty(): _shoot(i,other,0,branch,power*0.83)
		3:
			var count:=6 if branch==0 else (2 if branch==1 else 3)
			if mode==HEROIC and level/4==2: count+=1
			_arc(from,target,count,power*(1.64 if branch==1 else 1.),i,false)
		5:
			t.heat=mini(12,t.heat+1)
			power*=1.+t.heat*(0.21 if branch==0 else 0.095)
			emit("laser",from,{"to":target.p,"id":target.id,"site":i,"hot":t.heat})
			if branch==1:
				var count:=0
				for e in _around(target.p,2.33,false,true):
					if e.id==target.id: continue
					emit("laser",target.p,{"to":e.p,"id":e.id,"site":-1,"hot":1})
					_hurt(e,power*0.57,MAGIC,i)
					count+=1
					if count==2: break
			_hurt(target,power,MAGIC,i)
		_: _shoot(i,target,t.kind,branch,power)

func _venom(e:Dictionary,damage:float,site:int):
	e.poison=3.9
	e.hidden=0.
	if damage>=e.venom:
		e.venom=damage
		e.toxin_site=site

func _land(s:Dictionary):
	var i:int=s.site
	var target:Dictionary=mobs.get(s.id,{})
	var p:Vector2=s.to
	var branch:int=s.path
	var power:float=s.power
	match s.kind:
		1:
			var r:=1.49 if branch==1 else 1.21
			for e in _around(p,r,true,true):
				if branch==1: _stop(e,0.79)
				_hurt(e,power,PHYSICAL,i)
			if branch==0: _zone(10,p,1.42,2.6,power*0.23,i)
			emit("blast",p,{"r":r,"kind":1})
		6:
			var shattered:=false
			for e in _around(p,radius(0)):
				var frozen:bool=e.frozen>0
				shattered=shattered or frozen
				_hurt(e,power*(1.52 if frozen else 1.),MAGIC)
			if shattered: _chain(0,p,radius(0))
			_zone(10,p,radius(0)*0.9,2.2,power*0.14)
			emit("blast",p,{"r":radius(0),"kind":6})
		0,7:
			if not target.is_empty() and target.hidden<=0:
				_hurt(target,power,PURE if branch==0 else PHYSICAL,i)
		2:
			var targets:=[target] if branch!=0 else _around(p,1.47,false,true)
			for e in targets:
				if e.is_empty() or e.hidden>0: continue
				_chill(e,0.58 if branch==0 else 0.42,2.44 if branch==0 else 1.78)
				if branch==1:
					_stop(e,0.56,true)
					e.vulnerable=2.6
				_hurt(e,power,MAGIC,i)
			emit("frost",p,{"r":1.47 if branch==0 else 0.65})
		4:
			var targets:=[target] if branch!=0 else _around(p,1.57)
			for e in targets:
				if e.is_empty(): continue
				_venom(e,power*(1.42 if branch==1 else 0.74),i)
				_hurt(e,power,MAGIC,i)
			emit("toxin",p,{"r":1.57 if branch==0 else 0.68})

func _zone(kind:int,p:Vector2,r:float,duration:float,power:float,site:=-1):
	var z:={"kind":kind,"p":p,"r":r,"full":duration,"ttl":duration,"power":power,"site":site,"age":0.,"n":0,"wait":0.,"tuned":false}
	zones.append(z)
	emit("zone",p,{"kind":kind,"r":r})

func _zone_tick(z:Dictionary):
	z.age+=STEP
	z.ttl-=STEP
	z.wait-=STEP
	if z.wait>0: return
	z.wait=0.46
	z.n+=1
	var targets:=_around(z.p,z.r,z.kind in [9,10] and z.site>=0)
	match z.kind:
		3:
			for e in targets:
				_chill(e,0.52,1.3)
				if z.n%4==1: _stop(e,1.12,true)
				_hurt(e,z.power,MAGIC)
			emit("hail",z.p,{"r":z.r})
		4:
			for e in targets:
				_push(e,0.4)
				_hurt(e,z.power*(1.6 if e.flying else 1.),MAGIC)
		6:
			for e in targets:
				_venom(e,z.power,-1)
				_hurt(e,z.power*0.37,MAGIC,-1,true)
		8:
			z.wait=1.48
			for e in targets:
				_push(e,0.62)
				_stop(e,1.1 if z.tuned else .55)
				_hurt(e,z.power*(1.25 if z.tuned else 1.),PHYSICAL)
			emit("stomp",z.p,{"r":z.r})
		9:
			z.wait=0.
			for e in targets:
				if (z.tuned or not e.flying) and e.p.distance_to(z.p)<(1.2 if z.tuned else .86):
					for victim in targets:
						if z.tuned or not victim.flying: _hurt(victim,z.power,PHYSICAL)
					emit("blast",z.p,{"r":z.r,"kind":9})
					z.ttl=0.
					return
		10:
			for e in targets:
				_hurt(e,z.power,MAGIC,z.site,true)

func _chain(id:int,p:Vector2,r:float):
	emit("combo",p,{"kind":id,"r":r})

func _pair_matches(id:int,z:Dictionary,p:Vector2) -> bool:
	if z.tuned or z.ttl<=0. or z.kind!=A.CHAINS[id][0]: return false
	return not p.is_finite() or p.distance_to(z.p)<=(z.r if id==1 else radius(id))

func chain_available(id:int,p:=Vector2.INF) -> bool:
	match id:
		0,2:
			for e in mobs.values():
				if (e.frozen>0. if id==0 else e.poison>0.) and (not p.is_finite() or p.distance_to(e.p)<=radius(id)):
					return true
		1,4:
			for z in zones:
				if _pair_matches(id,z,p): return true
		5: return time_warp>0.
	return false

func radius(id:int) -> float:
	return A.RADIUS[id]

func cooldown(id:int) -> float:
	return A.spell_time(id,level,mode)*(0.75 if 5 in boons else 1.)

func mana_cost(id:int) -> int:
	return A.spell_price(id,level,mode)

func ready_spell(id:int) -> bool:
	return phase==LIVE and id in hand and cd[id]<=0 and mana>=mana_cost(id)

# A pointed spell on a telegraph interrupts a boss once per windup.
# Utility spells and incidental damage never trigger a counter.
func _counter(e:Dictionary):
	if not e.boss or e.windup<=0: return
	counters+=1
	e.windup=0.
	e.action=""
	e.skill=4.8
	e.root=STAGGER
	e.vulnerable=3.6
	e.shield=0.
	emit("counter",e.p,{"id":e.id})
	_hurt(e,e.maxhp*0.078,PURE)

func cast(id:int,p:Vector2) -> bool:
	if not ready_spell(id): return false
	if id in [5,7]: p=trail.exit_pos
	if not p.is_finite() or absf(p.x)>11 or absf(p.y)>5.98: return false
	var r:=radius(id)
	var power:=1.+level*0.096+wave*0.055
	if mode==ENDLESS: power*=1.+wave*0.034
	if 9 in boons: power*=1.4
	var targets:=_around(p,r)
	if id==2 and targets.is_empty(): return false
	if id not in [5,7]:
		for foe in targets: _counter(foe)
		targets=_around(p,r)
	mana-=mana_cost(id)
	cd[id]=cooldown(id)
	casts+=1
	emit("spell",p,{"id":id,"r":r})
	if id in [1,4]:
		var activated:=false
		for z in zones:
			if _pair_matches(id,z,p):
				z.tuned=true
				activated=true
		if activated: _chain(id,p,r)
	match id:
		0:
			shots.append({"from":p+Vector2(-2.45,-2.12),"to":p,"id":-1,"site":-1,"kind":6,"power":power*118.,
				"path":-1,"flight":0.47,"remain":0.47,"air":false})
		1:
			for e in targets:
				_stop(e,4.14)
				e.vulnerable=5.
		2:
			if targets.is_empty(): return true
			var strongest:Dictionary=targets[0]
			for e in targets:
				if e.hp+e.shield>strongest.hp+strongest.shield: strongest=e
			_arc(strongest.p,strongest,6,129.*power,-1,true)
		3: _zone(id,p,r,5.85,8.6*power)
		4:
			for e in targets:
				_push(e,1.5)
				_stop(e,0.55)
			_zone(id,p,r,2.13,16.*power)
		5:
			if time_warp>0.:
				_hasten(6.)
				_chain(id,p,0.)
			for t in towers.values(): t.stun=0.
			if health==maximum: shield=mini(5,shield+1)
			else: health=mini(maximum,health+2)
		6: _zone(id,p,r,7.,18.*power)
		7:
			for e in mobs.values(): _push(e,3.27)
			time_warp=4.
		8: _zone(id,p,r,9.,30.*power)
		9:
			var dir:=Vector2.RIGHT
			var nearest:=INF
			for i in trail.lanes.size():
				var d:=trail.lanes[i].get_closest_offset(p)
				var gap:=p.distance_to(trail.point(i,d))
				if gap<nearest:
					nearest=gap
					dir=trail.heading(i,d)
			for j in range(-1,2):
				_zone(id,p+dir*(j*1.35),r,9999.,86.*power)
	return true


func tick():
	if phase!=LIVE: return
	clock+=STEP
	elapsed+=STEP
	_hasten(STEP)
	var regen:float=2.15*(1.+0.1*talents[2])*(1.6 if 12 in boons else 1.)
	mana=minf(100.,mana+STEP*regen)
	time_warp=maxf(time_warp-STEP,0.)
	if bell_time>0:
		bell_time=maxf(0.,bell_time-STEP)
		if bell_time<=0.: bell=-1
	while not queue.is_empty() and queue[0].at<=clock:
		var spec:Dictionary=queue.pop_front()
		spawn(spec.kind,spec.lane,0.,_scale,spec.elite)
	for e in mobs.values():
		_advance_enemy(e)
	for z in zones.duplicate():
		_zone_tick(z)
		if z.ttl<=0: zones.erase(z)
	for s in shots.duplicate():
		s.remain-=STEP
		if mobs.has(s.id): s.to=mobs[s.id].p
		if s.remain<=0:
			shots.erase(s)
			_land(s)
	for t in towers.values(): _fire(t)
	move_reload=maxf(0.,move_reload-STEP)
	if captain>=0 and move_reload<=0.:
		var target:=_find(captain,{"reach":CAP_RADIUS,"kind":7,"focus":0})
		if not target.is_empty():
			move_reload=1.09
			_shoot(captain,target,7,0,12.+level*1.9+wave*0.98)
	for e in mobs.values():
		if e.left<=0:
			_leak(e)
			if phase==LOSE: return
	if mobs.is_empty() and queue.is_empty(): _finish()

func snapshot() -> Dictionary:
	if phase not in [PREP,GIFT]: return {}
	var saved:={}
	for k in ["level","mode","pact","wave","phase","completed","health","shield","coins","spent","mana","kills","casts",
		"rushes","swaps","redirects","counters","elapsed","captain","move_reload","talents","hand","boons","offers","towers","cd",
		"bell","_next","last_coin"]:
		saved[k]=get(k)
	saved.rng=rng.state
	return saved.duplicate(true)

func restore(s:Dictionary):
	for k in snapshot().keys():
		if k!="rng": set(k,s[k])
	rng.state=s.rng
	refresh()
