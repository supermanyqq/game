extends "res://ui/session.gd"

func go_back():
	touch_reset()
	if not pop.is_empty():
		match pop:
			"gift": show_panel("pause")
			"results": go_map()
			_: close_panel()
	elif scene=="battle":
		if not tool.is_empty(): end_tool()
		elif game.live(): show_panel("pause")
	elif scene=="world": change_scene("title")
	else: show_panel("confirm_quit")

func act(key:String):
	if key.is_empty(): return
	var head:=key.get_slice(":",0)
	var value:=int(key.get_slice(":",1))
	if head not in ["spell","wave","back","build","branch","route","gift"]:
		sound.play("click",-16.,.03,true)
	match head:
		"back": go_back()
		"home": change_scene("title")
		"play","resume": resume_run()
		"world": go_map()
		"practice": open_mission(15,B.PRACTICE)
		"prev","next": chapter=posmod(chapter+(1 if head=="next" else -1),A.CHAPTERS.size())
		"stage": open_mission(value)
		"mode":
			if profile.open(level,value):
				mode=value
				notice_time=0.
			elif value==0: toast("先通过上一关，或直接选择演练",false)
			else: toast("战役通关后解锁本关英雄与无尽",false)
		"pact": pact=value
		"enter": begin()
		"drill":
			if mode==B.PRACTICE and pop=="mission": start_fresh(true)
		"talents","medals","guide","settings","closet","licenses","pause","boons": show_panel(head)
		"talent":
			if profile.invest(value): sound.play("okay")
			else: toast("可用星星不足",false)
		"refund":
			if profile.points()==profile.stars(): toast("还没有投入天赋星星")
			else: show_panel("confirm_refund")
		"costume":
			wardrobe=value
			showcase.pose(wardrobe,now if profile.options.motion else 0.)
		"wear":
			if profile.dressed(wardrobe):
				profile.dress=wardrobe
				profile.save()
				sound.play("okay")
			else: toast("通过第 %d 关后解锁"%(wardrobe*4),false)
		"page":
			guide_page=value
			guide_id=value*12
			refresh_model()
		"tab":
			guide_tab=value
			guide_id=0
			guide_page=0
			refresh_model()
		"info":
			guide_id=value
			refresh_model()
		"variant":
			variant_index=value
			showcase.display(guide_tab,guide_id,value,profile.options.detail)
		"inspect","demo":
			if showcase: showcase.play_move()
		"turn":
			if showcase: showcase.turn(PI*.5)
		"opt": change_option(key.get_slice(":",1))
		"license": load_licence(value)
		"lic_next","lic_prev": licence_page=posmod(licence_page+(1 if head=="lic_next" else -1),maxi(1,licence_pages.size()))
		"equip": open_book()
		"suggest":
			open_book()
			deck(A.recommend(level,mode,pact))
		"deck": deck(value)
		"slot":
			chosen=value
			spell_view=loadout[chosen]
		"learn":
			spell_view=value
			var other:=loadout.find(value)
			if other>=0: chosen=other
			else:
				loadout[chosen]=value
				sound.play("okay",-15.)
		"apply":
			if game and not game.equip(loadout):
				toast("仅可在备战时更换术法",false)
				return
			profile.hand=loadout.duplicate()
			profile.save()
			if game: remember()
			close_panel()
			sound.play("okay",-13.)
		"leave":
			if mode==B.PRACTICE and game.phase not in [B.WIN,B.LOSE]: show_panel("confirm_leave")
			else: go_map()
		"review": go_map(true)
		"advance":
			var id:=level+1
			go_map()
			open_mission(id,B.STORY,pact)
		"restart": show_panel("confirm_restart")
		"again": start_fresh(game.final_drill)
		"yes": confirm()
		"forecast": open_forecast(value if key.contains(":") else -1)
		"flipwave": browse_wave(intel_wave==forecast_wave)
		"intel": forecast_detail=value
		"gift":
			if game.pick(value):
				close_panel()
				remember()
				refresh_forecast()
				start_auto()
		"speed": speed=1 if speed>=3 else speed+1
		"wave": launch()
		"autooff":
			next_timer=-1.
			toast("本波改为手动开战")
		"cancel": end_tool()
		"build","upgrade","branch","focus","sell": tower_action(head,value)
		"bell":
			if tool=="bell": end_tool()
			elif game.bell_free: select_tool("bell")
			else: toast("本波风铃已经使用",false)
		"route":
			if game.ring(value):
				var label:="取消预设" if game.bell<0 else "风铃引向 %s 线"%"AB"[game.bell]
				if game.phase==B.PREP: sound.play("bell")
				end_tool()
				remember()
				toast(label,true,1.23)
		"move":
			if game.move_cd>0: toast("换防冷却中",false)
			elif game.towers.is_empty(): toast("先建一座防御塔",false)
			else: select_tool("move")
		"spell":
			if game.phase==B.PREP: open_book(game.hand.find(value))
			elif arm_spell(value) and value in [5,7]: cast_at(game.trail.exit_pos)
	queue_redraw()

func change_option(id:String):
	profile.options[id]=not profile.options[id]
	profile.save()
	if id=="vibrate": sound.vibration()
	if id=="detail": apply_detail()
	if id=="motion" and board:
		board.motion=profile.options.motion
		fx.motion=board.motion
	if id=="effects": sound.play("okay")
	if id=="auto" and not profile.options.auto: next_timer=-1.

func open_book(slot:=0):
	if game and game.phase!=B.PREP:
		toast("备战时才能更换术法",false)
		return
	loadout=game.hand.duplicate() if game else profile.hand.duplicate()
	chosen=clampi(slot,0,3)
	spell_view=loadout[chosen]
	show_panel("equip")

func confirm():
	match pop:
		"confirm_quit":
			sound.stop_all()
			get_tree().quit()
		"confirm_start": start_fresh()
		"confirm_restart": start_fresh(game.final_drill)
		"confirm_leave": go_map()
		"confirm_refund":
			profile.refund()
			close_panel()
			sound.play("coins")
		"confirm_sell":
			if game.sell(site):
				end_tool()
				remember()
			close_panel()

func tower_action(head:String,id:int):
	if site<0: return
	if head=="sell":
		show_panel("confirm_sell")
		return
	var success:=false
	match head:
		"build": success=game.build(site,id)
		"upgrade":
			if game.towers[site].tier==3: success=game.forge(site)
			else: success=game.upgrade(site)
		"branch": success=game.upgrade(site,id)
		"focus": success=game.refocus(site)
	if success:
		if head!="focus":
			sound.vibration()
			end_tool()
		remember()
		start_auto()
	else: toast("金币不足",false,1.14)

func field_tap(where:Vector2):
	if scene!="battle" or not pop.is_empty() or not game.live(): return
	if tool=="magic":
		var ground:=board.ground(where)
		cast_at(ground)
		return
	var index:=board.select(where)
	if tool=="move":
		if index>=0 and game.towers.has(index):
			if game.station(index):
				sound.vibration()
				end_tool()
				remember()
			else: toast("栗栗正在这座塔上",false)
		else: toast("点一座已建好的塔",false)
		return
	if index<0 or index==site:
		end_tool()
		start_auto()
	else: select_tool("tower" if game.towers.has(index) else "build",index)

func arm_spell(id:int) -> bool:
	if game.phase!=B.LIVE: return false
	if not game.ready_spell(id):
		toast("术法冷却中" if game.cd[id]>0 else "法力不足",false,1.2)
		return false
	select_tool("magic")
	aim=id
	return true

func update_target(screen:Vector2):
	var p:=board.ground(screen)
	aim_world=Vector2(clampf(p.x,-11.,11.),clampf(p.y,-5.98,5.98))
	aiming=true
	aim_valid=absf(p.x)<=11. and absf(p.y)<=5.98 and screen.y<D-133. and screen.y>T+73.

func cast_at(ground:Vector2):
	if aim<0: return
	if game.cast(aim,ground):
		sound.vibration(26)
		end_tool()
		flush_events()
	else:
		if aim==2 and game.ready_spell(aim):
			toast("落雷需要圈内有敌人",false,1.24)
			aiming=false
		else:
			end_tool()
			toast("选择岛内的落点",false,1.24)


func deck(index:int):
	loadout=A.DECKS[index][1].duplicate()
	chosen=0
	spell_view=loadout[0]
	sound.play("okay",-16.)
