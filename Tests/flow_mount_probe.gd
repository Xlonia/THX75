extends Node
## flow_mount_probe —— 【流程 F2】角色/符卡/场地挂载脚本·宿主运行时探针（20261216）
## A. 角色挂载：statictick/movestart/smif/deathrattle/dmapproach 钩位执行操作节点（setresource 改 pp 可观测）
## B. 等级门：关卡级脚本挂角色=不索引（脚本的触发者不能僭越实体）；缺文件=不索引
## C. 符卡挂载：spellstart/spelltick/spellfin + 角色符卡触发器 spellstartc(序号)；能力档不响应
## D. 场地挂载：l_starter=进入范围／l_finner=离开／l_ticker=在范围内每事件帧；角色触发器对范围内对象生效
## E. 挂载表装载：chara_mounts（临时 Characters.csv）/spell_mounts/field_mounts + 引用反查
## 【跑法】godot --headless --path . res://Tests/flow_mount_probe.tscn → FLOWMOUNT_DONE fails=N
var arena: Node2D
var _fails := 0
var _created: PackedStringArray = []
const TMP_DIR := "res://Tests/_tmp"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP_DIR))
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

func _cleanup() -> void:
	for fn in _created:
		if FlowScriptStore.exists(fn):
			FlowScriptStore.delete(fn)
	FieldRules.clear()
	FieldRules.load_csv(THXKit.kpath("res://addons/thx_gamekit/data/field_rules.csv"))
	var abs_tmp := ProjectSettings.globalize_path(TMP_DIR + "/fm_chara.csv")
	if FileAccess.file_exists(abs_tmp):
		DirAccess.remove_absolute(abs_tmp)
