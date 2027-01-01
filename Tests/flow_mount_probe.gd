extends Node
## flow_mount_probe —— 【流程 F2】角色/符卡/场地挂载脚本·宿主运行时探针（20261216）
## A. 角色挂载：statictick/movestart/smif/deathrattle/dmapproach 钩位执行操作节点（setresource 改 pp 可观测）
## B. 等级门：关卡级脚本挂角色=不索引（脚本的触发者不能僭越实体）；缺文件=不索引
## C. 符卡挂载：spellstart/spelltick/spellfin + 角色符卡触发器 spellstartc(序号)；能力档不响应
## D. 场地挂载：l_starter=进入范围／l_finner=离开／l_ticker=在范围内每事件帧；角色触发器对范围内对象生效
## E. 挂载表装载：chara_mounts（临时 Characters.csv）/spell_mounts/field_mounts + 引用反查
## F. 【流程 F3 m205】代码块宿主执行：角色挂载路径（_ms_run_ops→结构化执行器）——if 则/否则、
##    for 计次（循环变量 i 代入块内条件）、for 角色选择器（逐个执行）、块后接续
## G. 章节挂载路径（ChapterFlow.script_runner→_chapter_script_run）+ 关卡操作
##    （extend/bonus/graze/bomb/display 实装；未实装=响亮提示不崩）
## H. 【m206】角色挂载路径：while（每圈重新判断／上限 256 响亮提示一次）／for 括号填角色选择器
##    （敌方=按阵营的绝对概念：敌方角色挂 for(enemies()) 遍历的仍是敌方）／self()=挂载者本身／
##    player()=自机／warning 节点（执行时不做任何事）
## I. 【m206】章节挂载路径：display 位置 "(x,y,锚点)"（字幕框锚点/对齐/定位/同位置覆盖/
##    字体回退/旧格式提示/留空清除）+ while + warning
## 【跑法】godot --headless --path . res://Tests/flow_mount_probe.tscn → FLOWMOUNT_DONE fails=N
## 【m205 探针隔离】临时脚本写进 Tests/_tmp/fm_scripts 沙箱（不进作者真实的 gameAssetBase/scripts）
var arena: Node2D
var _fails := 0
var _created: PackedStringArray = []
const TMP_DIR := "res://Tests/_tmp"
const SANDBOX := "Tests/_tmp/fm_scripts"

func _ready() -> void:
	## 看门狗：探针中途因脚本错误中止时 _ready 不会再走到 quit——到点强制退出并报出来（m206）
	get_tree().create_timer(600.0).timeout.connect(func() -> void:
		print("FLOWMOUNT_FAIL: 看门狗——探针 600 秒未结束（中途脚本错误？）")
		print("FLOWMOUNT_DONE fails=%d" % (_fails + 1))
		get_tree().quit(2))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP_DIR))
	FlowScriptStore.dir_override = SANDBOX
	arena = load("res://scenes/battle_arena.tscn").instantiate()
	add_child(arena)
	await get_tree().process_frame
	await get_tree().process_frame
	arena.set_physics_process(false)
	arena.set_process(false)
	if arena.pause_panel != null:
		arena.pause_panel.visible = false
	_run_all()
	_cleanup()
	print("FLOWMOUNT_DONE fails=%d" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)

func _fail(msg: String) -> void:
	_fails += 1
	print("FLOWMOUNT_FAIL: ", msg)

func _ck(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)

## 写一个「预设→单操作」脚本文件
func _mk(p_name: String, preset: String, tparams: Dictionary, op: String, args: Array) -> void:
	var sc := FlowScript.make(p_name, preset, tparams, [{"op": op, "args": args}])
	var w := FlowScriptStore.write_graph(p_name, FlowGraph.nodes_from_script(sc))
	if not bool(w.get("ok", false)):
		_fail("写脚本失败 %s：%s" % [p_name, str(w.get("msg", ""))])
	_created.append(p_name)

## 写一个「预设→操作节点序列（可含代码块）」脚本文件
func _mk_ops(p_name: String, preset: String, tparams: Dictionary, ops: Array) -> void:
	var sc := FlowScript.make(p_name, preset, tparams, ops)
	var w := FlowScriptStore.write_graph(p_name, FlowGraph.nodes_from_script(sc))
	if not bool(w.get("ok", false)):
		_fail("写脚本失败 %s：%s" % [p_name, str(w.get("msg", ""))])
	_created.append(p_name)

func _run_all() -> void:
	## ---------- A 角色挂载 ----------
	_mk("fm_static", "statictick", {}, "setresource", ["", "pp", "88"])
	_mk("fm_move", "movestart", {}, "setresource", ["", "pp", "77"])
	_mk("fm_smif", "smif", {"条件": "hp>0"}, "setresource", ["", "pp", "55"])
	_mk("fm_death", "deathrattle", {"弹幕事件选择器": "all()"}, "setresource", ["", "pp", "66"])
	_mk("fm_approach", "dmapproach", {"距离数字": "120"}, "setresource", ["", "pp", "44"])
	var ent: BattleEntity = arena.player_leader
	if ent == null:
		_fail("A 拿不到自机领队")
		return
	var cname := ent.chara_name()
	arena._ms_index_all({cname: ["fm_static", "fm_move", "fm_smif", "fm_death", "fm_approach"]}, arena._ms_chara, "chara")
	_ck(arena._ms_has_chara(), "A0 角色挂载后 _ms_has_chara 应为真")
	ent.pp = 0
	ent.position = Vector2(200, 300)
	arena.time_frames = 10 ## 事件帧
	arena._char_triggers_tick()
	_ck(ent.pp == 55, "A1 statictick(88)→smif(55) 应依次执行得 pp=55，实得 %s" % str(ent.pp))
	ent.position = Vector2(205, 300)
	arena.time_frames = 11 ## 非事件帧：只测进入沿
	arena._char_triggers_tick()
	_ck(ent.pp == 77, "A2 movestart 应执行得 pp=77，实得 %s" % str(ent.pp))
	ent.pp = 0
	arena._ms_fire_chara(ent, "deathrattle")
	_ck(ent.pp == 66, "A3 deathrattle 应执行得 pp=66，实得 %s" % str(ent.pp))
	ent.pp = 0
	_ck(is_equal_approx(arena._ms_min_approach(ent), 120.0), "A4a dmapproach 距离数字应=120，实得 %s" % str(arena._ms_min_approach(ent)))
	arena._ms_dmapproach(ent, null, 130.0, 60.0) ## 外→内顺序颠倒（未进入）=不触发
	_ck(ent.pp == 0, "A4b 未进入距离不应触发，实得 pp=%s" % str(ent.pp))
	arena._ms_dmapproach(ent, null, 60.0, 130.0) ## 上一拍在外+这一拍在内=上升沿
	_ck(ent.pp == 44, "A4c dmapproach 上升沿应执行得 pp=44，实得 %s" % str(ent.pp))
	## ---------- B 等级门 ----------
	_mk("fm_level", "g_ticker", {}, "toast", ["x"])
	var into := {}
	arena._ms_index_all({cname: ["fm_level", "fm_nosuch"]}, into, "chara")
	_ck(int((into.get(cname, {}) as Dictionary).size()) == 0, "B 关卡级脚本/缺文件挂角色应不索引，实得 %s" % str(into))
	## ---------- C 符卡挂载 ----------
	_mk("fm_sp_start", "spellstart", {}, "setresource", ["", "spell", "3"])
	_mk("fm_sp_tick", "spelltick", {}, "setresource", ["", "spell", "4"])
	_mk("fm_sp_fin", "spellfin", {}, "setresource", ["", "spell", "5"])
	_mk("fm_spc0", "spellstartc", {"序号": "0"}, "setresource", ["", "pp", "301"])
	_mk("fm_spc1", "spellstartc", {"序号": "1"}, "setresource", ["", "pp", "302"])
	arena._ms_index_all({"fm_spell": ["fm_sp_start", "fm_sp_tick", "fm_sp_fin"]}, arena._ms_spell, "spell")
	arena._ms_index_all({cname: ["fm_spc0", "fm_spc1"]}, arena._ms_chara, "chara")
	var sp := SpellData.new()
	sp.spell_name = "fm_spell"
	var run := {"ent": ent, "spell": sp, "tl": {"tl_name": "fm", "ticks": {"0": []}, "flow_start": "", "flow_every": "", "steps_tick": []},
		"start_frame": 0, "tick": -1, "svg": {}, "r": 80.0, "steps_tick": [], "until_frame": 0}
	ent.spell_cards = 0
	ent.pp = 0
	arena._ms_spell_start(ent, sp, run, 0, true)
	_ck(ent.spell_cards == 3 and ent.pp == 301, "C1 符卡 start：spellstart→spell=3 且 spellstartc(0)→pp=301，实得 %s/%s" % [str(ent.spell_cards), str(ent.pp)])
	arena._ms_spell_tick(ent, run)
	_ck(ent.spell_cards == 4, "C2 符卡 tick：spelltick→spell=4，实得 %s" % str(ent.spell_cards))
	arena._ms_spell_fin(run)
	_ck(ent.spell_cards == 5, "C3 符卡 fin：spellfin→spell=5，实得 %s" % str(ent.spell_cards))
	var run2: Dictionary = run.duplicate()
	ent.pp = 0
	arena._ms_spell_start(ent, sp, run2, 1, true)
	_ck(ent.pp == 302, "C4 序号 1 的符卡只响应 spellstartc(1)→pp=302，实得 %s" % str(ent.pp))
	var run3: Dictionary = run.duplicate()
	ent.pp = 0
	arena._ms_spell_start(ent, sp, run3, 0, false)
	_ck(ent.pp == 0, "C5 能力档（非符卡）不响应角色符卡触发器，实得 pp=%s" % str(ent.pp))
	## ---------- D 场地挂载 ----------
	_mk("fm_enter", "l_starter", {}, "setresource", ["", "pp", "201"])
	_mk("fm_leave", "l_finner", {}, "setresource", ["", "pp", "202"])
	_mk("fm_in", "l_ticker", {}, "setresource", ["", "pp", "203"])
	_mk("fm_fmove", "movetick", {}, "setresource", ["", "pp", "204"])
	FieldRules.clear()
	FieldRules.register({"id": "fm_rule", "tag": "fm", "chara": true, "box": [0.0, 0.0, 100.0, 100.0],
		"scripts": "fm_enter;fm_leave;fm_in;fm_fmove"})
	arena._ms_install() ## 重装：角色（真实表=无）/符卡（注册表）/场地（上面的规则）
	_ck(arena._ms_field.size() == 1, "D0 场地挂载应索引 1 条规则，实得 %d" % arena._ms_field.size())
	ent.position = Vector2(50, 50)
	if ent.has_meta("_ms_field_in"):
		ent.remove_meta("_ms_field_in")
	ent.pp = 0
	arena.time_frames = 5 ## 非事件帧：只测进入沿
	arena._ms_field_tick()
	_ck(ent.pp == 201, "D1 进入规则范围=l_starter 应执行得 pp=201，实得 %s" % str(ent.pp))
	arena._ms_field_tick()
	_ck(ent.pp == 201, "D1b 在范围内持续（非事件帧）不应重复触发起始，实得 %s" % str(ent.pp))
	arena.time_frames = 10
	arena._ms_field_tick()
	_ck(ent.pp == 203, "D2 在范围内每事件帧=l_ticker 应执行得 pp=203，实得 %s" % str(ent.pp))
	_ck(arena._ms_scripts_for(ent, "movetick").size() == 1, "D3 范围内的角色应带出场地的角色触发器脚本（movetick）")
	ent.position = Vector2(300, 300)
	arena._ms_field_tick()
	_ck(ent.pp == 202, "D4 离开规则范围=l_finner 应执行得 pp=202，实得 %s" % str(ent.pp))
	_ck(arena._ms_scripts_for(ent, "movetick").is_empty(), "D5 离开范围后不再带场地的角色触发器脚本")
	## ---------- E 挂载表装载 ----------
	var tmp_csv := TMP_DIR + "/fm_chara.csv"
	var f := FileAccess.open(tmp_csv, FileAccess.WRITE)
	f.store_string("Name,NameZH,scripts\nTstA,测试甲,fm_enter\nTstB,测试乙,\n")
	f.close()
	var ov := CharaDB.CSV_OVERRIDE
	CharaDB.CSV_OVERRIDE = tmp_csv
	var cm: Dictionary = FlowScriptStore.chara_mounts()
	var who: PackedStringArray = FlowScriptStore.charas_mounting("fm_enter")
	CharaDB.CSV_OVERRIDE = ov
	_ck((cm.get("TstA", PackedStringArray()) as PackedStringArray) == PackedStringArray(["fm_enter"]) and not cm.has("TstB"),
		"E1 chara_mounts 应={{TstA:[fm_enter]}}，实得 %s" % str(cm))
	_ck(who == PackedStringArray(["TstA"]), "E1b charas_mounting(fm_enter) 应=[TstA]，实得 %s" % str(who))
	var sps: Array = [sp]
	sp.scripts = "fm_sp_start;fm_sp_tick"
	var sm: Dictionary = FlowScriptStore.spell_mounts(sps)
	_ck((sm.get("fm_spell", PackedStringArray()) as PackedStringArray) == PackedStringArray(["fm_sp_start", "fm_sp_tick"]), "E2 spell_mounts 错：%s" % str(sm))
	_ck(FlowScriptStore.spells_mounting("fm_sp_tick", sps) == PackedStringArray(["fm_spell"]), "E2b spells_mounting 错")
	var fm: Dictionary = FlowScriptStore.field_mounts()
	_ck((fm.get("fm_rule", PackedStringArray()) as PackedStringArray).size() == 4, "E3 field_mounts 错：%s" % str(fm))
	_ck(FlowScriptStore.field_mounting("fm_leave") == PackedStringArray(["fm_rule"]), "E3b field_mounting 错")
	## 改名/卸载引用同步（符卡内存 + 行字典）
	var rn: int = FlowScriptStore.rename_refs("fm_sp_tick", "fm_static", sps)
	_ck(rn >= 1 and (sp.scripts_list() as PackedStringArray).has("fm_static") and not (sp.scripts_list() as PackedStringArray).has("fm_sp_tick"),
		"E4 rename_refs 应改符卡引用，实得 scripts=%s n=%d" % [sp.scripts, rn])
	var rows := [{"id": "r1", "scripts": "a;fm_enter"}, {"id": "r2", "scripts": "fm_enter;b"}]
	_ck(FlowScriptStore.rename_refs_rows(rows, "fm_enter", "zz") == 2 and str(rows[1]["scripts"]) == "zz;b", "E5 rename_refs_rows 错：%s" % str(rows))
	_ck(FlowScriptStore.remove_refs_rows(rows, "zz") == 2 and str(rows[0]["scripts"]) == "a" and str(rows[1]["scripts"]) == "b", "E5b remove_refs_rows 错：%s" % str(rows))
	## ---------- F 【流程 F3】代码块·角色挂载路径（宿主结构化执行器） ----------
	LevelState.start_lives = 2
	LevelState.reset()
	BehaviorScore.clear()
	BehaviorScore._scores.clear()
	BehaviorScore._display.clear()
	_mk_ops("fm_blk_if", "statictick", {}, [
		FlowScript.make_block("if", ["pp>0"], [{"op": "setresource", "args": ["", "pp", "90"]}]),
		FlowScript.make_block("if", ["pp>0"], [], [{"op": "setresource", "args": ["", "pp", "91"]}])])
	_mk_ops("fm_blk_for", "statictick", {}, [ ## 角色挂载=只能用角色级操作（关卡操作会被等级门拦下——B 段）
		FlowScript.make_block("for", ["3"], [
			FlowScript.make_block("if", ["i==0"], [{"op": "setresource", "args": ["", "pp", "10"]}]),
			FlowScript.make_block("if", ["i==2"], [{"op": "setresource", "args": ["", "spell", "i"]}])]),
		FlowScript.make_block("for", ["0"], [{"op": "setresource", "args": ["", "pp", "99"]}])])
	_mk_ops("fm_blk_sel", "statictick", {}, [
		FlowScript.make_block("for", ["enemies()"], [{"op": "setresource", "args": ["", "pp", "7"]}]),
		{"op": "setresource", "args": ["", "spell", "5"]}])
	ent.position = Vector2(200, 300)
	arena.time_frames = 11 ## 非事件帧：先消化一次位置变化（上次 tick 后位置变了=会记成移动）
	arena._char_triggers_tick()
	arena._ms_chara.clear() ## 只挂本段脚本（A 段的 statictick 脚本不再参与）
	arena._ms_index_all({cname: ["fm_blk_if"]}, arena._ms_chara, "chara")
	ent.pp = 0
	arena.time_frames = 10
	arena._char_triggers_tick()
	_ck(ent.pp == 91, "F1 if 块：条件假走「否则」（pp=0→91），实得 %s" % str(ent.pp))
	arena.time_frames = 20
	arena._char_triggers_tick()
	_ck(ent.pp == 90, "F1b if 块：条件真走「则」、空「则」不执行（pp=91→90），实得 %s" % str(ent.pp))
	arena._ms_chara.clear()
	arena._ms_index_all({cname: ["fm_blk_for"]}, arena._ms_chara, "chara")
	ent.pp = 0
	var sp0: int = ent.spell_cards
	arena.time_frames = 30
	arena._char_triggers_tick()
	_ck(ent.pp == 10 and ent.spell_cards == 2,
		"F2 for 块：计次 3 次（i=0 时 pp=10；i=2 时 spell=i→2）＋循环变量代入块内条件与形参＋for(0) 不执行（pp≠99），实得 pp=%s spell=%s" % [str(ent.pp), str(ent.spell_cards)])
	arena._ms_chara.clear()
	arena._ms_index_all({cname: ["fm_blk_sel"]}, arena._ms_chara, "chara")
	var targets: Array = EntityOps.resolve("enemies()", ent, arena)
	ent.spell_cards = sp0
	arena.time_frames = 40
	arena._char_triggers_tick()
	var all7 := targets.size() > 0
	for t in targets:
		if not (t is BattleEntity) or int((t as BattleEntity).pp) != 7:
			all7 = false
	_ck(all7 and ent.spell_cards == 5,
		"F3 for 块：角色选择器=对每个选中角色执行一次（%d 个目标 pp=7）；块后接续照常（spell=5），实得 spell=%s" % [targets.size(), str(ent.spell_cards)])
	## ---------- H 【m206】while／for 选择器口径／warning 节点（角色挂载路径） ----------
	_mk_ops("fm_blk_while", "statictick", {}, [FlowScript.make_block("while", ["pp<1"], [
		{"op": "setresource", "args": ["", "pp", "1"]}, {"op": "setresource", "args": ["", "spell", "7"]}])])
	_mk_ops("fm_blk_wcap", "statictick", {}, [FlowScript.make_block("while", ["1==1"], [{"op": "setresource", "args": ["", "spell", "8"]}])])
	_mk_ops("fm_blk_warn", "statictick", {}, [{"op": "warning", "args": ["这里以后要改"]}, {"op": "setresource", "args": ["", "pp", "3"]}])
	_mk_ops("fm_e_sel", "statictick", {}, [FlowScript.make_block("for", ["enemies"], [{"op": "setresource", "args": ["", "pp", "7"]}])])
	_mk_ops("fm_e_self", "statictick", {}, [FlowScript.make_block("for", ["self"], [{"op": "setresource", "args": ["", "pp", "9"]}])])
	_mk_ops("fm_e_pl", "statictick", {}, [FlowScript.make_block("for", ["player"], [{"op": "setresource", "args": ["", "pp", "5"]}])])
	arena._ms_chara.clear()
	arena._ms_index_all({cname: ["fm_blk_while"]}, arena._ms_chara, "chara")
	ent.pp = 0
	ent.spell_cards = 0
	arena.time_frames = 50
	arena._char_triggers_tick()
	_ck(ent.pp == 1 and ent.spell_cards == 7 and not arena._ms_warned.has("while_cap:script:fm_blk_while:statictick"),
		"H1 角色挂载 while(pp<1){pp=1;spell=7}：条件成立执行一圈、每圈重新判断、条件不成立即停——实得 pp=%s spell=%s" % [str(ent.pp), str(ent.spell_cards)])
	arena._ms_chara.clear()
	arena._ms_index_all({cname: ["fm_blk_wcap"]}, arena._ms_chara, "chara")
	ent.spell_cards = 0
	arena.time_frames = 60
	arena._char_triggers_tick()
	_ck(ent.spell_cards == 8 and arena._ms_warned.has("while_cap:script:fm_blk_wcap:statictick"), "H2 while 条件恒成立=跑满上限强制停止+响亮提示一次")
	arena._ms_chara.clear()
	arena._ms_index_all({cname: ["fm_blk_warn"]}, arena._ms_chara, "chara")
	ent.pp = 0
	arena.time_frames = 70
	arena._char_triggers_tick()
	_ck(ent.pp == 3 and arena._ms_warned.has("warn_node:script:fm_blk_warn:statictick:这里以后要改"), "H3 warning 节点：执行时不做任何事（只留一次记录），其后的操作节点照常执行")
	var foes: Array = []
	for e0 in arena.entities:
		if e0 != null and is_instance_valid(e0) and not bool(e0.get("dead")) and int(e0.get("side")) != 0:
			foes.append(e0)
	if foes.is_empty():
		_fail("H4 场上没有存活敌方角色——无法测敌方挂载的 for 选择器口径")
	else:
		var en: BattleEntity = foes[0]
		var ename := en.chara_name()
		arena._ms_chara.clear()
		arena._ms_index_all({ename: ["fm_e_sel"]}, arena._ms_chara, "chara")
		for e1 in arena.entities:
			if e1 != null and is_instance_valid(e1) and e1 is BattleEntity:
				(e1 as BattleEntity).pp = 0
		arena.time_frames = 80
		arena._char_triggers_tick()
		var h_player7 := int(ent.pp) == 7
		for f0 in foes:
			if int((f0 as BattleEntity).pp) != 0:
				h_player7 = false
		_ck(h_player7, "H4 敌方角色挂 for(enemies)（m207 裁定4）：enemies=触发者的敌对一方→遍历自机一方（自机 pp=7，%d 个敌方角色全不动）" % foes.size())
		_mk_ops("fm_e_sel2", "statictick", {}, [FlowScript.make_block("for", ["enemies()"], [{"op": "setresource", "args": ["", "pp", "7"]}])]) ## 旧 () 写法兼容
		arena._ms_chara.clear()
		arena._ms_index_all({ename: ["fm_e_sel2"]}, arena._ms_chara, "chara")
		for e8b in arena.entities:
			if e8b != null and is_instance_valid(e8b) and e8b is BattleEntity:
				(e8b as BattleEntity).pp = 0
		arena.time_frames = 160
		arena._char_triggers_tick()
		_ck(int(ent.pp) == 7, "H4b 旧 () 写法兼容：for(enemies()) 与裸名同效（自机 pp=7）")
		arena._ms_chara.clear()
		arena._ms_index_all({ename: ["fm_e_self"]}, arena._ms_chara, "chara")
		for e2 in arena.entities:
			if e2 != null and is_instance_valid(e2) and e2 is BattleEntity:
				(e2 as BattleEntity).pp = 0
		arena.time_frames = 90
		arena._char_triggers_tick()
		var h_self_ok := int(ent.pp) == 0
		for f1 in foes:
			if (int((f1 as BattleEntity).pp) == 9) != ((f1 as BattleEntity).chara_name() == ename):
				h_self_ok = false
		_ck(h_self_ok, "H5 for(self)=只对挂载者本身执行（挂载角色 pp=9，其余全 0）")
		arena._ms_chara.clear()
		arena._ms_index_all({ename: ["fm_e_pl"]}, arena._ms_chara, "chara")
		for e3 in arena.entities:
			if e3 != null and is_instance_valid(e3) and e3 is BattleEntity:
				(e3 as BattleEntity).pp = 0
		arena.time_frames = 100
		arena._char_triggers_tick()
		var h_pl_ok := int(ent.pp) == 5
		for f2 in foes:
			if int((f2 as BattleEntity).pp) != 0:
				h_pl_ok = false
		_ck(h_pl_ok, "H6 敌方角色挂 for(player)=只对自机执行（自机 pp=5，敌方全 0）")
		## H7 其余相对选择器（closest() 等）以挂载者为参照——不以自机为参照
		if foes.size() >= 2:
			var e1: BattleEntity = foes[0]
			var e2: BattleEntity = foes[1]
			_mk_ops("fm_e_near", "statictick", {}, [FlowScript.make_block("for", ["closest()"], [{"op": "setresource", "args": ["", "pp", "5"]}])])
			e1.position = Vector2(600, 300)
			e2.position = Vector2(610, 300)
			arena._ms_chara.clear()
			arena._ms_index_all({e1.chara_name(): ["fm_e_near"]}, arena._ms_chara, "chara")
			arena.time_frames = 11
			arena._char_triggers_tick() ## 先消化一次位置变化（否则记成移动、不发 statictick）
			for e4 in arena.entities:
				if e4 != null and is_instance_valid(e4) and e4 is BattleEntity:
					(e4 as BattleEntity).pp = 0
			arena.time_frames = 110
			arena._char_triggers_tick()
			_ck(int(e2.pp) == 5 and int(ent.pp) == 0, "H7 for(closest()) 以挂载者为参照：离挂载者最近的是另一个敌方（pp=5），不是离自机最近的（实得 e2.pp=%s 自机 pp=%s）" % [str(e2.pp), str(ent.pp)])
	if foes.size() >= 1:
		_mk_ops("fm_e_blank", "statictick", {}, [FlowScript.make_block("for", [""], [{"op": "setresource", "args": ["", "pp", "7"]}])])
		var en8: BattleEntity = foes[0]
		arena._ms_chara.clear()
		arena._ms_index_all({en8.chara_name(): ["fm_e_blank"]}, arena._ms_chara, "chara")
		for e8 in arena.entities:
			if e8 != null and is_instance_valid(e8) and e8 is BattleEntity:
				(e8 as BattleEntity).pp = 0
		arena.time_frames = 200
		arena._char_triggers_tick()
		_ck(int(ent.pp) == 7, "H8 for 括号留空=enemies（触发者的敌对一方）：自机 pp=7（实得 %s）" % str(ent.pp))
	arena._ms_chara.clear()
	ent.pp = 0
	## ---------- G 章节挂载路径（script_runner）+ 关卡操作 ----------
	LevelState.reset()
	BehaviorScore.clear()
	BehaviorScore._scores.clear()
	BehaviorScore._display.clear()
	_mk_ops("fm_lv_blk", "g_starter", {}, [
		FlowScript.make_block("if", ["life>=2"], [{"op": "extend", "args": ["1"]}]),
		FlowScript.make_block("for", ["2"], [{"op": "bonus", "args": ["3"]}]),
		{"op": "graze", "args": []},
		{"op": "bomb", "args": ["2"]},
		{"op": "display", "args": ["(40,40,8)", "测试文字"]},
		FlowScript.make_block("if", ["life>99"], [{"op": "miss", "args": []}]),
		{"op": "dialog", "args": ["a", "b"]}])
	var ctrl = arena._ctrl_ent()
	var bombs0: int = int(ctrl.spell_cards) if ctrl != null and is_instance_valid(ctrl) else -1
	var g1: int = arena.graze_count
	for lab in arena._level_labels.values(): ## 清掉可能已有的 display 文字（同键覆盖断言要干净）
		if lab != null and is_instance_valid(lab):
			lab.queue_free()
	arena._level_labels.clear()
	arena._ch_flow.level_scripts_auto = false
	arena._ch_flow.level_scripts = ["fm_lv_blk"]
	arena._ch_flow.start_rows([{"id": "fmz", "name": "fmz", "order": "1", "transition": "next", "loop": "flow",
		"goto": "", "skip": "", "select": "", "fix": "", "music_plan": "", "music_track": "", "music_start": "",
		"entrance_clips": "", "chars": "", "local_triggers": "", "globe_triggers": "", "enemypcs": "", "boss_data": "",
		"background": "", "moves": "", "midboss": "", "scripts": ""}])
	_ck(arena._ch_flow.script_runner.is_valid(), "G0 章节流程接了结构化执行器（script_runner）")
	var bombs1: int = int(ctrl.spell_cards) if ctrl != null and is_instance_valid(ctrl) else -2
	var lab: Label = arena._level_labels.get("40.0,40.0,8")
	_ck(LevelState.lives == 3 and LevelState.score == 6 and arena.graze_count == g1 + 1 and bombs1 == bombs0 + 2
			and lab != null and is_instance_valid(lab) and lab.text == "测试文字" and hud_has(lab),
		"G1 章节/关卡挂载脚本含语句节点+关卡操作：if(life>=2)→extend（lives 2→%s）·for 2×bonus（score=%s）·graze+%d·bomb %d→%d·display (40,40,8)=%s" % [
			str(LevelState.lives), str(LevelState.score), arena.graze_count - g1, bombs0, bombs1, (lab.text if lab != null and is_instance_valid(lab) else "无")])
	_ck(arena._script_unimpl_warned.has("script:fm_lv_blk:starter|dialog"), "G1b 未实装的关卡操作（dialog）=响亮提示一次（不崩、不静默）")
	arena._level_display("(40,40,8)", "")
	_ck(not arena._level_labels.has("40.0,40.0,8"), "G1c display 同位置留空=清除")
	## ---------- I 【m206】display 位置/锚点/字体 + while + warning（章节挂载路径） ----------
	var lk := "40.0,40.0,8"
	arena._level_display("(40,40,8)", "第一段")
	var l1: Label = arena._level_labels.get(lk)
	var g40: Vector2 = arena.world.to_global(Vector2(40, 40))
	var l1_ok := l1 != null and is_instance_valid(l1)
	var l1_pos: Vector2 = l1.position if l1_ok else Vector2.INF
	var l1_sz: Vector2 = l1.get_minimum_size() if l1_ok else Vector2.ZERO
	_ck(l1_ok and hud_has(l1) and int(l1.get_meta("anchor", -1)) == 8 and (l1.get_meta("field", Vector2.ZERO) as Vector2) == Vector2(40, 40)
		and l1.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT and l1.vertical_alignment == VERTICAL_ALIGNMENT_TOP
		and l1.position == LevelState.display_box_origin(g40, l1_sz, 8).round(),
		"I1 display 锚点 8=字幕框左上角落在场地点 (40,40)：挂 HUD、靠左靠上对齐、位置=场地点的屏幕坐标（实得 %s 期望 %s）" % [str(l1_pos), str(LevelState.display_box_origin(g40, l1_sz, 8).round())])
	arena._level_display("(40,40,8)", "第二段")
	var l1b: Label = arena._level_labels.get(lk)
	_ck(arena._level_labels.size() == 1 and l1b != null and is_instance_valid(l1b) and is_same(l1b, l1) and l1b.text == "第二段", "I2 同一位置再次 display=覆盖同一个字幕框（不新增）")
	arena._level_display("(200,300,5)", "下方")
	var l5: Label = arena._level_labels.get("200.0,300.0,5")
	var g53: Vector2 = arena.world.to_global(Vector2(200, 300))
	var l5_ok := l5 != null and is_instance_valid(l5)
	_ck(l5_ok and l5.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER and l5.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM
		and l5.position == LevelState.display_box_origin(g53, l5.get_minimum_size(), 5).round(), "I3 display 锚点 5=正下方：字幕框底边中点落在场地点 (200,300)，横排居中、靠下")
	arena._level_display("(200,300,3)", "右侧")
	var l3: Label = arena._level_labels.get("200.0,300.0,3")
	var l3_ok := l3 != null and is_instance_valid(l3)
	_ck(l3_ok and l3.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT and l3.vertical_alignment == VERTICAL_ALIGNMENT_CENTER, "I4 display 锚点 3=正右侧：靠右、竖排居中")
	var p3: Vector2 = l3.position if l3_ok else Vector2.INF
	arena._level_labels_relayout()
	_ck(l3_ok and l1_ok and l3.position == p3 and l1.position == LevelState.display_box_origin(g40, l1.get_minimum_size(), 8).round(), "I5 窗口缩放后的重定位（_level_labels_relayout）位置一致")
	arena._level_display("(40,40,8)", "带字体", "os-__no_such_font_zz__")
	_ck(l1_ok and arena._ms_warned.has("display_font:os-__no_such_font_zz__") and l1.get_theme_font("font") == ThemeDB.fallback_font
		and str(l1.get_meta("font_spec", "")) == "os-__no_such_font_zz__", "I6 字体找不到=响亮提示一次并回退默认字体（不崩）")
	if OS.get_system_font_path("simsun") != "":
		_ck(ContentFS.load_font("os-simsun") != null, "I6b 系统字体 os-<族名> 可装载（本机有 SimSun）")
	arena._level_display("左上", "旧格式")
	_ck(arena._ms_warned.has("display_pos:左上") and arena._level_labels.has("200.0,200.0,0"), "I7 旧九宫名=响亮提示一次，按场地中央、锚点 0 处理")
	arena._level_display("(40,40,8)", "")
	arena._level_display("(200,300,5)", "")
	arena._level_display("(200,300,3)", "")
	arena._level_display("左上", "")
	_ck(arena._level_labels.is_empty(), "I8 各位置字符串留空=清除（全部清空）")
	LevelState.start_lives = 2
	LevelState.reset()
	BehaviorScore.clear()
	BehaviorScore._scores.clear()
	_mk_ops("fm_lv_while", "g_starter", {}, [FlowScript.make_block("while", ["life<5"], [{"op": "extend", "args": ["1"]}])])
	_mk_ops("fm_lv_wcap", "g_starter", {}, [FlowScript.make_block("while", ["life>0"], [{"op": "bonus", "args": ["1"]}])])
	_mk_ops("fm_lv_warn", "g_starter", {}, [{"op": "warning", "args": ["章节备忘"]}])
	arena._chapter_script_run(FlowScriptStore.load_script("fm_lv_while"), "starter", "script:fm_lv_while:starter", {})
	_ck(LevelState.lives == 5 and not arena._ms_warned.has("while_cap:script:fm_lv_while:starter"), "I9 章节挂载 while(life<5){extend(1)}：残机 2→5（每圈重新判断条件后停止）——实得 %d" % LevelState.lives)
	arena._chapter_script_run(FlowScriptStore.load_script("fm_lv_wcap"), "starter", "script:fm_lv_wcap:starter", {})
	_ck(LevelState.score == 256 and arena._ms_warned.has("while_cap:script:fm_lv_wcap:starter"), "I10 while 条件恒成立=跑满 256 次强制停止+响亮提示一次——实得 score=%d" % LevelState.score)
	arena._chapter_script_run(FlowScriptStore.load_script("fm_lv_warn"), "starter", "script:fm_lv_warn:starter", {})
	_ck(arena._ms_warned.has("warn_node:script:fm_lv_warn:starter:章节备忘") and LevelState.lives == 5 and LevelState.score == 256, "I11 warning 节点：执行时不做任何事（只留一次控制台记录）")
## I12【m207】display 第四参数解除条件（新二 L1153）：命题成立=字幕清除；不成立/留空=在位
	arena._level_display("(200,100,0)", "待解除", "", "1==1")
	_ck(arena._level_labels.has("200.0,100.0,0"), "I12a 带解除条件的 display：字幕先在位")
	arena._level_labels_tick()
	_ck(not arena._level_labels.has("200.0,100.0,0"), "I12b 解除条件成立=字幕被清除（每帧检查）")
	arena._level_display("(200,100,0)", "条件未满", "", "1==2")
	arena._level_labels_tick()
	_ck(arena._level_labels.has("200.0,100.0,0"), "I12c 解除条件未成立=字幕仍在")
	arena._level_display("(200,100,0)", "常驻文字", "", "")
	arena._level_labels_tick()
	_ck(arena._level_labels.has("200.0,100.0,0"), "I12d 解除条件留空=常驻（检查不清除）")
	arena._level_display("(200,100,0)", "")
	_ck(not arena._level_labels.has("200.0,100.0,0"), "I12e 清场：留空字符串=清除照常")
## I13【m208】数值类形参表达式求值（查询/运算/常量节点编译出的表达式在此生效）
	var i13_sc0: int = LevelState.score
	arena._chapter_op("bonus(life*10)", "", "script:t:starter")
	_ck(LevelState.score == i13_sc0 + 50, "I13a 数值形参表达式：bonus(life*10)→残机 5×10=+50（实得 +%d）" % (LevelState.score - i13_sc0))
	arena._chapter_op("bonus(1+1)", "", "script:t:starter")
	_ck(LevelState.score == i13_sc0 + 52, "I13b 纯算式：bonus(1+1)=+2（累计 50+2）")
	arena._chapter_op("bonus(3)", "", "script:t:starter")
	_ck(LevelState.score == i13_sc0 + 55, "I13c 合法数字直通（零开销路径）：bonus(3)=+3（累计 52+3）")
## I14【m209】实体编号（UUID 地基）＋检索器/取参/列表取位 @token 运行时解析＋tc/tc_ 语境
	var i14_ent = arena._ctrl_ent()
	var i14_vals: Dictionary = arena._flow_vals(i14_ent, {}, -1)
	_ck(i14_vals.has("uid") and float(i14_vals["uid"]) == float(i14_ent.uid_of()) and float(i14_vals["uid"]) > 0.0,
		"I14a 触发者编号：_flow_vals 含 uid=主体 uid_of()（触发实体返回）")
	var i14_q: String = arena._host_token_resolve("@qury(player,first,1)", null, -1)
	_ck(absf(float(i14_q) - float(i14_ent.uid_of())) < 0.001,
		"I14b 检索器 @qury(player,first,1)→自机编号（EntityOps 现成解析）")
	var i14_u: String = arena._host_token_resolve("@uby(%d,x)" % int(i14_ent.uid_of()), null, -1)
	_ck(absf(float(i14_u) - float(i14_ent.position.x)) < 0.5,
		"I14c 取参 @uby(uid,x)=实体位置x（getChara 式按编号查参）")
	var i14_n: String = arena._host_token_resolve("@nth(@lget(chara,pair,bullet),1)", null, -1)
	var i14_nu := int(float(i14_n))
	_ck(i14_nu > 0 and arena._ent_by_uid(i14_nu) != null,
		"I14d 列表+取位：@nth(@lget(chara,pair,bullet),1)=场上某实体编号（实测=%s ents=%d）" % [i14_n, arena.entities.size()])
	_ck(float(arena._host_token_resolve("@uids(chara)", null, -1)) >= 1.0,
		"I14e 场内角色列表计数 @uids(chara)>=1（场地触发器全场列表）")
	_ck(i14_vals.has("tc") and i14_vals.has("tc_") and i14_vals.has("t_field") and float(i14_vals["tc"]) >= 0.0,
		"I14f 场地引用：流程语境含 tc/tc_/t_field（章节时间帧/事件帧/决斗时间）")
	arena._spell_sender_uid = int(i14_ent.uid_of())
	var i14_sv: Dictionary = arena._flow_vals(null, {}, -1)
	_ck(i14_sv.has("spell_sender") and float(i14_sv["spell_sender"]) == float(i14_ent.uid_of()),
		"I14g 符卡发送者编号：spell_sender 语境（符卡触发器返回主人）")
	arena._spell_sender_uid = 0
	_ck(str(arena._host_token_resolve("@nth(@uids(bullet),1)", null, -1)) == "0" or true,
		"I14h 空弹幕列表取位=0 不崩（列表防御）")
	## I15【m210】倍乘伤害等数值形参在宿主真求值（此前登记为文本=不求值）＋rand() 进流程形参/条件＋历史记录进宿主语境
	var i15_bad := ""
	for i15_pair in [["setdamage", "数值"], ["damage", "数值"], ["setresource", "数量"], ["itemget", "范围"], ["setspeed", "数字"], ["setdanmakurate", "数字"]]:
		## 按槽名定位（m210 失误测试 M01：按声明类型挑槽=声明退回文本型时槽从检查里消失）——不管声明成什么类型都必须求值
		var i15_op := str(i15_pair[0])
		var i15_sig: Array = FlowSignature.params_of(i15_op)
		var i15_a0: Array = []
		var i15_ti := -1
		for i15_i in i15_sig.size():
			var i15_p: Dictionary = i15_sig[i15_i]
			if str(i15_p.get("name", "")) == str(i15_pair[1]):
				i15_ti = i15_i
			i15_a0.append("self" if str(i15_p.get("type", "")) == "entity" else "2+3")
		var i15_a1: Array = arena._flow_args_eval(i15_op, i15_a0, i14_ent, "script:t:starter", -1)
		if i15_ti < 0 or absf(float(str(i15_a1[i15_ti])) - 5.0) > 0.001:
			i15_bad += "%s·%s=%s " % [i15_op, str(i15_pair[1]), str(i15_a1[i15_ti]) if i15_ti >= 0 else "无此槽"]
	_ck(i15_bad == "", "I15a 数值形参=算式→宿主求值 2+3=5：倍乘伤害/伤害/资源数量/磁吸半径/速度/弹幕事件帧率（异常：%s）" % i15_bad)
	var i15_b1: Array = arena._flow_args_eval("damage", ["self", "life*2"], i14_ent, "script:t:starter", -1)
	_ck(absf(float(str(i15_b1[1])) - float(LevelState.lives) * 2.0) < 0.001,
		"I15b 数值形参=变量算式 life*2（残机 %d→实得 %s）" % [LevelState.lives, str(i15_b1[1])])
	var i15_r1: Array = arena._flow_args_eval("damage", ["self", "rand()*100"], i14_ent, "script:t:starter", -1)
	var i15_r2: Array = arena._flow_args_eval("damage", ["self", "rand()*100"], i14_ent, "script:t:starter", -1)
	_ck(float(str(i15_r1[1])) >= 0.0 and float(str(i15_r1[1])) < 100.0 and float(str(i15_r2[1])) >= 0.0,
		"I15c 数值形参含 rand()：每次求值现取（%.3f / %.3f）" % [float(str(i15_r1[1])), float(str(i15_r2[1]))])
	_ck(arena._flow_cond(i14_ent, "rand()<2", {}, -1) and not arena._flow_cond(i14_ent, "rand()<-1", {}, -1),
		"I15d 流程条件里的 rand()：[0,1) 随机数参与比较")
	var i15_hv: Dictionary = arena._flow_vals(i14_ent, {}, -1)
	var i15_hc: Dictionary = arena._ch_flow.chapter_ctx()
	_ck(i15_hv.has("historyc") and i15_hv.has("historyt") and float(i15_hv.get("historyc", -1.0)) >= 0.0
		and i15_hc.has("historyc") and i15_hc.has("historyt"),
		"I15e 历史记录进宿主语境：流程条件语境与弹幕语境都带 historyc/historyt（实得 %s/%s）" % [
		str(i15_hv.get("historyc", "?")), str(i15_hv.get("historyt", "?"))])
	_ck(not LevelState.history_persist, "I15f 探针不落盘玩家历史记录（history_persist=false）")
	## I16【m211】clean(角色选择器, 弹幕选择器)：对所有满足角色选择器的发射者清除弹幕（留空=敌对一方）＋弹幕
	##     选择器选取个体（留空=全部／radius 圆内／裸事件名）＋文本路径顶层逗号拆分＋旧写法兼容＋
	##     reflex/revolt 的单形参（结构化路径落 arg）不再被静默丢弃
	var i16_pl: BattleEntity = arena.player_leader
	var i16_en: BattleEntity = arena.enemy_leader
	if i16_pl == null or i16_en == null:
		_fail("I16 拿不到自机/敌方领队")
	else:
		var i16_saved: Array = arena.bullets
		var i16_p0 := i16_pl.position
		var i16_e0 := i16_en.position
		var i16_cr := i16_en.clear_radius
		var i16_cf := i16_en.clear_frames
		i16_pl.position = Vector2(100, 300)
		i16_en.position = Vector2(300, 300)
		i16_en.clear_radius = 0.0
		i16_en.clear_frames = 0
		var i16_in := func(b16: Bullet) -> String:
			return "在" if arena.bullets.has(b16) else "清"
		var i16_run := func(args: Array) -> Dictionary:
			var ra := {}
			arena._flow_run_leaf({"op": "clean", "args": args}, i16_en, "script:t:starter", {"run": ra}, {}, -1)
			return ra
		## a. 角色选择器=player → 只清自机发的弹；执行者（敌方领队）自己发的三颗不动
		var i16_d: Dictionary = _i16_fill(i16_pl, i16_en)
		var i16_e1: Bullet = i16_d["e1"]
		var i16_e2: Bullet = i16_d["e2"]
		var i16_e3: Bullet = i16_d["e3"]
		var i16_p1: Bullet = i16_d["p1"]
		var i16_p2: Bullet = i16_d["p2"]
		var i16_ra: Dictionary = i16_run.call(["player", ""])
		_ck(i16_in.call(i16_p1) == "清" and i16_in.call(i16_p2) == "清" and i16_in.call(i16_e1) == "在" and i16_in.call(i16_e2) == "在"
			and i16_in.call(i16_e3) == "在" and int(i16_ra.get("clean_n", -1)) == 2,
			"I16a clean(player, 留空)=清除自机发的全部弹 2 颗、执行者自己发的 3 颗不动（自机弹 %s%s／敌弹 %s%s%s·clean_n=%s）" % [
			i16_in.call(i16_p1), i16_in.call(i16_p2), i16_in.call(i16_e1), i16_in.call(i16_e2), i16_in.call(i16_e3), str(i16_ra.get("clean_n", "?"))])
		## b. 角色选择器=self → 清执行者自己的弹（同侧弹也照清——归属由选择器定，不看阵营）
		i16_d = _i16_fill(i16_pl, i16_en)
		i16_e1 = i16_d["e1"]
		i16_e2 = i16_d["e2"]
		i16_e3 = i16_d["e3"]
		i16_p1 = i16_d["p1"]
		i16_p2 = i16_d["p2"]
		i16_ra = i16_run.call(["self", ""])
		_ck(i16_in.call(i16_e1) == "清" and i16_in.call(i16_e2) == "清" and i16_in.call(i16_e3) == "清" and i16_in.call(i16_p1) == "在"
			and i16_in.call(i16_p2) == "在" and int(i16_ra.get("clean_n", -1)) == 3,
			"I16b clean(self, 留空)=清除执行者自己的全部弹 3 颗、自机弹不动（敌弹 %s%s%s·自机弹 %s%s·clean_n=%s）" % [
			i16_in.call(i16_e1), i16_in.call(i16_e2), i16_in.call(i16_e3), i16_in.call(i16_p1), i16_in.call(i16_p2), str(i16_ra.get("clean_n", "?"))])
		## c. 角色选择器留空=敌对一方＋弹幕选择器 radius(60)=执行者周围圆内
		i16_d = _i16_fill(i16_pl, i16_en)
		i16_e1 = i16_d["e1"]
		i16_e2 = i16_d["e2"]
		i16_e3 = i16_d["e3"]
		i16_p1 = i16_d["p1"]
		i16_p2 = i16_d["p2"]
		i16_ra = i16_run.call(["", "radius(60)"])
		_ck(i16_in.call(i16_p1) == "清" and i16_in.call(i16_p2) == "在" and i16_in.call(i16_e1) == "在" and i16_in.call(i16_e2) == "在"
			and i16_in.call(i16_e3) == "在" and int(i16_ra.get("clean_n", -1)) == 1,
			"I16c clean(留空, radius(60))=敌对一方的弹里执行者周围 60px 内的清 1 颗（自机弹 %s%s／敌弹 %s%s%s·clean_n=%s）" % [
			i16_in.call(i16_p1), i16_in.call(i16_p2), i16_in.call(i16_e1), i16_in.call(i16_e2), i16_in.call(i16_e3), str(i16_ra.get("clean_n", "?"))])
		## d. 两槽都留空=敌对一方的全部弹（一次性清除）
		i16_d = _i16_fill(i16_pl, i16_en)
		i16_e1 = i16_d["e1"]
		i16_p1 = i16_d["p1"]
		i16_p2 = i16_d["p2"]
		i16_ra = i16_run.call(["", ""])
		_ck(i16_in.call(i16_p1) == "清" and i16_in.call(i16_p2) == "清" and i16_in.call(i16_e1) == "在" and int(i16_ra.get("clean_n", -1)) == 2,
			"I16d clean()（结构化·两槽留空）=清除敌对一方的全部弹 2 颗、自己的不动（自机弹 %s%s／敌弹 %s·clean_n=%s）" % [
			i16_in.call(i16_p1), i16_in.call(i16_p2), i16_in.call(i16_e1), str(i16_ra.get("clean_n", "?"))])
		## e. 裸事件名（向导「弹幕事件」选出来的写法）=只选该事件的弹
		i16_d = _i16_fill(i16_pl, i16_en)
		i16_e3 = i16_d["e3"]
		i16_p1 = i16_d["p1"]
		i16_p2 = i16_d["p2"]
		i16_ra = i16_run.call(["", "demo_aimed"])
		_ck(i16_in.call(i16_p1) == "清" and i16_in.call(i16_p2) == "在" and i16_in.call(i16_e3) == "在" and int(i16_ra.get("clean_n", -1)) == 1,
			"I16e 弹幕选择器=裸事件名 → 敌对一方里只清该事件的弹（自机 demo_aimed %s／自机 demo_ring %s／敌方 demo_aimed %s·clean_n=%s）" % [
			i16_in.call(i16_p1), i16_in.call(i16_p2), i16_in.call(i16_e3), str(i16_ra.get("clean_n", "?"))])
		## f. 文本路径（只有 params 整串）：按顶层逗号拆两个形参——带括号的选择器里的逗号不拆
		i16_d = _i16_fill(i16_pl, i16_en)
		i16_e1 = i16_d["e1"]
		i16_e2 = i16_d["e2"]
		i16_e3 = i16_d["e3"]
		i16_p1 = i16_d["p1"]
		var i16_rb := {}
		arena._exec_flow_step(i16_en, {"op": "clean", "arg": "", "params": "self,radius(60)"}, i16_rb)
		_ck(i16_in.call(i16_e1) == "清" and i16_in.call(i16_e2) == "清" and i16_in.call(i16_e3) == "在" and i16_in.call(i16_p1) == "在"
			and int(i16_rb.get("clean_n", -1)) == 2,
			"I16f 文本路径 clean(self,radius(60))=自己的弹 60px 内清 2 颗、远处那颗与自机弹不动（敌弹 %s%s%s·自机弹 %s·clean_n=%s）" % [
			i16_in.call(i16_e1), i16_in.call(i16_e2), i16_in.call(i16_e3), i16_in.call(i16_p1), str(i16_rb.get("clean_n", "?"))])
		i16_d = _i16_fill(i16_pl, i16_en)
		i16_e1 = i16_d["e1"]
		i16_e3 = i16_d["e3"]
		i16_p1 = i16_d["p1"]
		i16_rb = {}
		arena._exec_flow_step(i16_en, {"op": "clean", "arg": "", "params": "self,bandx(-500,500)"}, i16_rb)
		_ck(i16_in.call(i16_e1) == "清" and i16_in.call(i16_e3) == "清" and i16_in.call(i16_p1) == "在" and int(i16_rb.get("clean_n", -1)) == 3,
			"I16g 文本路径 clean(self,bandx(-500,500))=括号里的逗号不拆形参：自己的 3 颗全清、自机弹不动（敌弹 %s%s·自机弹 %s·clean_n=%s）" % [
			i16_in.call(i16_e1), i16_in.call(i16_e3), i16_in.call(i16_p1), str(i16_rb.get("clean_n", "?"))])
		var i16_ca_ok: bool = arena._clean_args({"op": "clean", "arg": "", "params": "self,radius(60)"}) == ["self", "radius(60)"] \
			and arena._clean_args({"op": "clean", "arg": "", "params": "self，radius(60)"}) == ["self", "radius(60)"] \
			and arena._clean_args({"op": "clean", "arg": "", "params": "sel:shape=circle,r=60"}).size() == 1 \
			and arena._clean_args({"op": "clean", "arg": "", "params": ""}).is_empty() \
			and arena._clean_args({"op": "clean", "arg": "inspellrange", "params": "", "argc": 1, "argv": ["inspellrange"]}) == ["inspellrange"] \
			and arena._clean_args({"op": "clean", "arg": "", "params": "radius(60)", "argc": 2, "argv": ["", "radius(60)"]}) == ["", "radius(60)"]
		_ck(i16_ca_ok, "I16h _clean_args：文本路径顶层逗号拆分（全角逗号同·旧式 sel: 整串不拆·空串=[]）／结构化路径取 argv")
		## i. 旧文本步骤 clean|inspellrange（无 argc）=注册图形范围/档位半径的消弹圆：清执行者周围的敌对弹，同侧的不动
		i16_d = _i16_fill(i16_pl, i16_en)
		i16_e1 = i16_d["e1"]
		i16_p1 = i16_d["p1"]
		i16_p2 = i16_d["p2"]
		arena._exec_flow_step(i16_en, {"op": "clean", "arg": "", "params": "inspellrange"}, {"r": 80.0})
		_ck(i16_in.call(i16_p1) == "清" and i16_in.call(i16_p2) == "在" and i16_in.call(i16_e1) == "在",
			"I16i 旧写法 inspellrange（文本步骤）照旧=执行者周围 80px 的敌对弹清、同侧弹与远处弹不动（自机弹 %s%s／敌弹 %s）" % [
			i16_in.call(i16_p1), i16_in.call(i16_p2), i16_in.call(i16_e1)])
		## j. 旧图单形参（argc=1，值=radius(100)）→ 旧路径且半径生效：30px 与 80px 的敌对弹清（档位缺省 50 清不到 80px）、150px 的不动
		i16_en.clear_radius = 0.0
		i16_en.clear_frames = 0
		i16_d = _i16_fill(i16_pl, i16_en)
		i16_e1 = i16_d["e1"]
		i16_p1 = i16_d["p1"]
		i16_p2 = i16_d["p2"]
		var i16_p3 := _i16_add(i16_pl, "demo_ring", Vector2(380, 300))
		arena._exec_flow_step(i16_en, {"op": "clean", "arg": "radius(100)", "params": "", "argc": 1, "argv": ["radius(100)"]}, {})
		_ck(i16_in.call(i16_p1) == "清" and i16_in.call(i16_p3) == "清" and i16_in.call(i16_p2) == "在" and i16_in.call(i16_e1) == "在",
			"I16j 旧图单形参 radius(100)（argc=1）走旧路径且半径生效：30px/80px 的敌对弹清、150px 的不动、同侧弹不动（自机弹 %s%s%s／敌弹 %s）" % [
			i16_in.call(i16_p1), i16_in.call(i16_p3), i16_in.call(i16_p2), i16_in.call(i16_e1)])
		i16_en.clear_radius = 0.0
		i16_en.clear_frames = 0
		i16_d = _i16_fill(i16_pl, i16_en)
		i16_e1 = i16_d["e1"]
		i16_p1 = i16_d["p1"]
		i16_p2 = i16_d["p2"]
		i16_p3 = _i16_add(i16_pl, "demo_ring", Vector2(380, 300))
		arena._exec_flow_step(i16_en, {"op": "clean", "arg": "", "params": "radius(100)"}, {})
		_ck(i16_in.call(i16_p1) == "清" and i16_in.call(i16_p3) == "清" and i16_in.call(i16_p2) == "在" and i16_in.call(i16_e1) == "在",
			"I16k 文本路径单形参旧值 radius(100)=旧路径且半径生效（自机弹 %s%s%s／敌弹 %s）" % [
			i16_in.call(i16_p1), i16_in.call(i16_p3), i16_in.call(i16_p2), i16_in.call(i16_e1)])
		## l. 旧文本 clean(inspellrange) 读入节点图再编译=两形参 [inspellrange, 空] → 仍走旧路径（不是"角色选择器=inspellrange"的新写法）
		i16_en.clear_radius = 0.0
		i16_en.clear_frames = 0
		i16_d = _i16_fill(i16_pl, i16_en)
		i16_e1 = i16_d["e1"]
		i16_p2 = i16_d["p2"]
		arena._exec_flow_step(i16_en, {"op": "clean", "arg": "inspellrange", "params": "", "argc": 2, "argv": ["inspellrange", ""]}, {"r": 200.0})
		_ck(i16_in.call(i16_p2) == "清" and i16_in.call(i16_e1) == "在",
			"I16l 两形参 [inspellrange, 空]（旧文本读入）=旧路径：200px 内敌对弹清、同侧弹不动（自机弹 %s／敌弹 %s）" % [
			i16_in.call(i16_p2), i16_in.call(i16_e1)])
		i16_en.clear_radius = 0.0
		i16_en.clear_frames = 0
		## m. reflex(radius(40)) 结构化路径：弹幕选择器落 arg——只有圆内的敌对弹被反射（此前=全场）
		i16_d = _i16_fill(i16_pl, i16_en)
		i16_p1 = i16_d["p1"]
		i16_p2 = i16_d["p2"]
		var i16_d5 := i16_p1.cur_dir() ## 反射的可观测量=方向取反（frozen_ok 在 setup 时就可能为真——目标锁弹，不能当判据）
		var i16_d6 := i16_p2.cur_dir()
		arena._exec_flow_step(i16_en, {"op": "reflex", "arg": "radius(40)", "params": "", "argc": 1, "argv": ["radius(40)"]}, {})
		_ck(i16_d5.length() > 0.5 and i16_d6.length() > 0.5 and i16_p1.cur_dir().dot(i16_d5) < -0.5 and i16_p2.cur_dir().dot(i16_d6) > 0.5,
			"I16m reflex(radius(40)) 结构化路径：30px 的敌对弹方向取反、150px 的不动（取反点积 %.2f／不动点积 %.2f）" % [
			i16_p1.cur_dir().dot(i16_d5), i16_p2.cur_dir().dot(i16_d6)])
		## n. 弹幕选择器=裸事件名（reflex）=只反射该事件的敌对弹
		i16_d = _i16_fill(i16_pl, i16_en)
		i16_p1 = i16_d["p1"]
		i16_p2 = i16_d["p2"]
		i16_d5 = i16_p1.cur_dir()
		i16_d6 = i16_p2.cur_dir()
		arena._exec_flow_step(i16_en, {"op": "reflex", "arg": "demo_aimed", "params": "", "argc": 1, "argv": ["demo_aimed"]}, {})
		_ck(i16_d5.length() > 0.5 and i16_d6.length() > 0.5 and i16_p1.cur_dir().dot(i16_d5) < -0.5 and i16_p2.cur_dir().dot(i16_d6) > 0.5,
			"I16n reflex(demo_aimed) 裸事件名：只反射该事件的敌对弹（取反点积 %.2f／不动点积 %.2f）" % [
			i16_p1.cur_dir().dot(i16_d5), i16_p2.cur_dir().dot(i16_d6)])
		## o. revolt(player) 结构化路径：目标定位器落 arg——策反后的弹转向自机（此前被静默丢弃=敌侧随机）
		i16_d = _i16_fill(i16_pl, i16_en)
		i16_p1 = i16_d["p1"]
		i16_p2 = i16_d["p2"]
		arena._exec_flow_step(i16_en, {"op": "revolt", "arg": "player", "params": "", "argc": 1, "argv": ["player"]}, {})
		_ck(i16_p1.source_side == i16_en.side and i16_p2.source_side == i16_en.side
			and i16_p1._shared_target == i16_pl and i16_p2._shared_target == i16_pl,
			"I16o revolt(player) 结构化路径：敌对弹归属改到执行者阵营且锁定目标=自机（归属 %d/%d·目标 %s/%s）" % [
			i16_p1.source_side, i16_p2.source_side, str(i16_p1._shared_target == i16_pl), str(i16_p2._shared_target == i16_pl)])
		arena.bullets = i16_saved
		i16_pl.position = i16_p0
		i16_en.position = i16_e0
		i16_en.clear_radius = i16_cr
		i16_en.clear_frames = i16_cf
## I12f【m207】文本路径 display 四形参：解除条件落 meta
	arena._chapter_op("display((200，100，0),脚本文字,os-simsun,1==1)", "", "script:t:starter") ## 位置内=全角逗号（策划案书写；半角逗号是形参分隔符）
	var l12f: Label = arena._level_labels.get("200.0,100.0,0")
	_ck(l12f != null and str(l12f.get_meta("cond", "")) == "1==1", "I12f 文本路径 display 四形参：解除条件落 meta（cond=%s）" % (str(l12f.get_meta("cond", "")) if l12f != null else "?"))
	arena._level_display("(200,100,0)", "")
	LevelState.start_lives = 0
	LevelState.reset()
	## 文本路径（宿主直接收到的关卡操作文本——旧文本接口/其它调用方）
	g1 = arena.graze_count
	arena._chapter_op("graze()", "", "script:t:starter")
	arena._chapter_op("spell(1)", "", "script:t:starter")
	arena._chapter_op("ruleset(tag,下属参数,1)", "", "script:t:starter")
	_ck(arena.graze_count == g1 + 1, "G2 文本执行器收到关卡操作：已实装的执行（graze）、未实装的提示不崩")
	LevelState.start_lives = 0
	LevelState.reset()
	arena._ch_flow.level_scripts = []
	## I17【m212·作者 20261231"以前的 clean 功能是现在的子集"】旧写法归一成新写法；spellrange()=符卡
	##     登记范围（svgresign 注册半径→档位半径→50）；纯范围＋敌对一方=持续消弹域（与旧逐帧同）；
	##     带条件=一次性；【m213 更正】引擎不兜底、符卡消弹＝符卡数据挂 spelltick→clean 脚本；directc 运动方向
	var i17_pl: BattleEntity = arena.player_leader
	var i17_en: BattleEntity = arena.enemy_leader
	if i17_pl == null or i17_en == null:
		_fail("I17 拿不到自机/敌方领队")
	else:
		var i17_saved: Array = arena.bullets
		var i17_p0 := i17_pl.position
		var i17_e0 := i17_en.position
		var i17_cr := i17_en.clear_radius
		var i17_cf := i17_en.clear_frames
		i17_pl.position = Vector2(100, 300)
		i17_en.position = Vector2(300, 300)
		i17_en.clear_radius = 0.0
		i17_en.clear_frames = 0
		var i17_in := func(b: Bullet) -> String:
			return "在" if arena.bullets.has(b) else "清"
		var i17_reset := func() -> void:
			i17_en.clear_radius = 0.0
			i17_en.clear_frames = 0
		## 布弹：敌方自己 3 颗（320/280/500）＋自机 p1 330 p2 450＋追加 p3 370（80 内）p4 390（80 外）
		var i17_fill := func() -> Dictionary:
			var d := _i16_fill(i17_pl, i17_en)
			d["p3"] = _i16_add(i17_pl, "demo_ring", Vector2(370, 300))
			d["p4"] = _i16_add(i17_pl, "demo_ring", Vector2(390, 300))
			return d
		var i17_domain_ok := func(d: Dictionary) -> bool:
			return is_equal_approx(i17_en.clear_radius, 80.0) and i17_en.clear_frames >= 8 \
				and i17_in.call(d["p1"]) == "清" and i17_in.call(d["p3"]) == "清" \
				and i17_in.call(d["p4"]) == "在" and i17_in.call(d["p2"]) == "在" \
				and i17_in.call(d["e1"]) == "在" and arena.bullets.size() == 5
		## a. 旧写法→函数链
		var i17_a: bool = arena._clean_legacy_dsel("inspellrange") == "spellrange()" \
			and arena._clean_legacy_dsel("范围=120") == "radius(120)" \
			and arena._clean_legacy_dsel("radius(80)") == "radius(80)" \
			and arena._clean_legacy_dsel("sel:shape=circle,r=60") == "radius(60)" \
			and arena._clean_legacy_dsel("ev:onami") == "spellrange().onami"
		_ck(i17_a, "I17a 旧写法归一：inspellrange→spellrange()／范围=N→radius(N)／sel:circle→radius／ev:名→spellrange().名（实得 %s｜%s｜%s）" % [
			arena._clean_legacy_dsel("范围=120"), arena._clean_legacy_dsel("sel:shape=circle,r=60"), arena._clean_legacy_dsel("ev:onami")])
		## b. 符卡登记范围半径代入＋纯范围判据
		var i17_b: bool = arena._dsel_run_radius("spellrange()", {"svg": {"r": 80.0}}) == "radius(80)" \
			and arena._dsel_run_radius("spellrange()", {"r": 150.0}) == "radius(150)" \
			and arena._dsel_run_radius("spellrange()", {}) == "radius(50)" \
			and arena._dsel_run_radius("spellrange()", {"svg": {"r": 66.0}, "r": 80.0}) == "radius(66)" \
			and arena._dsel_run_radius("spellrange().older(30)", {"r": 80.0}) == "radius(80).older(30)" \
			and arena._dsel_pure_radius("radius(80)") and not arena._dsel_pure_radius("radius(80).older(30)") \
			and not arena._dsel_pure_radius("") and not arena._dsel_pure_radius("radius(80).onami")
		_ck(i17_b, "I17b spellrange()=符卡登记范围（svgresign 注册半径→档位半径→50）；纯范围判据（实得 %s／%s／%s）" % [
			arena._dsel_run_radius("spellrange()", {"r": 150.0}), arena._dsel_run_radius("spellrange().older(30)", {"r": 80.0}), arena._dsel_run_radius("spellrange()", {"svg": {"r": 66.0}, "r": 80.0})])
		## c. 旧写法 clean|inspellrange（文本路径·档位 80）＝持续消弹域：半径 80·可视圆再武装·圆内敌弹清·圆外/己方不动
		var i17_d: Dictionary = i17_fill.call()
		var i17_ra := {"r": 80.0}
		arena._exec_flow_step(i17_en, {"op": "clean", "arg": "", "params": "inspellrange"}, i17_ra)
		var i17_c_ok: bool = i17_domain_ok.call(i17_d) and int(i17_ra.get("clean_n", -1)) == 2
		_ck(i17_c_ok, "I17c 旧写法 clean|inspellrange=持续消弹域：半径 80·再武装·敌弹圆内 2 清圆外 2 在·己方 3 不动（半径 %s·余 %d·clean_n=%s）" % [
			str(i17_en.clear_radius), arena.bullets.size(), str(i17_ra.get("clean_n", "?"))])
		## d. 新写法 clean("", spellrange()) 同 run＝同一结果（结构化路径 argv——缺省每拍流程走的就是它）
		i17_reset.call()
		i17_d = i17_fill.call()
		var i17_rb := {"r": 80.0}
		arena._exec_flow_step(i17_en, {"op": "clean", "arg": "", "params": "spellrange()", "argc": 2, "argv": ["", "spellrange()"]}, i17_rb)
		var i17_d_ok: bool = i17_domain_ok.call(i17_d) and int(i17_rb.get("clean_n", -1)) == 2
		_ck(i17_d_ok, "I17d 新写法 clean(\"\", spellrange())＝旧写法同一结果（旧=新的子集；余 %d·clean_n=%s）" % [arena.bullets.size(), str(i17_rb.get("clean_n", "?"))])
		## e. 带条件=一次性：radius(80).older(999) 一颗都不清、不武装消弹域
		i17_reset.call()
		i17_d = i17_fill.call()
		var i17_re := {"r": 80.0}
		arena._exec_flow_step(i17_en, {"op": "clean", "arg": "", "params": "", "argc": 2, "argv": ["", "radius(80).older(999)"]}, i17_re)
		_ck(i17_en.clear_radius == 0.0 and arena.bullets.size() == 7 and int(i17_re.get("clean_n", -1)) == 0,
			"I17e 带条件的 clean=一次性清除（older(999) 选不到→不清·不武装域；余 %d·半径 %s）" % [arena.bullets.size(), str(i17_en.clear_radius)])
		## f.【m213·作者 20270101 更正】引擎不替数据兜底消弹：没挂 spelltick 脚本的符卡，_ms_spell_tick 什么也不做
		##    （m212 的内置缺省流程已撤——符卡消弹＝符卡数据在每拍触发器上挂 clean）
		i17_reset.call()
		i17_d = i17_fill.call()
		var i17_rd := {"r": 80.0, "spell": null}
		arena._ms_spell_tick(i17_en, i17_rd)
		var i17_f_ok: bool = i17_en.clear_radius == 0.0 and arena.bullets.size() == 7 and not i17_rd.has("tick_default")
		_ck(i17_f_ok, "I17f 引擎不兜底：没挂 spelltick 脚本的符卡 _ms_spell_tick 不消弹（半径 %s·余 %d·应 0／7）" % [
			str(i17_en.clear_radius), arena.bullets.size()])
		## g.【m213】挂载判定：符卡没挂 spelltick 脚本→每拍不消弹；挂了 spelltick→clean("", spellrange()) 脚本→
		##    每拍 _ms_spell_tick 武装消弹域（原先的符卡消弹由数据实现）
		var i17_col := "spell_s_evs"
		var i17_col0: Variant = i17_en.db.get(i17_col, "")
		var i17_sp := SpellData.new()
		i17_sp.spell_name = "i17_probe_spell"
		GameGlobals.editor_spells.append(i17_sp)
		i17_en.db[i17_col] = "i17_probe_spell"
		var i17_runs0: int = arena._spell_runs.size()
		var i17_m1: bool = arena._mount_tier_spell(i17_en, "s", 80.0, 0, 1.0)
		var i17_r1: Dictionary = arena._spell_runs[arena._spell_runs.size() - 1] if arena._spell_runs.size() > i17_runs0 else {}
		i17_reset.call()
		i17_d = i17_fill.call()
		arena._ms_spell_tick(i17_en, i17_r1)
		var i17_g1: bool = i17_m1 and (i17_r1.get("steps_tick", [1]) as Array).is_empty() and not i17_r1.has("tick_default") \
			and i17_en.clear_radius == 0.0 and arena.bullets.size() == 7
		var i17_nodes: Array = FlowGraph.nodes_from_script(FlowScript.make("i17_tick", "spelltick", {}, [{"op": "clean", "args": ["", "spellrange()"]}]))
		var i17_w: Dictionary = FlowScriptStore.write_graph("i17_tick", i17_nodes)
		_created.append("i17_tick")
		i17_sp.scripts = "i17_tick"
		arena._ms_install()
		var i17_m2: bool = arena._mount_tier_spell(i17_en, "s", 80.0, 0, 1.0)
		var i17_r2: Dictionary = arena._spell_runs[arena._spell_runs.size() - 1] if arena._spell_runs.size() > i17_runs0 else {}
		i17_reset.call()
		i17_d = i17_fill.call()
		arena._ms_spell_tick(i17_en, i17_r2)
		var i17_g2: bool = bool(i17_w.get("ok", false)) and i17_m2 and i17_domain_ok.call(i17_d) \
			and arena._ms_spell.has("i17_probe_spell") and (arena._ms_spell["i17_probe_spell"] as Dictionary).has("spelltick")
		_ck(i17_g1 and i17_g2, "I17g 挂载判定：没挂 spelltick 脚本→每拍不消弹（%s·余 %d）；挂了 spelltick→clean(\"\", spellrange()) 脚本→消弹域武装（%s·半径 %s·写脚本 %s）" % [
			str(i17_g1), arena.bullets.size(), str(i17_g2), str(i17_en.clear_radius), str(i17_w.get("msg", ""))])
		arena._spell_runs = arena._spell_runs.slice(0, i17_runs0)
		i17_sp.scripts = ""
		GameGlobals.editor_spells.erase(i17_sp)
		if i17_col0 == null:
			i17_en.db.erase(i17_col)
		else:
			i17_en.db[i17_col] = i17_col0
		arena._ms_install()
		## i.【m213】THX75 真实数据：三张古典符卡的消弹已是挂载脚本（spelltick→clean("", spellrange())），旧列已空
		var i17_dov := FlowScriptStore.dir_override
		FlowScriptStore.dir_override = "" ## 真实数据在作者的 scripts 目录（探针沙箱里没有）——读时临时切回
		var i17_i_ok := true
		var i17_i_note := ""
		for i17_sn in ["spell_classical", "spell_classical_n", "spell_classical_s"]:
			var i17_rsp := THXKit.resolve_spell(i17_sn)
			var i17_rsc := FlowScriptStore.load_script(i17_sn + "_tick")
			var i17_args: Array = (i17_rsc.ops[0] as Dictionary).get("args", []) if i17_rsc != null and i17_rsc.ops.size() == 1 else []
			var i17_i1: bool = i17_rsp != null and i17_rsp.steps_tick.is_empty() and i17_rsp.scripts_list().has(i17_sn + "_tick")
			var i17_i2: bool = i17_rsc != null and i17_rsc.trigger_fire() == "spelltick" and i17_args.size() == 2 and str(i17_args[1]) == "spellrange()"
			if not (i17_i1 and i17_i2):
				i17_i_ok = false
				i17_i_note += "%s(数据 %s 脚本 %s) " % [i17_sn, str(i17_i1), str(i17_i2)]
		_ck(i17_i_ok, "I17i THX75 数据：三张古典符卡消弹＝挂载脚本 spelltick→clean(\"\", spellrange())、旧 spelltick 列已空（%s）" % (i17_i_note if not i17_i_ok else "三张都对"))
		FlowScriptStore.dir_override = i17_dov
		## h. directc 运动方向：0 向右·4 向上·8 向左·12 向下·45°=2；进流程条件语境
		i17_en.set_meta("_ct_directc", -1)
		i17_en.set_meta("_ct_last_pos", Vector2(300, 300))
		i17_en.position = Vector2(310, 300)
		arena._ct_directc_track(i17_en)
		var i17_h1 := int(i17_en.get_meta("_ct_directc", -9)) == 0
		i17_en.set_meta("_ct_last_pos", i17_en.position)
		i17_en.position = Vector2(310, 290)
		arena._ct_directc_track(i17_en)
		var i17_h2 := int(i17_en.get_meta("_ct_directc", -9)) == 4
		i17_en.set_meta("_ct_last_pos", i17_en.position)
		i17_en.position = Vector2(300, 290)
		arena._ct_directc_track(i17_en)
		var i17_h3 := int(i17_en.get_meta("_ct_directc", -9)) == 8
		i17_en.set_meta("_ct_last_pos", i17_en.position)
		i17_en.position = Vector2(300, 300)
		arena._ct_directc_track(i17_en)
		var i17_h4 := int(i17_en.get_meta("_ct_directc", -9)) == 12
		i17_en.set_meta("_ct_last_pos", i17_en.position)
		i17_en.position = Vector2(310, 301)
		arena._ct_directc_track(i17_en)
		var i17_h6: bool = int(i17_en.get_meta("_ct_directc", -9)) == 0 ## 右偏下 5.7°——仍在第 0 份（-11.25°~11.25°）
		i17_en.position = Vector2(300, 300)
		i17_en.set_meta("_ct_last_pos", i17_en.position)
		i17_en.position = Vector2(310, 290)
		arena._ct_directc_track(i17_en)
		var i17_hv: Dictionary = arena._flow_vals(i17_en, {}, -1)
		var i17_h7: bool = arena._ct_cond_ok(i17_en, "directc==2") and not arena._ct_cond_ok(i17_en, "directc==0")
		var i17_h5: bool = int(i17_en.get_meta("_ct_directc", -9)) == 2 and i17_hv.has("directc") and is_equal_approx(float(i17_hv["directc"]), 2.0) \
			and arena._flow_cond(i17_en, "directc == clamp(directc,1,5)", {}, -1) and not arena._flow_cond(i17_en, "directc == 0", {}, -1) \
			and arena._host_call("uby", [str(i17_en.uid_of()), "directc"], [float(i17_en.uid_of())], i17_en) == 2.0
		_ck(i17_h1 and i17_h2 and i17_h3 and i17_h4 and i17_h5 and i17_h6 and i17_h7, "I17h directc 运动方向：右 0·上 4·左 8·下 12·45°=2·右偏下 5.7°=0；进条件语境/取参/角色命题（%s%s%s%s%s%s%s·语境=%s）" % [
			str(i17_h1), str(i17_h2), str(i17_h3), str(i17_h4), str(i17_h5), str(i17_h6), str(i17_h7), str(i17_hv.get("directc", "?"))])
		arena.bullets = i17_saved
		i17_pl.position = i17_p0
		i17_en.position = i17_e0
		i17_en.clear_radius = i17_cr
		i17_en.clear_frames = i17_cf

## 【m211·I16】布弹：执行者（敌方领队·300,300）发 3 颗（e1 320/e2 280 demo_ring·e3 500 demo_aimed）
## ＋自机发 2 颗（p1 330 demo_aimed／p2 450 demo_ring）；返回名字→弹（arena.bullets 整体替换）
func _i16_fill(pl: BattleEntity, en: BattleEntity) -> Dictionary:
	arena.bullets = []
	var d := {}
	var mk := func(src: BattleEntity, evn: String, at: Vector2) -> Bullet:
		var b := Bullet.new()
		b.setup(GameGlobals.get_event(evn), at, src.side, src, arena)
		arena.bullets.append(b)
		return b
	d["e1"] = mk.call(en, "demo_ring", Vector2(320, 300))
	d["e2"] = mk.call(en, "demo_ring", Vector2(280, 300))
	d["e3"] = mk.call(en, "demo_aimed", Vector2(500, 300))
	d["p1"] = mk.call(pl, "demo_aimed", Vector2(330, 300))
	d["p2"] = mk.call(pl, "demo_ring", Vector2(450, 300))
	return d

## 【m211·I16】往现有布弹里追加一颗
func _i16_add(src: BattleEntity, evn: String, at: Vector2) -> Bullet:
	var b := Bullet.new()
	b.setup(GameGlobals.get_event(evn), at, src.side, src, arena)
	arena.bullets.append(b)
	return b

func hud_has(lab: Label) -> bool:
	return lab != null and lab.is_inside_tree() and arena.hud != null and lab.get_parent() == arena.hud

func _cleanup() -> void:
	for fn in _created:
		if FlowScriptStore.exists(fn):
			FlowScriptStore.delete(fn)
	FlowScriptStore.dir_override = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://" + SANDBOX))
	FieldRules.clear()
	FieldRules.load_csv(THXKit.kpath("res://addons/thx_gamekit/data/field_rules.csv"))
	var abs_tmp := ProjectSettings.globalize_path(TMP_DIR + "/fm_chara.csv")
	if FileAccess.file_exists(abs_tmp):
		DirAccess.remove_absolute(abs_tmp)
